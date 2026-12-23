import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/school_config.dart';
import '../models/user_session.dart';
import '../services/auth_service.dart';
import '../services/repository_service.dart';
import '../theme/app_theme.dart';
import '../widgets/school_logo.dart';
import 'admin/admin_inbox_screen.dart';
import 'admission/admission_dashboard_screen.dart';
import 'admission/admission_form_screen.dart';
import 'apply_leave_screen.dart';
import 'complaint_screen.dart';
import 'contact_school_screen.dart';
import 'home_screen.dart';
import 'my_applications_screen.dart';
import 'staff_leave_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<AuthService>().session;
      if (session != null) {
        context.read<RepositoryService>().loadAll(session);
      }
    });
  }

  void _goToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openAdmissionDashboard() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdmissionDashboardScreen()),
    );
  }

  void _openNewAdmissionForm() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdmissionFormScreen()),
    );
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log Out?'),
        content: const Text(
          'You will need to verify your mobile number with OTP to sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              minimumSize: const Size(96, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<RepositoryService>().clearMemory();
      if (mounted) {
        await context.read<AuthService>().signOut();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;
    final isStaff = session?.role.canAccessAdmissions ?? false;
    final isAdmin = session?.role.isAdmin ?? false;

    final screens = isAdmin
        ? [
            HomeScreen(
              onNavigateToTab: _goToTab,
              onOpenAdmissions: _openAdmissionDashboard,
              onOpenNewAdmissionForm: _openNewAdmissionForm,
            ),
            const AdminInboxScreen(),
            const StaffLeaveScreen(),
            const MyApplicationsScreen(),
            const ContactSchoolScreen(),
          ]
        : isStaff
            ? [
                HomeScreen(
                  onNavigateToTab: _goToTab,
                  onOpenAdmissions: _openAdmissionDashboard,
                  onOpenNewAdmissionForm: _openNewAdmissionForm,
                ),
                const StaffLeaveScreen(),
                const MyApplicationsScreen(),
                const ContactSchoolScreen(),
              ]
            : [
                HomeScreen(
                  onNavigateToTab: _goToTab,
                  onOpenAdmissions: _openAdmissionDashboard,
                  onOpenNewAdmissionForm: _openNewAdmissionForm,
                ),
                const ApplyLeaveScreen(),
                const ComplaintScreen(),
                const MyApplicationsScreen(),
                const ContactSchoolScreen(),
              ];

    final destinations = isAdmin
        ? const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.inbox_outlined),
              selectedIcon: Icon(Icons.inbox_rounded),
              label: 'Inbox',
            ),
            NavigationDestination(
              icon: Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge_rounded),
              label: 'Staff Leave',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'My Leaves',
            ),
            NavigationDestination(
              icon: Icon(Icons.call_outlined),
              selectedIcon: Icon(Icons.call_rounded),
              label: 'Contact Us',
            ),
          ]
        : isStaff
            ? const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.badge_outlined),
                  selectedIcon: Icon(Icons.badge_rounded),
                  label: 'Staff Leave',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history_rounded),
                  label: 'My Leaves',
                ),
                NavigationDestination(
                  icon: Icon(Icons.call_outlined),
                  selectedIcon: Icon(Icons.call_rounded),
                  label: 'Contact Us',
                ),
              ]
            : const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.event_note_outlined),
                  selectedIcon: Icon(Icons.event_note_rounded),
                  label: 'Apply Leave',
                ),
                NavigationDestination(
                  icon: Icon(Icons.report_problem_outlined),
                  selectedIcon: Icon(Icons.report_problem_rounded),
                  label: 'Complaints',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history_rounded),
                  label: 'Applications',
                ),
                NavigationDestination(
                  icon: Icon(Icons.call_outlined),
                  selectedIcon: Icon(Icons.call_rounded),
                  label: 'Contact Us',
                ),
              ];

    final safeIndex =
        _selectedIndex >= screens.length ? 0 : _selectedIndex;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            const SchoolLogo(size: 34, showBorder: false),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    SchoolConfig.schoolName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  Text(
                    isAdmin
                        ? 'Admin Portal'
                        : isStaff
                            ? 'Staff Portal'
                            : SchoolConfig.shortAppName,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.lightBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (isStaff)
            IconButton(
              tooltip: 'Student Admissions',
              onPressed: _openAdmissionDashboard,
              icon: const Icon(Icons.folder_shared_rounded),
            ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: safeIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: _goToTab,
        destinations: destinations,
      ),
    );
  }
}
