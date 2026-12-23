import 'package:firebase_core/firebase_core.dart';

/// Attempts to initialize Firebase at startup.
///
/// Dual-mode behavior:
/// - When `android/app/google-services.json` (and optionally `firebase_options.dart`)
///   is configured, Firebase initializes normally (`isConfigured == true`) and
///   Phone OTP, Firestore, and Firebase Storage operate live.
/// - Before Firebase is configured, the app stays usable in clearly labeled
///   **Setup / Demo Mode** (`isConfigured == false`) with NO crashes and NO
///   fake backend statuses.
class FirebaseBootstrapService {
  FirebaseBootstrapService._();

  static bool _isConfigured = false;
  static String? _statusMessage;

  static bool get isConfigured => _isConfigured;
  static String get statusMessage =>
      _statusMessage ??
      (_isConfigured
          ? 'Connected to Chadalawada EM School Firebase backend.'
          : 'Firebase is not configured yet. Running in local Setup / Demo mode.');

  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        _isConfigured = true;
        _statusMessage = 'Firebase connected.';
        return;
      }
      await Firebase.initializeApp();
      _isConfigured = true;
      _statusMessage = 'Firebase connected.';
    } catch (e) {
      _isConfigured = false;
      _statusMessage =
          'Local Setup / Demo Mode (Firebase config not added yet). See FIREBASE_SETUP.md to enable live OTP & cloud sync.';
    }
  }
}
