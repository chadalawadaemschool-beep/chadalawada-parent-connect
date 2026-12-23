import 'package:intl/intl.dart';

class ComplaintRecord {
  const ComplaintRecord({
    required this.id,
    required this.ownerUid,
    required this.studentName,
    required this.studentClass,
    this.section = '',
    required this.parentName,
    required this.parentMobile,
    required this.subject,
    required this.description,
    required this.submissionDate,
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
  final String subject;
  final String description;
  final DateTime submissionDate;

  /// True only when actually stored in Firebase Firestore.
  final bool syncedToCloud;

  /// Null when no school backend status is available (never fake a status!).
  final String? backendStatus;

  String get submissionDateFormatted =>
      DateFormat('dd MMM yyyy').format(submissionDate);
  String get submissionDateTimeFormatted =>
      DateFormat('dd MMM yyyy, hh:mm a').format(submissionDate);

  ComplaintRecord copyWith({bool? syncedToCloud, String? backendStatus}) {
    return ComplaintRecord(
      id: id,
      ownerUid: ownerUid,
      studentName: studentName,
      studentClass: studentClass,
      section: section,
      parentName: parentName,
      parentMobile: parentMobile,
      subject: subject,
      description: description,
      submissionDate: submissionDate,
      syncedToCloud: syncedToCloud ?? this.syncedToCloud,
      backendStatus: backendStatus ?? this.backendStatus,
    );
  }

  /// Formats the exact official WhatsApp complaint message.
  String toWhatsAppMessage() {
    final sectionLine = section.trim().isEmpty ? 'Not Specified' : section.trim();

    return [
      'CHADALAWADA EM SCHOOL',
      'PARENT COMPLAINT',
      '',
      'Student Name: ${studentName.trim()}',
      'Class: $studentClass',
      'Section: $sectionLine',
      '',
      'Parent Name: ${parentName.trim()}',
      'Parent Mobile: $parentMobile',
      '',
      'Complaint Subject: $subject',
      '',
      'Complaint Description:',
      description.trim(),
      '',
      'Submission Date: $submissionDateFormatted',
      '',
      'Submitted through Chadalawada EM School Parent Connect App.',
    ].join('\n');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': 'complaint',
        'ownerUid': ownerUid,
        'studentName': studentName.trim(),
        'studentClass': studentClass,
        'section': section.trim(),
        'parentName': parentName.trim(),
        'parentMobile': parentMobile,
        'subject': subject,
        'description': description.trim(),
        'submissionDate': submissionDate.toIso8601String(),
        'syncedToCloud': syncedToCloud,
        'backendStatus': backendStatus,
      };

  factory ComplaintRecord.fromJson(Map<String, dynamic> json) =>
      ComplaintRecord(
        id: json['id'] as String? ?? '',
        ownerUid: json['ownerUid'] as String? ?? '',
        studentName: json['studentName'] as String? ?? '',
        studentClass: json['studentClass'] as String? ?? '',
        section: json['section'] as String? ?? '',
        parentName: json['parentName'] as String? ?? '',
        parentMobile: json['parentMobile'] as String? ?? '',
        subject: json['subject'] as String? ?? '',
        description: json['description'] as String? ?? '',
        submissionDate:
            DateTime.tryParse(json['submissionDate'] as String? ?? '') ??
                DateTime.now(),
        syncedToCloud: json['syncedToCloud'] as bool? ?? false,
        backendStatus: json['backendStatus'] as String?,
      );
}
