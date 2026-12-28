import 'dart:io';
import 'dart:typed_data';

import 'package:gatewan/core/face/face_alignment.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

class FaceDetectionException implements Exception {
  const FaceDetectionException(this.code);
  final String code;
  @override
  String toString() => 'FaceDetectionException($code)';
}

/// One face with its five landmarks in image pixel coordinates.
class DetectedFace {
  const DetectedFace({required this.landmarks, required this.area});
  final List<FacePoint> landmarks;
  final double area;
}

/// Finds the largest face in an upright JPEG image.
abstract interface class FaceDetectorPort {
  Future<DetectedFace?> detectLargestFace(String imagePath);
}

/// Google ML Kit face detector. Runs on the device and needs no network.
class MlKitFaceDetectorPort implements FaceDetectorPort {
  MlKitFaceDetectorPort();

  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableClassification: false,
      enableLandmarks: true,
      enableContours: false,
      enableTracking: false,
      minFaceSize: 0.08,
    ),
  );

  @override
  Future<DetectedFace?> detectLargestFace(String imagePath) async {
    final faces = await _detector.processImage(
      InputImage.fromFilePath(imagePath),
    );
    DetectedFace? best;
    for (final face in faces) {
      final box = face.boundingBox;
      final leftEye = face.landmarks[FaceLandmarkType.leftEye]?.position;
      final rightEye = face.landmarks[FaceLandmarkType.rightEye]?.position;
      final nose = face.landmarks[FaceLandmarkType.noseBase]?.position;
      final mouthLeft = face.landmarks[FaceLandmarkType.leftMouth]?.position;
      final mouthRight = face.landmarks[FaceLandmarkType.rightMouth]?.position;
      if (leftEye == null ||
          rightEye == null ||
          nose == null ||
          mouthLeft == null ||
          mouthRight == null) {
        continue;
      }
      // ML Kit names landmarks from the subject's view; the ArcFace template
      // expects the image-left eye first, so order points by image x.
      final eyes = [leftEye, rightEye]..sort((a, b) => a.x.compareTo(b.x));
      final mouths = [mouthLeft, mouthRight]
        ..sort((a, b) => a.x.compareTo(b.x));
      final landmarks = [
        FacePoint(eyes[0].x.toDouble(), eyes[0].y.toDouble()),
        FacePoint(eyes[1].x.toDouble(), eyes[1].y.toDouble()),
        FacePoint(nose.x.toDouble(), nose.y.toDouble()),
        FacePoint(mouths[0].x.toDouble(), mouths[0].y.toDouble()),
        FacePoint(mouths[1].x.toDouble(), mouths[1].y.toDouble()),
      ];
      final area = box.width * box.height;
      if (best == null || area > best.area) {
        best = DetectedFace(landmarks: landmarks, area: area.toDouble());
      }
    }
    return best;
  }

  Future<void> close() => _detector.close();
}

/// Decodes image bytes, removes EXIF rotation and writes an upright JPEG.
/// Returns the path and the decoded upright image.
Future<(String, img.Image)> prepareUprightJpeg(
  Uint8List bytes, {
  required String tempDirectory,
  required String prefix,
}) async {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FaceDetectionException('decode');
  }
  final upright = img.bakeOrientation(decoded);
  final dir = Directory(tempDirectory);
  if (!dir.existsSync()) dir.createSync(recursive: true);
  final path = p.join(
    tempDirectory,
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );
  final jpeg = img.encodeJpg(upright, quality: 92);
  await File(path).writeAsBytes(jpeg, flush: true);
  return (path, upright);
}
