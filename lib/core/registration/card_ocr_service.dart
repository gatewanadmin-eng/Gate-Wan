import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Reads all visible text from a card image. The caller turns the text into
/// digit candidates and lets the user choose (section 11 of the prompt).
abstract interface class CardTextRecognizer {
  Future<String> recognizeImage(
    Uint8List imageBytes, {
    required String tempDirectory,
  });
}

/// On-device ML Kit text recognition. ML Kit supports Latin script only here;
/// Persian and Arabic digits found in the returned text are normalized locally
/// by `extractCardCandidates`.
class MlKitCardTextRecognizer implements CardTextRecognizer {
  MlKitCardTextRecognizer()
    : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<String> recognizeImage(
    Uint8List imageBytes, {
    required String tempDirectory,
  }) async {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw StateError('decode');
    }
    final upright = img.bakeOrientation(decoded);
    final dir = Directory(tempDirectory);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final path = p.join(
      tempDirectory,
      'card_ocr_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    final file = File(path);
    try {
      await file.writeAsBytes(img.encodeJpg(upright, quality: 92), flush: true);
      final result = await _recognizer.processImage(
        InputImage.fromFilePath(path),
      );
      return result.text;
    } finally {
      try {
        if (file.existsSync()) file.deleteSync();
      } catch (_) {
        // Best-effort temp cleanup.
      }
    }
  }

  Future<void> close() => _recognizer.close();
}
