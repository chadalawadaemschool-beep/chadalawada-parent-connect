import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../config/school_config.dart';
import '../../models/admission_record.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/school_logo.dart';

class AdmissionPreviewScreen extends StatelessWidget {
  const AdmissionPreviewScreen({
    super.key,
    required this.record,
    this.photoBytes,
  });

  final AdmissionRecord record;
  final Uint8List? photoBytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview Admission Application')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Mini PDF-style header card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SchoolLogo(size: 52),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              SchoolConfig.schoolName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                            const Text(
                              'ADMISSION PREVIEW',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.lightBlue,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'App No: ${record.applicationNumber}\nYear: ${record.academicYear}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 68,
                        height: 84,
                        decoration: BoxDecoration(
                          color: AppTheme.softBlue,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.navy),
                        ),
                        child: photoBytes != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Image.memory(
                                  photoBytes!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Center(
                                child: Text(
                                  'NO\nPHOTO',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Student Details'),
                      DetailRow(label: 'Full Name', value: record.studentFullName),
                      DetailRow(label: 'Date of Birth', value: record.dobFormatted),
                      DetailRow(label: 'Gender', value: record.gender),
                      DetailRow(label: 'Blood Group', value: record.bloodGroup),
                      DetailRow(label: 'Nationality', value: record.nationality),
                      DetailRow(label: 'Religion', value: record.religion),
                      DetailRow(label: 'Caste Category', value: record.casteCategory),
                      DetailRow(
                        label: 'Aadhaar',
                        value: record.aadhaarNumber.isEmpty
                            ? 'Not Provided'
                            : record.maskedAadhaar,
                      ),
                      DetailRow(
                        label: 'Class Applying',
                        value: record.classApplyingFor,
                      ),
                      DetailRow(label: 'Address', value: record.studentAddress),
                      const Divider(height: 24),
                      const SectionHeader(title: 'Parent / Guardian Details'),
                      DetailRow(label: "Father's Name", value: record.fatherName),
                      DetailRow(label: "Father's Mobile", value: record.fatherMobile),
                      DetailRow(
                        label: "Father's Job",
                        value: record.fatherOccupation,
                      ),
                      DetailRow(label: "Mother's Name", value: record.motherName),
                      DetailRow(label: "Mother's Mobile", value: record.motherMobile),
                      DetailRow(
                        label: "Mother's Job",
                        value: record.motherOccupation,
                      ),
                      if (record.guardianName.isNotEmpty ||
                          record.guardianContact.isNotEmpty) ...[
                        DetailRow(label: 'Guardian Name', value: record.guardianName),
                        DetailRow(
                          label: 'Relationship',
                          value: record.guardianRelationship,
                        ),
                        DetailRow(
                          label: 'Guardian Phone',
                          value: record.guardianContact,
                        ),
                      ],
                      const Divider(height: 24),
                      const SectionHeader(title: 'Admission & Previous School'),
                      DetailRow(label: 'Type', value: record.admissionType),
                      DetailRow(
                        label: 'Admission Date',
                        value: record.admissionDateFormatted,
                      ),
                      DetailRow(
                        label: 'Prev. School',
                        value: record.previousSchoolName,
                      ),
                      DetailRow(
                        label: 'Prev. Class',
                        value: record.previousClass,
                      ),
                      DetailRow(
                        label: 'Documents',
                        value: record.documentsReceived.isEmpty
                            ? 'None marked yet'
                            : record.documentsReceived.join(', '),
                      ),
                      DetailRow(label: 'Remarks', value: record.specialRemarks),
                      const Divider(height: 24),
                      const SectionHeader(title: 'Recorded By'),
                      DetailRow(label: 'Teacher Name', value: record.teacherName),
                      DetailRow(label: 'Teacher ID', value: record.teacherId),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                label: const Text('CONFIRM, SAVE & GENERATE PDF'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit Application'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
