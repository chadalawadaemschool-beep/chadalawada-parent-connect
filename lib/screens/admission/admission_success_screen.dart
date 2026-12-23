import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/admission_record.dart';
import '../../services/downloads_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AdmissionSuccessScreen extends StatelessWidget {
  const AdmissionSuccessScreen({
    super.key,
    required this.record,
    required this.pdfBytes,
    required this.savedPdf,
  });

  final AdmissionRecord record;
  final Uint8List pdfBytes;
  final SavedPdfResult savedPdf;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PDF Generated Successfully')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: const BoxDecoration(
                    color: AppTheme.successSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 52,
                    color: AppTheme.success,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Admission PDF Ready!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Automatically saved to your Downloads folder:\n${savedPdf.displayPath}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DetailRow(
                        label: 'Application No',
                        value: record.applicationNumber,
                      ),
                      const Divider(),
                      DetailRow(label: 'Student', value: record.studentFullName),
                      const Divider(),
                      DetailRow(label: 'Class', value: record.classApplyingFor),
                      const Divider(),
                      DetailRow(label: 'Academic Year', value: record.academicYear),
                      const Divider(),
                      DetailRow(
                        label: 'Storage Status',
                        value: record.syncedToCloud
                            ? 'Synced to School Cloud'
                            : 'Saved on Device (Local Mode)',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: () async {
                  final ok = await DownloadsService.openPdf(
                    uri: savedPdf.uri,
                    fallbackPath: savedPdf.cacheFilePath,
                  );
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'No PDF viewer found. You can still Share or Print the PDF below.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('OPEN PDF'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  await DownloadsService.sharePdf(
                    pdfBytes: pdfBytes,
                    fileName: savedPdf.fileName,
                    text:
                        'Chadalawada EM School Admission Application: ${record.studentFullName} (${record.applicationNumber})',
                  );
                },
                icon: const Icon(Icons.share_rounded),
                label: const Text('SHARE PDF'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  await DownloadsService.printPdf(
                    pdfBytes: pdfBytes,
                    jobName: savedPdf.fileName,
                  );
                },
                icon: const Icon(Icons.print_rounded),
                label: const Text('PRINT PDF'),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to Home / Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
