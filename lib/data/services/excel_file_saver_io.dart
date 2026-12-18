import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<String> saveAndShareExcelFileImpl({
  required Uint8List bytes,
  required String fileName,
  required String shareText,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final filePath = p.join(dir.path, fileName);
  final file = File(filePath);
  await file.writeAsBytes(bytes, flush: true);

  await Share.shareXFiles(
    [
      XFile(
        filePath,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        name: fileName,
      ),
    ],
    text: shareText,
    subject: 'Laporan Keuangan OneWallet',
  );
  return filePath;
}
