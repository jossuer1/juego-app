import 'package:flutter/widgets.dart';
import 'package:flutter_gravity_ball/game.dart';
import 'package:flutter_test/flutter_test.dart';

GravityGame newGame(Challenge challenge) => GravityGame(challenge: challenge)
  ..reset(const Size(750, 420))
  ..running = true;

void main() {
  test('recoger la gema principal suma diez puntos', () {
    final game = newGame(Challenge.roll);
    game.ball = game.target;
    expect(game.step(Offset.zero, 1 / 120), 1);
    expect(game.score, 10);
    expect(game.collected, 1);
  });

  test('los pinchos quitan una vida y se reaparece en el checkpoint', () {
    final game = newGame(Challenge.jump);
    game.ball = Offset(game.checkpoints.first, game.floorY - game.radius);
    game.step(Offset.zero, 1 / 120);
    final pit = game.pits.first;
    game.ball = Offset(pit.center.dx, game.spikeTipY - game.radius - 1);
    game.velocity = const Offset(0, 200);
    expect(game.step(Offset.zero, .016), -1);
    expect(game.lives, 2);
    expect(game.showingDeath, isTrue);
    game.step(Offset.zero, .8);
    expect(game.ball.dx, game.checkpoints.first);
    expect(game.invulnerable, greaterThan(0));
  });

  test('la bola puede saltar un instante después del borde', () {
    final game = newGame(Challenge.jump);
    game.ball = Offset(game.pits.first.left - 1, game.floorY - game.radius);
    game.velocity = const Offset(280, 0);
    game.step(const Offset(6, 0), 1 / 120);
    expect(game.grounded, isFalse);
    game.jump();
    expect(game.velocity.dy, -420);
  });

  test('el salto solicitado antes de caer se ejecuta al aterrizar', () {
    final game = newGame(Challenge.roll);
    game.ball -= const Offset(0, 55);
    game.step(Offset.zero, 1 / 120);
    for (var i = 0; i < 28; i++) {
      game.step(Offset.zero, 1 / 120);
    }
    game.jump();
    for (var i = 0; i < 15 && !game.jumped; i++) {
      game.step(Offset.zero, 1 / 120);
    }
    expect(game.jumped, isTrue);
    expect(game.velocity.dy, lessThan(0));
  });

  for (final challenge in Challenge.values) {
    test('${challenge.title} se puede completar con movimiento y saltos', () {
      final game = newGame(challenge);
      final jumpPoints = <double>[];
      var start = 0.0;
      for (final section in challenge.sections) {
        final offsets = switch (section) {
          TerrainSection.meadow => [220],
          TerrainSection.rise => [505],
          TerrainSection.log => [200],
          TerrainSection.pit => [255],
          TerrainSection.crystal => [367],
          TerrainSection.gate => <int>[],
          TerrainSection.bridge ||
          TerrainSection.crumble ||
          TerrainSection.lift ||
          TerrainSection.ferry ||
          TerrainSection.lava => [133, 417, 670],
        };
        jumpPoints.addAll(offsets.map((offset) => start + offset));
        start += section.length;
      }
      var nextJump = 0;
      for (var frame = 0; frame < 12000 && game.running; frame++) {
        if (nextJump < jumpPoints.length &&
            game.ball.dx >= jumpPoints[nextJump] &&
            game.grounded) {
          game.jump();
          nextJump++;
        }
        if (game.step(const Offset(6, 0), 1 / 120) == -1) {
          fail(
            'Colisión en ${game.deathPosition} a ${game.elapsed}s; salto siguiente $nextJump',
          );
        }
      }
      expect(
        game.completed,
        isTrue,
        reason:
            '${game.ball}; gemas ${game.collected}; tiempo ${game.elapsed}s',
      );
      expect(game.collected, 3);
      expect(game.score, greaterThanOrEqualTo(30));
      expect(game.elapsed, inInclusiveRange(45, 120));
    });
  }
}
