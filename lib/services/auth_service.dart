import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/school_config.dart';
import '../models/user_session.dart';
import '../utils/validators.dart';
import 'firebase_bootstrap_service.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.session,
    this.errorMessage,
    this.verificationId,
    this.autoVerified = false,
  });

  final bool success;
  final UserSession? session;
  final String? errorMessage;
  final String? verificationId;
  final bool autoVerified;
}

/// Manages authentication & role-based access control for Parents, Teachers, and Admin.
///
/// Production mode (Firebase configured):
///   - Real Firebase Phone OTP (`verifyPhoneNumber` + `signInWithCredential`).
///   - Role lookup from Firestore `authorized_staff/{e164Phone}`.
///   - Teachers/Admins MUST exist and have `active == true` in `authorized_staff`.
///
/// Setup/Demo mode (Firebase not yet configured):
///   - Clearly labeled local-only OTP verification using `SchoolConfig.demoOtpCode` (`123456`).
///   - Teachers/Admins validated strictly against `SchoolConfig.demoAuthorizedStaff`.
class AuthService extends ChangeNotifier {
  static const String _sessionKey = 'cem_parent_connect_session_v1';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  UserSession? _session;
  bool _initialized = false;
  bool _isBusy = false;
  String? _pendingPhone;
  String? _pendingVerificationId;
  int? _resendToken;
  bool _pendingStaffLogin = false;

  UserSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isInitialized => _initialized;
  bool get isBusy => _isBusy;
  bool get isFirebaseMode => FirebaseBootstrapService.isConfigured;
  String? get pendingPhone => _pendingPhone;
  bool get pendingStaffLogin => _pendingStaffLogin;

