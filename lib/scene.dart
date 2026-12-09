import 'dart:math' show cos, sin, pi;

import 'package:flutter/material.dart';

import 'game.dart';

typedef WorldColors = ({
  Color sky,
  Color horizon,
  Color far,
  Color near,
  Color soil,
  Color turf,
  Color glow,
});

WorldColors worldColors(Challenge level) => switch (level) {
  Challenge.roll => (
    sky: const Color(0xff71ccec),
    horizon: const Color(0xfffff6cb),
    far: const Color(0xffa6d696),
    near: const Color(0xff56a668),
    soil: const Color(0xff775237),
    turf: const Color(0xff8bc345),
    glow: const Color(0xffffe389),
  ),
  Challenge.jump => (
    sky: const Color(0xff185653),
    horizon: const Color(0xffb1d88e),
    far: const Color(0xff579275),
    near: const Color(0xff2c6854),
    soil: const Color(0xff5e4237),
    turf: const Color(0xff589948),
    glow: const Color(0xffd0f58e),
  ),
  Challenge.dodge => (
    sky: const Color(0xff171938),
    horizon: const Color(0xff514670),
    far: const Color(0xff414870),
    near: const Color(0xff30284e),
    soil: const Color(0xff403b65),
    turf: const Color(0xff7787aa),
    glow: const Color(0xff6ff6ee),
  ),
  Challenge.timing => (
    sky: const Color(0xff4f88c2),
    horizon: const Color(0xffffdbc5),
    far: const Color(0xffa8bed5),
    near: const Color(0xff6387a4),
    soil: const Color(0xff50566c),
    turf: const Color(0xffb0cfb9),
    glow: const Color(0xffffe3a3),
  ),
  Challenge.platforms => (
    sky: const Color(0xff412238),
    horizon: const Color(0xfff69560),
    far: const Color(0xff9c554d),
    near: const Color(0xff643d49),
    soil: const Color(0xff46313f),
    turf: const Color(0xffb76a54),
    glow: const Color(0xffffb052),
  ),
};

class GamePainter extends CustomPainter {
  GamePainter(
    this.game, {
    this.cameraPosition,
    this.unit = 1,
    Listenable? animation,
  }) : super(repaint: animation);

  final GravityGame game;
  final double unit;
  final double Function()? cameraPosition;
  double get camera => cameraPosition?.call() ?? 0;

