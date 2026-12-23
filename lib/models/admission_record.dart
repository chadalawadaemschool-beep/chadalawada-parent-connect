import 'package:intl/intl.dart';

class AdmissionRecord {
  const AdmissionRecord({
    required this.id,
    required this.applicationNumber,
    required this.academicYear,
    required this.admissionDate,
    required this.admissionType,
    // 1. Student Personal Details
    required this.studentFullName,
    required this.dateOfBirth,
    required this.gender,
    this.bloodGroup = '',
    this.aadhaarNumber = '',
    this.aadhaarConsentGiven = false,
    required this.nationality,
    this.religion = '',
    this.casteCategory = '',
    this.previousSchoolName = '',
    this.previousClass = '',
    required this.classApplyingFor,
    required this.studentAddress,
    // 2. Parent / Guardian Details
    required this.fatherName,
    required this.fatherMobile,
    this.fatherOccupation = '',
    required this.motherName,
    this.motherMobile = '',
    this.motherOccupation = '',
    this.guardianName = '',
    this.guardianRelationship = '',
    this.guardianContact = '',
    // 3. Additional Info
    this.specialRemarks = '',
    this.documentsReceived = const [],
    // 4. Teacher & Audit Info
    required this.teacherUid,
    required this.teacherName,
    required this.teacherId,
    required this.submittedAt,
    // 5. Media & Storage metadata
    this.photoLocalPath,
    this.photoBase64,
    this.photoStorageUrl,
    this.pdfLocalUri,
    this.pdfDisplayPath,
    this.pdfStorageUrl,
    required this.syncedToCloud,
  });

  final String id;
  final String applicationNumber;
  final String academicYear;
  final DateTime admissionDate;
  final String admissionType;

  final String studentFullName;
  final DateTime dateOfBirth;
  final String gender;
  final String bloodGroup;
  final String aadhaarNumber;
  final bool aadhaarConsentGiven;
  final String nationality;
  final String religion;
  final String casteCategory;
  final String previousSchoolName;
  final String previousClass;
  final String classApplyingFor;
  final String studentAddress;

  final String fatherName;
  final String fatherMobile;
  final String fatherOccupation;
  final String motherName;
  final String motherMobile;
  final String motherOccupation;
  final String guardianName;
  final String guardianRelationship;
  final String guardianContact;

  final String specialRemarks;
  final List<String> documentsReceived;

  final String teacherUid;
  final String teacherName;
  final String teacherId;
  final DateTime submittedAt;

  final String? photoLocalPath;
  final String? photoBase64;
  final String? photoStorageUrl;
  final String? pdfLocalUri;
  final String? pdfDisplayPath;
  final String? pdfStorageUrl;
  final bool syncedToCloud;

  String get dobFormatted => DateFormat('dd MMM yyyy').format(dateOfBirth);
  String get admissionDateFormatted =>
      DateFormat('dd MMM yyyy').format(admissionDate);
  String get submissionDateFormatted =>
      DateFormat('dd MMM yyyy').format(submittedAt);
  String get submissionTimeFormatted =>
      DateFormat('hh:mm a').format(submittedAt);

  /// Masked Aadhaar display for dashboard privacy (shows only last 4 digits).
  String get maskedAadhaar {
    final digits = aadhaarNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return 'Not Provided';
    return 'XXXX XXXX ${digits.substring(digits.length - 4)}';
  }

  AdmissionRecord copyWith({
    String? photoLocalPath,
    String? photoBase64,
    String? photoStorageUrl,
    String? pdfLocalUri,
    String? pdfDisplayPath,
    String? pdfStorageUrl,
    bool? syncedToCloud,
    String? studentFullName,
    String? classApplyingFor,
    String? academicYear,
    String? admissionType,
    String? studentAddress,
    String? fatherName,
    String? fatherMobile,
    String? fatherOccupation,
    String? motherName,
    String? motherMobile,
    String? motherOccupation,
    String? guardianName,
    String? guardianRelationship,
    String? guardianContact,
    String? previousSchoolName,
    String? previousClass,
    String? specialRemarks,
    List<String>? documentsReceived,
    DateTime? admissionDate,
    DateTime? dateOfBirth,
    String? gender,
    String? bloodGroup,
    String? aadhaarNumber,
    bool? aadhaarConsentGiven,
    String? nationality,
    String? religion,
    String? casteCategory,
  }) {
    return AdmissionRecord(
      id: id,
      applicationNumber: applicationNumber,
      academicYear: academicYear ?? this.academicYear,
      admissionDate: admissionDate ?? this.admissionDate,
      admissionType: admissionType ?? this.admissionType,
      studentFullName: studentFullName ?? this.studentFullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
      aadhaarConsentGiven: aadhaarConsentGiven ?? this.aadhaarConsentGiven,
      nationality: nationality ?? this.nationality,
      religion: religion ?? this.religion,
      casteCategory: casteCategory ?? this.casteCategory,
      previousSchoolName: previousSchoolName ?? this.previousSchoolName,
      previousClass: previousClass ?? this.previousClass,
      classApplyingFor: classApplyingFor ?? this.classApplyingFor,
      studentAddress: studentAddress ?? this.studentAddress,
      fatherName: fatherName ?? this.fatherName,
      fatherMobile: fatherMobile ?? this.fatherMobile,
      fatherOccupation: fatherOccupation ?? this.fatherOccupation,
      motherName: motherName ?? this.motherName,
      motherMobile: motherMobile ?? this.motherMobile,
      motherOccupation: motherOccupation ?? this.motherOccupation,
      guardianName: guardianName ?? this.guardianName,
      guardianRelationship: guardianRelationship ?? this.guardianRelationship,
      guardianContact: guardianContact ?? this.guardianContact,
      specialRemarks: specialRemarks ?? this.specialRemarks,
      documentsReceived: documentsReceived ?? this.documentsReceived,
      teacherUid: teacherUid,
      teacherName: teacherName,
      teacherId: teacherId,
      submittedAt: submittedAt,
      photoLocalPath: photoLocalPath ?? this.photoLocalPath,
      photoBase64: photoBase64 ?? this.photoBase64,
      photoStorageUrl: photoStorageUrl ?? this.photoStorageUrl,
      pdfLocalUri: pdfLocalUri ?? this.pdfLocalUri,
      pdfDisplayPath: pdfDisplayPath ?? this.pdfDisplayPath,
      pdfStorageUrl: pdfStorageUrl ?? this.pdfStorageUrl,
      syncedToCloud: syncedToCloud ?? this.syncedToCloud,
    );
  }

