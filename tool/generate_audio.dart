// Synthesises every sound effect and the background music from scratch
// (pure maths – no samples, no third-party audio), so all audio is original
// and needs no licence. Run with:
//   dart run tool/generate_audio.dart
// Music is then compressed with macOS `afconvert` (see README).
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sr = 44100;
final rng = Random(42);

void main() {
  Directory('assets/audio').createSync(recursive: true);
  _write('select', _select());
  _write('tap', _tap());
  _write('pour', _pour());
  _write('fill', _fill());
  _write('complete', _complete());
  _write('reveal', _reveal());
  _write('invalid', _invalid());
  _write('win', _win());
  _write('music', _music(), rate: 22050);
  stdout.writeln('Audio written to assets/audio/');
}

// ---------------------------------------------------------------- helpers --

double _env(double t, double attack, double decay) => t < attack ? t / attack : exp(-(t - attack) / decay);

Float64List _buf(double seconds, [int rate = sr]) => Float64List((seconds * rate).round());

void _bell(Float64List out, double start, double freq, double amp, double decay, {int rate = sr}) {
  // Glass-like inharmonic partials.
  const partials = [1.0, 2.76, 5.40, 8.93];
  const amps = [1.0, 0.45, 0.22, 0.1];
  final s0 = (start * rate).round();
  final len = min(out.length - s0, (decay * 6 * rate).round());
  for (var i = 0; i < len; i++) {
    final t = i / rate;
    var v = 0.0;
    for (var p = 0; p < partials.length; p++) {
      v += amps[p] * sin(2 * pi * freq * partials[p] * t) * exp(-t / (decay / (1 + p * 0.8)));
    }
    out[s0 + i] += amp * v * min(1.0, t / 0.002);
  }
}

Float64List _select() {
  final o = _buf(0.45);
  _bell(o, 0, 1760, 0.35, 0.07);
  _bell(o, 0.004, 2637, 0.18, 0.05);
  return o;
}

Float64List _tap() {
  final o = _buf(0.12);
  var phase = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final f = 900 - 500 * (t / 0.12);
    phase += 2 * pi * f / sr;
    o[i] = 0.5 * sin(phase) * _env(t, 0.002, 0.025);
  }
  return o;
}

/// Bubble "blip": a sine whose pitch rises quickly (how real bubbles sound).
void _blip(Float64List o, double start, double f0, double amp, double dur) {
  final s0 = (start * sr).round();
  var phase = 0.0;
  for (var i = 0; i < (dur * sr).round() && s0 + i < o.length; i++) {
    final t = i / sr;
    final f = f0 * (1 + 1.8 * t / dur);
    phase += 2 * pi * f / sr;
    o[s0 + i] += amp * sin(phase) * _env(t, 0.002, dur * 0.35);
  }
}

Float64List _pour() {
  const dur = 0.95;
  final o = _buf(dur);
  var lp = 0.0, lp2 = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final n = rng.nextDouble() * 2 - 1;
    lp += (n - lp) * 0.18; // one-pole low-pass → water hiss
    lp2 += (lp - lp2) * 0.35;
    final shape = min(1.0, t / 0.08) * min(1.0, (dur - t) / 0.25);
    final flutter = 0.75 + 0.25 * sin(2 * pi * 13 * t + sin(2 * pi * 3 * t));
    o[i] = lp2 * 0.9 * shape * flutter;
  }
  for (var k = 0; k < 26; k++) {
    _blip(
      o,
      rng.nextDouble() * (dur - 0.15),
      280 + rng.nextDouble() * 500,
      0.10 + rng.nextDouble() * 0.08,
      0.03 + rng.nextDouble() * 0.04,
    );
  }
  return o;
}

Float64List _fill() {
  const dur = 0.9;
  final o = _buf(dur);
  // Rising "glug" pitch as the vessel fills.
  for (var k = 0; k < 18; k++) {
    final t0 = k * dur / 20 + rng.nextDouble() * 0.02;
    _blip(o, t0, 260 + k * 28 + rng.nextDouble() * 60, 0.16, 0.05);
  }
  return o;
}

Float64List _complete() {
  final o = _buf(1.0);
  // Cork "pop".
  for (var i = 0; i < (0.03 * sr).round(); i++) {
    final t = i / sr;
    o[i] += (rng.nextDouble() * 2 - 1) * 0.35 * exp(-t / 0.006) + 0.4 * sin(2 * pi * 520 * t) * exp(-t / 0.012);
  }
  _bell(o, 0.04, 1046.5, 0.22, 0.25);
  _bell(o, 0.10, 1318.5, 0.2, 0.25);
  _bell(o, 0.16, 1568.0, 0.2, 0.3);
  return o;
}

