import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/update_service.dart';

class UpdateDialog extends StatefulWidget {
  final AppUpdateInfo updateInfo;

  const UpdateDialog({super.key, required this.updateInfo});

  static void show(BuildContext context, AppUpdateInfo updateInfo) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => UpdateDialog(updateInfo: updateInfo),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _errorMsg;

  Future<void> _startDownload() async {
    setState(() {
      _isDownloading = true;
      _progress = 0.0;
      _errorMsg = null;
    });

    await UpdateService.downloadAndInstall(
      url: widget.updateInfo.downloadUrl,
      onProgress: (p) {
        if (mounted) {
          setState(() => _progress = p);
        }
      },
      onError: (err) {
        if (mounted) {
          setState(() {
            _isDownloading = false;
            _errorMsg = err;
          });
        }
      },
    );

    if (mounted && _errorMsg == null) {
      setState(() => _isDownloading = false);
    }
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(widget.updateInfo.downloadUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_progress * 100).toInt();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0284C7).withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.system_update_rounded, color: Color(0xFF0284C7), size: 26),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('نسخه جدید منتشر شد!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(
                    'نسخه ${widget.updateInfo.version}${widget.updateInfo.formattedSize.isNotEmpty ? ' • ${widget.updateInfo.formattedSize}' : ''}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF0284C7), fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'نسخه جدید اپلیکیشن آکادمی شنای براتی آماده دانلود و نصب است. با به‌روزرسانی مستقیم، تمامی اطلاعات شما حفظ خواهند شد.',
              style: TextStyle(fontSize: 12, height: 1.6),
            ),
            if (_isDownloading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                backgroundColor: Colors.grey[200],
                color: const Color(0xFF0284C7),
                minHeight: 8,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  _progress > 0 ? 'در حال دانلود... $percent٪' : 'در حال اتصال به سرور...',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0284C7)),
                ),
              ),
            ],
            if (_errorMsg != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Text(
                  _errorMsg!,
                  style: TextStyle(color: Colors.red[800], fontSize: 11),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (!_isDownloading)
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('فعلاً نه', style: TextStyle(color: Colors.grey)),
            ),
          if (_errorMsg != null)
            OutlinedButton.icon(
              onPressed: _openInBrowser,
              icon: const Icon(Icons.open_in_browser_rounded, size: 16),
              label: const Text('دانلود با مرورگر', style: TextStyle(fontSize: 12)),
            ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: _isDownloading ? null : _startDownload,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _isDownloading ? 'لطفاً صبر کنید...' : 'به‌روزرسانی و نصب خودکار',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
