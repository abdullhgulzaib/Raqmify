import 'dart:io';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Metadata for a PDF saved to the device.
class SavedFile {
  final String openPath;
  final String? contentUri;
  final String displayName;
  final bool savedInPublicDownloads;

  const SavedFile({
    required this.openPath,
    required this.displayName,
    this.contentUri,
    this.savedInPublicDownloads = true,
  });
}

/// Saves generated PDFs to the public Android Downloads folder (via MediaStore on
/// Android 10+ without storage permissions, falling back to app external files on
/// Android 9 and below) and opens saved PDFs via [OpenFilex].
class DownloadService {
  static final DownloadService _instance = DownloadService._internal();
  factory DownloadService() => _instance;
  DownloadService._internal();

  /// Builds a clean statement file name such as `Raqmify_Statement_December_2026.pdf`.
  static String buildStatementFileName(String periodName) {
    final sanitized = periodName
        .trim()
        .replaceAll(RegExp(r'[/\\:*?"<>|]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
    final safePeriod = sanitized.isEmpty ? 'Statement' : sanitized;
    return 'Raqmify_Statement_$safePeriod.pdf';
  }

  /// Writes [bytes] as [fileName] into Downloads (Android 10+ MediaStore) and keeps
  /// an openable local copy so [openPdf] works reliably from snackbar and notification taps.
  Future<SavedFile?> savePdf(Uint8List bytes, String fileName) async {
    if (kIsWeb || bytes.isEmpty) return null;

    final normalizedName =
        fileName.toLowerCase().endsWith('.pdf') ? fileName : '$fileName.pdf';
    final baseName = normalizedName.substring(0, normalizedName.length - 4);

    String? publicUri;
    bool inPublicDownloads = false;

    // 1. Write to public Downloads via MediaStore (Android 10+ requires no storage permission)
    try {
      final result = await FileSaver.instance.saveToDownloads(
        name: baseName,
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
      if (result != null && result.isNotEmpty) {
        publicUri = result;
        inPublicDownloads = true;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[DownloadService.savePdf] MediaStore save fallback: $e');
      }
    }

    // 2. Write an openable copy in app-scoped external downloads / documents directory.
    //    Acts as the Android 9- fallback and ensures open_filex always has a readable File path.
    String? localPath;
    try {
      Directory? targetDir;
      if (Platform.isAndroid) {
        final extDirs = await getExternalStorageDirectories(
          type: StorageDirectory.downloads,
        );
        if (extDirs != null && extDirs.isNotEmpty) {
          targetDir = extDirs.first;
        }
      }
      targetDir ??= await getApplicationDocumentsDirectory();
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      final file = await _uniqueLocalFile(targetDir, baseName, '.pdf');
      await file.writeAsBytes(bytes, flush: true);
      localPath = file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[DownloadService.savePdf] Local copy error: $e');
      }
    }

    final openPath = localPath ?? publicUri;
    if (openPath == null || openPath.isEmpty) return null;

    return SavedFile(
      openPath: openPath,
      contentUri: publicUri,
      displayName: normalizedName,
      savedInPublicDownloads: inPublicDownloads,
    );
  }

  Future<File> _uniqueLocalFile(Directory dir, String baseName, String ext) async {
    var candidate = File('${dir.path}${Platform.pathSeparator}$baseName$ext');
    var counter = 1;
    while (await candidate.exists()) {
      candidate = File('${dir.path}${Platform.pathSeparator}$baseName($counter)$ext');
      counter++;
    }
    return candidate;
  }

  Future<bool> openPdf(String path) async {
    if (path.isEmpty) return false;
    try {
      final result = await OpenFilex.open(path, type: 'application/pdf');
      return result.type == ResultType.done;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[DownloadService.openPdf] $e');
      }
      return false;
    }
  }
}
