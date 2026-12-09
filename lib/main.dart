import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'game.dart';

Future<bool?> selectControls(BuildContext context, bool manual) =>
    showDialog<bool>(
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
      builder: (_) => GamePage(
        challenge: challenge,
        manual: manual,
        onControlsChanged: (value) => manual = value,
      ),
    ));
  }

  Future<void> selectLevel() async {
    final challenge = await Navigator.of(context).push<Challenge>(
      MaterialPageRoute(builder: (_) => const LevelSelector()),
    );
    if (mounted && challenge != null) play(challenge);
  }

  Future<void> configure() async {
    final selected = await selectControls(context, manual);
    if (mounted && selected != null) setState(() => manual = selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: _MeadowBackdrop(
          child: SafeArea(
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
                          icon: const Icon(Icons.play_arrow_rounded, size: 30),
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
                        _menuButton(Icons.map_outlined, 'Niveles', selectLevel),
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

class _MeadowBackdrop extends StatelessWidget {
  const _MeadowBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xff143927)),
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
          child,
        ],
      );
}

class LevelSelector extends StatelessWidget {
  const LevelSelector({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: const Text('Niveles'),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          foregroundColor: const Color(0xfffff6db),
        ),
        body: _MeadowBackdrop(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, kToolbarHeight, 20, 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = 12.0;
                      final side = (constraints.maxWidth - spacing) / 2;
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (final challenge in Challenge.values)
                              SizedBox.square(
                                dimension: side,
                                child: FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(context, challenge),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xf2fff9e8),
                                    foregroundColor: const Color(0xff21462d),
                                    padding: const EdgeInsets.all(8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: SizedBox(
                                      width: side - 16,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${challenge.index + 1}',
                                            style: const TextStyle(
                                                fontSize: 36,
                                                fontWeight: FontWeight.w900),
                                          ),
                                          Text(
                                            challenge.title,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.challenge,
    required this.manual,
    required this.onControlsChanged,
  });
  final Challenge challenge;
  final bool manual;
  final ValueChanged<bool> onControlsChanged;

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
  bool configuring = false;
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
    if (!manual) listenToSensor();
  }

  void listenToSensor() {
    subscription ??=
        accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
            .listen((event) {
      if (!manual && foreground && !configuring) tilt = Offset(-event.x, 0);
    }, onError: (Object error) {
      subscription = null;
      if (!mounted || manual) return;
      setState(() {
        sensorError = true;
        manual = true;
        tilt = Offset.zero;
      });
    }, cancelOnError: true);
  }

  Future<void> configure() async {
    configuring = true;
    tilt = Offset.zero;
    pointers.clear();
    final selected = await selectControls(context, manual);
    if (!mounted) return;
    configuring = false;
    last = null;
    if (selected == null) return;
    setState(() {
      manual = selected;
      sensorError = false;
    });
    widget.onControlsChanged(selected);
    if (!manual) listenToSensor();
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
    if (!foreground ||
        configuring ||
        dt == 0 ||
        (!game.running && !game.showingDeath)) {
      return;
    }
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

  Widget jumpButton() => Tooltip(
        message: 'Saltar',
        excludeFromSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xf2faffec), Color(0x997ccbaa)],
            ),
            border: Border.all(color: const Color(0xff72a98a)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x33204c37),
                  blurRadius: 10,
                  offset: Offset(0, 4)),
            ],
          ),
          child: TextButton.icon(
            onPressed: game.running && !game.showingDeath ? game.jump : null,
            icon: const Icon(Icons.arrow_upward_rounded, size: 30),
            label: const Text('Saltar'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xff163e2c),
              minimumSize: const Size(136, 62),
              textStyle:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(game.challenge.title),
          actions: [
            IconButton(
              tooltip: 'Configuración',
              onPressed: configure,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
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
                          child: SizedBox.fromSize(
                            size: boardSize,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CustomPaint(painter: GamePainter(game)),
                                Positioned(
                                  top: 10,
                                  left: 10,
                                  right: 10,
                                  child: _LevelHud(game: game),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!game.running && !game.showingDeath)
                        Center(child: result()),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (manual) direction(Icons.arrow_back, 'Izquierda', -6),
                    jumpButton(),
                    if (manual) direction(Icons.arrow_forward, 'Derecha', 6),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _LevelHud extends StatelessWidget {
  const _LevelHud({required this.game});

  final GravityGame game;

  Widget _tile(String label, List<Widget> children) => Expanded(
        child: Semantics(
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xe6244936),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x88ffffff)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: children,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => DefaultTextStyle(
        style: const TextStyle(
            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
        child: Row(
          children: [
            _tile('Puntos: ${game.score}', [
              const Icon(Icons.stars_rounded,
                  color: Color(0xffffdd75), size: 21),
              const SizedBox(width: 5),
              Text('${game.score}'),
            ]),
            const SizedBox(width: 6),
            _tile('Vidas: ${game.lives} de 3', [
              for (var index = 0; index < 3; index++)
                Icon(
                  index < game.lives
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: const Color(0xffff9b99),
                  size: 20,
                ),
            ]),
            const SizedBox(width: 6),
            _tile('Objetivos: ${game.collected} de 3', [
              const Icon(Icons.diamond_rounded,
                  color: Color(0xffdffb84), size: 21),
              const SizedBox(width: 4),
              Text('${game.collected}/3'),
            ]),
          ],
        ),
      );
}

class GamePainter extends CustomPainter {
  GamePainter(this.game);
  final GravityGame game;

  void drawHazard(Canvas canvas, Hazard hazard) {
    final bounds = hazard.bounds;
    final outline = Paint()..color = const Color(0xff65302a);
    final highlight = Paint()..color = const Color(0xffdc8063);
    switch (hazard.style) {
      case HazardStyle.rock:
        final rock = Path()
          ..moveTo(bounds.left, bounds.bottom)
          ..lineTo(bounds.left + 2, bounds.top + bounds.height * .42)
          ..lineTo(bounds.left + bounds.width * .38, bounds.top)
          ..lineTo(bounds.right - 5, bounds.top + 3)
          ..lineTo(bounds.right, bounds.bottom)
          ..close();
        canvas.drawPath(rock, outline);
        final facet = Path()
          ..moveTo(bounds.left + 4, bounds.top + bounds.height * .54)
          ..lineTo(bounds.left + bounds.width * .42, bounds.top + 3)
          ..lineTo(bounds.right - 6, bounds.top + 6)
          ..lineTo(bounds.right - 8, bounds.top + bounds.height * .58)
          ..close();
        canvas.drawPath(facet, highlight);
      case HazardStyle.thorns:
        const teeth = 9;
        final toothWidth = bounds.width / teeth;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(
                  bounds.left, bounds.top, bounds.right, bounds.bottom - 12),
              const Radius.circular(6)),
          outline,
        );
        for (var i = 0; i < teeth; i++) {
          final x = bounds.left + toothWidth * i;
          canvas.drawPath(
            Path()
              ..moveTo(x, bounds.bottom - 18)
              ..lineTo(x + toothWidth / 2, bounds.bottom)
              ..lineTo(x + toothWidth, bounds.bottom - 18)
              ..close(),
            highlight,
          );
        }
      case HazardStyle.gate:
        canvas.drawRRect(
            RRect.fromRectAndRadius(bounds, const Radius.circular(6)), outline);
        for (var y = bounds.top + 10; y < bounds.bottom - 6; y += 13) {
          canvas.drawLine(Offset(bounds.left + 4, y + 7),
              Offset(bounds.right - 4, y), highlight..strokeWidth = 4);
        }
    }
  }

  void drawDeath(Canvas canvas) {
    final progress = 1 - game.deathRemaining / GravityGame.deathDuration;
    final y =
        game.deathPosition.dy.clamp(72.0, game.size.height - 24).toDouble();
    final center = Offset(game.deathPosition.dx, y - 28 * progress);
    final opacity = (1 - progress * progress).clamp(0.0, 1.0).toDouble();
    final bone = Paint()
      ..color = const Color(0xfffff1d4).withValues(alpha: opacity);
    final dark = Paint()
      ..color = const Color(0xff382a27).withValues(alpha: opacity);
    canvas.drawCircle(center, 16, dark);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: center + const Offset(0, 10), width: 20, height: 15),
          const Radius.circular(4)),
      dark,
    );
    canvas.drawCircle(center, 14, bone);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: center + const Offset(0, 10), width: 16, height: 11),
          const Radius.circular(3)),
      bone,
    );
    canvas.drawCircle(center + const Offset(-5, 0), 3.7, dark);
    canvas.drawCircle(center + const Offset(5, 0), 3.7, dark);
    canvas.drawCircle(center + const Offset(0, 6), 1.8, dark);
    for (final x in [-3.0, 3.0]) {
      canvas.drawLine(center + Offset(x, 12), center + Offset(x, 16),
          dark..strokeWidth = 1.5);
    }
  }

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
    for (final pit in game.pits) {
      canvas.drawRect(pit, Paint()..color = const Color(0xff423229));
      final teeth = (pit.width / 15).ceil();
      final pitch = pit.width / teeth;
      final spikes = Path();
      for (var i = 0; i < teeth; i++) {
        final x = pit.left + i * pitch;
        spikes
          ..moveTo(x, pit.bottom)
          ..lineTo(x + pitch / 2, game.spikeTipY)
          ..lineTo(x + pitch, pit.bottom)
          ..close();
      }
      canvas.drawPath(spikes, Paint()..color = const Color(0xffe8b195));
    }
    for (final surface in [...game.ground, ...game.platforms]) {
      canvas.drawRect(surface, terrain);
      canvas.drawRect(
          Rect.fromLTWH(surface.left, surface.top, surface.width, 6), grass);
    }
    for (final obstacle in game.obstacles) {
      drawHazard(canvas, obstacle);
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
    if (game.showingDeath) {
      drawDeath(canvas);
    } else {
      final ballBounds =
          Rect.fromCircle(center: game.ball, radius: game.radius);
      canvas.drawCircle(
          game.ball,
          game.radius,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.35, -.45),
              colors: [Color(0xffffcf77), Color(0xffef7627), Color(0xff9c361b)],
              stops: [0, .56, 1],
            ).createShader(ballBounds));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