Float64List _reveal() {
  final o = _buf(0.7);
  const notes = [1568.0, 1975.5, 2349.3, 3136.0];
  for (var k = 0; k < notes.length; k++) {
    _bell(o, k * 0.05, notes[k], 0.14, 0.12);
  }
  return o;
}

Float64List _invalid() {
  final o = _buf(0.22);
  var phase = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final f = 190 - 80 * t / 0.22;
    phase += 2 * pi * f / sr;
    o[i] = 0.55 * sin(phase) * _env(t, 0.004, 0.05) + 0.08 * (rng.nextDouble() * 2 - 1) * exp(-t / 0.01);
  }
  return o;
}

Float64List _win() {
  final o = _buf(2.4);
  const arp = [523.25, 659.25, 783.99, 1046.5, 1318.5];
  for (var k = 0; k < arp.length; k++) {
    _bell(o, k * 0.11, arp[k], 0.2, 0.45);
  }
  // Final shimmering chord.
  for (final f in [1046.5, 1318.5, 1568.0, 2093.0]) {
    _bell(o, 0.62, f, 0.12, 0.7);
  }
  for (var k = 0; k < 14; k++) {
    _bell(o, 0.65 + k * 0.06, 2600 + rng.nextDouble() * 1800, 0.04, 0.08);
  }
  return o;
}

/// Calm ambient loop. Rendered into a *circular* buffer – note tails wrap to
/// the start – so the loop point is seamless.
Float64List _music() {
  const rate = 22050;
  const bpm = 72.0;
  const beat = 60 / bpm;
  const bars = 8;
  final len = (bars * 4 * beat * rate).round();
  final o = Float64List(len);

  void addWrapped(int index, double v) => o[index % len] += v;

  void pad(double start, double dur, List<double> freqs, double amp) {
    final s0 = (start * rate).round();
    final n = ((dur + 2.5) * rate).round();
    for (var i = 0; i < n; i++) {
      final t = i / rate;
      final env = t < 1.2 ? t / 1.2 : (t < dur ? 1.0 : exp(-(t - dur) / 0.9));
      var v = 0.0;
      for (final f in freqs) {
        v += sin(2 * pi * f * t) + 0.25 * sin(2 * pi * f * 2.0 * t + 0.3) + 0.08 * sin(2 * pi * f * 3.0 * t);
      }
      final lfo = 0.85 + 0.15 * sin(2 * pi * 0.2 * (start + t));
      addWrapped(s0 + i, amp * env * lfo * v / freqs.length);
    }
  }

  void pluck(double start, double f, double amp) {
    final s0 = (start * rate).round();
    final n = (2.2 * rate).round();
    for (var i = 0; i < n; i++) {
      final t = i / rate;
      final v = sin(2 * pi * f * t) * exp(-t / 0.5) + 0.3 * sin(2 * pi * f * 2 * t) * exp(-t / 0.25);
      addWrapped(s0 + i, amp * v * min(1.0, t / 0.004));
    }
  }

  // Cmaj7 – Am7 – Fmaj7 – G6, two passes.
  const chords = [
    [130.81, 164.81, 196.00, 246.94],
    [110.00, 130.81, 164.81, 196.00],
    [87.31, 130.81, 164.81, 220.00],
    [98.00, 146.83, 196.00, 246.94],
  ];
  const scale = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5];
  final r = Random(7);
  for (var bar = 0; bar < bars; bar++) {
    final t0 = bar * 4 * beat;
    pad(t0, 4 * beat, chords[bar % 4], 0.16);
    for (var b = 0; b < 8; b++) {
      if (r.nextDouble() < 0.42) {
        pluck(t0 + b * beat / 2, scale[r.nextInt(scale.length)], 0.07);
      }
    }
  }
  return o;
}

// ---------------------------------------------------------------- output --

void _write(String name, Float64List data, {int rate = sr}) {
  var peak = 0.0;
  for (final v in data) {
    peak = max(peak, v.abs());
  }
  final gain = peak > 0 ? 0.89 / peak : 1.0;
  final bytes = BytesBuilder();
  final dataLen = data.length * 2;
  void u32(int v) => bytes.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  void u16(int v) => bytes.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  bytes.add('RIFF'.codeUnits);
  u32(36 + dataLen);
  bytes.add('WAVEfmt '.codeUnits);
  u32(16);
  u16(1);
  u16(1);
  u32(rate);
  u32(rate * 2);
  u16(2);
  u16(16);
  bytes.add('data'.codeUnits);
  u32(dataLen);
  final pcm = ByteData(dataLen);
  for (var i = 0; i < data.length; i++) {
    pcm.setInt16(i * 2, (data[i] * gain * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  bytes.add(pcm.buffer.asUint8List());
  File('assets/audio/$name.wav').writeAsBytesSync(bytes.toBytes());
}
