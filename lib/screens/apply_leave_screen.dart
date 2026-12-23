import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../config/school_config.dart';
import '../models/leave_application.dart';
import '../services/auth_service.dart';
import '../services/repository_service.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/common_widgets.dart';

class ApplyLeaveScreen extends StatefulWidget {
  const ApplyLeaveScreen({super.key});

  @override
  State<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentNameCtrl = TextEditingController();
  final _parentNameCtrl = TextEditingController();
  final _sectionCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  String? _selectedClass;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  bool _submitting = false;

  int get _totalDays => LeaveApplication.calculateDays(_startDate, _endDate);

  @override
  void dispose() {
    _studentNameCtrl.dispose();
    _parentNameCtrl.dispose();
    _sectionCtrl.dispose();
    _reasonCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate) ? _startDate : _endDate,
      firstDate: _startDate,
      lastDate: DateTime(_startDate.year + 2),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  Future<void> _previewAndSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_totalDays <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Leave ending date cannot be before starting date.'),
        ),
      );
      return;
    }

    final session = context.read<AuthService>().session;
    if (session == null) return;

    final draft = LeaveApplication(
      id: const Uuid().v4(),
      ownerUid: session.uid,
      studentName: _studentNameCtrl.text.trim(),
      studentClass: _selectedClass!,
      section: _sectionCtrl.text.trim(),
      parentName: _parentNameCtrl.text.trim(),
      parentMobile: session.phoneNumber,
      startDate: _startDate,
      endDate: _endDate,
      totalDays: _totalDays,
      reason: _reasonCtrl.text.trim(),
      remarks: _remarksCtrl.text.trim(),
      submittedAt: DateTime.now(),
      syncedToCloud: false,
      backendStatus: null,
    );

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _LeaveConfirmationScreen(application: draft),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await context.read<RepositoryService>().saveLeaveApplication(draft, session);
      final message = draft.toWhatsAppMessage();
      final result = await WhatsAppService.openWhatsAppWithMessage(message);

      if (!mounted) return;
      await showWhatsAppOutcomeDialog(
        context,
        result: result,
        formattedMessage: message,
        title: result.isSuccess ? 'Leave Application Ready' : 'WhatsApp Unavailable',
      );

      if (mounted) {
        _formKey.currentState?.reset();
        _studentNameCtrl.clear();
        _parentNameCtrl.clear();
        _sectionCtrl.clear();
        _reasonCtrl.clear();
        _remarksCtrl.clear();
        setState(() {
          _selectedClass = null;
          _startDate = DateTime.now();
          _endDate = DateTime.now();
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;
    final dateFmt = DateFormat('dd MMM yyyy');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(
              title: 'Apply Leave',
              subtitle:
                  'Fill in student leave details. You will confirm before WhatsApp opens.',
              icon: Icons.event_note_rounded,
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
                        hintText: 'Enter full student name',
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
                        hintText: 'Enter parent / guardian name',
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
                    const Text(
                      'Leave Dates',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DatePickerTile(
                            label: 'Starting Date *',
                            value: dateFmt.format(_startDate),
                            onTap: _pickStartDate,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DatePickerTile(
                            label: 'Ending Date *',
                            value: dateFmt.format(_endDate),
                            onTap: _pickEndDate,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.softBlue,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.skyBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 18,
                            color: AppTheme.navy,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Total Leave Days',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.navy,
                              ),
                            ),
                          ),
                          Text(
                            '$_totalDays ${_totalDays == 1 ? 'Day' : 'Days'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.lightBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _reasonCtrl,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Reason for Leave *',
                        hintText:
                            'Briefly describe why your child needs leave...',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) =>
                          Validators.requiredText(v, 'Reason for Leave', minLength: 5),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _remarksCtrl,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Additional Remarks (Optional)',
                        hintText: 'Any additional note for the class teacher',
                        alignLabelWithHint: true,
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
              label: Text(
                _submitting ? 'OPENING WHATSAPP...' : 'SUBMIT LEAVE APPLICATION',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You will see a confirmation preview before WhatsApp opens to ${SchoolConfig.officialWhatsAppDisplay}.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.date_range_rounded,
                  size: 16,
                  color: AppTheme.lightBlue,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaveConfirmationScreen extends StatelessWidget {
  const _LeaveConfirmationScreen({required this.application});

  final LeaveApplication application;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Leave Application')),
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
                        'Please verify every detail below. Confirming will open WhatsApp with this application addressed to ${SchoolConfig.officialWhatsAppDisplay}.',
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
                      DetailRow(label: 'Student Name', value: application.studentName),
                      const Divider(),
                      DetailRow(label: 'Class', value: application.studentClass),
                      const Divider(),
                      DetailRow(label: 'Section', value: application.section),
                      const Divider(),
                      DetailRow(label: 'Parent Name', value: application.parentName),
                      const Divider(),
                      DetailRow(label: 'Parent Mobile', value: application.parentMobile),
                      const Divider(),
                      DetailRow(label: 'Leave From', value: application.startDateFormatted),
                      const Divider(),
                      DetailRow(label: 'Leave To', value: application.endDateFormatted),
                      const Divider(),
                      DetailRow(label: 'Total Days', value: '${application.totalDays}'),
                      const Divider(),
                      DetailRow(label: 'Reason', value: application.reason),
                      const Divider(),
                      DetailRow(
                        label: 'Remarks',
                        value: application.remarks.isEmpty ? 'None' : application.remarks,
                      ),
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
                  application.toWhatsAppMessage(),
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
