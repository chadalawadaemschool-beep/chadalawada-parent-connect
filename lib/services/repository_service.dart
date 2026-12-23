import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/admission_record.dart';
import '../models/complaint_record.dart';
import '../models/leave_application.dart';
import '../models/user_session.dart';
import 'firebase_bootstrap_service.dart';

/// Unified persistence layer supporting:
/// - **Firebase mode**: Firestore + Firebase Storage (and local cache for instant load).
/// - **Setup/Demo mode**: Local SharedPreferences storage (explicitly flagged `syncedToCloud: false`
///   so the UI never pretends data was synced to a backend or fakes approval statuses).
class RepositoryService extends ChangeNotifier {
  static const String _leavesKey = 'cem_leaves_v1';
  static const String _complaintsKey = 'cem_complaints_v1';
  static const String _admissionsKey = 'cem_admissions_v1';

  List<LeaveApplication> _leaves = [];
  List<ComplaintRecord> _complaints = [];
  List<AdmissionRecord> _admissions = [];
  bool _loading = false;

  List<LeaveApplication> get leaves => List.unmodifiable(_leaves);
  List<ComplaintRecord> get complaints => List.unmodifiable(_complaints);
  List<AdmissionRecord> get admissions => List.unmodifiable(_admissions);
  bool get isLoading => _loading;
  bool get isCloudConfigured => FirebaseBootstrapService.isConfigured;

  /// Generates a human-friendly sequential-style official application number.
  String generateApplicationNumber(String academicYear) {
    final yearPart = academicYear.replaceAll(RegExp(r'\D'), '');
    final shortYear = yearPart.length >= 4 ? yearPart.substring(0, 4) : '2026';
    final timestamp = DateFormat('MMddHHmm').format(DateTime.now());
    final seq = (_admissions.length + 1).toString().padLeft(3, '0');
    return 'CEM-$shortYear-$seq-$timestamp';
  }

