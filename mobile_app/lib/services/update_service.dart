import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class AppUpdateInfo {
  final String version;
  final String downloadUrl;
  final String releaseNotes;
  final int fileSizeBytes;

  const AppUpdateInfo({
    required this.version,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.fileSizeBytes,
  });

  String get formattedSize {
    if (fileSizeBytes <= 0) return '';
    final mb = fileSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} مگابایت';
  }
}

class UpdateService {
  static const String _latestReleaseApi =
      'https://api.github.com/repos/softmasterr/Barati-Swimming/releases/latest';

  /// Compares two semantic version strings (e.g. "1.2.3" > "1.2.2").
  static bool isNewerVersion(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = lParts.length > cParts.length ? lParts.length : cParts.length;
    for (int i = 0; i < maxLen; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  /// Checks GitHub Releases for a newer APK version. Returns null if up-to-date or offline.
  static Future<AppUpdateInfo?> checkForUpdate(String currentVersion) async {
    try {
      final response = await http
          .get(
            Uri.parse(_latestReleaseApi),
            headers: {'Accept': 'application/vnd.github.v3+json'},
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final rawTag = (data['tag_name'] as String? ?? '').trim();
      final cleanVersion = rawTag
          .replaceFirst(RegExp(r'^v'), '')
          .replaceAll('-release', '')
          .trim();

      if (cleanVersion.isEmpty || !isNewerVersion(cleanVersion, currentVersion)) {
        return null;
      }

      final assets = data['assets'] as List<dynamic>? ?? [];
      String? apkUrl;
      int apkSize = 0;
      for (final asset in assets) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = asset['browser_download_url'] as String?;
          apkSize = (asset['size'] as int?) ?? 0;
          break;
        }
      }

      if (apkUrl == null || apkUrl.isEmpty) return null;

      return AppUpdateInfo(
        version: cleanVersion,
        downloadUrl: apkUrl,
        releaseNotes: (data['body'] as String? ?? '').trim(),
        fileSizeBytes: apkSize,
      );
    } catch (_) {
      return null;
    }
  }

  /// Downloads the APK with progress callback and launches Android Package Installer.
  static Future<void> downloadAndInstall({
    required String url,
    required void Function(double progress) onProgress,
    required void Function(String error) onError,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final streamedResponse = await client.send(request).timeout(const Duration(seconds: 30));

      if (streamedResponse.statusCode != 200) {
        onError('خطا در دریافت فایل از سرور (کد ${streamedResponse.statusCode})');
        return;
      }

      final totalBytes = streamedResponse.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/barati-swimming-update.apk';
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }

      final sink = file.openWrite();
      int receivedBytes = 0;

      await for (final chunk in streamedResponse.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0) {
          onProgress((receivedBytes / totalBytes).clamp(0.0, 1.0));
        }
      }

      await sink.flush();
      await sink.close();

      final result = await OpenFilex.open(
        filePath,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        onError('امکان باز کردن خودکار نصاب وجود ندارد: ${result.message}');
      }
    } catch (e) {
      onError('خطا در دانلود به‌روزرسانی: $e');
    } finally {
      client.close();
    }
  }
}
