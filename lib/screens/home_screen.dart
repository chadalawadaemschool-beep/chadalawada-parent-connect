import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/school_config.dart';
import '../models/user_session.dart';
import '../services/auth_service.dart';
import '../services/repository_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/school_logo.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateToTab,
    required this.onOpenAdmissions,
    required this.onOpenNewAdmissionForm,
  });

  final void Function(int index) onNavigateToTab;
  final VoidCallback onOpenAdmissions;
  final VoidCallback onOpenNewAdmissionForm;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;
    final repo = context.watch<RepositoryService>();
    final isStaff = session?.role.canAccessAdmissions ?? false;
    final isAdmin = session?.role.isAdmin ?? false;
    final parentLeavesCount = repo.leaves.where((e) => !e.isStaffLeave).length;
    final staffLeavesCount = repo.leaves.where((e) => e.isStaffLeave).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Welcome Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.navy, Color(0xFF1D4D8C)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navy.withValues(alpha: 0.16),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SchoolLogo(size: 52, showBorder: false),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${session?.role.displayLabel ?? 'Parent'} Account',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            session?.displayName ?? session?.phoneNumber ?? '',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFFD6E6FA),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  isAdmin
                      ? 'Welcome to Chadalawada EM School Admin Portal'
                      : isStaff
                          ? 'Welcome to Chadalawada EM School Staff Portal'
                          : 'Welcome to Chadalawada EM School Parent Connect',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAdmin
                      ? 'Review all parent leave messages, complaints, staff leaves, and student admissions in one place.'
                      : isStaff
                          ? 'Submit staff leave applications via WhatsApp and manage student admissions effortlessly.'
                          : 'Submit leave applications and complaints straight to the school’s official WhatsApp number in seconds.',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFFD6E6FA),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Primary Highlighted Action: Admin Inbox / Staff Leave / Apply Leave
          const SectionHeader(
            title: 'Quick Actions',
            subtitle: 'Tap any option below to get started',
          ),
          _PrimaryActionCard(
            title: isAdmin
                ? 'Parent Messages & Complaints'
                : isStaff
                    ? 'Apply Staff Leave'
                    : 'Apply Leave',
            subtitle: isAdmin
                ? '$parentLeavesCount Leave${parentLeavesCount == 1 ? '' : 's'} • ${repo.complaints.length} Complaint${repo.complaints.length == 1 ? '' : 's'} • $staffLeavesCount Staff'
                : isStaff
                    ? 'Submit your staff leave request directly via WhatsApp'
                    : 'Submit a student leave application directly via WhatsApp',
            icon: isAdmin
                ? Icons.inbox_rounded
                : isStaff
                    ? Icons.badge_rounded
                    : Icons.event_note_rounded,
            accentColor: AppTheme.navy,
            backgroundColor: AppTheme.softBlue,
            badgeText: isAdmin ? 'ADMIN INBOX' : 'QUICK ACCESS',
            onTap: () => onNavigateToTab(1),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.08,
            children: isStaff
                ? [
                    _DashboardTile(
                      title: 'Admission\nRecords',
                      subtitle:
                          '${repo.admissions.length} admission${repo.admissions.length == 1 ? '' : 's'}',
                      icon: Icons.folder_shared_rounded,
                      iconBg: const Color(0xFFEEF2FF),
                      iconColor: const Color(0xFF3730A3),
                      onTap: onOpenAdmissions,
                    ),
                    _DashboardTile(
                      title: 'New\nAdmission',
                      subtitle: 'Form, Photo & PDF',
                      icon: Icons.person_add_alt_1_rounded,
                      iconBg: AppTheme.softBlue,
                      iconColor: AppTheme.navy,
                      onTap: onOpenNewAdmissionForm,
                    ),
                    _DashboardTile(
                      title: 'My Staff\nLeaves',
                      subtitle:
                          '$staffLeavesCount saved request${staffLeavesCount == 1 ? '' : 's'}',
                      icon: Icons.history_rounded,
                      iconBg: AppTheme.softBlue,
                      iconColor: AppTheme.lightBlue,
                      onTap: () => onNavigateToTab(isAdmin ? 3 : 2),
                    ),
                    _DashboardTile(
                      title: 'Contact\nSchool',
                      subtitle: SchoolConfig.officialWhatsAppDisplay,
                      icon: Icons.support_agent_rounded,
                      iconBg: AppTheme.successSoft,
                      iconColor: AppTheme.whatsappGreen,
                      onTap: () => onNavigateToTab(isAdmin ? 4 : 3),
                    ),
                  ]
                : [
                    _DashboardTile(
                      title: 'Submit\nComplaint',
                      subtitle: 'Report concerns directly',
                      icon: Icons.report_problem_outlined,
                      iconBg: const Color(0xFFFFF4E5),
                      iconColor: const Color(0xFFB45309),
                      onTap: () => onNavigateToTab(2),
                    ),
                    _DashboardTile(
                      title: 'Contact\nSchool',
                      subtitle: SchoolConfig.officialWhatsAppDisplay,
                      icon: Icons.support_agent_rounded,
                      iconBg: AppTheme.successSoft,
                      iconColor: AppTheme.whatsappGreen,
                      onTap: () => onNavigateToTab(4),
                    ),
                    _DashboardTile(
                      title: 'My\nApplications',
                      subtitle:
                          '${repo.leaves.length + repo.complaints.length} saved record${(repo.leaves.length + repo.complaints.length) == 1 ? '' : 's'}',
                      icon: Icons.history_rounded,
                      iconBg: AppTheme.softBlue,
                      iconColor: AppTheme.lightBlue,
                      onTap: () => onNavigateToTab(3),
                    ),
                    _DashboardTile(
                      title: 'WhatsApp\nDirect',
                      subtitle: 'Official School Desk',
                      icon: Icons.chat_rounded,
                      iconBg: const Color(0xFFE7F6F4),
                      iconColor: AppTheme.whatsappGreen,
                      onTap: () => onNavigateToTab(4),
                    ),
                  ],
          ),

          // Staff-only Student Admission Form card (STRICTLY hidden from Parents)
          if (isStaff) ...[
            const SizedBox(height: 20),
            const SectionHeader(
              title: 'Teacher & Staff Portal',
              subtitle: 'Restricted to authorized teachers and admin',
              icon: Icons.verified_user_rounded,
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.softBlue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: AppTheme.navy,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Student Admission Form',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.navy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Capture photo, generate official A4 PDF, and save automatically to Downloads.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onOpenNewAdmissionForm,
                            icon: const Icon(Icons.add_rounded, size: 19),
                            label: const Text('New Admission'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onOpenAdmissions,
                            icon: const Icon(Icons.list_alt_rounded, size: 18),
                            label: const Text('Records'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          // Official WhatsApp Notice Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.lightBlue,
                  size: 20,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Official WhatsApp: ${SchoolConfig.officialWhatsAppDisplay}\nAfter confirming a form, WhatsApp opens with your message ready — please tap Send inside WhatsApp.',
                    style: TextStyle(
                      fontSize: 12.3,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryActionCard extends StatelessWidget {
  const _PrimaryActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
    required this.onTap,
    this.badgeText,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;
  final VoidCallback onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.skyBorder, width: 1.4),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (badgeText != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.lightBlue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badgeText!,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: AppTheme.navy,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
