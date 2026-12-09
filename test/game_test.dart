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
    g.ball = g.obstacles.first.center;
    expect(g.step(Offset.zero, .016), -1);
    expect(g.lives, 2);
  });

  for (final challenge in Challenge.values) {
    test('${challenge.title} se puede completar avanzando y saltando', () {
      final game = GravityGame(challenge: challenge)
        ..reset(const Size(320, 420))
        ..running = true;
      final jumpPoints = switch (challenge) {
        Challenge.roll => [225],
        Challenge.jump => [380],
        Challenge.dodge => [565],
        Challenge.timing => <int>[],
        Challenge.platforms => [365, 615, 865],
      };
      var nextJump = 0;
      for (var frame = 0; frame < 800 && game.running; frame++) {
        if (nextJump < jumpPoints.length &&
            game.ball.dx >= jumpPoints[nextJump]) {
          game.jump();
          nextJump++;
        }
        final waiting = challenge == Challenge.timing && frame < 100;
        game.step(waiting ? Offset.zero : const Offset(6, 0), 1 / 60);
      }
      expect(game.completed, isTrue,
          reason: '${game.ball}, ${game.score}, ${game.lives}');
      expect(game.score, 30);
      expect(game.lives, 3);
      expect(game.cameraX, challenge.length - 320);
    });
  }
}
