import 'package:flutter/material.dart';

import '../config/school_config.dart';
import '../services/whatsapp_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/school_logo.dart';

class ContactSchoolScreen extends StatelessWidget {
  const ContactSchoolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Contact School',
            subtitle: 'Reach Chadalawada EM School directly',
            icon: Icons.support_agent_rounded,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SchoolLogo(size: 76),
                  const SizedBox(height: 12),
                  const Text(
                    SchoolConfig.schoolName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    SchoolConfig.schoolTagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.lightBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.successSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_rounded,
                          size: 18,
                          color: AppTheme.whatsappGreen,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Official WhatsApp: ${SchoolConfig.officialWhatsAppDisplay}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.whatsappGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.whatsappGreen,
            ),
            onPressed: () async {
              const greeting =
                  'Hello Chadalawada EM School, I am contacting you through the Parent Connect App.';
              final res = await WhatsAppService.openWhatsAppWithMessage(greeting);
              if (!context.mounted) return;
              await showWhatsAppOutcomeDialog(
                context,
                result: res,
                formattedMessage: greeting,
                title: res.isSuccess ? 'Opening WhatsApp' : 'WhatsApp Unavailable',
              );
            },
            icon: const Icon(Icons.chat_rounded, size: 20),
            label: const Text('CONTACT VIA WHATSAPP'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await WhatsAppService.dialSchool();
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Could not open phone dialer on this device.',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.call_rounded, size: 20),
            label: const Text('CALL SCHOOL (${SchoolConfig.schoolPhoneDisplay})'),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.softBlue,
                      child: Icon(Icons.location_on_outlined, color: AppTheme.navy),
                    ),
                    title: Text(
                      'School Address',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Text(
                        SchoolConfig.schoolAddress,
                        style: TextStyle(fontSize: 13, height: 1.35),
                      ),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.softBlue,
                      child: Icon(Icons.language_rounded, color: AppTheme.navy),
                    ),
                    title: const Text(
                      'School Website',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      SchoolConfig.schoolWebsiteConfigured
                          ? SchoolConfig.schoolWebsite
                          : 'Configurable in lib/config/school_config.dart',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () async {
                      if (!SchoolConfig.schoolWebsiteConfigured) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Update schoolWebsite and schoolWebsiteConfigured in lib/config/school_config.dart.',
                            ),
                          ),
                        );
                        return;
                      }
                      final ok = await WhatsAppService.openWebsite();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not open website link.'),
                          ),
                        );
                      }
                    },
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
