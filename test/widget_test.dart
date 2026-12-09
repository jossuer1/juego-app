import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gravity_ball/game.dart';
import 'package:flutter_gravity_ball/main.dart';
import 'package:flutter_gravity_ball/services.dart';
import 'package:flutter_test/flutter_test.dart';

GravityGame gameOf(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((widget) => widget.painter)
    .whereType<GamePainter>()
    .single
    .game;

Future<void> transition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('al inicio hay un nivel disponible y cuatro bloqueados', (
    tester,
  ) async {
    await tester.pumpWidget(const GravityApp());
    await tester.tap(find.text('Niveles'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline_rounded), findsNWidgets(4));
    await tester.tap(find.text('La pradera'));
    await transition(tester);
    await transition(tester);
    expect(find.text('1 · La pradera'), findsOneWidget);
  });

  testWidgets('se puede saltar mientras se mantiene la flecha táctil', (
    tester,
  ) async {
    await tester.pumpWidget(
      GravityApp(profile: GameProfile()..savedControl = ControlMode.touch),
    );
    await tester.tap(find.text('Jugar'));
    await transition(tester);
    final game = gameOf(tester);
    final floor = game.ball.dy;
    final movement = await tester.startGesture(
      tester.getCenter(find.byTooltip('Derecha')),
    );
    final jump = await tester.startGesture(
      tester.getCenter(find.byTooltip('Saltar')),
    );
    await tester.pump(const Duration(milliseconds: 65));
    expect(game.ball.dy, lessThan(floor));
    expect(game.ball.dx, greaterThan(40));
    await jump.up();
    await movement.up();
  });

  testWidgets('pausa, cambios de control y reanudación conservan la partida', (
    tester,
  ) async {
    final profile = GameProfile()..savedControl = ControlMode.touch;
    await tester.pumpWidget(GravityApp(profile: profile));
    await tester.tap(find.text('Jugar'));
    await transition(tester);
    final game = gameOf(tester);
    game.ball = game.target;
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.score, 10);
    await tester.tap(find.byTooltip('Pausa'));
    await transition(tester);
    final frozenAt = game.elapsed;
    await tester.tap(find.text('Configuración'));
    await transition(tester);
    await tester.tap(find.text('Controles táctiles'));
    await transition(tester);
    await tester.tap(find.text('Teclado').last);
    await transition(tester);
    await tester.tap(find.text('Listo'));
    await transition(tester);
    expect(game.elapsed, frozenAt);
    await tester.tap(find.text('Continuar'));
    await transition(tester);
    expect(gameOf(tester), same(game));
    expect(game.score, 10);
    expect(find.byTooltip('Derecha'), findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(game.velocity.dx, greaterThan(0));
  });

  testWidgets(
    'la victoria desbloquea el nivel siguiente y registra el récord',
    (tester) async {
      final profile = GameProfile();
      await tester.pumpWidget(GravityApp(profile: profile));
      await tester.tap(find.text('Jugar'));
      await transition(tester);
      final game = gameOf(tester);
      for (var target = 0; target < 3; target++) {
        game.ball = game.target;
        await tester.pump(const Duration(milliseconds: 16));
      }
      game.ball = Offset(game.finishX, game.floorY - game.radius);
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Nivel completado'), findsOneWidget);
      expect(profile.scores.first, 30);
      expect(profile.stars.first, 2);
      expect(profile.unlocked, 1);
      await tester.tap(find.text('Siguiente nivel'));
      await tester.pump();
      expect(find.text('2 · El bosque perdido'), findsOneWidget);
      expect(gameOf(tester).score, 0);
    },
  );
}
