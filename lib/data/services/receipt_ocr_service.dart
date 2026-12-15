import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class ReceiptOcrService {
  ReceiptOcrService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<String?> scanReceipt({required ImageSource source}) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Scan struk ML Kit on-device aktif di APK Android. Di preview web, ketik atau pakai contoh struk @indo.',
      );
    }

    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 92,
      maxWidth: 2048,
    );
    if (picked == null) return null;

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognized = await recognizer.processImage(inputImage);

      final lines = <({double y, double x, String text})>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          lines.add((
            y: line.boundingBox.top,
            x: line.boundingBox.left,
            text: line.text.trim(),
          ));
        }
      }

      if (lines.isEmpty) {
        return recognized.text.trim();
      }

      lines.sort((a, b) {
        if ((a.y - b.y).abs() < 18) {
          return a.x.compareTo(b.x);
        }
        return a.y.compareTo(b.y);
      });

      final mergedRows = <String>[];
      double? currentY;
      final buffer = <String>[];

      for (final item in lines) {
        if (currentY == null || (item.y - currentY).abs() < 18) {
          currentY ??= item.y;
          buffer.add(item.text);
        } else {
          mergedRows.add(buffer.join(' '));
          buffer
            ..clear()
            ..add(item.text);
          currentY = item.y;
        }
      }
      if (buffer.isNotEmpty) {
        mergedRows.add(buffer.join(' '));
      }

      return mergedRows.join('\n');
    } finally {
      await recognizer.close();
    }
  }
}
