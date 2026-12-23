import 'package:chadalawada_parent_connect/config/school_config.dart';
import 'package:chadalawada_parent_connect/models/complaint_record.dart';
import 'package:chadalawada_parent_connect/models/leave_application.dart';
import 'package:chadalawada_parent_connect/services/whatsapp_service.dart';
import 'package:chadalawada_parent_connect/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LeaveApplication day calculation', () {
    test('same day counts as 1 day', () {
      final d = DateTime(2026, 12, 23);
      expect(LeaveApplication.calculateDays(d, d), 1);
    });

    test('inclusive multi-day range calculates correctly', () {
      final start = DateTime(2026, 12, 23);
      final end = DateTime(2026, 12, 25);
      expect(LeaveApplication.calculateDays(start, end), 3);
    });

    test('end date before start date returns 0', () {
      final start = DateTime(2026, 12, 25);
      final end = DateTime(2026, 12, 23);
      expect(LeaveApplication.calculateDays(start, end), 0);
    });
  });

  group('WhatsApp message formatting & URL encoding', () {
    test('leave message matches required official format', () {
      final leave = LeaveApplication(
        id: 'l-1',
        ownerUid: 'u-1',
        studentName: 'Aarav Rao',
        studentClass: 'Class 5',
        section: 'A',
        parentName: 'Suresh Rao',
        parentMobile: '+919876543210',
        startDate: DateTime(2026, 12, 24),
        endDate: DateTime(2026, 12, 25),
        totalDays: 2,
        reason: 'Fever & cold (consulting Dr. Kumar).',
        remarks: 'Will complete homework on return.',
        submittedAt: DateTime(2026, 12, 23, 9, 0),
        syncedToCloud: false,
      );

      final msg = leave.toWhatsAppMessage();
      expect(msg, contains('CHADALAWADA EM SCHOOL'));
      expect(msg, contains('PARENT LEAVE APPLICATION'));
      expect(msg, contains('Student Name: Aarav Rao'));
      expect(msg, contains('Class: Class 5'));
      expect(msg, contains('Section: A'));
      expect(msg, contains('Total Days: 2'));
      expect(
        msg,
        contains('Submitted through Chadalawada EM School Parent Connect App.'),
      );

      final uri = WhatsAppService.buildWhatsAppUri(msg);
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/${SchoolConfig.officialWhatsAppDigits}');
      expect(uri.toString(), contains('%0A')); // encoded newline
      expect(uri.toString(), contains('%26')); // encoded ampersand
      expect(uri.queryParameters['text'], msg); // round-trip integrity
    });

    test('staff leave message matches official staff format', () {
      final staffLeave = LeaveApplication(
        id: 'sl-1',
        ownerUid: 't-1',
        studentName: 'Lakshmi Devi',
        studentClass: 'Class Teacher',
        section: 'Casual Leave (CL)',
        parentName: 'Lakshmi Devi',
        parentMobile: '+919000000001',
        startDate: DateTime(2026, 12, 26),
        endDate: DateTime(2026, 12, 26),
        totalDays: 1,
        reason: 'Personal family function.',
        remarks: 'Lesson notes shared.',
        submittedAt: DateTime(2026, 12, 23, 10, 0),
        syncedToCloud: false,
        isStaffLeave: true,
        staffId: 'CEM-T001',
        designation: 'Class Teacher',
        leaveType: 'Casual Leave (CL)',
        handoverArrangement: 'Mr. Rao will cover Class 5 Maths.',
      );

      final msg = staffLeave.toWhatsAppMessage();
      expect(msg, contains('CHADALAWADA EM SCHOOL'));
      expect(msg, contains('STAFF LEAVE APPLICATION'));
      expect(msg, isNot(contains('PARENT LEAVE APPLICATION')));
      expect(msg, contains('Staff Name: Lakshmi Devi'));
      expect(msg, contains('Staff ID: CEM-T001'));
      expect(msg, contains('Designation: Class Teacher'));
      expect(msg, contains('Leave Type: Casual Leave (CL)'));
      expect(msg, contains('Class / Duty Arrangement:'));
      expect(msg, contains('Mr. Rao will cover Class 5 Maths.'));
      expect(msg, contains('Submitted through Chadalawada EM School Staff Portal.'));

      final uri = WhatsAppService.buildWhatsAppUri(msg);
      expect(uri.host, 'wa.me');
      expect(uri.path, '/${SchoolConfig.officialWhatsAppDigits}');
      expect(uri.queryParameters['text'], msg);
    });

    test('complaint message matches required official format', () {
      final complaint = ComplaintRecord(
        id: 'c-1',
        ownerUid: 'u-1',
        studentName: 'Meera Nair',
        studentClass: 'Class 3',
        section: 'B',
        parentName: 'Lakshmi Nair',
        parentMobile: '+919876543210',
        subject: 'Transportation Issues',
        description: 'Bus #4 arrived 25 minutes late at stop #7.',
        submissionDate: DateTime(2026, 12, 23),
        syncedToCloud: false,
      );

      final msg = complaint.toWhatsAppMessage();
      expect(msg, contains('CHADALAWADA EM SCHOOL'));
      expect(msg, contains('PARENT COMPLAINT'));
      expect(msg, contains('Complaint Subject: Transportation Issues'));
      expect(msg, contains('Bus #4 arrived 25 minutes late'));

      final uri = WhatsAppService.buildWhatsAppUri(msg);
      expect(uri.host, 'wa.me');
      expect(uri.path, '/917075387543');
      expect(uri.queryParameters['text'], msg);
    });
  });

  group('Validators', () {
    test('normalizes Indian mobile numbers', () {
      expect(Validators.normalizePhone('9876543210'), '+919876543210');
      expect(Validators.normalizePhone('91 98765-43210'), '+919876543210');
      expect(Validators.normalizePhone('+919876543210'), '+919876543210');
    });

    test('validates phone numbers properly', () {
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('', required: false), isNull);
    });

    test('validates OTP and optional Aadhaar', () {
      expect(Validators.otp('123456'), isNull);
      expect(Validators.otp('12345'), isNotNull);
      expect(Validators.optionalAadhaar(''), isNull);
      expect(Validators.optionalAadhaar('123456789012'), isNull);
      expect(Validators.optionalAadhaar('1234'), isNotNull);
    });
  });
}
