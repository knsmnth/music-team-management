import 'dart:io';
import 'package:flutter/material.dart';

/// Loads a local file [ImageProvider] on native platforms if the file exists.
ImageProvider? getLocalFileImageProvider(String cleanUrl) {
  try {
    final filePath =
        cleanUrl.startsWith('file://') ? cleanUrl.replaceFirst('file://', '') : cleanUrl;
    final file = File(filePath);
    if (file.existsSync()) {
      return FileImage(file);
    }
  } catch (_) {}
  return null;
}
