import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../config/school_config.dart';
import '../models/complaint_record.dart';
import '../services/auth_service.dart';
import '../services/repository_service.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/common_widgets.dart';

class ComplaintScreen extends StatefulWidget {
  const ComplaintScreen({super.key});

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentNameCtrl = TextEditingController();
  final _sectionCtrl = TextEditingController();
  final _parentNameCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  String? _selectedClass;
  String? _selectedSubject;
  bool _submitting = false;

  @override
  void dispose() {
    _studentNameCtrl.dispose();
    _sectionCtrl.dispose();
    _parentNameCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _previewAndSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final session = context.read<AuthService>().session;
    if (session == null) return;

    final draft = ComplaintRecord(
      id: const Uuid().v4(),
      ownerUid: session.uid,
      studentName: _studentNameCtrl.text.trim(),
      studentClass: _selectedClass!,
      section: _sectionCtrl.text.trim(),
      parentName: _parentNameCtrl.text.trim(),
      parentMobile: session.phoneNumber,
      subject: _selectedSubject!,
      description: _descriptionCtrl.text.trim(),
      submissionDate: DateTime.now(),
      syncedToCloud: false,
      backendStatus: null,
    );

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ComplaintConfirmationScreen(complaint: draft),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await context.read<RepositoryService>().saveComplaint(draft, session);
      final message = draft.toWhatsAppMessage();
      final result = await WhatsAppService.openWhatsAppWithMessage(message);

      if (!mounted) return;
      await showWhatsAppOutcomeDialog(
        context,
        result: result,
        formattedMessage: message,
        title: result.isSuccess ? 'Complaint Ready to Send' : 'WhatsApp Unavailable',
      );

      if (mounted) {
        _formKey.currentState?.reset();
        _studentNameCtrl.clear();
        _sectionCtrl.clear();
        _parentNameCtrl.clear();
        _descriptionCtrl.clear();
        setState(() {
          _selectedClass = null;
          _selectedSubject = null;
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;
    final todayFormatted = DateFormat('dd MMM yyyy').format(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(
              title: 'Submit Complaint',
              subtitle:
                  'Share your concern directly with the school administration on WhatsApp.',
              icon: Icons.report_problem_outlined,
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
                        labelText: 'Student Name *',
                        hintText: 'Enter student full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) =>
                          Validators.requiredText(v, 'Student Name', minLength: 2),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _selectedClass,
                      decoration: const InputDecoration(
                        labelText: 'Class *',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                      items: SchoolConfig.classes
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedClass = v),
                      validator: (v) => v == null ? 'Please select a class.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _sectionCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Section (Optional)',
                        hintText: 'e.g. A, B, C',
                        prefixIcon: Icon(Icons.grid_view_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _parentNameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Parent Name *',
                        hintText: 'Enter parent name',
                        prefixIcon: Icon(Icons.family_restroom_rounded),
                      ),
                      validator: (v) =>
                          Validators.requiredText(v, 'Parent Name', minLength: 2),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      initialValue: session?.phoneNumber ?? '',
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Parent Mobile Number',
                        prefixIcon: Icon(Icons.phone_android_rounded),
                        filled: true,
                        fillColor: AppTheme.softBlue,
                        helperText: 'Automatically populated from login',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      initialValue: todayFormatted,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Date of Submission',
                        prefixIcon: Icon(Icons.today_rounded),
                        filled: true,
                        fillColor: AppTheme.softBlue,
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      value: _selectedSubject,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Complaint Subject *',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: SchoolConfig.complaintSubjects
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedSubject = v),
                      validator: (v) =>
                          v == null ? 'Please select a complaint subject.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descriptionCtrl,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Complaint Description *',
                        hintText:
                            'Please describe the issue clearly so the school can address it quickly...',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => Validators.requiredText(
                        v,
                        'Complaint Description',
                        minLength: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _submitting ? null : _previewAndSubmit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 19),
              label: Text(_submitting ? 'OPENING WHATSAPP...' : 'SUBMIT COMPLAINT'),
            ),
            const SizedBox(height: 8),
            const Text(
              'You will review a confirmation summary before WhatsApp opens to ${SchoolConfig.officialWhatsAppDisplay}.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplaintConfirmationScreen extends StatelessWidget {
  const _ComplaintConfirmationScreen({required this.complaint});

  final ComplaintRecord complaint;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Complaint')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softBlue,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.skyBorder),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.fact_check_rounded, color: AppTheme.navy),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Review your complaint below before continuing to WhatsApp (${SchoolConfig.officialWhatsAppDisplay}).',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.navy,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DetailRow(label: 'Student Name', value: complaint.studentName),
                      const Divider(),
                      DetailRow(label: 'Class', value: complaint.studentClass),
                      const Divider(),
                      DetailRow(label: 'Section', value: complaint.section),
                      const Divider(),
                      DetailRow(label: 'Parent Name', value: complaint.parentName),
                      const Divider(),
                      DetailRow(label: 'Parent Mobile', value: complaint.parentMobile),
                      const Divider(),
                      DetailRow(label: 'Subject', value: complaint.subject),
                      const Divider(),
                      DetailRow(
                        label: 'Submission Date',
                        value: complaint.submissionDateFormatted,
                      ),
                      const Divider(),
                      DetailRow(label: 'Description', value: complaint.description),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(
                title: 'WhatsApp Message Preview',
                subtitle: 'This exact text will be pre-filled in WhatsApp',
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F6EC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: SelectableText(
                  complaint.toWhatsAppMessage(),
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: AppTheme.textPrimary,
                    height: 1.42,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.whatsappGreen,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.chat_rounded, size: 20),
                label: const Text('CONFIRM & OPEN WHATSAPP'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Go Back & Edit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
