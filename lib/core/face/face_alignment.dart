import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Edge length of the AuraFace / ArcFace input image.
const int faceInputSize = 112;

/// Number of values in one embedding (ResNet-100 / ArcFace output).
const int faceEmbeddingLength = 512;

class FacePoint {
  const FacePoint(this.x, this.y);

  final double x;
  final double y;
}

/// Five-point ArcFace reference template for a 112x112 aligned face:
/// left eye, right eye, nose tip, left mouth corner, right mouth corner.
const List<FacePoint> arcFaceTemplate = [
  FacePoint(38.2946, 51.6963),
  FacePoint(73.5318, 51.5014),
  FacePoint(56.0252, 71.7366),
  FacePoint(41.5493, 92.3655),
  FacePoint(70.7299, 92.2041),
];

/// Order used to read the five landmarks from any detector.
enum FaceLandmarkIndex {
  leftEye(0),
  rightEye(1),
  noseTip(2),
  leftMouth(3),
  rightMouth(4);

  const FaceLandmarkIndex(this.templateIndex);
  final int templateIndex;
}

/// Similarity transform `x' = a*x - b*y + tx`, `y' = b*x + a*y + ty`.
class SimilarityTransform {
  const SimilarityTransform(this.a, this.b, this.tx, this.ty);

  final double a;
  final double b;
  final double tx;
  final double ty;

  FacePoint apply(FacePoint p) =>
      FacePoint(a * p.x - b * p.y + tx, b * p.x + a * p.y + ty);

  /// Maps a point in the destination (aligned) space back to the source.
  FacePoint invert(FacePoint p) {
    final det = a * a + b * b;
    if (det < 1e-12) return const FacePoint(0, 0);
    final dx = p.x - tx;
    final dy = p.y - ty;
    return FacePoint((a * dx + b * dy) / det, (-b * dx + a * dy) / det);
  }
}

/// Least-squares similarity transform from [source] to [destination].
/// Returns null when the source points are degenerate.
SimilarityTransform? estimateSimilarityTransform(
  List<FacePoint> source,
  List<FacePoint> destination,
) {
  if (source.length != destination.length || source.length < 2) return null;
  final n = source.length;
  var smx = 0.0, smy = 0.0, dmx = 0.0, dmy = 0.0;
  for (var i = 0; i < n; i++) {
    smx += source[i].x;
    smy += source[i].y;
    dmx += destination[i].x;
    dmy += destination[i].y;
  }
  smx /= n;
  smy /= n;
  dmx /= n;
  dmy /= n;

  var numA = 0.0, numB = 0.0, den = 0.0;
  for (var i = 0; i < n; i++) {
    final sx = source[i].x - smx;
    final sy = source[i].y - smy;
    final dx = destination[i].x - dmx;
    final dy = destination[i].y - dmy;
    // conj(s) * d = (sx - i*sy) * (dx + i*dy)
    numA += sx * dx + sy * dy;
    numB += sx * dy - sy * dx;
    den += sx * sx + sy * sy;
  }
  if (den < 1e-9) return null;
  final a = numA / den;
  final b = numB / den;
  final tx = dmx - (a * smx - b * smy);
  final ty = dmy - (b * smx + a * smy);
  return SimilarityTransform(a, b, tx, ty);
}

/// Aligns a face with five landmarks and returns normalized RGB input values
/// for `auraface_float16.tflite`: 112x112x3, RGB, `(p - 127.5) / 127.5`.
Float32List alignFaceToInput(
  img.Image image,
  List<FacePoint> landmarks, {
  int size = faceInputSize,
}) {
  if (landmarks.length != 5) {
    throw ArgumentError.value(landmarks.length, 'landmarks', 'Need 5 points');
  }
  final transform = estimateSimilarityTransform(landmarks, arcFaceTemplate);
  if (transform == null) {
    throw StateError('Face landmarks are degenerate.');
  }
  final out = Float32List(size * size * 3);
  var index = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      // Template is 112x112; scale if a different size is requested.
      final target = FacePoint(
        (x + 0.5) * (112.0 / size) - 0.5,
        (y + 0.5) * (112.0 / size) - 0.5,
      );
      final source = transform.invert(target);
      final rgb = _sampleBilinear(image, source.x, source.y);
      out[index++] = (rgb.$1 - 127.5) / 127.5;
      out[index++] = (rgb.$2 - 127.5) / 127.5;
      out[index++] = (rgb.$3 - 127.5) / 127.5;
    }
  }
  return out;
}

(double, double, double) _sampleBilinear(img.Image image, double x, double y) {
  final maxX = image.width - 1;
  final maxY = image.height - 1;
  final cx = x.clamp(0.0, maxX.toDouble());
  final cy = y.clamp(0.0, maxY.toDouble());
  final x0 = cx.floor();
  final y0 = cy.floor();
  final x1 = math.min(x0 + 1, maxX);
  final y1 = math.min(y0 + 1, maxY);
  final fx = cx - x0;
  final fy = cy - y0;
  final p00 = image.getPixel(x0, y0);
  final p10 = image.getPixel(x1, y0);
  final p01 = image.getPixel(x0, y1);
  final p11 = image.getPixel(x1, y1);
  double mix(num a, num b, num c, num d) {
    final top = a * (1 - fx) + b * fx;
    final bottom = c * (1 - fx) + d * fx;
    return top * (1 - fy) + bottom * fy;
  }

  return (
    mix(p00.r, p10.r, p01.r, p11.r),
    mix(p00.g, p10.g, p01.g, p11.g),
    mix(p00.b, p10.b, p01.b, p11.b),
  );
}

/// Cosine similarity of two L2-normalized embeddings.
double cosineSimilarity(List<double> a, List<double> b) {
  if (a.length != b.length || a.isEmpty) {
    throw ArgumentError('Embedding length mismatch.');
  }
  var dot = 0.0;
  var na = 0.0;
  var nb = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  if (na <= 0 || nb <= 0) return 0;
  return dot / (math.sqrt(na) * math.sqrt(nb));
}

/// Returns a unit-length copy of [values].
Float32List l2Normalize(List<double> values) {
  var sum = 0.0;
  for (final v in values) {
    sum += v * v;
  }
  final norm = math.sqrt(sum);
  final out = Float32List(values.length);
  if (norm <= 1e-12) return out;
  for (var i = 0; i < values.length; i++) {
    out[i] = values[i] / norm;
  }
  return out;
}
