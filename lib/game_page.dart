import 'dart:async';
import 'dart:math' show exp, min;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'game.dart';
import 'scene.dart';
import 'services.dart';
import 'settings.dart';

class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.challenge,
    required this.profile,
    required this.audio,
  });

  final Challenge challenge;
  final GameProfile profile;
  final GameAudio audio;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _worldSize = Size(750, 420);
  static const _fixedStep = 1 / 120;
  static const _display = OptionalMethodChannel('gravity_ball/display');
  final paintSignal = ValueNotifier(0);
  final status = ValueNotifier((
    score: 0,
    lives: 3,
    coins: 0,
    gems: 0,
    progress: 0,
  ));
  final focus = FocusNode();
  final keys = <LogicalKeyboardKey>{};
  final pointers = <int, double>{};
  late GravityGame game;
  late final Ticker ticker;
  StreamSubscription<AccelerometerEvent>? sensor;
  Duration? lastFrame;
  double accumulator = 0, inclination = 0, camera = 0, worldWidth = 750;
  bool active = true, paused = false, sensorUnavailable = false;
  ControlMode? _lastSelectedControl;
  int stars = 0;

  bool get mobileDevice =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  bool get mobile => !kIsWeb && mobileDevice;
  ControlMode get controls =>
      sensorUnavailable && widget.profile.savedControl == ControlMode.tilt
      ? ControlMode.touch
      : widget.profile.savedControl ??
            (mobileDevice ? ControlMode.touch : ControlMode.keyboard);
  bool get showingResult => !game.running && !game.showingDeath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastSelectedControl = widget.profile.savedControl;
    widget.profile.addListener(_settingsChanged);
    start(widget.challenge);
    ticker = createTicker(tick)..start();
    _listenToSensor();
    if (mobile) {
      unawaited(
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
        ]),
      );
      unawaited(_immersive(true));
    }
  }

  Future<void> _immersive(bool enabled) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _display.invokeMethod<void>('immersive', enabled);
    } else {
      await SystemChrome.setEnabledSystemUIMode(
        enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    }
  }

  void _listenToSensor() {
    if (controls != ControlMode.tilt || sensor != null) return;
    sensor =
        accelerometerEventStream(
          samplingPeriod: SensorInterval.gameInterval,
        ).listen(
          (event) {
            if (!mounted || !active || paused || controls != ControlMode.tilt) {
              return;
            }
            final view = View.of(context);
            final landscape =
                view.physicalSize.width > view.physicalSize.height;
            // On Android the accelerometer axes are expressed in the device's
            // native orientation. Flutter's sensor stream exposes the raw axes.
            inclination = (mobile && landscape ? event.y : -event.x).clamp(
              -6.0,
              6.0,
            );
          },
          onError: (Object error) {
            sensor = null;
            if (!mounted || controls != ControlMode.tilt) return;
            setState(() {
              sensorUnavailable = true;
              inclination = 0;
            });
          },
          cancelOnError: true,
        );
  }

  void _settingsChanged() {
    final selected = widget.profile.savedControl;
    if (_lastSelectedControl == selected) return;
    _lastSelectedControl = selected;
    _clearControls();
    sensorUnavailable = false;
    if (controls == ControlMode.tilt) _listenToSensor();
    if (mounted) setState(() {});
  }

  void _clearControls() {
    keys.clear();
    pointers.clear();
    inclination = 0;
  }

  void start(Challenge challenge) {
    game = GravityGame(challenge: challenge)
      ..reset(_worldSize)
      ..running = true;
    stars = 0;
    camera = accumulator = 0;
    paused = false;
    _clearControls();
    _updateHud();
    widget.audio.pause(false);
    widget.audio.level(challenge);
  }

  void _updateHud() {
    status.value = (
      score: game.score,
      lives: game.lives,
      coins: game.coinCount,
      gems: game.collected + game.bonusCount,
      progress: (game.progress * 100).round(),
    );
  }

  double get horizontal {
    if (controls == ControlMode.touch) {
      return pointers.isEmpty ? 0 : pointers.values.last;
    }
    if (controls == ControlMode.tilt) return inclination;
    final right =
        keys.contains(LogicalKeyboardKey.arrowRight) ||
        keys.contains(LogicalKeyboardKey.keyD);
    final left =
        keys.contains(LogicalKeyboardKey.arrowLeft) ||
        keys.contains(LogicalKeyboardKey.keyA);
    return (right ? 6.0 : 0.0) - (left ? 6.0 : 0.0);
  }

  void tick(Duration now) {
    final previous = lastFrame;
    lastFrame = now;
    if (previous == null || !active || paused || showingResult) return;
    final delta = ((now - previous).inMicroseconds / 1000000).clamp(0.0, .08);
    accumulator += delta;
    final wasShowingResult = showingResult;
    while (accumulator >= _fixedStep && !showingResult) {
      accumulator -= _fixedStep;
      final event = game.step(Offset(horizontal, 0), _fixedStep);
      if (game.jumped) {
        widget.audio.sound('jump');
        game.jumped = false;
      }
      if (event == -1) {
        widget.audio.sound('hurt');
        HapticFeedback.heavyImpact();
      } else {
        switch (game.lastPickup) {
          case Pickup.gem:
            widget.audio.sound('gem');
            HapticFeedback.selectionClick();
          case Pickup.coin:
            widget.audio.sound('coin');
          case Pickup.mechanism:
            widget.audio.sound('mechanism');
          case Pickup.none:
            break;
        }
      }
    }

    final target = game.cameraTarget(worldWidth);
    final lag = game.ball.dx - camera;
    camera =
        !game.showingDeath &&
            (lag < -worldWidth * .25 || lag > worldWidth * 1.3)
        ? target
        : camera + (target - camera) * (1 - exp(-delta * 7));
    _updateHud();
    paintSignal.value++;
    if (!wasShowingResult && showingResult) {
      widget.audio.level(null);
      if (game.completed) {
        stars = widget.profile.record(
          game.challenge,
          game.score,
          game.lives,
          game.bonusCount,
        );
        widget.audio.sound('win');
      }
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    _clearControls();
    lastFrame = null;
    widget.audio.foreground(active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.profile.removeListener(_settingsChanged);
    unawaited(sensor?.cancel());
    ticker.dispose();
    focus.dispose();
    status.dispose();
    paintSignal.dispose();
    widget.audio.level(null);
    widget.audio.pause(false);
    widget.audio.foreground(true);
    if (mobile) {
      unawaited(
        SystemChrome.setPreferredOrientations(DeviceOrientation.values),
      );
      unawaited(_immersive(false));
    }
    super.dispose();
  }

  void _jump() {
    if (!paused && active) game.jump();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyDownEvent &&
        key == LogicalKeyboardKey.escape &&
        !paused &&
        !showingResult) {
      unawaited(_pause());
      return KeyEventResult.handled;
    }
    if (controls != ControlMode.keyboard || paused || showingResult) {
      return KeyEventResult.ignored;
    }
    final jumpKeys = [
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.keyW,
    ];
    if (![
      ...jumpKeys,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyD,
    ].contains(key)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      keys.add(key);
      if (jumpKeys.contains(key)) _jump();
    }
    if (event is KeyUpEvent) {
      keys.remove(key);
      if (jumpKeys.contains(key) && !keys.any(jumpKeys.contains)) {
        game.releaseJump();
      }
    }
    return KeyEventResult.handled;
  }

  Future<void> _pause() async {
    if (paused || showingResult) return;
    paused = true;
    _clearControls();
    widget.audio.pause(true);
    final answer = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('En pausa'),
        content: Text(game.challenge.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'exit'),
            child: const Text('Menú'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'restart'),
            child: const Text('Reiniciar'),
          ),
          TextButton(
            onPressed: () => showSettings(context, widget.profile, controls),
            child: const Text('Configuración'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (answer == 'exit') {
      Navigator.pop(context);
      return;
    }
    setState(() {
      if (answer == 'restart') start(game.challenge);
      paused = false;
      lastFrame = null;
    });
    widget.audio.pause(false);
    focus.requestFocus();
  }

  Widget _direction(IconData icon, String label, double direction) =>
      _GlassControl(
        label: label,
        icon: icon,
        down: (event) => pointers[event.pointer] = direction,
        release: (event) => pointers.remove(event.pointer),
      );

  Widget _result() {
    final won = game.completed;
    final index = game.challenge.index;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  won ? 'Nivel completado' : 'Sin vidas',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (won) StarRow(earned: stars),
                Text('Puntos: ${game.score}'),
                if (won) Text('Récord: ${widget.profile.scores[index]}'),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 5,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Menú principal'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() => start(game.challenge)),
                      child: const Text('Reintentar'),
                    ),
                    if (won && index + 1 < Challenge.values.length)
                      FilledButton(
                        onPressed: () =>
                            setState(() => start(Challenge.values[index + 1])),
                        child: const Text('Siguiente nivel'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Focus(
      focusNode: focus,
      autofocus: true,
      onKeyEvent: _key,
      onFocusChange: (hasFocus) {
        if (!hasFocus) _clearControls();
      },
      child: LayoutBuilder(
        builder: (context, bounds) {
          final scale = min(
            bounds.maxHeight / _worldSize.height,
            bounds.maxWidth / 340,
          );
          if (scale <= 0) return const SizedBox.shrink();
          worldWidth = bounds.maxWidth / scale;
          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: GamePainter(
                    game,
                    unit: scale,
                    cameraPosition: () => camera,
                    animation: paintSignal,
                  ),
                ),
              ),
              if (!showingResult)
                SafeArea(
                  minimum: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      ValueListenableBuilder(
                        valueListenable: status,
                        builder: (context, value, _) => _Hud(
                          level: game.challenge,
                          score: value.score,
                          lives: value.lives,
                          coins: value.coins,
                          gems: value.gems,
                          progress: value.progress / 100,
                          showHint: value.progress < 7,
                          onPause: _pause,
                        ),
                      ),
                      if (sensorUnavailable)
                        const Text(
                          'Sensor no disponible. Usa las flechas.',
                          style: TextStyle(
                            color: Colors.white,
                            shadows: [
                              Shadow(blurRadius: 4, color: Colors.black),
                            ],
                          ),
                        ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (controls == ControlMode.touch) ...[
                            _direction(
                              Icons.arrow_back_rounded,
                              'Izquierda',
                              -6,
                            ),
                            const SizedBox(width: 8),
                            _direction(
                              Icons.arrow_forward_rounded,
                              'Derecha',
                              6,
                            ),
                          ],
                          if (controls == ControlMode.keyboard)
                            const _GlassLabel(
                              '← → / A D    ·    Espacio para saltar',
                            ),
                          const Spacer(),
                          if (controls != ControlMode.keyboard)
                            _GlassControl(
                              label: 'Saltar',
                              icon: Icons.arrow_upward_rounded,
                              large: true,
                              down: (_) => _jump(),
                              release: (_) => game.releaseJump(),
                              activate: _jump,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (showingResult) ...[
                const ColoredBox(color: Color(0x660c1820)),
                SafeArea(child: _result()),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class _GlassControl extends StatelessWidget {
  const _GlassControl({
    required this.label,
    required this.icon,
    required this.down,
    required this.release,
    this.large = false,
    this.activate,
  });

  final String label;
  final IconData icon;
  final bool large;
  final void Function(PointerDownEvent) down;
  final void Function(PointerEvent) release;
  final VoidCallback? activate;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    onTap: activate,
    child: Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: down,
        onPointerUp: release,
        onPointerCancel: release,
        child: Container(
          width: large ? 76 : 61,
          height: large ? 76 : 61,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(large ? 26 : 21),
            gradient: const LinearGradient(
              colors: [Color(0xc22e675c), Color(0xaf16383b)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: const Color(0xccdef7db), width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: const Color(0xfffff6da),
            size: large ? 36 : 28,
          ),
        ),
      ),
    ),
  );
}

class _Hud extends StatelessWidget {
  const _Hud({
    required this.level,
    required this.score,
    required this.lives,
    required this.coins,
    required this.gems,
    required this.progress,
    required this.showHint,
    required this.onPause,
  });
  final Challenge level;
  final int score, lives, coins, gems;
  final double progress;
  final bool showHint;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 540),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xdc182e34),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${level.index + 1} · ${level.title}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      label: 'Vidas: $lives de 3',
                      excludeSemantics: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Icon(
                              i < lives
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: const Color(0xffff929d),
                            ),
                        ],
                      ),
                    ),
                    _stat(
                      Icons.stars_rounded,
                      'Puntos: $score',
                      '$score',
                      const Color(0xfffce187),
                    ),
                    _stat(
                      Icons.monetization_on_rounded,
                      'Monedas: $coins',
                      '$coins',
                      const Color(0xffffd065),
                    ),
                    _stat(
                      Icons.diamond_rounded,
                      'Gemas: $gems de 5',
                      '$gems/5',
                      const Color(0xffa0f6dd),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress,
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xffc7ee82),
                  backgroundColor: Colors.white24,
                  semanticsLabel: 'Avance del recorrido',
                ),
                if (showHint) ...[
                  const SizedBox(height: 4),
                  Text(
                    level == Challenge.roll
                        ? 'Mantén el salto para subir más. Recoge tres gemas verdes.'
                        : level.description,
                    style: const TextStyle(
                      color: Color(0xffd7ead8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.filled(
        tooltip: 'Pausa',
        onPressed: onPause,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xe3182e34),
          foregroundColor: Colors.white,
        ),
        icon: const Icon(Icons.pause_rounded),
      ),
    ],
  );

  Widget _stat(IconData icon, String label, String value, Color color) =>
      Semantics(
        label: label,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 3),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
}

class _GlassLabel extends StatelessWidget {
  const _GlassLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: const Color(0xd8182e34),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(label, style: const TextStyle(color: Colors.white)),
  );
}
