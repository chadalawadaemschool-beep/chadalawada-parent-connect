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

class StaffLeaveScreen extends StatefulWidget {
  const StaffLeaveScreen({super.key});

  @override
  State<StaffLeaveScreen> createState() => _StaffLeaveScreenState();
}

class _StaffLeaveScreenState extends State<StaffLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _staffNameCtrl = TextEditingController();
  final _staffIdCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _handoverCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();

  String? _selectedDesignation = SchoolConfig.staffDesignations.first;
  String? _selectedLeaveType = SchoolConfig.staffLeaveTypes.first;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  bool _submitting = false;
  bool _seededFromSession = false;

  int get _totalDays => LeaveApplication.calculateDays(_startDate, _endDate);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_seededFromSession) {
      final session = context.read<AuthService>().session;
      if (session != null) {
        if ((session.displayName ?? '').trim().isNotEmpty) {
          _staffNameCtrl.text = session.displayName!;
        }
        if ((session.teacherId ?? '').trim().isNotEmpty) {
          _staffIdCtrl.text = session.teacherId!;
        }
      }
      _seededFromSession = true;
    }
  }

  @override
  void dispose() {
    _staffNameCtrl.dispose();
    _staffIdCtrl.dispose();
    _reasonCtrl.dispose();
    _handoverCtrl.dispose();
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
      studentName: _staffNameCtrl.text.trim(),
      studentClass: _selectedDesignation!,
      section: _selectedLeaveType!,
      parentName: _staffNameCtrl.text.trim(),
      parentMobile: session.phoneNumber,
      startDate: _startDate,
      endDate: _endDate,
      totalDays: _totalDays,
      reason: _reasonCtrl.text.trim(),
      remarks: _remarksCtrl.text.trim(),
      submittedAt: DateTime.now(),
      syncedToCloud: false,
      backendStatus: null,
      isStaffLeave: true,
      staffId: _staffIdCtrl.text.trim(),
      designation: _selectedDesignation!,
      leaveType: _selectedLeaveType!,
      handoverArrangement: _handoverCtrl.text.trim(),
    );

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _StaffLeaveConfirmationScreen(application: draft),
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
        title: result.isSuccess
            ? 'Staff Leave Application Ready'
            : 'WhatsApp Unavailable',
      );

      if (mounted) {
        _reasonCtrl.clear();
        _handoverCtrl.clear();
        _remarksCtrl.clear();
        setState(() {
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
              title: 'Staff Leave Application',
              subtitle:
                  'Submit your staff leave request directly to the school office via WhatsApp.',
              icon: Icons.badge_rounded,
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _staffNameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Staff Name *',
                        hintText: 'Enter your full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) =>
                          Validators.requiredText(v, 'Staff Name', minLength: 2),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _staffIdCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Staff / Teacher ID (Optional)',
                        hintText: 'e.g. CEM-T001',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _selectedDesignation,
                      decoration: const InputDecoration(
                        labelText: 'Designation *',
                        prefixIcon: Icon(Icons.work_outline_rounded),
                      ),
                      items: SchoolConfig.staffDesignations
                          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedDesignation = v),
                      validator: (v) =>
                          v == null ? 'Please select your designation.' : null,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _selectedLeaveType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Leave Type *',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: SchoolConfig.staffLeaveTypes
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedLeaveType = v),
                      validator: (v) =>
                          v == null ? 'Please select a leave type.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      initialValue: session?.phoneNumber ?? '',
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Registered Mobile Number',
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
                      'Leave Dates & Details',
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
                          child: _StaffDateTile(
                            label: 'Starting Date *',
                            value: dateFmt.format(_startDate),
                            onTap: _pickStartDate,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StaffDateTile(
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
                        hintText: 'Briefly describe the reason for leave...',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) =>
                          Validators.requiredText(v, 'Reason for Leave', minLength: 5),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _handoverCtrl,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Class / Duty Handover Arrangement (Optional)',
                        hintText: 'e.g. Substitute teacher or classes covered',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _remarksCtrl,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Additional Remarks (Optional)',
                        hintText: 'Any additional note for the Principal / Admin',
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
                _submitting
                    ? 'OPENING WHATSAPP...'
                    : 'SUBMIT STAFF LEAVE APPLICATION',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You will review a confirmation preview before WhatsApp opens to ${SchoolConfig.officialWhatsAppDisplay}.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaffDateTile extends StatelessWidget {
  const _StaffDateTile({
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

class _StaffLeaveConfirmationScreen extends StatelessWidget {
  const _StaffLeaveConfirmationScreen({required this.application});

  final LeaveApplication application;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Staff Leave')),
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
                        'Please verify every detail below. Confirming will open WhatsApp addressed to ${SchoolConfig.officialWhatsAppDisplay}.',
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
                      DetailRow(label: 'Staff Name', value: application.parentName),
                      const Divider(),
                      DetailRow(
                        label: 'Staff ID',
                        value: application.staffId.isEmpty
                            ? 'Not Specified'
                            : application.staffId,
                      ),
                      const Divider(),
                      DetailRow(label: 'Designation', value: application.designation),
                      const Divider(),
                      DetailRow(label: 'Leave Type', value: application.leaveType),
                      const Divider(),
                      DetailRow(label: 'Mobile', value: application.parentMobile),
                      const Divider(),
                      DetailRow(
                        label: 'Leave From',
                        value: application.startDateFormatted,
                      ),
                      const Divider(),
                      DetailRow(label: 'Leave To', value: application.endDateFormatted),
                      const Divider(),
                      DetailRow(label: 'Total Days', value: '${application.totalDays}'),
                      const Divider(),
                      DetailRow(label: 'Reason', value: application.reason),
                      const Divider(),
                      DetailRow(
                        label: 'Handover',
                        value: application.handoverArrangement.isEmpty
                            ? 'None'
                            : application.handoverArrangement,
                      ),
                      const Divider(),
                      DetailRow(
                        label: 'Remarks',
                        value: application.remarks.isEmpty
                            ? 'None'
                            : application.remarks,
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
