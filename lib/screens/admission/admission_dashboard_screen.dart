import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/school_config.dart';
import '../../models/admission_record.dart';
import '../../models/user_session.dart';
import '../../services/auth_service.dart';
import '../../services/downloads_service.dart';
import '../../services/pdf_service.dart';
import '../../services/repository_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'admission_form_screen.dart';

class AdmissionDashboardScreen extends StatefulWidget {
  const AdmissionDashboardScreen({super.key});

  @override
  State<AdmissionDashboardScreen> createState() =>
      _AdmissionDashboardScreenState();
}

class _AdmissionDashboardScreenState extends State<AdmissionDashboardScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedClassFilter = 'All Classes';
  String _selectedYearFilter = 'All Years';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<AdmissionRecord> _filter(List<AdmissionRecord> all) {
    final query = _searchCtrl.text.trim().toLowerCase();
    return all.where((r) {
      final matchesName = query.isEmpty ||
          r.studentFullName.toLowerCase().contains(query) ||
          r.applicationNumber.toLowerCase().contains(query) ||
          r.fatherName.toLowerCase().contains(query);
      final matchesClass = _selectedClassFilter == 'All Classes' ||
          r.classApplyingFor == _selectedClassFilter;
      final matchesYear = _selectedYearFilter == 'All Years' ||
          r.academicYear == _selectedYearFilter;
      return matchesName && matchesClass && matchesYear;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthService>().session;
    final repo = context.watch<RepositoryService>();

    // Strict role guard.
    if (session == null || !session.role.canAccessAdmissions) {
      return Scaffold(
        appBar: AppBar(title: const Text('Restricted')),
        body: const Center(
          child: Text('Only authorized teachers and admin can access admissions.'),
        ),
      );
    }

    final filtered = _filter(repo.admissions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admission Records'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => repo.loadAll(session),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AdmissionFormScreen()),
          );
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('New Admission'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Column(
              children: [
                const DemoModeBanner(compact: true),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by student name, app no, or father name',
                    prefixIcon: const Icon(Icons.search_rounded),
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
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedClassFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: ['All Classes', ...SchoolConfig.classes]
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(
                          () => _selectedClassFilter = v ?? 'All Classes',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedYearFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Academic Year',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: ['All Years', ...SchoolConfig.academicYears]
                            .map(
                              (y) => DropdownMenuItem(
                                value: y,
                                child: Text(y, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(
                          () => _selectedYearFilter = v ?? 'All Years',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(32),
                    children: [
                      const SizedBox(height: 36),
                      const Icon(
                        Icons.folder_open_rounded,
                        size: 56,
                        color: AppTheme.skyBorder,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        repo.admissions.isEmpty
                            ? 'No Admission Records Yet'
                            : 'No Matching Records',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        repo.admissions.isEmpty
                            ? 'Tap "New Admission" below to record a student and generate an official PDF.'
                            : 'Try clearing your search or changing the filters.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final rec = filtered[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: CircleAvatar(
                            radius: 22,
                            backgroundColor: AppTheme.softBlue,
                            child: Text(
                              rec.studentFullName.isNotEmpty
                                  ? rec.studentFullName[0].toUpperCase()
                                  : 'S',
                              style: const TextStyle(
                                color: AppTheme.navy,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(
                            rec.studentFullName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${rec.classApplyingFor} • ${rec.academicYear}\nApp No: ${rec.applicationNumber}\nBy: ${rec.teacherName}',
                              style: const TextStyle(
                                fontSize: 12.2,
                                color: AppTheme.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    _AdmissionDetailScreen(record: rec),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AdmissionDetailScreen extends StatefulWidget {
  const _AdmissionDetailScreen({required this.record});

  final AdmissionRecord record;

  @override
  State<_AdmissionDetailScreen> createState() => _AdmissionDetailScreenState();
}

class _AdmissionDetailScreenState extends State<_AdmissionDetailScreen> {
  bool _busy = false;

  Future<void> _regeneratePdf({required bool share, required bool print}) async {
    setState(() => _busy = true);
    try {
      final repo = context.read<RepositoryService>();
      final photoBytes = await repo.resolvePhotoBytes(widget.record);
      final pdfBytes = await PdfService.generateAdmissionPdf(
        record: widget.record,
        studentPhotoBytes: photoBytes,
      );
      final fileName =
          '${widget.record.applicationNumber}_${widget.record.studentFullName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}.pdf';

      if (share) {
        await DownloadsService.sharePdf(pdfBytes: pdfBytes, fileName: fileName);
      } else if (print) {
        await DownloadsService.printPdf(pdfBytes: pdfBytes, jobName: fileName);
      } else {
        final saved = await DownloadsService.saveAdmissionPdf(
          fileName: fileName,
          pdfBytes: pdfBytes,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF saved to ${saved.displayPath}')),
        );
        await DownloadsService.openPdf(
          uri: saved.uri,
          fallbackPath: saved.cacheFilePath,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rec = widget.record;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admission Record'),
        actions: [
          IconButton(
            tooltip: 'Edit Record',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => AdmissionFormScreen(existingRecord: rec),
                ),
              );
            },
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.studentFullName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${rec.applicationNumber}  •  ${rec.classApplyingFor} (${rec.academicYear})',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.lightBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Divider(height: 22),
                      DetailRow(label: 'Date of Birth', value: rec.dobFormatted),
                      DetailRow(label: 'Gender', value: rec.gender),
                      DetailRow(label: 'Blood Group', value: rec.bloodGroup),
                      DetailRow(label: 'Admission Type', value: rec.admissionType),
                      DetailRow(
                        label: 'Admission Date',
                        value: rec.admissionDateFormatted,
                      ),
                      DetailRow(label: "Father's Name", value: rec.fatherName),
                      DetailRow(label: "Father's Mobile", value: rec.fatherMobile),
                      DetailRow(label: "Mother's Name", value: rec.motherName),
                      DetailRow(label: 'Address', value: rec.studentAddress),
                      DetailRow(label: 'Prev. School', value: rec.previousSchoolName),
                      DetailRow(label: 'Aadhaar', value: rec.maskedAadhaar),
                      DetailRow(
                        label: 'Recorded By',
                        value: '${rec.teacherName} (${rec.teacherId})',
                      ),
                      DetailRow(
                        label: 'Submitted',
                        value:
                            '${rec.submissionDateFormatted} at ${rec.submissionTimeFormatted}',
                      ),
                      DetailRow(
                        label: 'Sync Status',
                        value: rec.syncedToCloud
                            ? 'Synced to School Cloud'
                            : 'Saved on Device (Local Mode)',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _regeneratePdf(share: false, print: false),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: const Text('DOWNLOAD & OPEN PDF COPY'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed:
                    _busy ? null : () => _regeneratePdf(share: true, print: false),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share PDF'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed:
                    _busy ? null : () => _regeneratePdf(share: false, print: true),
                icon: const Icon(Icons.print_rounded),
                label: const Text('Print PDF'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
