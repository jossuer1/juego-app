import 'dart:math' show max, min, pi, pow, sin;

import 'package:flutter/widgets.dart';

import 'levels.dart';
export 'levels.dart';

enum HazardStyle { rock, thorns, gate, log }

typedef Hazard = ({Rect bounds, HazardStyle style});

enum Pickup { none, coin, gem, mechanism }

class Platform {
  Platform(this.base, {this.travel = Offset.zero, this.fragile = false});
  final Rect base;
  final Offset travel;
  final bool fragile;
  double? activatedAt;

  Rect at(double time) =>
      base.shift(travel * ((sin(time * 2.2 - pi / 2) + 1) / 2));

  bool active(double time) {
    final activated = activatedAt;
    return activated == null ||
        time - activated < .72 ||
        time - activated >= 3.2;
  }
}

class GravityGame {
  GravityGame({this.challenge = Challenge.roll});
  final Challenge challenge;
  static const deathDuration = .65;
  Size size = Size.zero;
  Offset ball = Offset.zero, velocity = Offset.zero, target = Offset.zero;
  final List<Hazard> obstacles = [];
  final List<Rect> ground = [];
  final List<Platform> platforms = [];
  final List<Rect> pits = [];
  final List<double> checkpoints = [];
  final List<Offset> coins = [];
  final List<Offset> bonusGems = [];
  final List<double> _targets = [];
  final Map<int, double> _gates = {};
  int score = 0, lives = 3, collected = 0, coinCount = 0, bonusCount = 0;
  bool running = false, completed = false;
  bool grounded = false;
  double elapsed = 0;
  double rotation = 0, squash = 0, invulnerable = 0;
  double sparkle = 0;
  Offset sparkleOrigin = Offset.zero;
  bool sparkleIsGem = false;
  double _coyote = 0, _jumpBuffer = 0;
  bool _shortBufferedJump = false;
  double spawnX = 40;
  Platform? _support;
  Pickup lastPickup = Pickup.none;
  bool jumped = false;
  double deathRemaining = 0;
  Offset deathPosition = Offset.zero;
  bool get showingDeath => deathRemaining > 0;

  double get radius => 14;
  double get targetRadius => 12;
  double get floorY => size.height - 92;
  double get spikeTipY => size.height - 16;
  double get finishX => challenge.length - 48;
  double get progress => (ball.dx / finishX).clamp(0.0, 1.0);
  double get cameraX => cameraTarget(size.width);
  double cameraTarget(double visibleWidth) =>
      ((showingDeath ? deathPosition.dx : ball.dx) - visibleWidth * .38)
          .clamp(0.0, max(0.0, challenge.length - visibleWidth))
          .toDouble();

  Hazard _gate(double x) => (
    bounds: Rect.fromLTWH(
      x,
      floorY - 55 - (sin((elapsed - x / 307 - .54) * 2.4 + pi / 2) + 1) * 48,
      28,
      55,
    ),
    style: HazardStyle.gate,
  );

  void reset(Size worldSize) {
    size = worldSize;
    score = collected = coinCount = bonusCount = 0;
    lives = 3;
    running = completed = false;
    elapsed = deathRemaining = invulnerable = rotation = squash = 0;
    sparkle = 0;
    spawnX = 40;
    _gates.clear();
    _targets.clear();
    ground.clear();
    platforms.clear();
    obstacles.clear();
    pits.clear();
    checkpoints.clear();
    coins.clear();
    bonusGems.clear();

    var start = 0.0;
    for (final (index, section) in challenge.sections.indexed) {
      _buildSection(section, start);
      if (index == 0 || index == challenge.sections.length ~/ 2) {
        _targets.add(start + 110);
      }
      if (index.isOdd) checkpoints.add(start + 40);
      for (final x in [70.0, section.length - 120, section.length - 85]) {
        coins.add(Offset(start + x, floorY - radius));
      }
      if (index == 1 || index == challenge.sections.length - 2) {
        final left = start + 78;
        _addPlatform(left, 100, 56);
        bonusGems.add(Offset(left + 50, floorY - 72));
      }
      start += section.length;
    }
    _targets.add(finishX - 100);

    var floorStart = 0.0;
    for (final pit in pits) {
      ground.add(Rect.fromLTRB(floorStart, floorY, pit.left, size.height));
      floorStart = pit.right;
    }
    ground.add(
      Rect.fromLTRB(floorStart, floorY, challenge.length, size.height),
    );
    _respawn();
    _placeTarget();
  }

