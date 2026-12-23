import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../config/school_config.dart';
import '../models/admission_record.dart';

/// Generates an official, publication-quality A4 Student Admission Application
/// Form PDF with Chadalawada EM School branding, logo, top-right student photo
/// (preserving aspect ratio), all Sections 1–6, exact declaration, signature
/// lines, and office-use-only block. Supports multi-page overflow automatically.
class PdfService {
  PdfService._();

  static final PdfColor _navy = PdfColor.fromInt(0xFF0F2A52);
  static final PdfColor _lightBlue = PdfColor.fromInt(0xFF2E86DE);
  static final PdfColor _softBlue = PdfColor.fromInt(0xFFEAF3FC);
  static final PdfColor _border = PdfColor.fromInt(0xFFCBD5E1);
  static final PdfColor _textDark = PdfColor.fromInt(0xFF1E293B);
  static final PdfColor _textMuted = PdfColor.fromInt(0xFF475569);

  static Future<Uint8List> generateAdmissionPdf({
    required AdmissionRecord record,
    Uint8List? studentPhotoBytes,
    Uint8List? logoBytesOverride,
  }) async {
    final doc = pw.Document(
      title: 'Admission Application - ${record.studentFullName}',
      author: SchoolConfig.schoolName,
      subject: 'Student Admission Application ${record.applicationNumber}',
    );

    pw.MemoryImage? logoImage;
    try {
      final bytes = logoBytesOverride ??
          (await rootBundle.load(SchoolConfig.logoAssetPath))
              .buffer
              .asUint8List();
      logoImage = pw.MemoryImage(bytes);
    } catch (_) {
      logoImage = null;
    }

    pw.MemoryImage? photoImage;
    if (studentPhotoBytes != null && studentPhotoBytes.isNotEmpty) {
      try {
        photoImage = pw.MemoryImage(studentPhotoBytes);
      } catch (_) {
        photoImage = null;
      }
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _border, width: 0.7)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${SchoolConfig.schoolName} | Official Admission Record | ${record.applicationNumber}',
                style: pw.TextStyle(fontSize: 8, color: _textMuted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: _textMuted),
              ),
            ],
          ),
        ),
        build: (context) => [
          _buildHeader(record, logoImage, photoImage),
          pw.SizedBox(height: 12),

          // SECTION 1: STUDENT DETAILS
          _buildSectionHeader('SECTION 1: STUDENT DETAILS'),
          _buildFieldGrid([
            _PdfField('Student Full Name', record.studentFullName, flex: 2),
            _PdfField('Date of Birth', record.dobFormatted),
          ]),
          _buildFieldGrid([
            _PdfField('Gender', record.gender),
            _PdfField('Blood Group', _orDash(record.bloodGroup)),
            _PdfField('Nationality', record.nationality),
          ]),
          _buildFieldGrid([
            _PdfField('Religion', _orDash(record.religion)),
            _PdfField('Caste Category', _orDash(record.casteCategory)),
            _PdfField(
              'Aadhaar Number',
              record.aadhaarNumber.trim().isEmpty
                  ? 'Not Provided'
                  : record.aadhaarConsentGiven
                      ? record.aadhaarNumber
                      : record.maskedAadhaar,
            ),
          ]),
          _buildSingleField('Student Address', record.studentAddress),
          pw.SizedBox(height: 10),

          // SECTION 2: PARENT / GUARDIAN DETAILS
          _buildSectionHeader('SECTION 2: PARENT / GUARDIAN DETAILS'),
          _buildSubLabel("Father's Details"),
          _buildFieldGrid([
            _PdfField("Father's Name", record.fatherName, flex: 2),
            _PdfField('Mobile Number', record.fatherMobile),
            _PdfField('Occupation', _orDash(record.fatherOccupation)),
          ]),
          pw.SizedBox(height: 4),
          _buildSubLabel("Mother's Details"),
          _buildFieldGrid([
            _PdfField("Mother's Name", record.motherName, flex: 2),
            _PdfField('Mobile Number', _orDash(record.motherMobile)),
            _PdfField('Occupation', _orDash(record.motherOccupation)),
          ]),
          if (record.guardianName.trim().isNotEmpty ||
              record.guardianContact.trim().isNotEmpty) ...[
            pw.SizedBox(height: 4),
            _buildSubLabel('Guardian Details'),
            _buildFieldGrid([
              _PdfField('Guardian Name', _orDash(record.guardianName), flex: 2),
              _PdfField('Relationship', _orDash(record.guardianRelationship)),
              _PdfField('Contact Number', _orDash(record.guardianContact)),
            ]),
          ],
          pw.SizedBox(height: 10),

          // SECTION 3: PREVIOUS SCHOOL DETAILS
          _buildSectionHeader('SECTION 3: PREVIOUS SCHOOL DETAILS'),
          _buildFieldGrid([
            _PdfField('Previous School Name', _orDash(record.previousSchoolName), flex: 2),
            _PdfField('Previous Class', _orDash(record.previousClass)),
          ]),
          pw.SizedBox(height: 10),

          // SECTION 4: ADMISSION DETAILS
          _buildSectionHeader('SECTION 4: ADMISSION DETAILS'),
          _buildFieldGrid([
            _PdfField('Class Applying For', record.classApplyingFor),
            _PdfField('Academic Year', record.academicYear),
            _PdfField('Admission Type', record.admissionType),
          ]),
          _buildFieldGrid([
            _PdfField('Admission Date', record.admissionDateFormatted),
            _PdfField('Submitted By (Teacher)', record.teacherName),
            _PdfField('Teacher ID', record.teacherId),
          ]),
          _buildFieldGrid([
            _PdfField('Submission Date', record.submissionDateFormatted),
            _PdfField('Submission Time', record.submissionTimeFormatted),
            _PdfField('Special Remarks', _orDash(record.specialRemarks)),
          ]),
          pw.SizedBox(height: 10),

          // SECTION 5: DOCUMENTS CHECKLIST
          _buildSectionHeader('SECTION 5: DOCUMENTS CHECKLIST'),
          _buildDocumentsChecklist(record.documentsReceived),
          pw.SizedBox(height: 10),

          // SECTION 6: DECLARATION
          _buildSectionHeader('SECTION 6: DECLARATION'),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: _softBlue,
              border: pw.Border.all(color: _border, width: 0.8),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Text(
              SchoolConfig.admissionDeclaration,
              style: pw.TextStyle(
                fontSize: 9.5,
                lineSpacing: 3,
                color: _textDark,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
          ),
          pw.SizedBox(height: 22),

          // SIGNATURES BLOCK
          pw.Row(
            children: [
              pw.Expanded(child: _signatureBox('Parent/Guardian Signature')),
              pw.SizedBox(width: 24),
              pw.Expanded(child: _signatureBox('Teacher Signature')),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            children: [
              pw.Expanded(child: _signatureBox('Office Verification')),
              pw.SizedBox(width: 24),
              pw.Expanded(child: _signatureBox("Principal's Signature")),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              'Date: ______________________',
              style: pw.TextStyle(fontSize: 9.5, color: _textDark),
            ),
          ),
          pw.SizedBox(height: 14),

          // OFFICE USE ONLY
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _navy, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'FOR OFFICE USE ONLY',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: _navy,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        'Admission Status:  [  ] Approved   [  ] Pending   [  ] Rejected',
                        style: pw.TextStyle(fontSize: 8.5, color: _textDark),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        'Student Admission No: ___________________',
                        style: pw.TextStyle(fontSize: 8.5, color: _textDark),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        'Allotted Section: ___________________',
                        style: pw.TextStyle(fontSize: 8.5, color: _textDark),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader(
    AdmissionRecord record,
    pw.MemoryImage? logoImage,
    pw.MemoryImage? photoImage,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _navy, width: 2),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // School logo
          pw.Container(
            width: 58,
            height: 58,
            margin: const pw.EdgeInsets.only(right: 10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _border, width: 0.7),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: logoImage != null
                ? pw.Padding(
                    padding: const pw.EdgeInsets.all(3),
                    child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                  )
                : pw.Center(
                    child: pw.Text(
                      'CEM',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: _navy,
                      ),
                    ),
                  ),
          ),
          // Center title + metadata
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  SchoolConfig.schoolName.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: _navy,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'STUDENT ADMISSION APPLICATION FORM',
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _lightBlue,
                    letterSpacing: 0.5,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _metaPill('Application No', record.applicationNumber),
                    _metaPill('Academic Year', record.academicYear),
                    _metaPill('Admission Date', record.admissionDateFormatted),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 10),
          // Student Photograph top-right (preserving aspect ratio)
          pw.Container(
            width: 78,
            height: 96,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _navy, width: 1),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              color: PdfColors.grey100,
            ),
            child: photoImage != null
                ? pw.ClipRRect(
                    horizontalRadius: 3,
                    verticalRadius: 3,
                    child: pw.Image(photoImage, fit: pw.BoxFit.cover),
                  )
                : pw.Center(
                    child: pw.Text(
                      'STUDENT\nPHOTO',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: _textMuted,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _metaPill(String label, String value) {
    return pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(
            text: '$label: ',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _textMuted,
            ),
          ),
          pw.TextSpan(
            text: value,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: _navy,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionHeader(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      margin: const pw.EdgeInsets.only(bottom: 5),
      decoration: pw.BoxDecoration(
        color: _navy,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  static pw.Widget _buildSubLabel(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 2, bottom: 2, top: 2),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: _lightBlue,
        ),
      ),
    );
  }

  static pw.Widget _buildFieldGrid(List<_PdfField> fields) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.6),
      columnWidths: {
        for (int i = 0; i < fields.length; i++)
          i: pw.FlexColumnWidth(fields[i].flex.toDouble()),
      },
      children: [
        pw.TableRow(
          children: fields
              .map(
                (f) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        f.label,
                        style: pw.TextStyle(
                          fontSize: 7.2,
                          fontWeight: pw.FontWeight.bold,
                          color: _textMuted,
                        ),
                      ),
                      pw.SizedBox(height: 1.5),
                      pw.Text(
                        f.value.trim().isEmpty ? '-' : f.value,
                        style: pw.TextStyle(fontSize: 9, color: _textDark),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  static pw.Widget _buildSingleField(String label, String value) {
    return _buildFieldGrid([_PdfField(label, value)]);
  }

  static pw.Widget _buildDocumentsChecklist(List<String> received) {
    final allDocs = SchoolConfig.admissionDocumentsChecklist;
    final rows = <pw.Widget>[];
    for (int i = 0; i < allDocs.length; i += 2) {
      final left = allDocs[i];
      final right = i + 1 < allDocs.length ? allDocs[i + 1] : null;
      rows.add(
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
          child: pw.Row(
            children: [
              pw.Expanded(child: _checkItem(left, received.contains(left))),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: right != null
                    ? _checkItem(right, received.contains(right))
                    : pw.SizedBox(),
              ),
            ],
          ),
        ),
      );
    }
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border, width: 0.6),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
      ),
      child: pw.Column(children: rows),
    );
  }

  static pw.Widget _checkItem(String label, bool checked) {
    return pw.Row(
      children: [
        pw.Container(
          width: 10,
          height: 10,
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _navy, width: 0.8),
            color: checked ? _navy : PdfColors.white,
          ),
          child: checked
              ? pw.CustomPaint(
                  size: const PdfPoint(8, 8),
                  painter: (PdfGraphics canvas, PdfPoint size) {
                    canvas
                      ..setStrokeColor(PdfColors.white)
                      ..setLineWidth(1.4)
                      ..moveTo(1.2, 4.0)
                      ..lineTo(3.2, 1.8)
                      ..lineTo(7.0, 6.4)
                      ..strokePath();
                  },
                )
              : null,
        ),
        pw.SizedBox(width: 5),
        pw.Expanded(
          child: pw.Text(
            label,
            style: pw.TextStyle(fontSize: 8.3, color: _textDark),
          ),
        ),
      ],
    );
  }

  static pw.Widget _signatureBox(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          height: 20,
          decoration: pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: _textDark, width: 0.7),
            ),
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: _navy,
          ),
        ),
      ],
    );
  }

  static String _orDash(String value) => value.trim().isEmpty ? '-' : value.trim();
}

class _PdfField {
  const _PdfField(this.label, this.value, {this.flex = 1});

  final String label;
  final String value;
  final int flex;
}
