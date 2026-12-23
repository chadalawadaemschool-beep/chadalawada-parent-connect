import 'package:flutter/material.dart';

import '../config/school_config.dart';
import '../services/firebase_bootstrap_service.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';

/// Transparent banner shown whenever the app is running in local Setup/Demo
/// mode (Firebase credentials not configured yet).
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (FirebaseBootstrapService.isConfigured) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: AppTheme.warningSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppTheme.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              compact
                  ? 'Local Setup / Demo Mode — Firebase not configured yet.'
                  : 'Local Setup / Demo Mode: Firebase credentials are not configured yet. '
                      'Data is saved on this device only (no fake backend statuses). '
                      'Demo OTP: ${SchoolConfig.demoOtpCode}.',
              style: const TextStyle(
                fontSize: 12.2,
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.softBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 17, color: AppTheme.navy),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value.trim().isEmpty ? 'Not Specified' : value,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows outcome after attempting to launch WhatsApp, with explicit reminder
/// that parents must press Send inside WhatsApp and a Copy Message fallback
/// so entered information is never lost.
Future<void> showWhatsAppOutcomeDialog(
  BuildContext context, {
  required WhatsAppLaunchResult result,
  required String formattedMessage,
  required String title,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(
            result.isSuccess
                ? Icons.check_circle_rounded
                : Icons.warning_amber_rounded,
            color: result.isSuccess ? AppTheme.success : AppTheme.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result.message,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.softBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.touch_app_rounded, size: 17, color: AppTheme.navy),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Reminder: WhatsApp cannot send automatically. Please tap the Send button inside WhatsApp to deliver your application to ${SchoolConfig.officialWhatsAppDisplay}.',
                    style: TextStyle(
                      fontSize: 12.2,
                      color: AppTheme.navy,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            await WhatsAppService.copyMessage(formattedMessage);
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Message copied to clipboard.')),
              );
            }
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy Message'),
        ),
        if (!result.isSuccess)
          TextButton.icon(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await WhatsAppService.openWhatsAppWithMessage(formattedMessage);
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry WhatsApp'),
          ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(96, 42)),
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}
