import 'dart:typed_data';

import 'package:chadalawada_parent_connect/models/admission_record.dart';
import 'package:chadalawada_parent_connect/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PdfService generates valid non-empty A4 PDF bytes', () async {
    final record = AdmissionRecord(
      id: 'adm-test-1',
      applicationNumber: 'CEM-2026-001-TEST',
      academicYear: '2026-2027',
      admissionDate: DateTime(2026, 12, 23),
      admissionType: 'New Admission',
      studentFullName: 'Rohan Sharma',
      dateOfBirth: DateTime(2019, 5, 10),
      gender: 'Male',
      bloodGroup: 'O+',
      nationality: 'Indian',
      classApplyingFor: 'Class 1',
      studentAddress: '12-34 Main Road, Chadalawada',
      fatherName: 'Rajesh Sharma',
      fatherMobile: '+919876543210',
      fatherOccupation: 'Engineer',
      motherName: 'Anita Sharma',
      motherMobile: '+919876543211',
      motherOccupation: 'Teacher',
      documentsReceived: const [
        'Birth Certificate Copy',
        'Student Passport Size Photos',
      ],
      teacherUid: 't-1',
      teacherName: 'Admissions Teacher',
      teacherId: 'CEM-T001',
      submittedAt: DateTime(2026, 12, 23, 10, 30),
      syncedToCloud: false,
    );

    final bytes = await PdfService.generateAdmissionPdf(
      record: record,
      logoBytesOverride: Uint8List(0),
    );

    expect(bytes.length, greaterThan(1000));
    // Verify PDF magic header "%PDF"
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
