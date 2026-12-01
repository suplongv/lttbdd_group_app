import 'dart:io';

Future<String?> saveExportedFile({
  required String fileName,
  required List<int> bytes,
  required String mimeType,
}) async {
  final dir = Directory.systemTemp;
  final separator = Platform.pathSeparator;
  final file = File('${dir.path}$separator$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
