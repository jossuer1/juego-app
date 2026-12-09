import 'dart:math' show max, pi, pow, sin;

import 'package:flutter/widgets.dart';

enum Challenge {
  roll('Primer recorrido', 'Salta sobre la roca baja.', 630),
  jump('Cruza el hueco', 'Salta el pozo con pinchos.', 650),
  dodge('Techo bajo', 'Rueda bajo las espinas y salta la roca al salir.', 700),
  timing('Barrera móvil', 'Espera a que suba la barrera para pasar.', 500),
  platforms('Puente de plataformas',
      'Encadena saltos para cruzar el pozo largo.', 1100);

  const Challenge(this.title, this.description, this.sectionLength);
  final String title;
  final String description;
  final double sectionLength;

  List<Challenge> get sections => switch (this) {
        roll => const [roll],
        jump => const [jump, roll],
        dodge => const [roll, dodge, jump],
        timing => const [dodge, timing, jump, roll],
        platforms => const [timing, roll, platforms, jump, dodge],
      };

  double get length =>
      sections.fold(130.0, (total, section) => total + section.sectionLength);
}

enum HazardStyle { rock, thorns, gate }

typedef Hazard = ({Rect bounds, HazardStyle style});

class GravityGame {
  GravityGame({this.challenge = Challenge.roll});
  final Challenge challenge;
  static const deathDuration = .65;
  Size size = Size.zero;
  Offset ball = Offset.zero, velocity = Offset.zero, target = Offset.zero;
  final List<Hazard> obstacles = [];
  final List<Rect> ground = [];
  final List<Rect> platforms = [];
  final List<Rect> pits = [];
  int score = 0, lives = 3, collected = 0;
  bool running = false, completed = false;
  bool _grounded = false;
  double _elapsed = 0;
  int? _movingBarrierIndex;
  double deathRemaining = 0;
  Offset deathPosition = Offset.zero;
  bool get showingDeath => deathRemaining > 0;

  double get radius => 14;
  double get targetRadius => 12;
  double get floorY => size.height - 48;
  double get spikeTipY => size.height - 16;
  double get finishX => challenge.length - 48;
  double get cameraX =>
      ((showingDeath ? deathPosition.dx : ball.dx) - size.width * .4)
          .clamp(0.0, max(0.0, challenge.length - size.width))
          .toDouble();

  Hazard _movingBarrier(double x) => (
        bounds: Rect.fromLTWH(
            x, floorY - 55 - (sin(_elapsed * 2.4 - pi / 2) + 1) * 48, 28, 55),
        style: HazardStyle.gate,
      );

  void reset(Size s) {
    size = s;
    score = 0;
    lives = 3;
    collected = 0;
    running = false;
    completed = false;
    _elapsed = 0;
    deathRemaining = 0;
    _movingBarrierIndex = null;
    ground.clear();
    platforms.clear();
    obstacles.clear();
    pits.clear();

    var start = 0.0;
    for (final section in challenge.sections) {
      switch (section) {
        case Challenge.roll:
          obstacles.add((
            bounds: Rect.fromLTWH(start + 285, floorY - 20, 22, 20),
            style: HazardStyle.rock,
          ));
        case Challenge.jump:
          _addPit(start + 320, start + 418);
        case Challenge.dodge:
          obstacles.addAll([
            (
              bounds: Rect.fromLTWH(start + 200, floorY - 103, 135, 58),
              style: HazardStyle.thorns
            ),
            (
              bounds: Rect.fromLTWH(start + 425, floorY - 26, 24, 26),
              style: HazardStyle.rock
            ),
          ]);
        case Challenge.timing:
          _movingBarrierIndex = obstacles.length;
          obstacles.add(_movingBarrier(start + 235));
        case Challenge.platforms:
          _addPit(start + 300, start + 704);
          platforms.addAll([
            Rect.fromLTWH(start + 355, floorY - 34, 100, 12),
            Rect.fromLTWH(start + 525, floorY - 61, 155, 12),
          ]);
      }
      start += section.sectionLength;
    }

    var floorStart = 0.0;
    for (final pit in pits) {
      ground.add(Rect.fromLTRB(floorStart, floorY, pit.left, size.height));
      floorStart = pit.right;
    }
    ground
        .add(Rect.fromLTRB(floorStart, floorY, challenge.length, size.height));
    _respawn();
    _placeTarget();
  }

  void _addPit(double left, double right) =>
      pits.add(Rect.fromLTRB(left, floorY, right, size.height));

  void _respawn() {
    ball = Offset(40, floorY - radius);
    velocity = Offset.zero;
    _grounded = true;
  }

  bool hits(Offset p, double r, Rect rect) {
    final nearest = Offset(p.dx.clamp(rect.left, rect.right).toDouble(),
        p.dy.clamp(rect.top, rect.bottom).toDouble());
    return (p - nearest).distance <= r;
  }

  void _placeTarget() {
    final positions = [
      125.0,
      challenge.sections.first.sectionLength - 55,
      challenge.length - 90
    ];
    target = Offset(positions[collected], floorY - radius);
  }

  void jump() {
    if (!running || showingDeath || !_grounded) return;
    _grounded = false;
    velocity = Offset(velocity.dx, -420);
  }

  /// Devuelve 1 al recoger un objetivo, -1 al recibir daño, 0 en otro caso.
  int step(Offset tilt, double dt) {
    if (dt <= 0) return 0;
    if (showingDeath) {
      deathRemaining = max(0, deathRemaining - dt);
      return 0;
    }
    if (!running) return 0;
    _elapsed += dt;
    final barrierIndex = _movingBarrierIndex;
    if (barrierIndex != null) {
      obstacles[barrierIndex] =
          _movingBarrier(obstacles[barrierIndex].bounds.left);
    }

    final friction = pow(.97, dt * 60).toDouble();
    final vx = (velocity.dx + tilt.dx * 95 * dt) * friction;
    final vy = velocity.dy + 900 * dt;
    velocity = Offset(
      vx.clamp(-330.0, 330.0).toDouble(),
      vy.clamp(-600.0, 600.0).toDouble(),
    );
    final next = ball + velocity * dt;
    final x = next.dx.clamp(radius, challenge.length - radius).toDouble();
    if (x != next.dx) velocity = Offset(0, velocity.dy);
    var y = next.dy;
    _grounded = false;
    if (velocity.dy >= 0) {
      final bottom = ball.dy + radius;
      for (final surface in [...ground, ...platforms]) {
        if (x >= surface.left &&
            x <= surface.right &&
            bottom <= surface.top + .001 &&
            y + radius >= surface.top) {
          y = surface.top - radius;
          _grounded = true;
        }
      }
      if (_grounded) velocity = Offset(velocity.dx, 0);
    }
    ball = Offset(x, y);
    // A ball below the floor can reach the spike line only by falling into a pit.
    if (ball.dy + radius >= spikeTipY ||
        obstacles.any((obstacle) => hits(ball, radius, obstacle.bounds))) {
      lives--;
      deathPosition = ball;
      deathRemaining = deathDuration;
      _respawn();
      if (lives == 0) running = false;
      return -1;
    }
    if (collected < 3 && (ball - target).distance <= radius + targetRadius) {
      score += 10;
      collected++;
      if (collected < 3) _placeTarget();
      return 1;
    }
    if (collected == 3 && ball.dx >= finishX) {
      completed = true;
      running = false;
    }
    return 0;
  }
}
