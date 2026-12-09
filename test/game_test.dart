import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_gravity_ball/game.dart';

void main() {
  test('recoger objetivo suma diez puntos', () {
    final g = GravityGame()..reset(const Size(320, 500));
    g.running = true;
    g.target = g.ball;
    expect(g.step(Offset.zero, .016), 1);
    expect(g.score, 10);
  });
  test('choque resta una vida', () {
    final g = GravityGame(challenge: Challenge.dodge)
      ..reset(const Size(320, 500));
    g.running = true;
    g.ball = g.obstacles.first.bounds.center;
    expect(g.step(Offset.zero, .016), -1);
    expect(g.lives, 2);
  });

  test('Los pinchos quitan una vida y la calavera precede la reaparición', () {
    final game = GravityGame(challenge: Challenge.jump)
      ..reset(const Size(320, 420))
      ..running = true;
    final pit = game.pits.first;
    game.ball = Offset(pit.center.dx, game.spikeTipY - game.radius - 1);
    game.velocity = const Offset(0, 200);
    expect(game.step(Offset.zero, .016), -1);
    expect(game.lives, 2);
    expect(game.showingDeath, isTrue);
    expect(game.deathPosition.dx, pit.center.dx);
    expect(game.step(const Offset(6, 0), .3), 0);
    expect(game.ball.dx, 40);
    expect(game.step(Offset.zero, .4), 0);
    expect(game.showingDeath, isFalse);
    expect(game.lives, 2);
  });

  for (final challenge in Challenge.values) {
    test('${challenge.title} se puede completar avanzando y saltando', () {
      final game = GravityGame(challenge: challenge)
        ..reset(const Size(320, 420))
        ..running = true;
      final jumpPoints = <double>[];
      var start = 0.0;
      for (final section in challenge.sections) {
        final offsets = switch (section) {
          Challenge.roll => [225],
          Challenge.jump => [255],
          Challenge.dodge => [370],
          Challenge.timing => <int>[],
          Challenge.platforms => [130, 405, 670],
        };
        jumpPoints.addAll(offsets.map((offset) => start + offset));
        start += section.sectionLength;
      }
      var nextJump = 0;
      for (var frame = 0; frame < 1100 && game.running; frame++) {
        if (nextJump < jumpPoints.length &&
            game.ball.dx >= jumpPoints[nextJump]) {
          game.jump();
          nextJump++;
        }
        game.step(const Offset(6, 0), 1 / 60);
      }
      expect(game.completed, isTrue,
          reason: '${game.ball}, ${game.score}, ${game.lives}');
      expect(game.score, 30);
      expect(game.lives, 3);
      expect(game.cameraX, challenge.length - 320);
    });
  }
}