  /// Loads records for the signed-in user (and admissions if Teacher/Admin).
  Future<void> loadAll(UserSession session) async {
    _loading = true;
    notifyListeners();
    try {
      await _loadLocalCache(session);
      if (isCloudConfigured && !session.isDemoMode) {
        await _syncFromFirestore(session);
      }
    } catch (_) {
      // Keep local cache available offline without crashing.
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<LeaveApplication> saveLeaveApplication(
    LeaveApplication leave,
    UserSession session,
  ) async {
    var record = leave;
    if (isCloudConfigured && !session.isDemoMode) {
      try {
        final docRef = FirebaseFirestore.instance
            .collection('leave_applications')
            .doc(record.id);
        record = record.copyWith(syncedToCloud: true);
        await docRef.set(record.toJson());
      } catch (_) {
        // Keep local copy with syncedToCloud=false so nothing is lost.
        record = leave;
      }
    }

    _leaves = [record, ..._leaves.where((e) => e.id != record.id)];
    await _persistLeaves();
    notifyListeners();
    return record;
  }

  Future<ComplaintRecord> saveComplaint(
    ComplaintRecord complaint,
    UserSession session,
  ) async {
    var record = complaint;
    if (isCloudConfigured && !session.isDemoMode) {
      try {
        final docRef = FirebaseFirestore.instance
            .collection('complaints')
            .doc(record.id);
        record = ComplaintRecord(
          id: record.id,
          ownerUid: record.ownerUid,
          studentName: record.studentName,
          studentClass: record.studentClass,
          section: record.section,
          parentName: record.parentName,
          parentMobile: record.parentMobile,
          subject: record.subject,
          description: record.description,
          submissionDate: record.submissionDate,
          syncedToCloud: true,
          backendStatus: record.backendStatus,
        );
        await docRef.set(record.toJson());
      } catch (_) {
        record = complaint;
      }
    }

    _complaints = [record, ..._complaints.where((e) => e.id != record.id)];
    await _persistComplaints();
    notifyListeners();
    return record;
  }

  /// Saves an admission record, and when Firebase is configured uploads the
  /// student photo and generated PDF to Firebase Storage + Firestore.
  Future<AdmissionRecord> saveAdmission({
    required AdmissionRecord record,
    required UserSession session,
    Uint8List? photoBytes,
    Uint8List? pdfBytes,
  }) async {
    var updated = record;
    String? photoUrl = record.photoStorageUrl;
    String? pdfUrl = record.pdfStorageUrl;

    if (isCloudConfigured && !session.isDemoMode) {
      try {
        final storage = FirebaseStorage.instance;
        if (photoBytes != null && photoBytes.isNotEmpty) {
          final photoRef = storage
              .ref()
              .child('admissions/${record.academicYear}/${record.applicationNumber}/student_photo.jpg');
          await photoRef.putData(
            photoBytes,
            SettableMetadata(contentType: 'image/jpeg'),
          );
          photoUrl = await photoRef.getDownloadURL();
        }
        if (pdfBytes != null && pdfBytes.isNotEmpty) {
          final pdfRef = storage
              .ref()
              .child('admissions/${record.academicYear}/${record.applicationNumber}/${record.applicationNumber}.pdf');
          await pdfRef.putData(
            pdfBytes,
            SettableMetadata(contentType: 'application/pdf'),
          );
          pdfUrl = await pdfRef.getDownloadURL();
        }

        updated = record.copyWith(
          photoStorageUrl: photoUrl,
          pdfStorageUrl: pdfUrl,
          syncedToCloud: true,
        );

        await FirebaseFirestore.instance
            .collection('admissions')
            .doc(updated.id)
            .set(updated.toJson(includePhotoBase64: false), SetOptions(merge: true));
      } catch (_) {
        // Still persist locally so teacher never loses data.
        updated = record.copyWith(
          photoStorageUrl: photoUrl,
          pdfStorageUrl: pdfUrl,
          syncedToCloud: false,
        );
      }
    } else if (photoBytes != null && photoBytes.isNotEmpty) {
      updated = updated.copyWith(
        photoBase64: base64Encode(photoBytes),
      );
    }

    _admissions = [updated, ..._admissions.where((e) => e.id != updated.id)];
    await _persistAdmissions();
    notifyListeners();
    return updated;
  }

  /// Admin-only status update for leave applications (both parent & staff leaves).
  Future<void> updateLeaveStatus({
    required String id,
    required String status,
    required UserSession session,
  }) async {
    if (!session.role.isAdmin) return;
    _leaves = _leaves
        .map((e) => e.id == id ? e.copyWith(backendStatus: status) : e)
        .toList();
    if (isCloudConfigured && !session.isDemoMode) {
      try {
        await FirebaseFirestore.instance
            .collection('leave_applications')
            .doc(id)
            .update({'backendStatus': status});
      } catch (_) {
        // Keep local update safely even if offline.
      }
    }
    await _persistLeaves();
    notifyListeners();
  }

  /// Admin-only status update for parent complaints.
  Future<void> updateComplaintStatus({
    required String id,
    required String status,
    required UserSession session,
  }) async {
    if (!session.role.isAdmin) return;
    _complaints = _complaints
        .map((e) => e.id == id ? e.copyWith(backendStatus: status) : e)
        .toList();
    if (isCloudConfigured && !session.isDemoMode) {
      try {
        await FirebaseFirestore.instance
            .collection('complaints')
            .doc(id)
            .update({'backendStatus': status});
      } catch (_) {
        // Keep local update safely even if offline.
      }
    }
    await _persistComplaints();
    notifyListeners();
  }

  /// Helper to resolve photo bytes for preview or PDF re-generation.
  Future<Uint8List?> resolvePhotoBytes(AdmissionRecord record) async {
    if (record.photoLocalPath != null && record.photoLocalPath!.isNotEmpty) {
      final f = File(record.photoLocalPath!);
      if (await f.exists()) {
        return f.readAsBytes();
      }
    }
    if (record.photoBase64 != null && record.photoBase64!.isNotEmpty) {
      try {
        return base64Decode(record.photoBase64!);
      } catch (_) {}
    }
    if (record.photoStorageUrl != null && record.photoStorageUrl!.isNotEmpty) {
      try {
        final ref = FirebaseStorage.instance.refFromURL(record.photoStorageUrl!);
        return await ref.getData(5 * 1024 * 1024);
      } catch (_) {}
    }
    return null;
  }

  Future<void> clearMemory() async {
    _leaves = [];
    _complaints = [];
    _admissions = [];
    notifyListeners();
  }

  Future<void> _loadLocalCache(UserSession session) async {
    final prefs = await SharedPreferences.getInstance();

    final leavesRaw = prefs.getString(_leavesKey);
    if (leavesRaw != null && leavesRaw.isNotEmpty) {
      final list = (jsonDecode(leavesRaw) as List<dynamic>)
          .map((e) => LeaveApplication.fromJson(e as Map<String, dynamic>))
          .where((e) => session.role.isAdmin || e.ownerUid == session.uid)
          .toList()
        ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
      _leaves = list;
    } else {
      _leaves = [];
    }

    final complaintsRaw = prefs.getString(_complaintsKey);
    if (complaintsRaw != null && complaintsRaw.isNotEmpty) {
      final list = (jsonDecode(complaintsRaw) as List<dynamic>)
          .map((e) => ComplaintRecord.fromJson(e as Map<String, dynamic>))
          .where((e) => session.role.isAdmin || e.ownerUid == session.uid)
          .toList()
        ..sort((a, b) => b.submissionDate.compareTo(a.submissionDate));
      _complaints = list;
    } else {
      _complaints = [];
    }

    if (session.role.canAccessAdmissions) {
      final admissionsRaw = prefs.getString(_admissionsKey);
      if (admissionsRaw != null && admissionsRaw.isNotEmpty) {
        final list = (jsonDecode(admissionsRaw) as List<dynamic>)
            .map((e) => AdmissionRecord.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
        _admissions = list;
      } else {
        _admissions = [];
      }
    } else {
      _admissions = [];
    }
  }

  Future<void> _syncFromFirestore(UserSession session) async {
    final db = FirebaseFirestore.instance;

    // Admins see ALL parent leaves, staff leaves, and parent complaints.
    final leavesQuery = session.role.isAdmin
        ? db
            .collection('leave_applications')
            .orderBy('submittedAt', descending: true)
            .limit(200)
        : db
            .collection('leave_applications')
            .where('ownerUid', isEqualTo: session.uid)
            .orderBy('submittedAt', descending: true)
            .limit(50);

    final leavesSnap = await leavesQuery.get();
    _leaves = leavesSnap.docs
        .map((d) => LeaveApplication.fromJson({...d.data(), 'syncedToCloud': true}))
        .toList();
    await _persistLeaves();

    if (session.role.isAdmin || !session.role.canAccessAdmissions) {
      final complaintsQuery = session.role.isAdmin
          ? db
              .collection('complaints')
              .orderBy('submissionDate', descending: true)
              .limit(200)
          : db
              .collection('complaints')
              .where('ownerUid', isEqualTo: session.uid)
              .orderBy('submissionDate', descending: true)
              .limit(50);

      final complaintsSnap = await complaintsQuery.get();
      _complaints = complaintsSnap.docs
          .map(
            (d) => ComplaintRecord.fromJson({...d.data(), 'syncedToCloud': true}),
          )
          .toList();
      await _persistComplaints();
    } else {
      _complaints = [];
    }

    if (session.role.canAccessAdmissions) {
      final admSnap = await db
          .collection('admissions')
          .orderBy('submittedAt', descending: true)
          .limit(200)
          .get();
      _admissions = admSnap.docs
          .map((d) => AdmissionRecord.fromJson({...d.data(), 'syncedToCloud': true}))
          .toList();
      await _persistAdmissions();
    }
  }

  Future<void> _persistLeaves() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_leavesKey);
    final merged = <String, LeaveApplication>{};
    if (existing != null && existing.isNotEmpty) {
      for (final item in jsonDecode(existing) as List<dynamic>) {
        final rec = LeaveApplication.fromJson(item as Map<String, dynamic>);
        merged[rec.id] = rec;
      }
    }
    for (final rec in _leaves) {
      merged[rec.id] = rec;
    }
    await prefs.setString(
      _leavesKey,
      jsonEncode(merged.values.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistComplaints() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_complaintsKey);
    final merged = <String, ComplaintRecord>{};
    if (existing != null && existing.isNotEmpty) {
      for (final item in jsonDecode(existing) as List<dynamic>) {
        final rec = ComplaintRecord.fromJson(item as Map<String, dynamic>);
        merged[rec.id] = rec;
      }
    }
    for (final rec in _complaints) {
      merged[rec.id] = rec;
    }
    await prefs.setString(
      _complaintsKey,
      jsonEncode(merged.values.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistAdmissions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _admissionsKey,
      jsonEncode(
        _admissions.map((e) => e.toJson(includePhotoBase64: true)).toList(),
      ),
    );
  }
}
