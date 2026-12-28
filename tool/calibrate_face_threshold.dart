import 'dart:io';

import 'package:gatewan/core/face/face_threshold_calibration.dart';

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln(
      'Usage: dart run tool/calibrate_face_threshold.dart '
      '<genuine_scores.txt> <impostor_scores.txt> [output.json]',
    );
    exit(64);
  }
  final genuine = await _readScores(args[0]);
  final impostor = await _readScores(args[1]);
  final result = const FaceThresholdCalibrator().calibrate(
    genuineScores: genuine,
    impostorScores: impostor,
  );
  final json = '''
{
  "matchThreshold": ${result.matchThreshold},
  "reviewMargin": ${result.reviewMargin},
  "eer": ${result.eer},
  "farAtThreshold": ${result.farAtThreshold},
  "frrAtThreshold": ${result.frrAtThreshold},
  "genuineCount": ${result.genuineCount},
  "impostorCount": ${result.impostorCount}
}''';
  stdout.writeln(json.trim());
  if (args.length >= 3) {
    await File(args[2]).writeAsString('${json.trim()}\n');
    stderr.writeln('Wrote ${args[2]}');
  }
}

Future<List<double>> _readScores(String path) async {
  final lines = await File(path).readAsLines();
  return lines
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .map(double.parse)
      .toList();
}