  Map<String, dynamic> toJson({bool includePhotoBase64 = false}) => {
        'id': id,
        'applicationNumber': applicationNumber,
        'academicYear': academicYear,
        'admissionDate': admissionDate.toIso8601String(),
        'admissionType': admissionType,
        'studentFullName': studentFullName.trim(),
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'gender': gender,
        'bloodGroup': bloodGroup.trim(),
        'aadhaarNumber': aadhaarNumber.trim(),
        'aadhaarConsentGiven': aadhaarConsentGiven,
        'nationality': nationality.trim(),
        'religion': religion.trim(),
        'casteCategory': casteCategory.trim(),
        'previousSchoolName': previousSchoolName.trim(),
        'previousClass': previousClass.trim(),
        'classApplyingFor': classApplyingFor,
        'studentAddress': studentAddress.trim(),
        'fatherName': fatherName.trim(),
        'fatherMobile': fatherMobile.trim(),
        'fatherOccupation': fatherOccupation.trim(),
        'motherName': motherName.trim(),
        'motherMobile': motherMobile.trim(),
        'motherOccupation': motherOccupation.trim(),
        'guardianName': guardianName.trim(),
        'guardianRelationship': guardianRelationship.trim(),
        'guardianContact': guardianContact.trim(),
        'specialRemarks': specialRemarks.trim(),
        'documentsReceived': documentsReceived,
        'teacherUid': teacherUid,
        'teacherName': teacherName,
        'teacherId': teacherId,
        'submittedAt': submittedAt.toIso8601String(),
        'photoLocalPath': photoLocalPath,
        if (includePhotoBase64 && photoBase64 != null)
          'photoBase64': photoBase64,
        'photoStorageUrl': photoStorageUrl,
        'pdfLocalUri': pdfLocalUri,
        'pdfDisplayPath': pdfDisplayPath,
        'pdfStorageUrl': pdfStorageUrl,
        'syncedToCloud': syncedToCloud,
      };

  factory AdmissionRecord.fromJson(Map<String, dynamic> json) =>
      AdmissionRecord(
        id: json['id'] as String? ?? '',
        applicationNumber: json['applicationNumber'] as String? ?? '',
        academicYear: json['academicYear'] as String? ?? '',
        admissionDate:
            DateTime.tryParse(json['admissionDate'] as String? ?? '') ??
                DateTime.now(),
        admissionType: json['admissionType'] as String? ?? 'New Admission',
        studentFullName: json['studentFullName'] as String? ?? '',
        dateOfBirth: DateTime.tryParse(json['dateOfBirth'] as String? ?? '') ??
            DateTime(2018, 1, 1),
        gender: json['gender'] as String? ?? 'Male',
        bloodGroup: json['bloodGroup'] as String? ?? '',
        aadhaarNumber: json['aadhaarNumber'] as String? ?? '',
        aadhaarConsentGiven: json['aadhaarConsentGiven'] as bool? ?? false,
        nationality: json['nationality'] as String? ?? 'Indian',
        religion: json['religion'] as String? ?? '',
        casteCategory: json['casteCategory'] as String? ?? '',
        previousSchoolName: json['previousSchoolName'] as String? ?? '',
        previousClass: json['previousClass'] as String? ?? '',
        classApplyingFor: json['classApplyingFor'] as String? ?? '',
        studentAddress: json['studentAddress'] as String? ?? '',
        fatherName: json['fatherName'] as String? ?? '',
        fatherMobile: json['fatherMobile'] as String? ?? '',
        fatherOccupation: json['fatherOccupation'] as String? ?? '',
        motherName: json['motherName'] as String? ?? '',
        motherMobile: json['motherMobile'] as String? ?? '',
        motherOccupation: json['motherOccupation'] as String? ?? '',
        guardianName: json['guardianName'] as String? ?? '',
        guardianRelationship: json['guardianRelationship'] as String? ?? '',
        guardianContact: json['guardianContact'] as String? ?? '',
        specialRemarks: json['specialRemarks'] as String? ?? '',
        documentsReceived: (json['documentsReceived'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        teacherUid: json['teacherUid'] as String? ?? '',
        teacherName: json['teacherName'] as String? ?? '',
        teacherId: json['teacherId'] as String? ?? '',
        submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? '') ??
            DateTime.now(),
        photoLocalPath: json['photoLocalPath'] as String?,
        photoBase64: json['photoBase64'] as String?,
        photoStorageUrl: json['photoStorageUrl'] as String?,
        pdfLocalUri: json['pdfLocalUri'] as String?,
        pdfDisplayPath: json['pdfDisplayPath'] as String?,
        pdfStorageUrl: json['pdfStorageUrl'] as String?,
        syncedToCloud: json['syncedToCloud'] as bool? ?? false,
      );
}
