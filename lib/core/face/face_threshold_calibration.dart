import 'dart:math' as math;

/// Result of a threshold calibration run.
class FaceThresholdCalibration {
  const FaceThresholdCalibration({
    required this.matchThreshold,
    required this.reviewMargin,
    required this.eer,
    required this.farAtThreshold,
    required this.frrAtThreshold,
    required this.genuineCount,
    required this.impostorCount,
  });

  /// Cosine similarity at or above which a pair is an automatic match.
  final double matchThreshold;

  /// Band below [matchThreshold] that routes to human review instead of a hard
  /// reject. Keeps near-boundary decisions out of the automatic path.
  final double reviewMargin;

  /// Equal Error Rate achieved at [matchThreshold].
  final double eer;

  /// False Accept Rate at [matchThreshold].
  final double farAtThreshold;

  /// False Reject Rate at [matchThreshold].
  final double frrAtThreshold;

  final int genuineCount;
  final int impostorCount;
}

/// Calibrates the face-match threshold from two score distributions.
///
/// [genuineScores] are cosine similarities for same-person pairs.
/// [impostorScores] are cosine similarities for different-person pairs.
///
/// The match threshold is chosen to minimise |FAR - FRR| (Equal Error Rate).
/// [targetFar] (default 0.001 = 0.1 %) is used to compute a conservative
/// threshold that keeps false accepts below that rate; the final threshold is
/// the more conservative of the two. [reviewMargin] is the band below the
/// threshold that still routes to human review.
class FaceThresholdCalibrator {
  const FaceThresholdCalibrator({
    this.targetFar = 0.001,
    this.reviewMargin = 0.05,
    this.minThreshold = 0.2,
    this.maxThreshold = 0.9,
    this.steps = 701,
  });

  final double targetFar;
  final double reviewMargin;
  final double minThreshold;
  final double maxThreshold;
  final int steps;

  FaceThresholdCalibration calibrate({
    required List<double> genuineScores,
    required List<double> impostorScores,
  }) {
    if (genuineScores.isEmpty || impostorScores.isEmpty) {
      throw ArgumentError('Need both genuine and impostor scores.');
    }
    final step = (maxThreshold - minThreshold) / (steps - 1);

    // Separable data: midpoint of the gap between the highest impostor and
    // the lowest genuine score. This avoids pinning the threshold at the
    // minimum when every threshold in the gap gives EER = 0.
    final maxImpostor = impostorScores.reduce(math.max);
    final minGenuine = genuineScores.reduce(math.min);
    if (maxImpostor < minGenuine) {
      final mid = (maxImpostor + minGenuine) / 2;
      final chosen = mid.clamp(minThreshold, maxThreshold);
      return FaceThresholdCalibration(
        matchThreshold: chosen,
        reviewMargin: reviewMargin,
        eer: 0,
        farAtThreshold: 0,
        frrAtThreshold: 0,
        genuineCount: genuineScores.length,
        impostorCount: impostorScores.length,
      );
    }

    // EER: threshold that minimises |FAR - FRR|.
    double bestEerDiff = double.infinity;
    double eerThreshold = (minThreshold + maxThreshold) / 2;
    double eer = 0;

    // Target FAR: smallest threshold with FAR <= targetFar.
    double? targetFarThreshold;
    for (var i = 0; i < steps; i++) {
      final t = minThreshold + i * step;
      final far = _far(impostorScores, t);
      final frr = _frr(genuineScores, t);
      final diff = (far - frr).abs();
      if (diff < bestEerDiff) {
        bestEerDiff = diff;
        eerThreshold = t;
        eer = (far + frr) / 2;
      }
      if (targetFarThreshold == null && far <= targetFar) {
        targetFarThreshold = t;
      }
    }

    // Conservative: take the higher threshold.
    final chosen = math.max(eerThreshold, targetFarThreshold ?? eerThreshold);
    final finalFar = _far(impostorScores, chosen);
    final finalFrr = _frr(genuineScores, chosen);

    return FaceThresholdCalibration(
      matchThreshold: chosen,
      reviewMargin: reviewMargin,
      eer: eer,
      farAtThreshold: finalFar,
      frrAtThreshold: finalFrr,
      genuineCount: genuineScores.length,
      impostorCount: impostorScores.length,
    );
  }

  /// False Accept Rate: fraction of impostors scoring >= threshold.
  static double _far(List<double> impostorScores, double threshold) {
    if (impostorScores.isEmpty) return 0;
    var count = 0;
    for (final s in impostorScores) {
      if (s >= threshold) count++;
    }
    return count / impostorScores.length;
  }

  /// False Reject Rate: fraction of genuines scoring < threshold.
  static double _frr(List<double> genuineScores, double threshold) {
    if (genuineScores.isEmpty) return 0;
    var count = 0;
    for (final s in genuineScores) {
      if (s < threshold) count++;
    }
    return count / genuineScores.length;
  }
}
