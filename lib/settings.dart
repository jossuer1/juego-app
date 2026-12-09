import 'package:flutter/material.dart';

import 'services.dart';

Future<void> showSettings(
  BuildContext context,
  GameProfile profile,
  ControlMode defaultMode,
) => showDialog<void>(
  context: context,
  builder: (context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) => AlertDialog(
      title: const Text('Configuración'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Controles'),
              DropdownButton<ControlMode>(
                value: profile.savedControl ?? defaultMode,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: ControlMode.touch,
                    child: Text('Controles táctiles'),
                  ),
                  DropdownMenuItem(
                    value: ControlMode.tilt,
                    child: Text('Inclinación'),
                  ),
                  DropdownMenuItem(
                    value: ControlMode.keyboard,
                    child: Text('Teclado'),
                  ),
                ],
                onChanged: (mode) => profile.settings(control: mode),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Silenciar'),
                value: profile.muted,
                onChanged: (value) => profile.settings(mute: value),
              ),
              Text('Música · ${(profile.musicVolume * 100).round()} %'),
              Slider(
                value: profile.musicVolume,
                onChanged: profile.muted
                    ? null
                    : (value) => profile.settings(music: value),
              ),
              Text('Efectos · ${(profile.effectsVolume * 100).round()} %'),
              Slider(
                value: profile.effectsVolume,
                onChanged: profile.muted
                    ? null
                    : (value) => profile.settings(effects: value),
              ),
              if (profile.storageError case final message?) Text(message),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Listo'),
        ),
      ],
    ),
  ),
);

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.earned});
  final int earned;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$earned de 3 estrellas',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < earned ? Icons.star_rounded : Icons.star_border_rounded,
            color: const Color(0xffbc7a2d),
            size: 22,
          ),
      ],
    ),
  );
}
