enum TerrainSection {
  meadow(850),
  rise(920),
  log(920),
  pit(960),
  crumble(1170),
  crystal(960),
  bridge(1250),
  gate(900),
  lift(1230),
  ferry(1240),
  lava(1260);

  const TerrainSection(this.length);
  final double length;
}

enum Challenge {
  roll('La pradera', 'Rueda, toma impulso y salta las primeras rocas.', [
    TerrainSection.meadow,
    TerrainSection.rise,
    TerrainSection.meadow,
    TerrainSection.log,
    TerrainSection.rise,
    TerrainSection.log,
    TerrainSection.meadow,
    TerrainSection.rise,
    TerrainSection.log,
    TerrainSection.rise,
    TerrainSection.rise,
    TerrainSection.meadow,
    TerrainSection.rise,
    TerrainSection.meadow,
    TerrainSection.rise,
    TerrainSection.meadow,
  ]),
  jump(
    'El bosque perdido',
    'Salta pozos, cruza troncos y rueda sobre el puente frágil.',
    [
      TerrainSection.log,
      TerrainSection.pit,
      TerrainSection.rise,
      TerrainSection.log,
      TerrainSection.crumble,
      TerrainSection.pit,
      TerrainSection.gate,
      TerrainSection.log,
      TerrainSection.crumble,
      TerrainSection.log,
      TerrainSection.gate,
      TerrainSection.pit,
      TerrainSection.crumble,
      TerrainSection.log,
      TerrainSection.pit,
    ],
  ),
  dodge(
    'La cueva de cristal',
    'Rueda bajo los cristales y salta entre plataformas.',
    [
      TerrainSection.crystal,
      TerrainSection.bridge,
      TerrainSection.rise,
      TerrainSection.crystal,
      TerrainSection.bridge,
      TerrainSection.pit,
      TerrainSection.crystal,
      TerrainSection.rise,
      TerrainSection.crystal,
      TerrainSection.pit,
      TerrainSection.bridge,
      TerrainSection.gate,
      TerrainSection.crystal,
      TerrainSection.bridge,
    ],
  ),
  timing(
    'Las alturas',
    'Viaja sobre las plataformas móviles y mide tus saltos.',
    [
      TerrainSection.rise,
      TerrainSection.lift,
      TerrainSection.gate,
      TerrainSection.ferry,
      TerrainSection.bridge,
      TerrainSection.lift,
      TerrainSection.ferry,
      TerrainSection.crystal,
      TerrainSection.lift,
      TerrainSection.gate,
      TerrainSection.ferry,
      TerrainSection.rise,
      TerrainSection.bridge,
    ],
  ),
  platforms(
    'El desafío final',
    'Cruza la lava y combina lo aprendido para llegar a la meta.',
    [
      TerrainSection.lava,
      TerrainSection.crumble,
      TerrainSection.gate,
      TerrainSection.crystal,
      TerrainSection.ferry,
      TerrainSection.lava,
      TerrainSection.lift,
      TerrainSection.bridge,
      TerrainSection.gate,
      TerrainSection.crumble,
      TerrainSection.lava,
      TerrainSection.bridge,
    ],
  );

  const Challenge(this.title, this.description, this.sections);
  final String title;
  final String description;
  final List<TerrainSection> sections;
  double get length =>
      sections.fold(180.0, (total, section) => total + section.length);
}
