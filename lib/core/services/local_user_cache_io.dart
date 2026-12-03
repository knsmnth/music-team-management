import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Reads a UTF-8 file from the application documents directory, or `null` if absent.
Future<String?> readAppDocFile(String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');
  if (await file.exists()) {
    return file.readAsString();
  }
  return null;
}

/// Writes UTF-8 content to a file inside the application documents directory.
Future<void> writeAppDocFile(String fileName, String content) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsString(content, flush: true);
}

/// Deletes a file from the application documents directory if it exists.
Future<void> deleteAppDocFile(String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$fileName');
  if (await file.exists()) {
    await file.delete();
  }
}

/// Checks whether a file at [path] exists on the local filesystem.
Future<bool> localFileExists(String path) async {
  try {
    return await File(path).exists();
  } catch (_) {
    return false;
  }
}
