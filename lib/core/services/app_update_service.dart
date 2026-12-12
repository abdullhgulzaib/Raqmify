import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Current app semantic version (keep in sync with pubspec.yaml `version:`).
const String kCurrentAppVersion = '1.2.1';

const String _kLatestReleaseApiUrl =
    'https://api.github.com/repos/abdullhgulzaib/Raqmify/releases/latest';
const String _kDefaultApkDownloadUrl =
    'https://github.com/abdullhgulzaib/Raqmify/releases/latest/download/Raqmify.apk';
const String _kDismissedVersionPrefKey = 'dismissed_update_version';

class AppUpdateInfo {
  final String latestVersion;
  final String currentVersion;
  final String downloadUrl;
  final String releaseNotes;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.downloadUrl,
    required this.releaseNotes,
  });
}

/// Checks GitHub Releases for a newer signed APK version of Raqmify.
class AppUpdateService {
  static final AppUpdateService _instance = AppUpdateService._internal();
  factory AppUpdateService() => _instance;
  AppUpdateService._internal();

  bool _checkedThisSession = false;

  /// Normalizes tags like `v1.2.0`, `V1.2.0+3`, or `1.2.0-beta` -> `[1, 2, 0]`.
  static List<int> parseSemver(String raw) {
    final cleaned = raw
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split(RegExp(r'[-+]'))
        .first;
    final parts = cleaned.split('.');
    final nums = <int>[];
    for (var i = 0; i < 3; i++) {
      nums.add(i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0);
    }
    return nums;
  }

  /// Returns true strictly when [latest] is newer than [current].
  static bool isNewerVersion(String latest, String current) {
    final l = parseSemver(latest);
    final c = parseSemver(current);
    for (var i = 0; i < 3; i++) {
      if (l[i] > c[i]) return true;
      if (l[i] < c[i]) return false;
    }
    return false;
  }

  /// Checks GitHub Releases for an update.
  /// When [ignoreDismissed] is false (automatic startup check), runs at most once
  /// per session and skips versions the user already dismissed.
  Future<AppUpdateInfo?> checkForUpdate({
    bool ignoreDismissed = false,
    String currentVersion = kCurrentAppVersion,
  }) async {
    if (!ignoreDismissed && _checkedThisSession) return null;
    if (!ignoreDismissed) _checkedThisSession = true;

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'Raqmify-Android',
          },
        ),
      );

      final response = await dio.get<Map<String, dynamic>>(_kLatestReleaseApiUrl);
      final data = response.data;
      if (data == null) return null;

      final tagName = (data['tag_name'] ?? '').toString().trim();
      if (tagName.isEmpty) return null;

      final normalizedLatest = tagName.replaceFirst(RegExp(r'^[vV]'), '');
      if (!isNewerVersion(normalizedLatest, currentVersion)) {
        return null;
      }

      if (!ignoreDismissed) {
        final prefs = await SharedPreferences.getInstance();
        final dismissed = prefs.getString(_kDismissedVersionPrefKey);
        if (dismissed == normalizedLatest) {
          return null;
        }
      }

      String downloadUrl = _kDefaultApkDownloadUrl;
      final assets = data['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map) {
            final name = (asset['name'] ?? '').toString().toLowerCase();
            final url = (asset['browser_download_url'] ?? '').toString();
            if (name.endsWith('.apk') && url.isNotEmpty) {
              downloadUrl = url;
              break;
            }
          }
        }
      }

      final notes = (data['body'] ?? '').toString().trim();

      return AppUpdateInfo(
        latestVersion: normalizedLatest,
        currentVersion: currentVersion,
        downloadUrl: downloadUrl,
        releaseNotes: notes,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AppUpdateService.checkForUpdate] $e');
      }
      return null;
    }
  }

  Future<void> dismissVersion(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDismissedVersionPrefKey, version);
  }

  Future<bool> launchDownload(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
