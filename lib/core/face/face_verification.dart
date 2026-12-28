import 'dart:io';
import 'dart:typed_data';

import 'package:gatewan/core/face/auraface_embedding.dart';
import 'package:gatewan/core/face/face_alignment.dart';
import 'package:gatewan/core/face/face_detector_port.dart';

enum FaceMatchOutcome { match, review, noMatch, noFaceLive, noFaceDocument }

class FaceVerificationResult {
  const FaceVerificationResult({required this.outcome, this.score});

  final FaceMatchOutcome outcome;

  /// Cosine similarity between the two 512-d embeddings, when computed.
  final double? score;

  bool get matched => outcome == FaceMatchOutcome.match;
}

class FaceVerificationException implements Exception {
  const FaceVerificationException(this.code);
  final String code;
  @override
  String toString() => 'FaceVerificationException($code)';
}

/// Compares the face on the ID document image with the live face image.
///
/// Both images are aligned with the five-point ArcFace template and embedded
/// with the quantized `auraface_float16.tflite` model. The comparison is a
/// cosine similarity of the two 512-d vectors. Liveness is checked separately
/// before this service is called.
class FaceVerificationService {
  FaceVerificationService({
    required this.modelPath,
    required this.tempDirectory,
    FaceDetectorPort? detector,
    this.threads = 4,
  }) : detector = detector ?? MlKitFaceDetectorPort();

  final String modelPath;
  final String tempDirectory;
  final FaceDetectorPort detector;
  final int threads;

  /// Provisional thresholds. The prompt requires calibration with valid test
  /// data before release; values near the boundary go to human review instead
  /// of an automatic reject.
  static const double matchThreshold = 0.45;
  static const double reviewMargin = 0.05;

  static FaceMatchOutcome classifyScore(double score) {
    if (score >= matchThreshold) return FaceMatchOutcome.match;
    if (score >= matchThreshold - reviewMargin) return FaceMatchOutcome.review;
    return FaceMatchOutcome.noMatch;
  }

  Future<FaceVerificationResult> verify({
    required Uint8List liveImageBytes,
    required Uint8List documentImageBytes,
  }) async {
    final files = <String>[];
    try {
      final (livePath, liveImage) = await prepareUprightJpeg(
        liveImageBytes,
        tempDirectory: tempDirectory,
        prefix: 'live',
      );
      files.add(livePath);
      final (docPath, docImage) = await prepareUprightJpeg(
        documentImageBytes,
        tempDirectory: tempDirectory,
        prefix: 'doc',
      );
      files.add(docPath);

      final liveFace = await detector.detectLargestFace(livePath);
      if (liveFace == null) {
        return const FaceVerificationResult(
          outcome: FaceMatchOutcome.noFaceLive,
        );
      }
      final docFace = await detector.detectLargestFace(docPath);
      if (docFace == null) {
        return const FaceVerificationResult(
          outcome: FaceMatchOutcome.noFaceDocument,
        );
      }

      final liveInput = alignFaceToInput(liveImage, liveFace.landmarks);
      final docInput = alignFaceToInput(docImage, docFace.landmarks);
      if (!File(modelPath).existsSync()) {
        throw const FaceVerificationException('model_missing');
      }
      final liveEmbedding = await computeAuraFaceEmbedding(
        modelPath: modelPath,
        alignedInput: liveInput,
        threads: threads,
      );
      final docEmbedding = await computeAuraFaceEmbedding(
        modelPath: modelPath,
        alignedInput: docInput,
        threads: threads,
      );
      final score = cosineSimilarity(liveEmbedding, docEmbedding);
      return FaceVerificationResult(
        outcome: classifyScore(score),
        score: score,
      );
    } finally {
      for (final path in files) {
        try {
          final file = File(path);
          if (file.existsSync()) file.deleteSync();
        } catch (_) {
          // Temp cleanup is best-effort.
        }
      }
    }
  }

  Future<void> dispose() async {
    final d = detector;
    if (d is MlKitFaceDetectorPort) {
      await d.close();
    }
  }
}
