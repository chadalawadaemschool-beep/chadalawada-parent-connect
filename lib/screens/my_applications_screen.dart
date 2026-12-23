import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/complaint_record.dart';
import '../models/leave_application.dart';
import '../models/user_session.dart';
import '../services/auth_service.dart';
import '../services/repository_service.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MyApplicationsScreen extends StatelessWidget {
  const MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<RepositoryService>();
    final session = context.watch<AuthService>().session;
    final isStaff = session?.role.canAccessAdmissions ?? false;

    // Staff portal shows ONLY Staff Leave requests (no Complaints tab).
    if (isStaff) {
      final staffLeaves = repo.leaves.where((e) => e.isStaffLeave).toList();
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                SectionHeader(
                  title: 'My Staff Leaves',
                  subtitle: 'View previously submitted staff leave requests.',
                  icon: Icons.history_rounded,
                ),
                DemoModeBanner(compact: true),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                if (session != null) {
                  await repo.loadAll(session);
                }
              },
              child: _LeavesList(leaves: staffLeaves, isStaffView: true),
            ),
          ),
        ],
      );
    }

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(
                  title: 'My Applications',
                  subtitle:
                      'View previously submitted leave applications and complaints.',
                  icon: Icons.history_rounded,
                ),
                const DemoModeBanner(compact: true),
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
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    tabs: [
                      Tab(text: 'Leaves (${repo.leaves.length})'),
                      Tab(text: 'Complaints (${repo.complaints.length})'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                if (session != null) {
                  await repo.loadAll(session);
                }
              },
              child: TabBarView(
                children: [
                  _LeavesList(leaves: repo.leaves),
                  _ComplaintsList(complaints: repo.complaints),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeavesList extends StatelessWidget {
  const _LeavesList({required this.leaves, this.isStaffView = false});

  final List<LeaveApplication> leaves;
  final bool isStaffView;

  @override
  Widget build(BuildContext context) {
    if (leaves.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 40),
          const Icon(
            Icons.event_note_outlined,
            size: 56,
            color: AppTheme.skyBorder,
          ),
          const SizedBox(height: 12),
          Text(
            isStaffView ? 'No Staff Leave Requests Yet' : 'No Leave Applications Yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isStaffView
                ? 'Submitted staff leave applications will appear here for your reference.'
                : 'Submitted leave applications will appear here for your reference.',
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
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.studentName,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    _StatusBadge(
                      syncedToCloud: item.syncedToCloud,
                      backendStatus: item.backendStatus,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.isStaffLeave
                      ? '${item.designation} • ${item.leaveType}  •  ${item.totalDays} ${item.totalDays == 1 ? 'Day' : 'Days'}'
                      : '${item.studentClass}${item.section.isNotEmpty ? ' • Sec ${item.section}' : ''}  •  ${item.totalDays} ${item.totalDays == 1 ? 'Day' : 'Days'}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.lightBlue,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${item.startDateFormatted} → ${item.endDateFormatted}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.reason,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Created: ${item.submittedAtFormatted}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final msg = item.toWhatsAppMessage();
                        final res = await WhatsAppService.openWhatsAppWithMessage(msg);
                        if (!context.mounted) return;
                        await showWhatsAppOutcomeDialog(
                          context,
                          result: res,
                          formattedMessage: msg,
                          title: 'Re-open in WhatsApp',
                        );
                      },
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: const Text('Send Again'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ComplaintsList extends StatelessWidget {
  const _ComplaintsList({required this.complaints});

  final List<ComplaintRecord> complaints;

  @override
  Widget build(BuildContext context) {
    if (complaints.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: const [
          SizedBox(height: 40),
          Icon(
            Icons.report_gmailerrorred_outlined,
            size: 56,
            color: AppTheme.skyBorder,
          ),
          SizedBox(height: 12),
          Text(
            'No Complaints Submitted',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.navy,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Complaints you submit through the app will be listed here.',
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
                    _StatusBadge(
                      syncedToCloud: item.syncedToCloud,
                      backendStatus: item.backendStatus,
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
                const SizedBox(height: 6),
                Text(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Date: ${item.submissionDateFormatted}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final msg = item.toWhatsAppMessage();
                        final res = await WhatsAppService.openWhatsAppWithMessage(msg);
                        if (!context.mounted) return;
                        await showWhatsAppOutcomeDialog(
                          context,
                          result: res,
                          formattedMessage: msg,
                          title: 'Re-open in WhatsApp',
                        );
                      },
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: const Text('Send Again'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Strictly avoids displaying fake backend statuses!
/// Shows `backendStatus` ONLY when the school backend actually sets one.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.syncedToCloud,
    this.backendStatus,
  });

  final bool syncedToCloud;
  final String? backendStatus;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color bg;
    final Color fg;

    if (backendStatus != null && backendStatus!.trim().isNotEmpty) {
      label = backendStatus!;
      bg = AppTheme.successSoft;
      fg = AppTheme.success;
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
