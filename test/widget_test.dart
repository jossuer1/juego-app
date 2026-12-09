import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gravity_ball/main.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> selectTouchControls(WidgetTester tester) async {
  await tester.tap(find.text('Configuración'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Controles táctiles'));
  await tester.pumpAndSettle();
}

GamePainter painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((widget) => widget.painter)
    .whereType<GamePainter>()
    .single;

Future<void> openGame(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('El menú permite elegir controles y cualquier nivel',
      (tester) async {
    await tester.pumpWidget(const GravityApp());
    expect(find.text('Jugar'), findsOneWidget);
    await selectTouchControls(tester);
    await tester.tap(find.text('Niveles'));
    await tester.pumpAndSettle();
    expect(find.byType(FilledButton), findsNWidgets(5));
    expect(find.byType(Image), findsOneWidget);
    await openGame(tester, 'Puente de plataformas');
    expect(find.text('Puente de plataformas'), findsOneWidget);
    expect(find.byTooltip('Izquierda'), findsOneWidget);
    expect(find.byTooltip('Derecha'), findsOneWidget);
  });

  testWidgets('Saltar funciona desde el piso y la victoria permite avanzar',
      (tester) async {
    await tester.pumpWidget(const GravityApp());
    await selectTouchControls(tester);
    await openGame(tester, 'Jugar');

    final game = painter(tester).game;
    final floorY = game.ball.dy;
    await tester.tap(find.byTooltip('Saltar'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.ball.dy, lessThan(floorY));

    final verticalSpeed = game.velocity.dy;
    await tester.tap(find.byTooltip('Saltar'));
    expect(game.velocity.dy, verticalSpeed);
    for (var frame = 0; frame < 70; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.ball.dy, floorY);

    for (var target = 0; target < 3; target++) {
      game.ball = game.target;
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('Nivel completado'), findsNothing);
    game.ball = Offset(game.finishX, floorY);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Nivel completado'), findsOneWidget);
    expect(find.text('Puntos: 30'), findsOneWidget);
    await tester.tap(find.text('Siguiente nivel'));
    await tester.pump();
    expect(find.text('Cruza el hueco'), findsOneWidget);
    expect(painter(tester).game.score, 0);
  });

  testWidgets('La partida conserva su estado al perder el foco',
      (tester) async {
    await tester.pumpWidget(const GravityApp());
    await selectTouchControls(tester);
    await openGame(tester, 'Jugar');

    final game = painter(tester).game;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(painter(tester).game, same(game));
    expect(game.running, isTrue);
  });

  testWidgets('El HUD muestra el progreso al cambiar los controles en el nivel',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    for (final channel in ['method', 'accelerometer']) {
      messenger.setMockMethodCallHandler(
        MethodChannel('dev.fluttercommunity.plus/sensors/$channel'),
        (_) async => null,
      );
    }
    await tester.pumpWidget(const GravityApp());
    await selectTouchControls(tester);
    await openGame(tester, 'Jugar');
    final game = painter(tester).game;
    game.ball = game.target;
    game.lives = 2;
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('10'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Inclinación'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Izquierda'), findsNothing);
    expect(painter(tester).game, same(game));
    expect(game.score, 10);
    expect(game.lives, 2);
    expect(game.collected, 1);

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Controles táctiles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Izquierda'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
