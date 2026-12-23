import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/complaint_record.dart';
import '../../models/leave_application.dart';
import '../../models/user_session.dart';
import '../../services/auth_service.dart';
import '../../services/repository_service.dart';
import '../../services/whatsapp_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

/// Admin-only Inbox showing ALL submitted parent leave applications,
/// parent complaints, and staff leave applications in one place.
///
/// Admins can search, review full details, call or reply directly on WhatsApp,
/// and update real status flags (synced to Firestore when configured).
class AdminInboxScreen extends StatefulWidget {
  const AdminInboxScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<AdminInboxScreen> createState() => _AdminInboxScreenState();
}

class _AdminInboxScreenState extends State<AdminInboxScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<LeaveApplication> _filterLeaves(List<LeaveApplication> items) {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((e) {
      return e.studentName.toLowerCase().contains(q) ||
          e.parentName.toLowerCase().contains(q) ||
          e.studentClass.toLowerCase().contains(q) ||
          e.designation.toLowerCase().contains(q) ||
          e.leaveType.toLowerCase().contains(q) ||
          e.parentMobile.toLowerCase().contains(q) ||
          e.reason.toLowerCase().contains(q);
    }).toList();
  }

  List<ComplaintRecord> _filterComplaints(List<ComplaintRecord> items) {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((e) {
      return e.studentName.toLowerCase().contains(q) ||
          e.parentName.toLowerCase().contains(q) ||
          e.studentClass.toLowerCase().contains(q) ||
          e.subject.toLowerCase().contains(q) ||
          e.parentMobile.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;
    final repo = context.watch<RepositoryService>();

    // Strict Admin-only guard.
    if (session == null || !session.role.isAdmin) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_rounded, size: 52, color: AppTheme.danger),
              SizedBox(height: 12),
              Text(
                'Admin Access Only',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navy,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Only school administrators can review all parent messages and complaints.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final parentLeaves = _filterLeaves(
      repo.leaves.where((e) => !e.isStaffLeave).toList(),
    );
    final staffLeaves = _filterLeaves(
      repo.leaves.where((e) => e.isStaffLeave).toList(),
    );
    final complaints = _filterComplaints(repo.complaints);

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(
                  title: 'Admin Inbox',
                  subtitle:
                      'Review all parent leave messages, complaints, and staff leaves.',
                  icon: Icons.inbox_rounded,
                ),
                if (!repo.isCloudConfigured) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlue,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.skyBorder),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 16,
                          color: AppTheme.navy,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Showing submissions saved on this device. Connect Firebase to sync messages sent from parents’ phones automatically.',
                            style: TextStyle(
                              fontSize: 11.8,
                              color: AppTheme.navy,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by name, class, subject, or phone',
                    prefixIcon: const Icon(Icons.search_rounded),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.softBlue,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.skyBorder),
                  ),
                  child: TabBar(
                    indicator: BoxDecoration(
                      color: AppTheme.navy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppTheme.navy,
                    dividerColor: Colors.transparent,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                    tabs: [
                      Tab(text: 'Leaves (${parentLeaves.length})'),
                      Tab(text: 'Complaints (${complaints.length})'),
                      Tab(text: 'Staff (${staffLeaves.length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => repo.loadAll(session),
              child: TabBarView(
                children: [
                  _AdminLeavesTab(
                    leaves: parentLeaves,
                    emptyTitle: 'No Parent Leave Messages',
                    emptySubtitle:
                        'Parent leave applications submitted in the app will appear here.',
                    session: session,
                  ),
                  _AdminComplaintsTab(
                    complaints: complaints,
                    session: session,
                  ),
                  _AdminLeavesTab(
                    leaves: staffLeaves,
                    emptyTitle: 'No Staff Leave Requests',
                    emptySubtitle:
                        'Staff leave applications submitted in the app will appear here.',
                    session: session,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminLeavesTab extends StatelessWidget {
  const _AdminLeavesTab({
    required this.leaves,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.session,
  });

  final List<LeaveApplication> leaves;
  final String emptyTitle;
  final String emptySubtitle;
  final UserSession session;

  @override
  Widget build(BuildContext context) {
    if (leaves.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 36),
          const Icon(
            Icons.mark_email_read_outlined,
            size: 56,
            color: AppTheme.skyBorder,
          ),
          const SizedBox(height: 12),
          Text(
            emptyTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            emptySubtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: leaves.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = leaves[index];
        final title = item.isStaffLeave ? item.parentName : item.studentName;
        final subtitle = item.isStaffLeave
            ? '${item.designation} • ${item.leaveType} • ${item.totalDays} ${item.totalDays == 1 ? 'Day' : 'Days'}'
            : '${item.studentClass}${item.section.isNotEmpty ? ' • Sec ${item.section}' : ''} • ${item.totalDays} ${item.totalDays == 1 ? 'Day' : 'Days'}';

        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _AdminLeaveDetailScreen(
                  item: item,
                  session: session,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                      ),
                      _AdminStatusPill(
                        status: item.backendStatus,
                        syncedToCloud: item.syncedToCloud,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.8,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.lightBlue,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${item.startDateFormatted} → ${item.endDateFormatted}  •  ${item.parentMobile}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Submitted: ${item.submittedAtFormatted}',
                    style: const TextStyle(
                      fontSize: 11.2,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AdminComplaintsTab extends StatelessWidget {
  const _AdminComplaintsTab({
    required this.complaints,
    required this.session,
  });

  final List<ComplaintRecord> complaints;
  final UserSession session;

  @override
  Widget build(BuildContext context) {
    if (complaints.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: const [
          SizedBox(height: 36),
          Icon(
            Icons.verified_outlined,
            size: 56,
            color: AppTheme.skyBorder,
          ),
          SizedBox(height: 12),
          Text(
            'No Parent Complaints',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.navy,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Parent complaints submitted in the app will appear here for review.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: complaints.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = complaints[index];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _AdminComplaintDetailScreen(
                  item: item,
                  session: session,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.subject,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy,
                          ),
                        ),
                      ),
                      _AdminStatusPill(
                        status: item.backendStatus,
                        syncedToCloud: item.syncedToCloud,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.studentName} • ${item.studentClass}${item.section.isNotEmpty ? ' (${item.section})' : ''}',
                    style: const TextStyle(
                      fontSize: 12.8,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.lightBlue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Parent: ${item.parentName}  •  ${item.parentMobile}',
                    style: const TextStyle(
                      fontSize: 12.3,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Date: ${item.submissionDateFormatted}',
                    style: const TextStyle(
                      fontSize: 11.2,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AdminLeaveDetailScreen extends StatefulWidget {
  const _AdminLeaveDetailScreen({
    required this.item,
    required this.session,
  });

  final LeaveApplication item;
  final UserSession session;

  @override
  State<_AdminLeaveDetailScreen> createState() =>
      _AdminLeaveDetailScreenState();
}

class _AdminLeaveDetailScreenState extends State<_AdminLeaveDetailScreen> {
  static const List<String> _statusOptions = [
    'Approved',
    'Under Review',
    'Rejected',
    'Pending',
  ];

  late String? _status;

  @override
  void initState() {
    super.initState();
    _status = widget.item.backendStatus;
  }

  Future<void> _setStatus(String status) async {
    setState(() => _status = status);
    await context.read<RepositoryService>().updateLeaveStatus(
          id: widget.item.id,
          status: status,
          session: widget.session,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status updated to "$status".')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final recipientDigits = item.parentMobile.replaceAll(RegExp(r'\D'), '');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          item.isStaffLeave ? 'Staff Leave Details' : 'Parent Leave Details',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (item.isStaffLeave) ...[
                        DetailRow(label: 'Staff Name', value: item.parentName),
                        const Divider(),
                        DetailRow(label: 'Staff ID', value: item.staffId),
                        const Divider(),
                        DetailRow(label: 'Designation', value: item.designation),
                        const Divider(),
                        DetailRow(label: 'Leave Type', value: item.leaveType),
                      ] else ...[
                        DetailRow(label: 'Student Name', value: item.studentName),
                        const Divider(),
                        DetailRow(label: 'Class', value: item.studentClass),
                        const Divider(),
                        DetailRow(label: 'Section', value: item.section),
                        const Divider(),
                        DetailRow(label: 'Parent Name', value: item.parentName),
                      ],
                      const Divider(),
                      DetailRow(label: 'Mobile', value: item.parentMobile),
                      const Divider(),
                      DetailRow(label: 'From', value: item.startDateFormatted),
                      const Divider(),
                      DetailRow(label: 'To', value: item.endDateFormatted),
                      const Divider(),
                      DetailRow(label: 'Total Days', value: '${item.totalDays}'),
                      const Divider(),
                      DetailRow(label: 'Reason', value: item.reason),
                      if (item.isStaffLeave) ...[
                        const Divider(),
                        DetailRow(
                          label: 'Handover',
                          value: item.handoverArrangement.isEmpty
                              ? 'None'
                              : item.handoverArrangement,
                        ),
                      ],
                      const Divider(),
                      DetailRow(
                        label: 'Remarks',
                        value: item.remarks.isEmpty ? 'None' : item.remarks,
                      ),
                      const Divider(),
                      DetailRow(
                        label: 'Submitted',
                        value: item.submittedAtFormatted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Update Review Status'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _statusOptions
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s),
                        selected: _status == s,
                        selectedColor: AppTheme.navy,
                        labelStyle: TextStyle(
                          color: _status == s ? Colors.white : AppTheme.navy,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => _setStatus(s),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.whatsappGreen,
                ),
                onPressed: () async {
                  final reply = item.isStaffLeave
                      ? 'Hello ${item.parentName}, regarding your staff leave application (${item.startDateFormatted} to ${item.endDateFormatted}) — Status: ${_status ?? "Received"}.\n- Chadalawada EM School'
                      : 'Hello ${item.parentName}, regarding ${item.studentName}\'s leave application (${item.startDateFormatted} to ${item.endDateFormatted}) — Status: ${_status ?? "Received"}.\n- Chadalawada EM School';
                  final res = await WhatsAppService.openWhatsAppWithMessage(
                    reply,
                    phoneDigits: recipientDigits,
                  );
                  if (!context.mounted) return;
                  await showWhatsAppOutcomeDialog(
                    context,
                    result: res,
                    formattedMessage: reply,
                    title: 'Reply on WhatsApp',
                  );
                },
                icon: const Icon(Icons.chat_rounded, size: 20),
                label: const Text('REPLY ON WHATSAPP'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => WhatsAppService.dialSchool(item.parentMobile),
                icon: const Icon(Icons.call_rounded, size: 20),
                label: Text('CALL (${item.parentMobile})'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminComplaintDetailScreen extends StatefulWidget {
  const _AdminComplaintDetailScreen({
    required this.item,
    required this.session,
  });

  final ComplaintRecord item;
  final UserSession session;

  @override
  State<_AdminComplaintDetailScreen> createState() =>
      _AdminComplaintDetailScreenState();
}

class _AdminComplaintDetailScreenState
    extends State<_AdminComplaintDetailScreen> {
  static const List<String> _statusOptions = [
    'Under Review',
    'Resolved',
    'Pending',
    'Closed',
  ];

  late String? _status;

  @override
  void initState() {
    super.initState();
    _status = widget.item.backendStatus;
  }

  Future<void> _setStatus(String status) async {
    setState(() => _status = status);
    await context.read<RepositoryService>().updateComplaintStatus(
          id: widget.item.id,
          status: status,
          session: widget.session,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status updated to "$status".')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final recipientDigits = item.parentMobile.replaceAll(RegExp(r'\D'), '');

    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DetailRow(label: 'Subject', value: item.subject),
                      const Divider(),
                      DetailRow(label: 'Student Name', value: item.studentName),
                      const Divider(),
                      DetailRow(label: 'Class', value: item.studentClass),
                      const Divider(),
                      DetailRow(label: 'Section', value: item.section),
                      const Divider(),
                      DetailRow(label: 'Parent Name', value: item.parentName),
                      const Divider(),
                      DetailRow(label: 'Parent Mobile', value: item.parentMobile),
                      const Divider(),
                      DetailRow(
                        label: 'Date',
                        value: item.submissionDateTimeFormatted,
                      ),
                      const Divider(),
                      DetailRow(label: 'Description', value: item.description),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Update Complaint Status'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _statusOptions
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s),
                        selected: _status == s,
                        selectedColor: AppTheme.navy,
                        labelStyle: TextStyle(
                          color: _status == s ? Colors.white : AppTheme.navy,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => _setStatus(s),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.whatsappGreen,
                ),
                onPressed: () async {
                  final reply =
                      'Hello ${item.parentName}, regarding your complaint on "${item.subject}" for ${item.studentName} — Status: ${_status ?? "Received"}.\n- Chadalawada EM School';
                  final res = await WhatsAppService.openWhatsAppWithMessage(
                    reply,
                    phoneDigits: recipientDigits,
                  );
                  if (!context.mounted) return;
                  await showWhatsAppOutcomeDialog(
                    context,
                    result: res,
                    formattedMessage: reply,
                    title: 'Reply to Parent on WhatsApp',
                  );
                },
                icon: const Icon(Icons.chat_rounded, size: 20),
                label: const Text('REPLY ON WHATSAPP'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => WhatsAppService.dialSchool(item.parentMobile),
                icon: const Icon(Icons.call_rounded, size: 20),
                label: Text('CALL PARENT (${item.parentMobile})'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminStatusPill extends StatelessWidget {
  const _AdminStatusPill({
    this.status,
    required this.syncedToCloud,
  });

  final String? status;
  final bool syncedToCloud;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color bg;
    final Color fg;

    if (status != null && status!.trim().isNotEmpty) {
      label = status!;
      switch (status!.toLowerCase()) {
        case 'approved':
        case 'resolved':
          bg = AppTheme.successSoft;
          fg = AppTheme.success;
          break;
        case 'rejected':
          bg = AppTheme.dangerSoft;
          fg = AppTheme.danger;
          break;
        case 'under review':
          bg = AppTheme.warningSoft;
          fg = AppTheme.warning;
          break;
        default:
          bg = AppTheme.softBlue;
          fg = AppTheme.navy;
      }
    } else if (syncedToCloud) {
      label = 'Synced';
      bg = AppTheme.softBlue;
      fg = AppTheme.navy;
    } else {
      label = 'On Device';
      bg = const Color(0xFFF1F5F9);
      fg = AppTheme.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
