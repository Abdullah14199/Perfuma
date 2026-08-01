import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_colors.dart';
import '../../injection_container.dart';

class VersionInfo {
  final String currentVersion;
  final String latestVersion;
  final String updateUrl;
  final bool forceUpdate;
  final bool hasUpdate;

  const VersionInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.updateUrl,
    required this.forceUpdate,
    required this.hasUpdate,
  });
}

class VersionCheckService {
  /// Fetches version data from Firestore and compares with the installed version.
  /// Returns null if no update is available or on any error.
  static Future<VersionInfo?> check() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final current = info.version;
      
      print("current version: $current");

      final snapshot = await sl<FirebaseFirestore>()
          .collection('config')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      final data = snapshot.docs.first.data();

      final latest = (data['latestVersion'] as String?) ?? '';
      final updateUrl = (data['updateUrl'] as String?) ?? '';
      final forceUpdate = (data['forceUpdate'] as bool?) ?? true;
      final hasUpdate = _isNewer(latest, current);

      return VersionInfo(
        currentVersion: current,
        latestVersion: latest,
        updateUrl: updateUrl,
        forceUpdate: forceUpdate,
        hasUpdate: hasUpdate,
      );
    } catch (_) {
      return null;
    }
  }

  /// Shows the update dialog. Returns a Future that completes when the dialog
  /// is dismissed (only possible when forceUpdate is false).
  static Future<void> showDialog(BuildContext context, VersionInfo info) {
    return showAdaptiveDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: !info.forceUpdate,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  gradient: AppColors.goldGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.system_update,
                    color: AppColors.white, size: 18),
              ),
              const SizedBox(width: 12),
              const Text('Update Available'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A new version of Perfuma is available.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              _VersionRow(label: 'Current', version: info.currentVersion),
              const SizedBox(height: 4),
              _VersionRow(
                  label: 'Latest',
                  version: info.latestVersion,
                  highlight: true),
              if (info.forceUpdate) ...[
                const SizedBox(height: 12),
                Text(
                  'Please update to continue using the app.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ],
          ),
          actions: [
            if (!info.forceUpdate)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Later'),
              ),
            ElevatedButton(
              onPressed: () async {
                final uri = Uri.parse(info.updateUrl);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: const Text('Update Now'),
            ),
          ],
        ),
      ),
    );
  }

  static bool _isNewer(String latest, String current) {
    try {
      final l = latest.split('.').map(int.parse).toList();
      final c = current.split('.').map(int.parse).toList();
      for (int i = 0; i < 3; i++) {
        final lv = i < l.length ? l[i] : 0;
        final cv = i < c.length ? c[i] : 0;
        if (lv > cv) return true;
        if (lv < cv) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

class _VersionRow extends StatelessWidget {
  final String label;
  final String version;
  final bool highlight;

  const _VersionRow(
      {required this.label, required this.version, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textHint)),
        ),
        Text(
          'v$version',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color:
                    highlight ? AppColors.primary : AppColors.textPrimary,
              ),
        ),
      ],
    );
  }
}
