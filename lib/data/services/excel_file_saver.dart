import 'dart:typed_data';
import 'excel_file_saver_stub.dart'
    if (dart.library.io) 'excel_file_saver_io.dart'
    if (dart.library.js_interop) 'excel_file_saver_web.dart';

Future<String> saveAndShareExcelFile({
  required Uint8List bytes,
  required String fileName,
  required String shareText,
}) {
  return saveAndShareExcelFileImpl(
    bytes: bytes,
    fileName: fileName,
    shareText: shareText,
  );
}
