import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'game.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GravityApp());
}

class GravityApp extends StatelessWidget {
  const GravityApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        home: const MainMenu(),
      );
}

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  bool manual = false;

  void play(Challenge challenge) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GamePage(challenge: challenge, manual: manual),
    ));
  }

  Future<void> selectLevel() async {
    final challenge = await Navigator.of(context).push<Challenge>(
      MaterialPageRoute(
          builder: (context) => Scaffold(
                appBar: AppBar(title: const Text('Niveles')),
                body: SafeArea(
                    child: ListView(
                  children: [
                    for (final challenge in Challenge.values)
                      ListTile(
                        title:
                            Text('${challenge.index + 1}. ${challenge.title}'),
                        subtitle: Text(challenge.description),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pop(context, challenge),
                      ),
                  ],
                )),
              )),
    );
    if (mounted && challenge != null) play(challenge);
  }

  Future<void> configure() async {
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Configuración'),
        children: [
          ListTile(
            title: const Text('Inclinación'),
            trailing: manual ? null : const Icon(Icons.check),
            onTap: () => Navigator.pop(context, false),
          ),
          ListTile(
            title: const Text('Controles táctiles'),
            trailing: manual ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (mounted && selected != null) setState(() => manual = selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Gravity Ball')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: () => play(Challenge.roll),
                child: const Text('Jugar'),
              ),
              TextButton(onPressed: selectLevel, child: const Text('Niveles')),
              TextButton(
                  onPressed: configure, child: const Text('Configuración')),
            ],
          ),
        ),
      );
}

class GamePage extends StatefulWidget {
  const GamePage({super.key, required this.challenge, required this.manual});
  final Challenge challenge;
  final bool manual;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const boardSize = Size(320, 420);
  late GravityGame game;
  late bool manual;
  bool sensorError = false;
  bool foreground = true;
  late final Ticker ticker;
  StreamSubscription<AccelerometerEvent>? subscription;
  Offset tilt = Offset.zero;
  final pointers = <int, Offset>{};
  Duration? last;

  @override
  void initState() {
    super.initState();
    manual = widget.manual;
    start(widget.challenge);
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(tick)..start();
    if (!manual) {
      subscription =
          accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
              .listen((event) => tilt = Offset(-event.x, 0),
                  onError: (Object error) {
        if (!mounted) return;
        setState(() {
          sensorError = true;
          manual = true;
          tilt = Offset.zero;
        });
      }, cancelOnError: true);
    }
  }

  void start(Challenge challenge) {
    tilt = Offset.zero;
    pointers.clear();
    game = GravityGame(challenge: challenge)
      ..reset(boardSize)
      ..running = true;
  }

  void tick(Duration now) {
    final dt = last == null
        ? 0.0
        : ((now - last!).inMicroseconds / 1000000).clamp(0.0, .035).toDouble();
    last = now;
    if (!foreground || !game.running || dt == 0) return;
    final input = manual && pointers.isNotEmpty ? pointers.values.last : tilt;
    final event = game.step(input, dt);
    if (event == 1) HapticFeedback.selectionClick();
    if (event == -1) HapticFeedback.heavyImpact();
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb && state == AppLifecycleState.inactive) return;

    final active = state == AppLifecycleState.resumed;
    if (active == foreground) return;
    foreground = active;
    if (active) {
      subscription?.resume();
      last = null;
    } else {
      subscription?.pause();
      tilt = Offset.zero;
      pointers.clear();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    subscription?.cancel();
    ticker.dispose();
    super.dispose();
  }

  Widget direction(IconData icon, String label, double x) => Tooltip(
        message: label,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (game.running) pointers[event.pointer] = Offset(x, 0);
          },
          onPointerUp: (event) => pointers.remove(event.pointer),
          onPointerCancel: (event) => pointers.remove(event.pointer),
          child: SizedBox(width: 56, height: 48, child: Icon(icon)),
        ),
      );

  Widget result() {
    final hasNext =
        game.completed && game.challenge.index + 1 < Challenge.values.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(game.completed ? 'Nivel completado' : 'Sin vidas'),
            Text('Puntos: ${game.score}'),
            if (hasNext)
              FilledButton(
                onPressed: () => setState(
                    () => start(Challenge.values[game.challenge.index + 1])),
                child: const Text('Siguiente nivel'),
              ),
            TextButton(
              onPressed: () => setState(() => start(game.challenge)),
              child: Text(game.completed ? 'Volver a jugar' : 'Reintentar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Menú principal'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(game.challenge.title)),
        body: SafeArea(
          child: Column(
            children: [
              Text(
                  'Puntos: ${game.score}   ·   Vidas: ${game.lives}   ·   Objetivos: ${game.collected}/3'),
              Text(game.challenge.description, textAlign: TextAlign.center),
              if (sensorError)
                const Text('Sensor no disponible. Usa los controles táctiles.'),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FittedBox(
                        child: ClipRect(
                          child: CustomPaint(
                            size: boardSize,
                            painter: GamePainter(game),
                          ),
                        ),
                      ),
                      if (!game.running) Center(child: result()),
                    ],
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (manual) direction(Icons.arrow_back, 'Izquierda', -6),
                  IconButton(
                    tooltip: 'Saltar',
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: game.running ? game.jump : null,
                  ),
                  if (manual) direction(Icons.arrow_forward, 'Derecha', 6),
                ],
              ),
            ],
          ),
        ),
      );
}

class GamePainter extends CustomPainter {
  GamePainter(this.game);
  final GravityGame game;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xffeef2ff), BlendMode.src);
    canvas.save();
    canvas.translate(-game.cameraX, 0);
    final terrain = Paint()..color = Colors.indigo;
    for (final surface in game.ground) {
      canvas.drawRect(surface, terrain);
      for (var x = surface.left + 24; x < surface.right; x += 48) {
        canvas.drawRect(
          Rect.fromLTWH(x, surface.top + 8, 2, 8),
          Paint()..color = Colors.indigo.shade200,
        );
      }
    }
    for (final surface in game.platforms) {
      canvas.drawRect(surface, terrain);
    }
    for (final obstacle in game.obstacles) {
      canvas.drawRect(obstacle, Paint()..color = Colors.redAccent);
    }
    if (game.collected < 3) {
      canvas.drawCircle(
          game.target, game.targetRadius, Paint()..color = Colors.green);
    }
    final finish = Paint()
      ..color = game.collected == 3 ? Colors.green : Colors.blueGrey
      ..strokeWidth = 3;
    final flagTop = Offset(game.finishX, game.floorY - 64);
    canvas.drawLine(flagTop, Offset(game.finishX, game.floorY), finish);
    canvas.drawRect(Rect.fromLTWH(flagTop.dx, flagTop.dy, 24, 16), finish);
    canvas.drawCircle(
        game.ball, game.radius, Paint()..color = Colors.deepOrange);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
