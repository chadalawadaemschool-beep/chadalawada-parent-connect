import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../config/school_config.dart';
import '../../models/admission_record.dart';
import '../../models/user_session.dart';
import '../../services/auth_service.dart';
import '../../services/downloads_service.dart';
import '../../services/image_service.dart';
import '../../services/pdf_service.dart';
import '../../services/repository_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/common_widgets.dart';
import 'admission_preview_screen.dart';
import 'admission_success_screen.dart';

class AdmissionFormScreen extends StatefulWidget {
  const AdmissionFormScreen({super.key, this.existingRecord});

  /// Non-null when an authorized Teacher/Admin edits an existing record.
  final AdmissionRecord? existingRecord;

  @override
  State<AdmissionFormScreen> createState() => _AdmissionFormScreenState();
}

class _AdmissionFormScreenState extends State<AdmissionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Student personal details
  final _studentNameCtrl = TextEditingController();
  final _aadhaarCtrl = TextEditingController();
  final _nationalityCtrl = TextEditingController(text: 'Indian');
  final _religionCtrl = TextEditingController();
  final _previousSchoolCtrl = TextEditingController();
  final _previousClassCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  // Father
  final _fatherNameCtrl = TextEditingController();
  final _fatherMobileCtrl = TextEditingController();
  final _fatherOccCtrl = TextEditingController();

  // Mother
  final _motherNameCtrl = TextEditingController();
  final _motherMobileCtrl = TextEditingController();
  final _motherOccCtrl = TextEditingController();

  // Guardian (optional)
  final _guardianNameCtrl = TextEditingController();
  final _guardianRelCtrl = TextEditingController();
  final _guardianMobileCtrl = TextEditingController();

  // Additional info
  final _remarksCtrl = TextEditingController();

  DateTime _dob = DateTime(2019, 6, 15);
  DateTime _admissionDate = DateTime.now();
  String _gender = SchoolConfig.genders.first;
  String? _bloodGroup;
  String? _casteCategory;
  String _classApplyingFor = SchoolConfig.classes.first;
  String _academicYear = SchoolConfig.defaultAcademicYear;
  String _admissionType = SchoolConfig.admissionTypes.first;
  bool _aadhaarConsent = false;
  final Set<String> _documentsReceived = {};

  // Student photo state
  Uint8List? _pendingPhotoBytes; // captured preview before "Use Photo"
  Uint8List? _confirmedPhotoBytes;
  String? _confirmedPhotoPath;
  bool _photoAwaitingConfirmation = false;
  bool _pickingPhoto = false;
  bool _generatingPdf = false;
  String? _draftAppNumber;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRecord;
    if (existing != null) {
      _draftAppNumber = existing.applicationNumber;
      _studentNameCtrl.text = existing.studentFullName;
      _dob = existing.dateOfBirth;
      _gender = existing.gender;
      _bloodGroup = existing.bloodGroup.isEmpty ? null : existing.bloodGroup;
      _aadhaarCtrl.text = existing.aadhaarNumber;
      _aadhaarConsent = existing.aadhaarConsentGiven;
      _nationalityCtrl.text = existing.nationality;
      _religionCtrl.text = existing.religion;
      _casteCategory =
          existing.casteCategory.isEmpty ? null : existing.casteCategory;
      _previousSchoolCtrl.text = existing.previousSchoolName;
      _previousClassCtrl.text = existing.previousClass;
      _classApplyingFor = existing.classApplyingFor;
      _academicYear = existing.academicYear;
      _admissionType = existing.admissionType;
      _admissionDate = existing.admissionDate;
      _addressCtrl.text = existing.studentAddress;
      _fatherNameCtrl.text = existing.fatherName;
      _fatherMobileCtrl.text = existing.fatherMobile;
      _fatherOccCtrl.text = existing.fatherOccupation;
      _motherNameCtrl.text = existing.motherName;
      _motherMobileCtrl.text = existing.motherMobile;
      _motherOccCtrl.text = existing.motherOccupation;
      _guardianNameCtrl.text = existing.guardianName;
      _guardianRelCtrl.text = existing.guardianRelationship;
      _guardianMobileCtrl.text = existing.guardianContact;
      _remarksCtrl.text = existing.specialRemarks;
      _documentsReceived.addAll(existing.documentsReceived);
      _confirmedPhotoPath = existing.photoLocalPath;
      _loadExistingPhoto(existing);
    }
  }

  Future<void> _loadExistingPhoto(AdmissionRecord record) async {
    final bytes = await context.read<RepositoryService>().resolvePhotoBytes(record);
    if (mounted && bytes != null) {
      setState(() => _confirmedPhotoBytes = bytes);
    }
  }

  @override
  void dispose() {
    _studentNameCtrl.dispose();
    _aadhaarCtrl.dispose();
    _nationalityCtrl.dispose();
    _religionCtrl.dispose();
    _previousSchoolCtrl.dispose();
    _previousClassCtrl.dispose();
    _addressCtrl.dispose();
    _fatherNameCtrl.dispose();
    _fatherMobileCtrl.dispose();
    _fatherOccCtrl.dispose();
    _motherNameCtrl.dispose();
    _motherMobileCtrl.dispose();
    _motherOccCtrl.dispose();
    _guardianNameCtrl.dispose();
    _guardianRelCtrl.dispose();
    _guardianMobileCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto({required bool fromCamera}) async {
    setState(() => _pickingPhoto = true);
    try {
      final file = fromCamera
          ? await ImageService.pickFromCamera()
          : await ImageService.pickFromGallery();
      if (file == null) return;

      final rawBytes = await file.readAsBytes();
      final tag = _draftAppNumber ?? const Uuid().v4();
      final processed = await ImageService.processAndSave(rawBytes, fileTag: tag);

      if (!mounted) return;
      setState(() {
        _pendingPhotoBytes = processed.bytes;
        _confirmedPhotoPath = processed.savedPath;
        _photoAwaitingConfirmation = true;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'camera_access_denied'
                ? 'Camera permission denied. Please enable Camera permission in Android Settings.'
                : 'Could not access ${fromCamera ? 'camera' : 'gallery'}: ${e.message}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error processing photograph: $e')),
      );
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  void _confirmPhoto() {
    if (_pendingPhotoBytes == null) return;
    setState(() {
      _confirmedPhotoBytes = _pendingPhotoBytes;
      _pendingPhotoBytes = null;
      _photoAwaitingConfirmation = false;
    });
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob,
      firstDate: DateTime(now.year - 25),
      lastDate: now,
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _pickAdmissionDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _admissionDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _admissionDate = picked);
  }

  Future<void> _onSubmitPressed() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all highlighted mandatory fields.'),
        ),
      );
      return;
    }

    if (_aadhaarCtrl.text.trim().isNotEmpty && !_aadhaarConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please confirm parent consent before storing an Aadhaar number, or leave it blank.',
          ),
        ),
      );
      return;
    }

    if (_photoAwaitingConfirmation && _pendingPhotoBytes != null) {
      _confirmPhoto();
    }

    final session = context.read<AuthService>().session;
    final repo = context.read<RepositoryService>();
    if (session == null || !session.role.canAccessAdmissions) return;

    final now = DateTime.now();
    final appNumber = widget.existingRecord?.applicationNumber ??
        _draftAppNumber ??
        repo.generateApplicationNumber(_academicYear);
    _draftAppNumber = appNumber;

    final draft = AdmissionRecord(
      id: widget.existingRecord?.id ?? const Uuid().v4(),
      applicationNumber: appNumber,
      academicYear: _academicYear,
      admissionDate: _admissionDate,
      admissionType: _admissionType,
      studentFullName: _studentNameCtrl.text.trim(),
      dateOfBirth: _dob,
      gender: _gender,
      bloodGroup: _bloodGroup ?? '',
      aadhaarNumber: _aadhaarCtrl.text.trim(),
      aadhaarConsentGiven: _aadhaarConsent,
      nationality: _nationalityCtrl.text.trim(),
      religion: _religionCtrl.text.trim(),
      casteCategory: _casteCategory ?? '',
      previousSchoolName: _previousSchoolCtrl.text.trim(),
      previousClass: _previousClassCtrl.text.trim(),
      classApplyingFor: _classApplyingFor,
      studentAddress: _addressCtrl.text.trim(),
      fatherName: _fatherNameCtrl.text.trim(),
      fatherMobile: Validators.normalizePhone(_fatherMobileCtrl.text),
      fatherOccupation: _fatherOccCtrl.text.trim(),
      motherName: _motherNameCtrl.text.trim(),
      motherMobile: _motherMobileCtrl.text.trim().isEmpty
          ? ''
          : Validators.normalizePhone(_motherMobileCtrl.text),
      motherOccupation: _motherOccCtrl.text.trim(),
      guardianName: _guardianNameCtrl.text.trim(),
      guardianRelationship: _guardianRelCtrl.text.trim(),
      guardianContact: _guardianMobileCtrl.text.trim().isEmpty
          ? ''
          : Validators.normalizePhone(_guardianMobileCtrl.text),
      specialRemarks: _remarksCtrl.text.trim(),
      documentsReceived: _documentsReceived.toList(),
      teacherUid: widget.existingRecord?.teacherUid ?? session.uid,
      teacherName: widget.existingRecord?.teacherName ??
          (session.displayName ?? 'Authorized Teacher'),
      teacherId: widget.existingRecord?.teacherId ??
          (session.teacherId ?? 'CEM-STAFF'),
      submittedAt: now,
      photoLocalPath: _confirmedPhotoPath,
      photoStorageUrl: widget.existingRecord?.photoStorageUrl,
      syncedToCloud: false,
    );

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdmissionPreviewScreen(
          record: draft,
          photoBytes: _confirmedPhotoBytes,
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    await _generateSaveAndFinish(draft, session);
  }

  Future<void> _generateSaveAndFinish(
    AdmissionRecord draft,
    UserSession session,
  ) async {
    setState(() => _generatingPdf = true);
    try {
      // 1. Generate official A4 PDF with embedded school logo + student photo.
      final pdfBytes = await PdfService.generateAdmissionPdf(
        record: draft,
        studentPhotoBytes: _confirmedPhotoBytes,
      );

      // 2. Automatically save PDF to Android Downloads/ChadalawadaEMSchool/.
      final safeStudent = draft.studentFullName
          .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      final fileName = '${draft.applicationNumber}_$safeStudent.pdf';

      final savedPdf = await DownloadsService.saveAdmissionPdf(
        fileName: fileName,
        pdfBytes: pdfBytes,
      );

      // 3. Persist admission record (+ Firebase Storage upload if configured).
      final recordWithPdf = draft.copyWith(
        pdfLocalUri: savedPdf.uri,
        pdfDisplayPath: savedPdf.displayPath,
      );

      final savedRecord = await context.read<RepositoryService>().saveAdmission(
            record: recordWithPdf,
            session: session,
            photoBytes: _confirmedPhotoBytes,
            pdfBytes: pdfBytes,
          );

      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AdmissionSuccessScreen(
            record: savedRecord,
            pdfBytes: pdfBytes,
            savedPdf: savedPdf,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // Never lose entered form details — offer immediate retry.
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('PDF Generation / Save Failed'),
          content: Text(
            'Your entered admission details are still safely on screen.\n\nError: $e',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Edit Form'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(96, 42)),
              onPressed: () {
                Navigator.of(ctx).pop();
                _generateSaveAndFinish(draft, session);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;

    // Hard role-based guard: Parents may NEVER access this module.
    if (session == null || !session.role.canAccessAdmissions) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restricted Access')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 52, color: AppTheme.danger),
                SizedBox(height: 12),
                Text(
                  'Teachers & Authorized Staff Only',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'The Student Admission Form module is restricted to authorized school staff.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final dateFmt = DateFormat('dd MMM yyyy');
    final timeFmt = DateFormat('hh:mm a');
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingRecord != null
              ? 'Edit Admission'
              : 'Student Admission Form',
        ),
      ),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DemoModeBanner(compact: true),
                  const SizedBox(height: 14),

                  // PROMINENT STUDENT PHOTOGRAPH SECTION
                  const SectionHeader(
                    title: 'STUDENT PHOTOGRAPH',
                    subtitle: 'Captured photo appears at top-right of the A4 PDF',
                    icon: Icons.camera_alt_rounded,
                  ),
                  _buildPhotoCard(),
                  const SizedBox(height: 20),

                  // SECTION 1: STUDENT PERSONAL DETAILS
                  const SectionHeader(
                    title: '1. Student Personal Details',
                    icon: Icons.person_outline_rounded,
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _studentNameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Student Full Name *',
                            ),
                            validator: (v) => Validators.requiredText(
                              v,
                              'Student Full Name',
                              minLength: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: _pickDob,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      labelText: 'Date of Birth *',
                                      prefixIcon: Icon(Icons.cake_outlined, size: 19),
                                    ),
                                    child: Text(
                                      dateFmt.format(_dob),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _gender,
                                  decoration: const InputDecoration(
                                    labelText: 'Gender *',
                                  ),
                                  items: SchoolConfig.genders
                                      .map(
                                        (g) => DropdownMenuItem(
                                          value: g,
                                          child: Text(g),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _gender = v ?? 'Male'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _bloodGroup,
                                  decoration: const InputDecoration(
                                    labelText: 'Blood Group',
                                  ),
                                  items: SchoolConfig.bloodGroups
                                      .map(
                                        (b) => DropdownMenuItem(
                                          value: b,
                                          child: Text(b),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _bloodGroup = v),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _nationalityCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Nationality *',
                                  ),
                                  validator: (v) => Validators.requiredText(
                                    v,
                                    'Nationality',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _religionCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Religion (Optional)',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _casteCategory,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Caste Category',
                                  ),
                                  items: SchoolConfig.casteCategories
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(
                                            c,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _casteCategory = v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _aadhaarCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(12),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Aadhaar Number (Optional)',
                              helperText: 'Collect only if necessary with parent consent',
                            ),
                            validator: Validators.optionalAadhaar,
                            onChanged: (_) => setState(() {}),
                          ),
                          if (_aadhaarCtrl.text.trim().isNotEmpty)
                            CheckboxListTile(
                              value: _aadhaarConsent,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text(
                                'Parent/guardian consent obtained to record Aadhaar number.',
                                style: TextStyle(fontSize: 12.5),
                              ),
                              onChanged: (v) =>
                                  setState(() => _aadhaarConsent = v ?? false),
                            ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _classApplyingFor,
                                  decoration: const InputDecoration(
                                    labelText: 'Class Applying For *',
                                  ),
                                  items: SchoolConfig.classes
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) => setState(
                                    () => _classApplyingFor =
                                        v ?? SchoolConfig.classes.first,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _academicYear,
                                  decoration: const InputDecoration(
                                    labelText: 'Academic Year *',
                                  ),
                                  items: SchoolConfig.academicYears
                                      .map(
                                        (y) => DropdownMenuItem(
                                          value: y,
                                          child: Text(y),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) => setState(
                                    () => _academicYear =
                                        v ?? SchoolConfig.defaultAcademicYear,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _addressCtrl,
                            maxLines: 3,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Student Address *',
                              alignLabelWithHint: true,
                            ),
                            validator: (v) => Validators.requiredText(
                              v,
                              'Student Address',
                              minLength: 5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // SECTION 2: PARENT / GUARDIAN DETAILS
                  const SectionHeader(
                    title: '2. Parent & Guardian Details',
                    icon: Icons.family_restroom_rounded,
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            "Father's Details",
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.lightBlue,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _fatherNameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: "Father's Name *",
                            ),
                            validator: (v) =>
                                Validators.requiredText(v, "Father's Name"),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _fatherMobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: "Father's Mobile *",
                                  ),
                                  validator: (v) => Validators.phone(
                                    v,
                                    label: "Father's Mobile",
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _fatherOccCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Occupation',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          const Text(
                            "Mother's Details",
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.lightBlue,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _motherNameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: "Mother's Name *",
                            ),
                            validator: (v) =>
                                Validators.requiredText(v, "Mother's Name"),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _motherMobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: "Mother's Mobile",
                                  ),
                                  validator: (v) => Validators.phone(
                                    v,
                                    required: false,
                                    label: "Mother's Mobile",
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _motherOccCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Occupation',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          const Text(
                            'Guardian Details (Optional)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.lightBlue,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _guardianNameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Guardian Name',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _guardianRelCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Relationship',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _guardianMobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'Contact Number',
                                  ),
                                  validator: (v) => Validators.phone(
                                    v,
                                    required: false,
                                    label: 'Guardian Contact',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // SECTION 3: ADDITIONAL & PREVIOUS SCHOOL INFO
                  const SectionHeader(
                    title: '3. Admission & Previous School',
                    icon: Icons.assignment_outlined,
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _admissionType,
                                  decoration: const InputDecoration(
                                    labelText: 'Admission Type *',
                                  ),
                                  items: SchoolConfig.admissionTypes
                                      .map(
                                        (t) => DropdownMenuItem(
                                          value: t,
                                          child: Text(t),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) => setState(
                                    () => _admissionType = v ?? 'New Admission',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: InkWell(
                                  onTap: _pickAdmissionDate,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      labelText: 'Admission Date *',
                                    ),
                                    child: Text(
                                      dateFmt.format(_admissionDate),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _previousSchoolCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Previous School Name (Optional)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _previousClassCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Previous Class (Optional)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _remarksCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Special Remarks (Optional)',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Documents Received (Checklist)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ...SchoolConfig.admissionDocumentsChecklist.map(
                            (doc) => CheckboxListTile(
                              value: _documentsReceived.contains(doc),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(
                                doc,
                                style: const TextStyle(fontSize: 13),
                              ),
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _documentsReceived.add(doc);
                                  } else {
                                    _documentsReceived.remove(doc);
                                  }
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // SECTION 4: AUTO-CAPTURED TEACHER INFORMATION
                  const SectionHeader(
                    title: '4. Teacher Information (Auto-Captured)',
                    icon: Icons.badge_outlined,
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          DetailRow(
                            label: 'Teacher Name',
                            value: session.displayName ?? 'Authorized Teacher',
                          ),
                          const Divider(),
                          DetailRow(
                            label: 'Teacher ID',
                            value: session.teacherId ?? 'CEM-STAFF',
                          ),
                          const Divider(),
                          DetailRow(
                            label: 'Submission Date',
                            value: dateFmt.format(now),
                          ),
                          const Divider(),
                          DetailRow(
                            label: 'Submission Time',
                            value: timeFmt.format(now),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton.icon(
                    onPressed: _generatingPdf ? null : _onSubmitPressed,
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 21),
                    label: const Text('SUBMIT & GENERATE PDF'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Next step: Preview the complete application before saving and generating the official A4 PDF.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          if (_generatingPdf)
            Container(
              color: Colors.black.withValues(alpha: 0.45),
              alignment: Alignment.center,
              child: Card(
                margin: const EdgeInsets.all(32),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      CircularProgressIndicator(color: AppTheme.navy),
                      SizedBox(height: 16),
                      Text(
                        'Generating official A4 PDF\nand saving to Downloads...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPhotoCard() {
    final activeBytes = _photoAwaitingConfirmation
        ? _pendingPhotoBytes
        : _confirmedPhotoBytes;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 102,
                  height: 126,
                  decoration: BoxDecoration(
                    color: AppTheme.softBlue,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: activeBytes != null
                          ? AppTheme.navy
                          : AppTheme.skyBorder,
                      width: 1.5,
                    ),
                  ),
                  child: activeBytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            activeBytes,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              size: 40,
                              color: AppTheme.lightBlue,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'No Photo',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_photoAwaitingConfirmation) ...[
                        const Text(
                          'Preview Ready',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            backgroundColor: AppTheme.success,
                          ),
                          onPressed: _confirmPhoto,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Use Photo'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(42),
                          ),
                          onPressed: _pickingPhoto
                              ? null
                              : () => _capturePhoto(fromCamera: true),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: const Text('Retake Photo'),
                        ),
                      ] else ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                          ),
                          onPressed: _pickingPhoto
                              ? null
                              : () => _capturePhoto(fromCamera: true),
                          icon: _pickingPhoto
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.photo_camera_rounded, size: 19),
                          label: Text(
                            activeBytes != null ? 'Retake Photo' : 'Take Photo',
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                          ),
                          onPressed: _pickingPhoto
                              ? null
                              : () => _capturePhoto(fromCamera: false),
                          icon: const Icon(Icons.photo_library_rounded, size: 18),
                          label: const Text('Choose from Gallery'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Photos are automatically oriented, resized, and compressed for sharp A4 PDF printing.',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
