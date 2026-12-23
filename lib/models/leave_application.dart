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
    this.isStaffLeave = false,
    this.staffId = '',
    this.designation = '',
    this.leaveType = '',
    this.handoverArrangement = '',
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

  /// Staff leave fields (when [isStaffLeave] is true, [parentName] holds staff name
  /// and [studentClass] holds designation for backward-compatible record display).
  final bool isStaffLeave;
  final String staffId;
  final String designation;
  final String leaveType;
  final String handoverArrangement;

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

  LeaveApplication copyWith({bool? syncedToCloud, String? backendStatus}) {
    return LeaveApplication(
      id: id,
      ownerUid: ownerUid,
      studentName: studentName,
      studentClass: studentClass,
      section: section,
      parentName: parentName,
      parentMobile: parentMobile,
      startDate: startDate,
      endDate: endDate,
      totalDays: totalDays,
      reason: reason,
      remarks: remarks,
      submittedAt: submittedAt,
      syncedToCloud: syncedToCloud ?? this.syncedToCloud,
      backendStatus: backendStatus ?? this.backendStatus,
      isStaffLeave: isStaffLeave,
      staffId: staffId,
      designation: designation,
      leaveType: leaveType,
      handoverArrangement: handoverArrangement,
    );
  }

  /// Formats the exact official WhatsApp leave application message.
  String toWhatsAppMessage() {
    final remarksLine = remarks.trim().isEmpty ? 'None' : remarks.trim();

    if (isStaffLeave) {
      final staffIdLine = staffId.trim().isEmpty ? 'Not Specified' : staffId.trim();
      final handoverLine = handoverArrangement.trim().isEmpty
          ? 'None'
          : handoverArrangement.trim();

      return [
        'CHADALAWADA EM SCHOOL',
        'STAFF LEAVE APPLICATION',
        '',
        'Staff Name: ${parentName.trim()}',
        'Staff ID: $staffIdLine',
        'Designation: $designation',
        'Leave Type: $leaveType',
        'Mobile: $parentMobile',
        '',
        'Leave From: $startDateFormatted',
        'Leave To: $endDateFormatted',
        'Total Days: $totalDays',
        '',
        'Reason for Leave:',
        reason.trim(),
        '',
        'Class / Duty Arrangement:',
        handoverLine,
        '',
        'Additional Remarks:',
        remarksLine,
        '',
        'Submitted through Chadalawada EM School Staff Portal.',
      ].join('\n');
    }

    final sectionLine = section.trim().isEmpty ? 'Not Specified' : section.trim();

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
        'type': isStaffLeave ? 'staff_leave' : 'leave',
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
        'isStaffLeave': isStaffLeave,
        'staffId': staffId.trim(),
        'designation': designation,
        'leaveType': leaveType,
        'handoverArrangement': handoverArrangement.trim(),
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
        isStaffLeave: json['isStaffLeave'] as bool? ??
            ((json['type'] as String?) == 'staff_leave'),
        staffId: json['staffId'] as String? ?? '',
        designation: json['designation'] as String? ?? '',
        leaveType: json['leaveType'] as String? ?? '',
        handoverArrangement: json['handoverArrangement'] as String? ?? '',
      );
}
