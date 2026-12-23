import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/school_config.dart';

enum WhatsAppLaunchStatus {
  launchedApp,
  launchedBrowserFallback,
  failed,
}

class WhatsAppLaunchResult {
  const WhatsAppLaunchResult({
    required this.status,
    required this.url,
    required this.message,
  });

  final WhatsAppLaunchStatus status;
  final Uri url;
  final String message;

  bool get isSuccess =>
      status == WhatsAppLaunchStatus.launchedApp ||
      status == WhatsAppLaunchStatus.launchedBrowserFallback;
}

/// Handles WhatsApp Click-to-Chat URL construction, encoding, and launching
/// with graceful fallback to WhatsApp Web/browser and clipboard backup.
class WhatsAppService {
  WhatsAppService._();

  /// Builds the exact required URL:
  /// `https://wa.me/917075387543?text=URL_ENCODED_MESSAGE`
  ///
  /// Uses `Uri.encodeComponent` so all spaces, punctuation, `&`, `+`, `?`,
  /// unicode characters, and line breaks (`\n` -> `%0A`) encode safely.
  static Uri buildWhatsAppUri(
    String message, {
    String phoneDigits = SchoolConfig.officialWhatsAppDigits,
  }) {
    final sanitizedPhone = phoneDigits.replaceAll(RegExp(r'\D'), '');
    final encodedMessage = Uri.encodeComponent(message);
    return Uri.parse('https://wa.me/$sanitizedPhone?text=$encodedMessage');
  }

  /// Builds the native `whatsapp://send` deep-link URI for Android devices
  /// where WhatsApp or WhatsApp Business is installed.
  static Uri buildNativeWhatsAppUri(
    String message, {
    String phoneDigits = SchoolConfig.officialWhatsAppDigits,
  }) {
    final sanitizedPhone = phoneDigits.replaceAll(RegExp(r'\D'), '');
    final encodedMessage = Uri.encodeComponent(message);
    return Uri.parse('whatsapp://send?phone=$sanitizedPhone&text=$encodedMessage');
  }

  /// Attempts to open WhatsApp with the pre-filled message.
  /// 1. Tries native WhatsApp app (`whatsapp://send?...`).
  /// 2. Falls back to `https://wa.me/917075387543?text=...` externally (opens
  ///    WhatsApp app if handler registered, otherwise WhatsApp Web/browser).
  /// 3. Falls back to in-app/external browser mode.
  /// Never silently discards the message — callers can copy it on failure.
  static Future<WhatsAppLaunchResult> openWhatsAppWithMessage(
    String message, {
    String phoneDigits = SchoolConfig.officialWhatsAppDigits,
  }) async {
    final webUri = buildWhatsAppUri(message, phoneDigits: phoneDigits);
    final nativeUri = buildNativeWhatsAppUri(message, phoneDigits: phoneDigits);

    // 1. Try native WhatsApp intent first.
    try {
      final launchedNative = await launchUrl(
        nativeUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedNative) {
        return WhatsAppLaunchResult(
          status: WhatsAppLaunchStatus.launchedApp,
          url: webUri,
          message:
              'WhatsApp opened. Please review your message and tap Send inside WhatsApp.',
        );
      }
    } catch (_) {
      // Proceed to wa.me HTTPS fallback.
    }

    // 2. Try universal wa.me link via external application/browser.
    try {
      final launchedExternal = await launchUrl(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedExternal) {
        return WhatsAppLaunchResult(
          status: WhatsAppLaunchStatus.launchedBrowserFallback,
          url: webUri,
          message:
              'Opened WhatsApp link in browser/app. Please tap Send to deliver your message to the school.',
        );
      }
    } catch (_) {
      // Proceed to platform default browser fallback.
    }

    // 3. Final fallback using platformDefault mode.
    try {
      final launchedDefault = await launchUrl(
        webUri,
        mode: LaunchMode.platformDefault,
      );
      if (launchedDefault) {
        return WhatsAppLaunchResult(
          status: WhatsAppLaunchStatus.launchedBrowserFallback,
          url: webUri,
          message:
              'Opened WhatsApp link. Please tap Send inside WhatsApp to deliver your message.',
        );
      }
    } catch (_) {
      // Fall through to failure result.
    }

    return WhatsAppLaunchResult(
      status: WhatsAppLaunchStatus.failed,
      url: webUri,
      message:
          'Could not open WhatsApp automatically. Your message is safe — copy it below and send it to ${SchoolConfig.officialWhatsAppDisplay}.',
    );
  }

  /// Copies formatted message to clipboard as a fail-safe backup.
  static Future<void> copyMessage(String message) async {
    await Clipboard.setData(ClipboardData(text: message));
  }

  /// Launches the phone dialer for calling the school.
  static Future<bool> dialSchool([String phone = SchoolConfig.schoolPhoneDial]) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Launches the school website in the external browser.
  static Future<bool> openWebsite([String url = SchoolConfig.schoolWebsite]) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
