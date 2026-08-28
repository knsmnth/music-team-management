import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

/// Helper to safely obtain an ImageProvider for any avatar URL format:
/// - HTTPS/HTTP remote web URLs
/// - Base64 data URLs (data:image/jpeg;base64,...)
/// - Local filesystem paths (/data/user/0/... or file:///...)
ImageProvider? getAvatarImageProvider(String? avatarUrl) {
  if (avatarUrl == null || avatarUrl.trim().isEmpty) return null;
  final cleanUrl = avatarUrl.trim();

  if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
    return NetworkImage(cleanUrl);
  }

  if (cleanUrl.startsWith('data:image')) {
    try {
      final base64Str = cleanUrl.contains(',') ? cleanUrl.split(',').last : cleanUrl;
      return MemoryImage(base64Decode(base64Str));
    } catch (_) {
      return null;
    }
  }

  try {
    final filePath = cleanUrl.startsWith('file://') ? cleanUrl.replaceFirst('file://', '') : cleanUrl;
    final file = File(filePath);
    if (file.existsSync()) {
      return FileImage(file);
    }
  } catch (_) {}

  return null;
}
