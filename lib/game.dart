import 'dart:math' show pow, sin;

import 'package:flutter/widgets.dart';

enum Challenge {
  roll('Primer recorrido', 'Salta sobre la barrera pequeña.', 850),
  jump('Cruza el hueco', 'Toma impulso y salta antes del borde.', 1000),
  dodge('Techo bajo', 'Pasa rodando bajo el techo y salta al salir.', 1100),
  timing('Barrera móvil', 'Espera a que suba la barrera para pasar.', 1200),
  platforms('Puente de plataformas',
      'Aterriza sobre las plataformas para cruzar.', 1400);

  const Challenge(this.title, this.description, this.length);
  final String title;
  final String description;
  final double length;
}

class GravityGame {
  GravityGame({this.challenge = Challenge.roll});
  final Challenge challenge;
  Size size = Size.zero;
  Offset ball = Offset.zero, velocity = Offset.zero, target = Offset.zero;
  List<Rect> obstacles = [];
  List<Rect> ground = [];
  List<Rect> platforms = [];
  int score = 0, lives = 3, collected = 0;
  bool running = false, completed = false;
  bool _grounded = false;
  double _elapsed = 0;

  double get radius => 14;
  double get targetRadius => 12;
  double get floorY => size.height - 48;
  double get finishX => challenge.length - 48;
  double get cameraX => (ball.dx - size.width * .4)
      .clamp(0.0, challenge.length - size.width)
      .toDouble();

  Rect get _movingBarrier => Rect.fromLTWH(
      575, floorY - 55 - (sin(_elapsed * 2.4 - 1.5708) + 1) * 48, 28, 55);

  void reset(Size s) {
    size = s;
    score = 0;
    lives = 3;
    collected = 0;
    running = false;
    completed = false;
    _elapsed = 0;
    final (gapStart, gapEnd) = switch (challenge) {
      Challenge.jump => (445.0, 543.0),
      Challenge.platforms => (510.0, 914.0),
      _ => (challenge.length, challenge.length),
    };
    ground = [
      Rect.fromLTRB(0, floorY, gapStart, size.height),
      if (gapEnd < challenge.length)
        Rect.fromLTRB(gapEnd, floorY, challenge.length, size.height),
    ];
    platforms = [
      if (challenge == Challenge.platforms) ...[
        Rect.fromLTWH(565, floorY - 34, 100, 12),
        Rect.fromLTWH(735, floorY - 61, 155, 12),
      ],
    ];
    obstacles = switch (challenge) {
      Challenge.roll => [Rect.fromLTWH(285, floorY - 20, 20, 20)],
      Challenge.dodge => [
          Rect.fromLTWH(395, floorY - 103, 135, 58),
          Rect.fromLTWH(620, floorY - 26, 22, 26),
        ],
      Challenge.timing => [_movingBarrier],
      _ => [],
    };
    _respawn();
    _placeTarget();
  }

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
    final positions = switch (challenge) {
      Challenge.roll => [175.0, 520.0, 690.0],
      Challenge.jump => [225.0, 650.0, 840.0],
      Challenge.dodge => [235.0, 475.0, 870.0],
      Challenge.timing => [280.0, 740.0, 990.0],
      Challenge.platforms => [320.0, 850.0, 1120.0],
    };
    final height = challenge == Challenge.platforms && collected == 1 ? 61 : 0;
    target = Offset(positions[collected], floorY - radius - height);
  }

  void jump() {
    if (!running || !_grounded) return;
    _grounded = false;
    velocity = Offset(velocity.dx, -420);
  }

  /// Devuelve 1 al recoger un objetivo, -1 al recibir daño, 0 en otro caso.
  int step(Offset tilt, double dt) {
    if (!running || dt <= 0) return 0;
    _elapsed += dt;
    if (challenge == Challenge.timing) obstacles[0] = _movingBarrier;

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
      for (final surface in [...ground, ...platforms]) {
        final bottom = ball.dy + radius;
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
    if (ball.dy - radius > size.height ||
        obstacles.any((obstacle) => hits(ball, radius, obstacle))) {
      lives--;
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