  void _buildSection(TerrainSection section, double start) {
    switch (section) {
      case TerrainSection.meadow:
        _addHazard(start + 285, 22, 20, HazardStyle.rock);
      case TerrainSection.rise:
        _addPlatform(start + 210, 140, 30);
        _addPlatform(start + 370, 130, 53);
        _addHazard(start + 580, 24, 22, HazardStyle.rock);
      case TerrainSection.log:
        _addHazard(start + 270, 38, 24, HazardStyle.log);
        _addPlatform(start + 460, 140, 38);
      case TerrainSection.pit:
        _addPit(start + 320, start + 418);
      case TerrainSection.crumble:
        _addPit(start + 300, start + 704);
        _addPlatform(start + 355, 100, 34, fragile: true);
        _addPlatform(start + 525, 155, 61, fragile: true);
      case TerrainSection.crystal:
        obstacles.add((
          bounds: Rect.fromLTWH(start + 200, floorY - 103, 135, 58),
          style: HazardStyle.thorns,
        ));
        _addHazard(start + 425, 24, 26, HazardStyle.rock);
        _addPlatform(start + 650, 130, 46);
      case TerrainSection.bridge:
        _addPit(start + 300, start + 704);
        _addPlatform(start + 355, 100, 34);
        _addPlatform(start + 525, 155, 61);
      case TerrainSection.gate:
        _gates[obstacles.length] = start + 235;
        obstacles.add(_gate(start + 235));
      case TerrainSection.lift:
        _addPit(start + 300, start + 704);
        _addPlatform(start + 355, 100, 51, travel: const Offset(0, 22));
        _addPlatform(start + 525, 155, 69, travel: const Offset(0, 22));
      case TerrainSection.ferry:
        _addPit(start + 300, start + 704);
        _addPlatform(start + 355, 100, 34, travel: const Offset(20, 0));
        _addPlatform(start + 520, 155, 58, travel: const Offset(25, 0));
      case TerrainSection.lava:
        _addPit(start + 300, start + 704);
        _addPlatform(start + 355, 100, 34, fragile: true);
        _addPlatform(start + 525, 155, 61, travel: const Offset(0, 16));
        _gates[obstacles.length] = start + 1050;
        obstacles.add(_gate(start + 1050));
    }
  }

  void _addHazard(double x, double width, double height, HazardStyle style) =>
      obstacles.add((
        bounds: Rect.fromLTWH(x, floorY - height, width, height),
        style: style,
      ));

  void _addPlatform(
    double x,
    double width,
    double elevation, {
    Offset travel = Offset.zero,
    bool fragile = false,
  }) => platforms.add(
    Platform(
      Rect.fromLTWH(x, floorY - elevation, width, 12),
      travel: travel,
      fragile: fragile,
    ),
  );

  void _addPit(double left, double right) =>
      pits.add(Rect.fromLTRB(left, floorY, right, size.height));

  void _respawn() {
    ball = Offset(spawnX, floorY - radius);
    velocity = Offset.zero;
    grounded = true;
    _support = null;
    _coyote = _jumpBuffer = 0;
    _shortBufferedJump = false;
    jumped = false;
  }

  bool hits(Offset p, double r, Rect rect) {
    final nearest = Offset(
      p.dx.clamp(rect.left, rect.right).toDouble(),
      p.dy.clamp(rect.top, rect.bottom).toDouble(),
    );
    return (p - nearest).distance <= r;
  }

  void _placeTarget() => target = Offset(_targets[collected], floorY - radius);

  void jump() {
    if (!running || showingDeath) return;
    if (grounded || _coyote > 0) {
      _launch();
    } else {
      _jumpBuffer = .13;
      _shortBufferedJump = false;
    }
  }

  void _launch({bool short = false}) {
    grounded = false;
    _support = null;
    _coyote = _jumpBuffer = 0;
    _shortBufferedJump = false;
    velocity = Offset(velocity.dx, short ? -210 : -420);
    jumped = true;
  }

  void releaseJump() {
    if (_jumpBuffer > 0) _shortBufferedJump = true;
    if (velocity.dy < -210) velocity = Offset(velocity.dx, -210);
  }

  void _sparkle(Offset origin, {required bool gem}) {
    sparkle = .32;
    sparkleOrigin = origin;
    sparkleIsGem = gem;
  }

