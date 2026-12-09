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
        theme: ThemeData(colorSchemeSeed: const Color(0xff31743b)),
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
        backgroundColor: const Color(0xff143927),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/menu_meadow.png',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xdc102f21),
                    Color(0x50102f21),
                    Color(0x00102f21)
                  ],
                  stops: [0, .52, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    (constraints.maxHeight * .07).clamp(20.0, 64.0).toDouble(),
                    24,
                    24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Gravity Ball',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .displayMedium
                                ?.copyWith(
                              color: const Color(0xfffff6db),
                              fontWeight: FontWeight.w900,
                              shadows: const [
                                Shadow(
                                    color: Color(0x990d261b),
                                    offset: Offset(0, 4),
                                    blurRadius: 8),
                              ],
                            ),
                          ),
                          SizedBox(
                              height: (constraints.maxHeight * .10)
                                  .clamp(24.0, 84.0)
                                  .toDouble()),
                          FilledButton.icon(
                            onPressed: () => play(Challenge.roll),
                            icon:
                                const Icon(Icons.play_arrow_rounded, size: 30),
                            label: const Text('Jugar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xffd9f48c),
                              foregroundColor: const Color(0xff193821),
                              minimumSize: const Size.fromHeight(72),
                              textStyle: const TextStyle(
                                  fontSize: 25, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _menuButton(
                              Icons.map_outlined, 'Niveles', selectLevel),
                          const SizedBox(height: 12),
                          _menuButton(Icons.settings_outlined, 'Configuración',
                              configure),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _menuButton(IconData icon, String label, VoidCallback onPressed) =>
      FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xf2fff9e8),
          foregroundColor: const Color(0xff21462d),
          minimumSize: const Size.fromHeight(62),
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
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
    final viewport = Offset.zero & size;
    canvas.drawRect(
      viewport,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffa9deda), Color(0xffeef5ce)],
        ).createShader(viewport),
    );
    final hills = Path()
      ..moveTo(0, size.height * .72)
      ..quadraticBezierTo(size.width * .22, size.height * .51, size.width * .49,
          size.height * .70)
      ..quadraticBezierTo(
          size.width * .74, size.height * .43, size.width, size.height * .66)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0xff9cc779));
    canvas.save();
    canvas.translate(-game.cameraX, 0);
    final terrain = Paint()..color = const Color(0xff645038);
    final grass = Paint()..color = const Color(0xff377a37);
    for (final surface in [...game.ground, ...game.platforms]) {
      canvas.drawRect(surface, terrain);
      canvas.drawRect(
          Rect.fromLTWH(surface.left, surface.top, surface.width, 6), grass);
    }
    for (final obstacle in game.obstacles) {
      canvas.drawRect(obstacle, Paint()..color = Colors.redAccent);
    }
    if (game.collected < 3) {
      canvas.drawCircle(game.target, game.targetRadius,
          Paint()..color = const Color(0xff236244));
      canvas.drawCircle(game.target, game.targetRadius - 2,
          Paint()..color = const Color(0xffdcf87c));
    }
    final finish = Paint()
      ..color = game.collected == 3 ? Colors.green : Colors.blueGrey
      ..strokeWidth = 3;
    final flagTop = Offset(game.finishX, game.floorY - 64);
    canvas.drawLine(flagTop, Offset(game.finishX, game.floorY), finish);
    canvas.drawRect(Rect.fromLTWH(flagTop.dx, flagTop.dy, 24, 16), finish);
    final ballBounds = Rect.fromCircle(center: game.ball, radius: game.radius);
    canvas.drawCircle(
        game.ball,
        game.radius,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.35, -.45),
            colors: [Color(0xffffcf77), Color(0xffef7627), Color(0xff9c361b)],
            stops: [0, .56, 1],
          ).createShader(ballBounds));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
