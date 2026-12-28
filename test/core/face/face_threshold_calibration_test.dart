import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/face/face_threshold_calibration.dart';

void main() {
  group('FaceThresholdCalibrator', () {
    test('throws on empty input', () {
      expect(
        () => const FaceThresholdCalibrator().calibrate(
          genuineScores: [],
          impostorScores: [0.1, 0.2],
        ),
        throwsArgumentError,
      );
      expect(
        () => const FaceThresholdCalibrator().calibrate(
          genuineScores: [0.8, 0.9],
          impostorScores: [],
        ),
        throwsArgumentError,
      );
    });

    test('separable distributions yield high threshold and low EER', () {
      final genuine = List.filled(50, 0.9);
      final impostor = List.filled(50, 0.1);
      final result = const FaceThresholdCalibrator().calibrate(
        genuineScores: genuine,
        impostorScores: impostor,
      );
      expect(result.matchThreshold, greaterThanOrEqualTo(0.5));
      expect(result.eer, lessThan(0.01));
      expect(result.farAtThreshold, lessThanOrEqualTo(0.001));
    });

    test('overlapping distributions raise EER', () {
      final genuine = [0.5, 0.55, 0.6, 0.65, 0.7];
      final impostor = [0.4, 0.45, 0.5, 0.55, 0.6];
      final result = const FaceThresholdCalibrator().calibrate(
        genuineScores: genuine,
        impostorScores: impostor,
      );
      expect(result.eer, greaterThan(0));
      expect(result.genuineCount, 5);
      expect(result.impostorCount, 5);
    });

    test('review margin is preserved', () {
      final result = const FaceThresholdCalibrator(reviewMargin: 0.07).calibrate(
        genuineScores: [0.9, 0.85],
        impostorScores: [0.1, 0.15],
      );
      expect(result.reviewMargin, 0.07);
    });

    test('target FAR threshold is more conservative than EER when needed', () {
      // Impostors clustered just below a high EER threshold.
      final genuine = List.filled(20, 0.85);
      final impostor = List.generate(1000, (i) => 0.4 + (i % 10) * 0.01);
      final result = const FaceThresholdCalibrator(targetFar: 0.001).calibrate(
        genuineScores: genuine,
        impostorScores: impostor,
      );
      expect(result.farAtThreshold, lessThanOrEqualTo(0.001 + 1e-9));
    });
  });
}