  Future<void> restoreSession() async {
    try {
      final raw = await _secureStorage.read(key: _sessionKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final restored = UserSession.fromJson(decoded);

        // In live Firebase mode, verify the Firebase user for authenticated staff sessions.
        if (isFirebaseMode &&
            !restored.isDemoMode &&
            restored.role.canAccessAdmissions) {
          final fbUser = FirebaseAuth.instance.currentUser;
          if (fbUser != null) {
            _session = restored;
          } else {
            await _secureStorage.delete(key: _sessionKey);
          }
        } else {
          _session = restored;
        }
      }
    } catch (_) {
      _session = null;
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  /// Direct phone-number login for Parents (no OTP verification required).
  /// Strictly creates a `UserRole.parent` session — never grants staff access.
  Future<AuthResult> signInParentWithPhoneOnly(String rawPhone) async {
    final validationError = Validators.phone(rawPhone);
    if (validationError != null) {
      return AuthResult(success: false, errorMessage: validationError);
    }

    _isBusy = true;
    notifyListeners();
    try {
      final normalized = Validators.normalizePhone(rawPhone);
      final digits = normalized.replaceAll(RegExp(r'\D'), '');
      final parentSession = UserSession(
        uid: 'parent_$digits',
        phoneNumber: normalized,
        role: UserRole.parent,
        isDemoMode: true,
        signedInAt: DateTime.now(),
      );
      await _persistSession(parentSession);
      return AuthResult(success: true, session: parentSession);
    } catch (e) {
      return AuthResult(success: false, errorMessage: _friendlyFirebaseError(e));
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Sends an OTP to the user's phone number.
  /// When [isStaffLogin] is true, verifies that the phone number is an
  /// authorized Teacher or Admin before granting access.
  Future<void> sendOtp({
    required String rawPhone,
    required bool isStaffLogin,
    required void Function(String verificationId, bool isDemo) onCodeSent,
    required void Function(String error) onError,
    required void Function(UserSession session) onAutoSignedIn,
  }) async {
    final validationError = Validators.phone(rawPhone);
    if (validationError != null) {
      onError(validationError);
      return;
    }

    final normalized = Validators.normalizePhone(rawPhone);
    _pendingPhone = normalized;
    _pendingStaffLogin = isStaffLogin;
    _isBusy = true;
    notifyListeners();

    try {
      // Demo / Setup mode when Firebase is not configured yet.
      if (!isFirebaseMode) {
        if (isStaffLogin) {
          final match = _findDemoStaff(normalized);
          if (match == null) {
            _isBusy = false;
            notifyListeners();
            onError(
              'This mobile number is not authorized for Teacher/Staff access. '
              'Please contact the school administrator.',
            );
            return;
          }
        }
        _pendingVerificationId = 'DEMO_VERIFICATION_ID';
        _isBusy = false;
        notifyListeners();
        onCodeSent(_pendingVerificationId!, true);
        return;
      }

      // Live Firebase mode: optionally pre-check staff authorization.
      if (isStaffLogin) {
        final staff = await _lookupFirestoreStaff(normalized);
        if (staff == null) {
          _isBusy = false;
          notifyListeners();
          onError(
            'This mobile number is not registered in authorized_staff. '
            'Please contact the school administrator.',
          );
          return;
        }
      }

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: normalized,
        forceResendingToken: _resendToken,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final userCred =
                await FirebaseAuth.instance.signInWithCredential(credential);
            final built = await _buildSessionFromFirebaseUser(
              userCred.user!,
              isStaffLogin: isStaffLogin,
            );
            await _persistSession(built);
            _isBusy = false;
            notifyListeners();
            onAutoSignedIn(built);
          } catch (e) {
            _isBusy = false;
            notifyListeners();
            onError(_friendlyFirebaseError(e));
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          _isBusy = false;
          notifyListeners();
          onError(_friendlyFirebaseError(e));
        },
        codeSent: (String verificationId, int? resendToken) {
          _pendingVerificationId = verificationId;
          _resendToken = resendToken;
          _isBusy = false;
          notifyListeners();
          onCodeSent(verificationId, false);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _pendingVerificationId = verificationId;
        },
      );
    } catch (e) {
      _isBusy = false;
      notifyListeners();
      onError(_friendlyFirebaseError(e));
    }
  }

  /// Verifies the 6-digit OTP and creates a securely persisted session.
  Future<AuthResult> verifyOtp({
    required String otpCode,
    String? verificationIdOverride,
  }) async {
    final otpErr = Validators.otp(otpCode);
    if (otpErr != null) {
      return AuthResult(success: false, errorMessage: otpErr);
    }

    final phone = _pendingPhone;
    final verId = verificationIdOverride ?? _pendingVerificationId;
    if (phone == null || verId == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'Session expired. Please request a new OTP.',
      );
    }

    _isBusy = true;
    notifyListeners();

    try {
      // Demo / Setup mode
      if (!isFirebaseMode) {
        if (otpCode.trim() != SchoolConfig.demoOtpCode) {
          _isBusy = false;
          notifyListeners();
          return const AuthResult(
            success: false,
            errorMessage:
                'Invalid OTP. Please check your verification code and try again.',
          );
        }

        final staff = _pendingStaffLogin ? _findDemoStaff(phone) : null;
        if (_pendingStaffLogin && staff == null) {
          _isBusy = false;
          notifyListeners();
          return const AuthResult(
            success: false,
            errorMessage: 'Mobile number is not authorized for staff login.',
          );
        }

        final demoSession = UserSession(
          uid: 'demo_${phone.replaceAll(RegExp(r'\D'), '')}',
          phoneNumber: phone,
          role: staff != null
              ? UserRoleX.fromString(staff.role)
              : UserRole.parent,
          isDemoMode: true,
          displayName: staff?.name,
          teacherId: staff?.teacherId,
          signedInAt: DateTime.now(),
        );

        await _persistSession(demoSession);
        _isBusy = false;
        notifyListeners();
        return AuthResult(success: true, session: demoSession);
      }

      // Live Firebase mode
      final credential = PhoneAuthProvider.credential(
        verificationId: verId,
        smsCode: otpCode.trim(),
      );
      final userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCred.user;
      if (user == null) {
        _isBusy = false;
        notifyListeners();
        return const AuthResult(
          success: false,
          errorMessage: 'Authentication failed. Please try again.',
        );
      }

      final session = await _buildSessionFromFirebaseUser(
        user,
        isStaffLogin: _pendingStaffLogin,
      );
      await _persistSession(session);
      _isBusy = false;
      notifyListeners();
      return AuthResult(success: true, session: session);
    } catch (e) {
      _isBusy = false;
      notifyListeners();
      return AuthResult(success: false, errorMessage: _friendlyFirebaseError(e));
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    notifyListeners();
    try {
      if (isFirebaseMode) {
        await FirebaseAuth.instance.signOut();
      }
      await _secureStorage.delete(key: _sessionKey);
    } finally {
      _session = null;
      _pendingPhone = null;
      _pendingVerificationId = null;
      _pendingStaffLogin = false;
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _persistSession(UserSession session) async {
    _session = session;
    await _secureStorage.write(
      key: _sessionKey,
      value: jsonEncode(session.toJson()),
    );
  }

  AuthorizedStaffSeed? _findDemoStaff(String normalizedPhone) {
    for (final s in SchoolConfig.demoAuthorizedStaff) {
      if (Validators.normalizePhone(s.phone) == normalizedPhone) {
        return s;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> _lookupFirestoreStaff(
    String normalizedPhone,
  ) async {
    final doc = await FirebaseFirestore.instance
        .collection('authorized_staff')
        .doc(normalizedPhone)
        .get();
    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null || data['active'] == false) return null;
    return data;
  }

  Future<UserSession> _buildSessionFromFirebaseUser(
    User user, {
    required bool isStaffLogin,
  }) async {
    final phone = Validators.normalizePhone(user.phoneNumber ?? _pendingPhone ?? '');
    if (isStaffLogin) {
      final staff = await _lookupFirestoreStaff(phone);
      if (staff == null) {
        await FirebaseAuth.instance.signOut();
        throw Exception(
          'This account is not authorized for Teacher/Admin access.',
        );
      }
      return UserSession(
        uid: user.uid,
        phoneNumber: phone,
        role: UserRoleX.fromString(staff['role'] as String?),
        isDemoMode: false,
        displayName: staff['name'] as String?,
        teacherId: staff['teacherId'] as String?,
        signedInAt: DateTime.now(),
      );
    }

    return UserSession(
      uid: user.uid,
      phoneNumber: phone,
      role: UserRole.parent,
      isDemoMode: false,
      signedInAt: DateTime.now(),
    );
  }

  String _friendlyFirebaseError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-phone-number':
          return 'Invalid phone number. Please enter a valid 10-digit mobile number.';
        case 'invalid-verification-code':
          return 'Incorrect OTP code. Please check the SMS and try again.';
        case 'session-expired':
          return 'OTP expired. Please request a new OTP.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a few minutes and try again.';
        case 'network-request-failed':
          return 'No internet connection. Please check your network and try again.';
        case 'quota-exceeded':
          return 'SMS quota exceeded temporarily. Please contact the school office.';
        default:
          return error.message ?? 'Authentication error (${error.code}).';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