  void _scenery(
    Canvas canvas,
    double width,
    WorldColors colors,
    double extraHeight,
  ) {
    final sky = Rect.fromLTWH(
      0,
      -extraHeight,
      width,
      game.size.height + extraHeight,
    );
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.sky, colors.horizon],
        ).createShader(sky),
    );
    final light = Offset(width * .74, 95 - extraHeight * .55);
    canvas.drawCircle(
      light,
      65,
      Paint()
        ..shader = RadialGradient(
          colors: [
            colors.glow.withValues(alpha: .58),
            colors.glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: light, radius: 65)),
    );
    canvas.drawCircle(
      light,
      18,
      Paint()..color = colors.glow.withValues(alpha: .85),
    );
    final cave = game.challenge == Challenge.dodge;
    final volcano = game.challenge == Challenge.platforms;
    final angular = cave || game.challenge.index >= Challenge.timing.index;
    for (var layer = 0; layer < 2; layer++) {
      final movement = camera * (layer == 0 ? .12 : .28);
      final y =
          game.floorY -
          (layer == 0 ? 74 : 34) -
          extraHeight * (layer == 0 ? .48 : .22);
      final path = Path()..moveTo(-12, y);
      final step = layer == 0 ? 170.0 : 120.0;
      for (var x = -step; x < width + step; x += step) {
        final local = x - movement % step;
        final world = movement - movement % step + x;
        final peak =
            54 +
            35 * (sin(world / 135 + layer) + 1) +
            extraHeight * (layer == 0 ? .10 : .07);
        if (angular) {
          path
            ..lineTo(local, y)
            ..lineTo(local + step * .46, y - peak)
            ..lineTo(local + step, y);
        } else {
          path
            ..lineTo(local, y)
            ..quadraticBezierTo(local + step / 2, y - peak, local + step, y);
        }
      }
      path
        ..lineTo(width + step, game.size.height)
        ..lineTo(-step, game.size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = layer == 0 ? colors.far : colors.near,
      );
    }
    final cloud = Paint()
      ..color = (volcano ? colors.near : Colors.white).withValues(alpha: .32);
    for (var i = 0; i <= (width / 170).ceil() + 1; i++) {
      final x = i * 170 - (camera * .17 + game.elapsed * 3) % 170;
      final y = 52.0 + (i % 3) * 34 - extraHeight * .4;
      if (cave) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 67, -extraHeight)
            ..lineTo(x - 24, y * .7)
            ..lineTo(x - 3, y * .48)
            ..lineTo(x + 22, y)
            ..lineTo(x + 55, -extraHeight)
            ..close(),
          Paint()..color = const Color(0xff22223e),
        );
        continue;
      }
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 95, height: 19),
        cloud,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x + 15, y - 8), width: 42, height: 23),
        cloud,
      );
    }
    final decor = Paint()..color = colors.near.withValues(alpha: .84);
    final scroll = camera * .53;
    for (var i = 0; i <= (width / 105).ceil() + 1; i++) {
      final x = i * 105 - scroll % 105;
      final base = game.floorY + 1;
      final tallForest = game.challenge == Challenge.jump;
      final height =
          (tallForest ? 100 : 39) + 22 * (sin((i + scroll ~/ 105) * 3.9) + 1);
      if (cave || game.challenge == Challenge.platforms) {
        final shape = Path()
          ..moveTo(x - 13, base)
          ..lineTo(x - 7, base - height * .72)
          ..lineTo(x + 6, base - height)
          ..lineTo(x + 19, base - height * .4)
          ..lineTo(x + 13, base)
          ..close();
        canvas.drawPath(
          shape,
          Paint()..color = colors.glow.withValues(alpha: .31),
        );
      } else if (game.challenge == Challenge.timing) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 24, base)
            ..lineTo(x, base - height * .75)
            ..lineTo(x + 25, base)
            ..close(),
          decor,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 4, base - height, 8, height),
            const Radius.circular(4),
          ),
          decor,
        );
        for (var branch = 0; branch < 3; branch++) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(
                x + (branch - 1) * 13,
                base - height + (branch % 2) * 12,
              ),
              width: height * .56,
              height: height * .50,
            ),
            decor,
          );
        }
      }
    }
    final motes = Paint()..color = colors.glow.withValues(alpha: .73);
    final drift = camera * .36 + game.elapsed * (volcano ? 19 : 8);
    for (var i = 0; i <= (width / 58).ceil() + 1; i++) {
      final x = i * 58 - drift % 58;
      final phase = (i + drift ~/ 58) * 2.72;
      final y =
          game.floorY -
          65 -
          (sin(phase) + 1) * (27 + extraHeight * .17) +
          sin(game.elapsed * 1.7 + phase) * 6;
      canvas.drawCircle(Offset(x, y), 1.3 + (sin(phase + .6) + 1) * .7, motes);
    }
  }

  void _terrain(
    Canvas canvas,
    Rect rect,
    WorldColors colors,
    double width, {
    bool bridge = false,
    bool stressed = false,
  }) {
    if (rect.right < camera || rect.left > camera + width) return;
    final body = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          bridge ? const Color(0xffad794d) : colors.soil,
          const Color(0xff392d36),
        ],
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      body,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width, 5),
      Paint()..color = stressed ? const Color(0xffe38b62) : colors.turf,
    );
    final detail = Paint()..color = Colors.white.withValues(alpha: .18);
    final first = ((camera - rect.left) / 17).floor().clamp(0, 10000);
    for (
      var i = first;
      i * 17 < rect.width && rect.left + i * 17 < camera + width;
      i++
    ) {
      final x = rect.left + i * 17;
      final y = rect.top + 8 + (i % 2) * 2;
      canvas.drawOval(Rect.fromLTWH(x, y, 6, 2), detail);
      if (!bridge && i % 4 == 2) {
        canvas.drawPath(
          Path()
            ..moveTo(x, rect.top)
            ..quadraticBezierTo(x + 4, rect.top - 9, x + 8, rect.top),
          Paint()
            ..color = colors.turf
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
        if (rect.height > 20 &&
            i % 8 == 2 &&
            game.challenge.index <= Challenge.jump.index) {
          canvas.drawCircle(
            Offset(x + 5, rect.top - 7),
            2.8,
            Paint()..color = const Color(0xffffe58f),
          );
        }
      }
    }
  }

  void _hazard(Canvas canvas, Hazard hazard) {
    final rect = hazard.bounds;
    final paint = Paint();
    switch (hazard.style) {
      case HazardStyle.rock:
        final rock = Path()
          ..moveTo(rect.left, rect.bottom)
          ..lineTo(rect.left + 2, rect.center.dy)
          ..lineTo(rect.center.dx - 3, rect.top)
          ..lineTo(rect.right - 4, rect.top + 3)
          ..lineTo(rect.right, rect.bottom)
          ..close();
        canvas.drawPath(rock, paint..color = const Color(0xff785451));
        canvas.drawPath(
          Path()
            ..moveTo(rect.left + 5, rect.center.dy)
            ..lineTo(rect.center.dx - 2, rect.top + 2)
            ..lineTo(rect.right - 5, rect.top + 6)
            ..lineTo(rect.right - 8, rect.center.dy + 3)
            ..close(),
          paint..color = const Color(0xffd69279),
        );
      case HazardStyle.log:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(9)),
          paint..color = const Color(0xff6b3a28),
        );
        final cross = Offset(rect.left + 9, rect.center.dy);
        canvas.drawCircle(cross, 8, paint..color = const Color(0xffe1ad6e));
        canvas.drawCircle(cross, 4, paint..color = const Color(0xffa96f44));
        canvas.drawLine(
          Offset(rect.left + 20, rect.center.dy + 3),
          Offset(rect.right - 5, rect.center.dy + 3),
          paint..strokeWidth = 2,
        );
      case HazardStyle.thorns:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom - 12),
            const Radius.circular(7),
          ),
          paint..color = const Color(0xff382746),
        );
        for (var i = 0; i < 9; i++) {
          final pitch = rect.width / 9;
          final x = rect.left + i * pitch;
          canvas.drawPath(
            Path()
              ..moveTo(x, rect.bottom - 19)
              ..lineTo(x + pitch * .55, rect.bottom)
              ..lineTo(x + pitch, rect.bottom - 19)
              ..close(),
            paint
              ..color = i.isEven
                  ? const Color(0xffe991ab)
                  : const Color(0xffac607e),
          );
        }
      case HazardStyle.gate:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(7)),
          paint..color = const Color(0xff513a46),
        );
        for (var y = rect.top + 8; y < rect.bottom - 7; y += 11) {
          canvas.drawLine(
            Offset(rect.left + 4, y + 6),
            Offset(rect.right - 4, y),
            paint
              ..color = const Color(0xfff0aa63)
              ..strokeWidth = 4,
          );
        }
    }
  }

  void _gem(Canvas canvas, Offset p, Color color, {double scale = 1}) {
    canvas.save();
    canvas.translate(p.dx, p.dy + sin(game.elapsed * 5 + p.dx) * 3);
    canvas.scale(scale);
    canvas.drawCircle(
      Offset.zero,
      23,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: .44), color.withValues(alpha: 0)],
        ).createShader(const Rect.fromLTWH(-23, -23, 46, 46)),
    );
    final gem = Path()
      ..moveTo(-12, -2)
      ..lineTo(-6, -10)
      ..lineTo(6, -10)
      ..lineTo(12, -2)
      ..lineTo(0, 12)
      ..close();
    canvas.drawPath(gem, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(-12, -2)
        ..lineTo(-6, -10)
        ..lineTo(0, -2)
        ..close(),
      Paint()..color = Colors.white70,
    );
    canvas.drawPath(
      Path()
        ..moveTo(12, -2)
        ..lineTo(0, -2)
        ..lineTo(0, 12)
        ..close(),
      Paint()..color = Colors.black26,
    );
    canvas.restore();
  }

  void _flag(Canvas canvas, double x, bool reached, {bool finish = false}) {
    final top = Offset(x, game.floorY - (finish ? 88 : 52));
    canvas.drawLine(
      top,
      Offset(x, game.floorY),
      Paint()
        ..color = const Color(0xff493b43)
        ..strokeWidth = 3,
    );
    final flag = Path()
      ..moveTo(x, top.dy)
      ..quadraticBezierTo(
        x + 18,
        top.dy + sin(game.elapsed * 7) * 5,
        x + (finish ? 36 : 23),
        top.dy + 6,
      )
      ..lineTo(x, top.dy + 20)
      ..close();
    canvas.drawPath(
      flag,
      Paint()
        ..color = reached ? const Color(0xffa6ef75) : const Color(0xfff0b476),
    );
    if (finish) {
      for (var i = 0; i < 3; i++) {
        canvas.drawRect(
          Rect.fromLTWH(x + i * 6, top.dy + 5 + i % 2 * 5, 6, 5),
          Paint()..color = const Color(0xff3d4f42),
        );
      }
    }
  }

  void _player(Canvas canvas) {
    final p = game.ball;
    if (game.grounded && game.velocity.dx.abs() > 30 && !game.showingDeath) {
      for (var i = 0; i < 6; i++) {
        final f = (game.elapsed * 2.8 + i / 6) % 1;
        final point =
            p +
            Offset(-game.velocity.dx.sign * (12 + 30 * f), 12 - f * (4 + i));
        canvas.drawCircle(
          point,
          1 + f * 3,
          Paint()
            ..color = const Color(0xffeecf99).withValues(alpha: (1 - f) * .55),
        );
      }
    }
    if (game.showingDeath) {
      final f = 1 - game.deathRemaining / GravityGame.deathDuration;
      if (f < .4) {
        canvas.drawCircle(
          p,
          game.radius * (1 - f),
          Paint()
            ..color = const Color(0xffec833b).withValues(alpha: (.4 - f) * 1.8),
        );
      }
      final y = game.deathPosition.dy.clamp(70.0, game.size.height - 24);
      final center = Offset(game.deathPosition.dx, y - f * 28);
      final bone = Paint()
        ..color = const Color(0xffffeee2).withValues(alpha: 1 - f * f);
      final dark = Paint()
        ..color = const Color(0xff462d38).withValues(alpha: 1 - f * f);
      canvas.drawCircle(center, 15, bone);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center + const Offset(0, 10),
            width: 17,
            height: 13,
          ),
          const Radius.circular(3),
        ),
        bone,
      );
      canvas.drawCircle(center + const Offset(-5, 0), 4, dark);
      canvas.drawCircle(center + const Offset(5, 0), 4, dark);
      canvas.drawCircle(center + const Offset(0, 7), 2, dark);
      return;
    }
    if (game.invulnerable > 0 && (game.invulnerable * 14).floor().isOdd) return;
    if (game.grounded) {
      canvas.drawOval(
        Rect.fromCenter(
          center: p + Offset(0, game.radius),
          width: 33,
          height: 6,
        ),
        Paint()..color = Colors.black26,
      );
    }
    canvas.save();
    canvas.translate(p.dx, p.dy + game.radius * game.squash);
    canvas.scale(1 + game.squash * .55, 1 - game.squash);
    final r = game.radius;
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.38, -.54),
          colors: [Color(0xffffe091), Color(0xffed802e), Color(0xffa53f28)],
          stops: [0, .62, 1],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    canvas.save();
    canvas.rotate(game.rotation);
    canvas.drawOval(
      const Rect.fromLTWH(-9, -10, 5, 2),
      Paint()..color = const Color(0xbfffe1a2),
    );
    canvas.drawOval(
      const Rect.fromLTWH(7, 5, 5, 2),
      Paint()..color = const Color(0x88a7452a),
    );
    canvas.restore();
    final facing = game.velocity.dx.sign * 2;
    final ink = Paint()..color = const Color(0xff402724);
    for (final eye in [-4.0, 4.0]) {
      final blinking = game.elapsed % 4.3 > 4.18;
      final center = Offset(eye + facing, -2);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 5, height: blinking ? 1 : 7),
        Paint()..color = const Color(0xfffff2d3),
      );
      if (!blinking) {
        canvas.drawCircle(center + Offset(facing * .35, 1), 1.6, ink);
      }
    }
    if (game.velocity.dy.abs() > 180 && !game.grounded) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(facing, 5), width: 4, height: 5),
        ink,
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(facing, 3), width: 8, height: 7),
        .1,
        pi - .2,
        false,
        Paint()
          ..color = const Color(0xff402724)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size viewport) {
    final width = viewport.width / unit;
    final extraHeight = viewport.height / unit - game.size.height;
    final colors = worldColors(game.challenge);
    canvas.save();
    canvas.clipRect(Offset.zero & viewport);
    canvas.scale(unit);
    canvas.translate(0, extraHeight);
    _scenery(canvas, width, colors, extraHeight);
    canvas.translate(-camera, 0);
    bool visible(double x) => x >= camera - 35 && x <= camera + width + 35;
    for (final pit in game.pits) {
      if (pit.right < camera || pit.left > camera + width) continue;
      final lava = game.challenge == Challenge.platforms;
      canvas.drawRect(
        pit,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0xff322834), Color(0xff543532)],
          ).createShader(pit),
      );
      final count = (pit.width / 14).ceil();
      final pitch = pit.width / count;
      for (var i = 0; i < count; i++) {
        final x = pit.left + i * pitch;
        final tip = game.spikeTipY;
        if (lava) {
          final wave = 3 * sin(game.elapsed * 6 + i);
          canvas.drawRect(
            Rect.fromLTRB(x, tip + wave, x + pitch + .5, pit.bottom),
            Paint()
              ..color = i.isEven
                  ? const Color(0xffff793b)
                  : const Color(0xffe84739),
          );
        } else {
          canvas.drawPath(
            Path()
              ..moveTo(x, pit.bottom)
              ..lineTo(x + pitch / 2, tip)
              ..lineTo(x + pitch, pit.bottom)
              ..close(),
            Paint()
              ..color = i.isEven
                  ? const Color(0xffe7ad95)
                  : const Color(0xffac736b),
          );
        }
      }
    }
    for (final ground in game.ground) {
      _terrain(canvas, ground, colors, width);
    }
    for (final platform in game.platforms) {
      if (!platform.active(game.elapsed)) continue;
      final marked =
          platform.activatedAt != null &&
          game.elapsed - platform.activatedAt! < .72;
      _terrain(
        canvas,
        platform.at(game.elapsed),
        colors,
        width,
        bridge: platform.fragile || platform.travel != Offset.zero,
        stressed: marked,
      );
    }
    for (final hazard in game.obstacles) {
      if (hazard.bounds.right >= camera &&
          hazard.bounds.left <= camera + width) {
        _hazard(canvas, hazard);
      }
    }
    for (final coin in game.coins) {
      if (!visible(coin.dx)) continue;
      final w = 4 + 10 * cos(game.elapsed * 6 + coin.dx / 45).abs();
      final rect = Rect.fromCenter(center: coin, width: w, height: 16);
      canvas.drawOval(
        rect.inflate(1.2),
        Paint()..color = const Color(0xffa66539),
      );
      canvas.drawOval(rect, Paint()..color = const Color(0xffffd764));
    }
    for (final gem in game.bonusGems) {
      if (visible(gem.dx)) _gem(canvas, gem, const Color(0xff8df4fa));
    }
    if (game.collected < 3 && visible(game.target.dx)) {
      _gem(canvas, game.target, const Color(0xffd4fa74));
    }
    for (final checkpoint in game.checkpoints) {
      if (visible(checkpoint)) {
        _flag(canvas, checkpoint, game.spawnX >= checkpoint);
      }
    }
    if (visible(game.finishX)) {
      _flag(canvas, game.finishX, game.collected == 3, finish: true);
    }
    if (game.sparkle > 0) {
      final phase = 1 - game.sparkle / .32;
      final color = game.sparkleIsGem
          ? const Color(0xffd6ffdb)
          : const Color(0xffffdd73);
      final paint = Paint()..color = color.withValues(alpha: 1 - phase);
      for (var i = 0; i < 7; i++) {
        final angle = i * 2 * pi / 7;
        final distance = 6 + 23 * phase;
        final point =
            game.sparkleOrigin +
            Offset(cos(angle) * distance, sin(angle) * distance - 9 * phase);
        canvas.drawCircle(point, 2.6 - phase * 1.7, paint);
      }
    }
    _player(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
