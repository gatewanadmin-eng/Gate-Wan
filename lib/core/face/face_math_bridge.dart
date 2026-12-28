import 'dart:typed_data';

import 'package:gatewan/core/face/face_alignment.dart' as dart;
import 'package:gatewan/core/face/face_verification.dart';
import 'package:gatewan/src/rust/api/face.dart' as rust;
import 'package:gatewan/src/rust/frb_generated.dart';

/// Whether the Rust native library has been initialised.
bool _rustReady = false;

/// Mark the Rust bridge as available. Call after [RustLib.init] succeeds.
void markRustReady() => _rustReady = true;

/// Mark the Rust bridge as unavailable (tests / init failure).
void markRustUnavailable() => _rustReady = false;

bool get rustFaceMathAvailable => _rustReady;

/// Face math operations that prefer Rust and fall back to Dart.
class FaceMathBridge {
  const FaceMathBridge();

  double cosineSimilarity(List<double> a, List<double> b) {
    if (_rustReady) {
      try {
        return rust.cosineSimilarity(a: a, b: b);
      } catch (_) {
        // Fall through to Dart.
      }
    }
    return dart.cosineSimilarity(a, b);
  }

  Float32List l2Normalize(List<double> values) {
    if (_rustReady) {
      try {
        return rust.l2Normalize(values: values);
      } catch (_) {
        // Fall through to Dart.
      }
    }
    return dart.l2Normalize(values);
  }

  FaceMatchOutcome decideFaceMatch({
    required double score,
    required double matchThreshold,
    required double reviewMargin,
  }) {
    if (_rustReady) {
      try {
        final r = rust.decideFaceMatch(
          score: score,
          matchThreshold: matchThreshold,
          reviewMargin: reviewMargin,
        );
        // Rust enum order: match, review, noMatch.
        switch (r.index) {
          case 0:
            return FaceMatchOutcome.match;
          case 1:
            return FaceMatchOutcome.review;
          default:
            return FaceMatchOutcome.noMatch;
        }
      } catch (_) {
        // Fall through to Dart.
      }
    }
    if (score >= matchThreshold) return FaceMatchOutcome.match;
    if (score >= matchThreshold - reviewMargin) {
      return FaceMatchOutcome.review;
    }
    return FaceMatchOutcome.noMatch;
  }

  dart.SimilarityTransform? estimateSimilarityTransform(
    List<dart.FacePoint> source,
    List<dart.FacePoint> destination,
  ) {
    if (_rustReady) {
      try {
        final src = source
            .map((p) => rust.FacePoint(x: p.x, y: p.y))
            .toList();
        final dst = destination
            .map((p) => rust.FacePoint(x: p.x, y: p.y))
            .toList();
        final r = rust.estimateSimilarityTransform(source: src, destination: dst);
        if (r == null) return null;
        return dart.SimilarityTransform(r.a, r.b, r.tx, r.ty);
      } catch (_) {
        // Fall through to Dart.
      }
    }
    return dart.estimateSimilarityTransform(source, destination);
  }
}