  /// 1 recoge un objeto, -1 pierde una vida y 0 no produce esos eventos.
  int step(Offset tilt, double dt) {
    if (dt <= 0) return 0;
    lastPickup = Pickup.none;
    sparkle = max(0, sparkle - dt);
    if (showingDeath) {
      deathRemaining = max(0, deathRemaining - dt);
      ball += velocity * dt;
      if (!showingDeath) {
        _respawn();
        invulnerable = 1.2;
      }
      return 0;
    }
    if (!running) return 0;
    final previousTime = elapsed;
    elapsed += dt;
    invulnerable = max(0, invulnerable - dt);
    squash = max(0, squash - dt * 3.4);
    _coyote = grounded ? .10 : max(0, _coyote - dt);
    _jumpBuffer = max(0, _jumpBuffer - dt);
    for (final entry in _gates.entries) {
      obstacles[entry.key] = _gate(entry.value);
    }
    final support = _support;
    if (support != null && support.active(elapsed)) {
      ball += support.at(elapsed).topLeft - support.at(previousTime).topLeft;
    }
    final previous = ball;
    final friction = pow(.97, dt * 60).toDouble();
    final vx = (velocity.dx + tilt.dx.clamp(-6.0, 6.0) * 95 * dt) * friction;
    final vy = velocity.dy + 900 * dt;
    velocity = Offset(vx.clamp(-330.0, 330.0).toDouble(), min(vy, 600));
    final next = ball + velocity * dt;
    final x = next.dx.clamp(radius, challenge.length - radius).toDouble();
    if (x != next.dx) velocity = Offset(0, velocity.dy);
    var y = next.dy;
    grounded = false;
    _support = null;
    if (velocity.dy >= 0) {
      final bottom = previous.dy + radius;
      for (final surface in ground) {
        if (x >= surface.left &&
            x <= surface.right &&
            bottom <= surface.top + .001 &&
            y + radius >= surface.top) {
          y = surface.top - radius;
          grounded = true;
        }
      }
      for (final platform in platforms) {
        if (!platform.active(elapsed)) continue;
        final surface = platform.at(elapsed);
        if (x >= surface.left &&
            x <= surface.right &&
            bottom <= max(surface.top, platform.at(previousTime).top) + .001 &&
            y + radius >= surface.top) {
          y = surface.top - radius;
          grounded = true;
          _support = platform;
        }
      }
      if (grounded) {
        if (velocity.dy > 120) squash = .24;
        velocity = Offset(velocity.dx, 0);
        final landedOn = _support;
        if (landedOn != null &&
            landedOn.fragile &&
            (landedOn.activatedAt == null ||
                elapsed - landedOn.activatedAt! >= 3.2)) {
          landedOn.activatedAt = elapsed;
          lastPickup = Pickup.mechanism;
        }
        if (_jumpBuffer > 0) _launch(short: _shortBufferedJump);
      }
    }
    ball = Offset(x, y);
    rotation += (x - previous.dx) / radius;

    if (ball.dy + radius >= spikeTipY ||
        (invulnerable == 0 &&
            obstacles.any((obstacle) => hits(ball, radius, obstacle.bounds)))) {
      lives--;
      deathPosition = ball;
      deathRemaining = deathDuration;
      velocity = Offset(velocity.dx >= 0 ? -92 : 92, -105);
      if (lives == 0) running = false;
      return -1;
    }

    if (grounded) {
      for (final checkpoint in checkpoints) {
        if (checkpoint > spawnX &&
            x >= checkpoint &&
            x <= checkpoint + 70 &&
            (ball.dy - (floorY - radius)).abs() < 1) {
          spawnX = checkpoint;
          lastPickup = Pickup.mechanism;
        }
      }
    }
    final coin = coins.indexWhere(
      (point) => (ball - point).distance <= radius + 8,
    );
    final bonus = bonusGems.indexWhere(
      (point) => (ball - point).distance <= radius + 10,
    );
    if (coin >= 0) {
      _sparkle(coins.removeAt(coin), gem: false);
      score += 2;
      coinCount++;
      lastPickup = Pickup.coin;
    }
    if (bonus >= 0) {
      _sparkle(bonusGems.removeAt(bonus), gem: true);
      score += 15;
      bonusCount++;
      lastPickup = Pickup.gem;
    }
    if (collected < 3 && (ball - target).distance <= radius + targetRadius) {
      _sparkle(target, gem: true);
      score += 10;
      collected++;
      if (collected < 3) _placeTarget();
      lastPickup = Pickup.gem;
    }
    if (collected == 3 && ball.dx >= finishX) {
      completed = true;
      running = false;
    }
    return lastPickup == Pickup.gem || lastPickup == Pickup.coin ? 1 : 0;
  }
}
