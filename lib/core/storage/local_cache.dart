import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Lightweight file-backed JSON cache stored inside the app-private support directory.
/// Used for stale-while-revalidate startup so screens render immediately on weak networks.
class LocalCache {
  LocalCache._();

  @visibleForTesting
  static Future<Directory> Function()? directoryOverride;

  static Future<Directory> _getDir() {
    final override = directoryOverride;
    if (override != null) return override();
    return getApplicationSupportDirectory();
  }

  static String _sanitize(String raw) =>
      raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  static Future<File> _cacheFile(String userId, String key) async {
    final dir = await _getDir();
    final safeUser = _sanitize(userId);
    final safeKey = _sanitize(key);
    return File('${dir.path}${Platform.pathSeparator}cache_${safeUser}_$safeKey.json');
  }

  /// Reads `{ "savedAt": <ISO>, "data": <json> }`, or returns null on miss/error.
  static Future<Map<String, dynamic>?> read(String userId, String key) async {
    if (userId.trim().isEmpty || key.trim().isEmpty) return null;
    try {
      final file = await _cacheFile(userId, key);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      if (content.isEmpty) return null;
      final decoded = jsonDecode(content);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  /// Writes `{ "savedAt": <ISO>, "data": data }` atomically enough for app cache; ignores errors.
  static Future<void> write(String userId, String key, dynamic data) async {
    if (userId.trim().isEmpty || key.trim().isEmpty) return;
    try {
      final file = await _cacheFile(userId, key);
      if (!await file.parent.exists()) {
        await file.parent.create(recursive: true);
      }
      final payload = <String, dynamic>{
        'savedAt': DateTime.now().toIso8601String(),
        'data': data,
      };
      await file.writeAsString(jsonEncode(payload));
    } catch (_) {}
  }

  /// Deletes all cached files belonging to [userId].
  static Future<void> clearUser(String userId) async {
    if (userId.trim().isEmpty) return;
    try {
      final dir = await _getDir();
      if (!await dir.exists()) return;
      final prefix = 'cache_${_sanitize(userId)}_';
      await for (final entity in dir.list()) {
        if (entity is File) {
          final name = entity.path.split(Platform.pathSeparator).last;
          if (name.startsWith(prefix) && name.endsWith('.json')) {
            await entity.delete();
          }
        }
      }
    } catch (_) {}
  }
}
