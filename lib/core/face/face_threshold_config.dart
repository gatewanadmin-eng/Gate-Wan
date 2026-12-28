import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:gatewan/core/face/face_verification.dart';

/// Loads the calibrated face-match thresholds from `assets/face_thresholds.json`.
///
/// Returns the provisional defaults when the asset is missing or invalid, so
/// the app keeps working before calibration data is available.
Future<({double matchThreshold, double reviewMargin})> loadFaceThresholds() async {
  try {
    final raw = await rootBundle.loadString('assets/face_thresholds.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final match = (json['matchThreshold'] as num?)?.toDouble() ??
        FaceVerificationService.defaultMatchThreshold;
    final margin = (json['reviewMargin'] as num?)?.toDouble() ??
        FaceVerificationService.defaultReviewMargin;
    return (matchThreshold: match, reviewMargin: margin);
  } catch (_) {
    return (
      matchThreshold: FaceVerificationService.defaultMatchThreshold,
      reviewMargin: FaceVerificationService.defaultReviewMargin,
    );
  }
}
