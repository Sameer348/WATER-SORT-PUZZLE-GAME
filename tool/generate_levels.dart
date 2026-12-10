// Generates assets/levels/levels.json – run with:
//   dart run tool/generate_levels.dart
// The output is deterministic (seeded), validated by the solver, and bundled
// with the app so no level data is ever fetched from a network.
import 'dart:convert';
import 'dart:io';

import 'package:prism_pour/game/generators/level_generator.dart';
import 'package:prism_pour/game/generators/level_spec.dart';

void main(List<String> args) {
  final count = args.isNotEmpty ? int.parse(args.first) : kLevelCount;
  final sw = Stopwatch()..start();
  final gen = LevelGenerator();
  final levels = gen.generateAll(
    count: count,
    onProgress: (i) {
      if (i % 50 == 0) stdout.writeln('  $i/$count  (${sw.elapsed.inSeconds}s)');
    },
  );
  final file = File('assets/levels/levels.json');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(
    jsonEncode({
      'version': 1,
      'count': levels.length,
      'levels': [for (final l in levels) l.toJson()],
    }),
  );
  stdout.writeln('Wrote ${levels.length} levels in ${sw.elapsed.inSeconds}s');
  stdout.writeln('Rejected candidates: ${gen.rejects}');
  stdout.writeln('Deal fallbacks: ${gen.dealFallbacks}');
}
