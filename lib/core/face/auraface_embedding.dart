import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:gatewan/core/face/face_alignment.dart';
import 'package:gatewan/core/face/face_math_bridge.dart';
import 'package:gatewan/src/rust/api/face.dart' as rust;
import 'package:tflite_flutter/tflite_flutter.dart' as tflite;

/// Runs `auraface_float16.tflite` on one aligned face.
///
/// Input: 1x112x112x3 float32 RGB, values in [-1, 1].
/// Output: 512 float32 values, L2 normalized.
Future<Float32List> computeAuraFaceEmbedding({
  required String modelPath,
  required Float32List alignedInput,
  int threads = 4,
}) async {
  if (rustFaceMathAvailable) {
    try {
      return await rust.computeAurafaceEmbedding(
        modelPath: modelPath,
        alignedInput: alignedInput,
      );
    } catch (_) {
      // Fall through to the Dart TFLite runtime.
    }
  }
  return Isolate.run(
    () => computeAuraFaceEmbeddingSync(
      modelPath: modelPath,
      alignedInput: alignedInput,
      threads: threads,
    ),
  );
}

/// Synchronous inference used inside the background isolate.
Float32List computeAuraFaceEmbeddingSync({
  required String modelPath,
  required Float32List alignedInput,
  int threads = 4,
}) {
  if (alignedInput.length != faceInputSize * faceInputSize * 3) {
    throw ArgumentError.value(
      alignedInput.length,
      'alignedInput',
      'Expected 112x112x3 values',
    );
  }
  final options = tflite.InterpreterOptions()..threads = threads;
  final interpreter = tflite.Interpreter.fromFile(
    File(modelPath),
    options: options,
  );
  try {
    final input = <List<List<List<double>>>>[
      List.generate(
        faceInputSize,
        (y) => List.generate(faceInputSize, (x) {
          final i = (y * faceInputSize + x) * 3;
          return <double>[
            alignedInput[i],
            alignedInput[i + 1],
            alignedInput[i + 2],
          ];
        }),
      ),
    ];
    final output = <List<double>>[
      List<double>.filled(faceEmbeddingLength, 0.0),
    ];
    interpreter.run(input, output);
    final embedding = output.first;
    if (embedding.length != faceEmbeddingLength) {
      throw StateError('Unexpected AuraFace output size: ${embedding.length}');
    }
    return l2Normalize(embedding);
  } finally {
    interpreter.close();
  }
}
