import 'package:intl/intl.dart';

class LeaveApplication {
  const LeaveApplication({
    required this.id,
    required this.ownerUid,
    required this.studentName,
    required this.studentClass,
    this.section = '',
    required this.parentName,
    required this.parentMobile,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.reason,
    this.remarks = '',
    required this.submittedAt,
    required this.syncedToCloud,
    this.backendStatus,
  });

  final String id;
  final String ownerUid;
  final String studentName;
  final String studentClass;
  final String section;
  final String parentName;
  final String parentMobile;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final String reason;
  final String remarks;
  final DateTime submittedAt;

  /// True only when actually stored in Firebase Firestore.
  final bool syncedToCloud;

  /// Null when no school backend status is available (never fake a status!).
  final String? backendStatus;

  static int calculateDays(DateTime start, DateTime end) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final diff = e.difference(s).inDays;
    return diff < 0 ? 0 : diff + 1;
  }

  String get startDateFormatted => DateFormat('dd MMM yyyy').format(startDate);
  String get endDateFormatted => DateFormat('dd MMM yyyy').format(endDate);
  String get submittedAtFormatted =>
      DateFormat('dd MMM yyyy, hh:mm a').format(submittedAt);

  /// Formats the exact official WhatsApp leave application message.
  String toWhatsAppMessage() {
    final sectionLine = section.trim().isEmpty ? 'Not Specified' : section.trim();
    final remarksLine = remarks.trim().isEmpty ? 'None' : remarks.trim();

    return [
      'CHADALAWADA EM SCHOOL',
      'PARENT LEAVE APPLICATION',
      '',
      'Student Name: ${studentName.trim()}',
      'Class: $studentClass',
      'Section: $sectionLine',
      'Parent Name: ${parentName.trim()}',
      'Parent Mobile: $parentMobile',
      '',
      'Leave From: $startDateFormatted',
      'Leave To: $endDateFormatted',
      'Total Days: $totalDays',
      '',
      'Reason for Leave:',
      reason.trim(),
      '',
      'Additional Remarks:',
      remarksLine,
      '',
      'Submitted through Chadalawada EM School Parent Connect App.',
    ].join('\n');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': 'leave',
        'ownerUid': ownerUid,
        'studentName': studentName.trim(),
        'studentClass': studentClass,
        'section': section.trim(),
        'parentName': parentName.trim(),
        'parentMobile': parentMobile,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'totalDays': totalDays,
        'reason': reason.trim(),
        'remarks': remarks.trim(),
        'submittedAt': submittedAt.toIso8601String(),
        'syncedToCloud': syncedToCloud,
        'backendStatus': backendStatus,
      };

  factory LeaveApplication.fromJson(Map<String, dynamic> json) =>
      LeaveApplication(
        id: json['id'] as String? ?? '',
        ownerUid: json['ownerUid'] as String? ?? '',
        studentName: json['studentName'] as String? ?? '',
        studentClass: json['studentClass'] as String? ?? '',
        section: json['section'] as String? ?? '',
        parentName: json['parentName'] as String? ?? '',
        parentMobile: json['parentMobile'] as String? ?? '',
        startDate: DateTime.tryParse(json['startDate'] as String? ?? '') ??
            DateTime.now(),
        endDate:
            DateTime.tryParse(json['endDate'] as String? ?? '') ?? DateTime.now(),
        totalDays: (json['totalDays'] as num?)?.toInt() ?? 1,
        reason: json['reason'] as String? ?? '',
        remarks: json['remarks'] as String? ?? '',
        submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? '') ??
            DateTime.now(),
        syncedToCloud: json['syncedToCloud'] as bool? ?? false,
        backendStatus: json['backendStatus'] as String?,
      );
}
