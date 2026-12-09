import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const rate = 16000;

void writeWave(String name, double seconds, double Function(double) signal) {
  final samples = (seconds * rate).round();
  final bytes = ByteData(44 + samples * 2);
  void tag(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  bytes.setUint32(4, 36 + samples * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, rate, Endian.little);
  bytes.setUint32(28, rate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  bytes.setUint32(40, samples * 2, Endian.little);
  for (var i = 0; i < samples; i++) {
    bytes.setInt16(
      44 + i * 2,
      (signal(i / rate).clamp(-1, 1) * 32767).round(),
      Endian.little,
    );
  }
  File('assets/audio/$name.wav').writeAsBytesSync(bytes.buffer.asUint8List());
}

double tone(double phase) => sin(2 * pi * phase);
double frequency(int midi) => 440 * pow(2, (midi - 69) / 12).toDouble();

void main() {
  Directory('assets/audio').createSync(recursive: true);
  const motifs = [
    [60, 64, 67, 72, 69, 67, 64, 62],
    [57, 60, 64, 67, 65, 64, 60, 55],
    [62, 69, 73, 76, 74, 69, 65, 64],
    [65, 69, 72, 77, 74, 72, 69, 67],
    [50, 57, 60, 62, 61, 57, 53, 55],
  ];
  for (final (index, motif) in motifs.indexed) {
    final beat = [.48, .52, .60, .41, .38][index];
    writeWave('world_${index + 1}', beat * 32, (t) {
      final tick = (t / beat).floor();
      final local = t % beat;
      final note = motif[(tick + (tick ~/ 8) * 2) % motif.length];
      final envelope =
          min(1.0, local * 95) * (1 - local / beat) * exp(-local * 3);
      final hz = frequency(note);
      final bassTime = t % (beat * 4);
      final bassEnvelope = sin(pi * bassTime / (beat * 4));
      final bass = frequency(motif[((tick ~/ 4) * 2) % motif.length] - 24);
      return envelope * (.17 * tone(hz * local) + .046 * tone(hz * 2 * local)) +
          bassEnvelope * .13 * tone(bass * bassTime);
    });
  }
  writeWave(
    'jump',
    .17,
    (t) => .38 * (1 - t / .17) * tone(t * (230 + t * 1800)),
  );
  writeWave(
    'coin',
    .18,
    (t) => .37 * (1 - t / .18) * tone(t * (820 + t * 1800)),
  );
  writeWave(
    'gem',
    .32,
    (t) => .22 * (1 - t / .32) * (tone(740 * t) + tone(1110 * t)),
  );
  writeWave(
    'hurt',
    .28,
    (t) =>
        .31 * (1 - t / .28) * (tone(t * (240 - t * 400)) + .3 * tone(70 * t)),
  );
  writeWave(
    'mechanism',
    .23,
    (t) => .24 * (1 - t / .23) * (tone(110 * t) + .4 * tone(270 * t)),
  );
  writeWave('win', .72, (t) {
    final index = min(3, (t * 6).floor());
    return .38 *
        (1 - (t * 6 % 1)) *
        tone(t * frequency([60, 64, 67, 72][index]));
  });
}
