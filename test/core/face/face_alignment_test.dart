import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatewan/core/face/face_alignment.dart';
import 'package:image/image.dart' as img;

void main() {
  group('face alignment', () {
    test('similarity transform maps template to itself', () {
      final transform = estimateSimilarityTransform(
        arcFaceTemplate,
        arcFaceTemplate,
      );
      expect(transform, isNotNull);
      expect(transform!.a, closeTo(1, 1e-6));
      expect(transform.b, closeTo(0, 1e-6));
      expect(transform.tx, closeTo(0, 1e-6));
      expect(transform.ty, closeTo(0, 1e-6));
      final p = FacePoint(10, 20);
      final q = transform.apply(p);
      expect(q.x, closeTo(10, 1e-6));
      expect(q.y, closeTo(20, 1e-6));
      final back = transform.invert(q);
      expect(back.x, closeTo(10, 1e-6));
      expect(back.y, closeTo(20, 1e-6));
    });

    test('alignment returns normalized 112x112x3 input', () {
      final image = img.Image(width: 240, height: 240);
      img.fill(image, color: img.ColorRgb8(120, 130, 140));
      final landmarks = arcFaceTemplate
          .map((p) => FacePoint(p.x + 20, p.y + 30))
          .toList();
      final input = alignFaceToInput(image, landmarks);
      expect(input.length, faceInputSize * faceInputSize * 3);
      // Solid image: normalized values stay inside [-1, 1] and match the color.
      expect(input[0], closeTo((120 - 127.5) / 127.5, 0.02));
      expect(input[1], closeTo((130 - 127.5) / 127.5, 0.02));
      expect(input[2], closeTo((140 - 127.5) / 127.5, 0.02));
    });

    test('rejects a wrong number of landmarks', () {
      final image = img.Image(width: 10, height: 10);
      expect(
        () => alignFaceToInput(image, const [FacePoint(1, 1)]),
        throwsArgumentError,
      );
    });

    test('cosine similarity and L2 normalization', () {
      final a = l2Normalize([3, 4]);
      expect(a[0], closeTo(0.6, 1e-6));
      expect(a[1], closeTo(0.8, 1e-6));
      expect(cosineSimilarity(a, a), closeTo(1, 1e-6));
      expect(cosineSimilarity([1, 0], [0, 1]), closeTo(0, 1e-6));
      expect(cosineSimilarity([1, 0], [-1, 0]), closeTo(-1, 1e-6));
      expect(l2Normalize(Float32List.fromList([0, 0])), [0.0, 0.0]);
    });
  });
}
