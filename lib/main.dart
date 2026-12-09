import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game_page.dart';
import 'levels.dart';
import 'scene.dart';
import 'services.dart';
import 'settings.dart';

export 'scene.dart' show GamePainter;

const _meadow = AssetImage('assets/images/menu_meadow.png');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final profile = GameProfile(storage: SharedPreferencesAsync());
  await profile.load();
  runApp(GravityApp(profile: profile, enableAudio: true));
}

class GravityApp extends StatefulWidget {
  const GravityApp({super.key, this.profile, this.enableAudio = false});

  final GameProfile? profile;
  final bool enableAudio;

  @override
  State<GravityApp> createState() => _GravityAppState();
}

class _GravityAppState extends State<GravityApp> {
  late final profile = widget.profile ?? GameProfile();
  late final audio = GameAudio(profile, enabled: widget.enableAudio)..preload();

  @override
  void dispose() {
    audio.dispose();
    if (widget.profile == null) profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Gravity Ball',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff286b4f)),
      scaffoldBackgroundColor: const Color(0xff163b3a),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    ),
    home: MainMenu(profile: profile, audio: audio),
  );
}

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, required this.profile, required this.audio});
  final GameProfile profile;
  final GameAudio audio;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(_meadow, context);
  }

  Future<void> _play(Challenge level) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => GamePage(
        challenge: level,
        profile: widget.profile,
        audio: widget.audio,
      ),
    ),
  );

  Future<void> _select() async {
    final level = await Navigator.of(context).push<Challenge>(
      MaterialPageRoute(builder: (_) => LevelSelector(profile: widget.profile)),
    );
    if (mounted && level != null) await _play(level);
  }

  ControlMode get _defaultControl =>
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)
      ? ControlMode.touch
      : ControlMode.keyboard;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _Meadow(
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22,
              (bounds.maxHeight * .075).clamp(12.0, 70.0),
              22,
              24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: ListenableBuilder(
                  listenable: widget.profile,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Gravity Ball',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displayMedium
                            ?.copyWith(
                              color: const Color(0xfffff5d3),
                              fontWeight: FontWeight.w900,
                              shadows: const [
                                Shadow(
                                  color: Color(0xaa163529),
                                  offset: Offset(0, 4),
                                  blurRadius: 9,
                                ),
                              ],
                            ),
                      ),
                      SizedBox(
                        height: (bounds.maxHeight * .09).clamp(16.0, 72.0),
                      ),
                      _menuButton(
                        Icons.play_arrow_rounded,
                        'Jugar',
                        () => _play(Challenge.values[widget.profile.unlocked]),
                        primary: true,
                      ),
                      const SizedBox(height: 12),
                      _menuButton(Icons.map_outlined, 'Niveles', _select),
                      const SizedBox(height: 12),
                      _menuButton(
                        Icons.settings_outlined,
                        'Configuración',
                        () => showSettings(
                          context,
                          widget.profile,
                          _defaultControl,
                        ),
                      ),
                      if (widget.profile.storageError case final message?)
                        Text(
                          message,
                          style: const TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _menuButton(
    IconData icon,
    String label,
    VoidCallback action, {
    bool primary = false,
  }) => FilledButton.icon(
    onPressed: action,
    icon: Icon(icon),
    label: Text(label),
    style: FilledButton.styleFrom(
      backgroundColor: primary
          ? const Color(0xffdaee91)
          : const Color(0xf2fff5e1),
      foregroundColor: const Color(0xff204335),
      minimumSize: Size.fromHeight(primary ? 70 : 61),
      textStyle: TextStyle(
        fontSize: primary ? 24 : 20,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _Meadow extends StatelessWidget {
  const _Meadow({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Image(
        image: _meadow,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xe5153c32), Color(0x681c3e35), Color(0x071e3c32)],
            stops: [0, .47, 1],
          ),
        ),
      ),
      child,
    ],
  );
}

class LevelSelector extends StatelessWidget {
  const LevelSelector({super.key, required this.profile});
  final GameProfile profile;

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      title: const Text('Niveles'),
      centerTitle: true,
      backgroundColor: Colors.transparent,
      foregroundColor: const Color(0xfffff5d3),
    ),
    body: _Meadow(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 8, 16, 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 546),
              child: SingleChildScrollView(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 470 ? 3 : 2;
                    const gap = 12.0;
                    final width =
                        (constraints.maxWidth - (columns - 1) * gap) / columns;
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final level in Challenge.values)
                          SizedBox(
                            width: width,
                            child: _LevelTile(level: level, profile: profile),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.level, required this.profile});
  final Challenge level;
  final GameProfile profile;

  @override
  Widget build(BuildContext context) {
    final index = level.index;
    final locked = index > profile.unlocked;
    final palette = worldColors(level);
    return FilledButton(
      onPressed: locked ? null : () => Navigator.pop(context, level),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(135),
        foregroundColor: const Color(0xff203a31),
        backgroundColor: const Color(0xf5fff4dd),
        disabledBackgroundColor: const Color(0xe4d8dfd4),
        disabledForegroundColor: const Color(0xff445149),
        padding: const EdgeInsets.all(9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: palette.far,
            foregroundColor: const Color(0xff222939),
            child: locked
                ? const Icon(Icons.lock_outline_rounded)
                : Text('${index + 1}'),
          ),
          const SizedBox(height: 5),
          Text(
            level.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          if (locked)
            const Text('Bloqueado')
          else ...[
            StarRow(earned: profile.stars[index]),
            Text(
              'Récord: ${profile.scores[index]}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
