import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moon_design/moon_design.dart';

import '../../core/api.dart';
import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/classroom.dart';
import '../../data/session.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await ref.read(sessionProvider.notifier).signOut();
    } catch (error) {
      if (mounted) showNotice(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(currentMemberProvider);
    final account = ref.watch(sessionProvider).value;
    final mode = ref.watch(appearanceProvider);
    final language = ref.watch(languageProvider);
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const RouteBackButton('/profile'),
        title: Text(l.settings),
      ),
      body: PageList(
        maxWidth: 600,
        children: [
          SectionHeading(l.accountAndClass),
          Card(
            child: Column(
              children: [
                if (current != null)
                  ListTile(
                    leading: MemberAvatar(member: current),
                    title: Text(
                      current.name,
                      textDirection: contentDirection(current.name),
                    ),
                    subtitle: Text(
                      current.isSuperAdmin
                          ? l.adminSuperAdmin
                          : current.isProfessor
                          ? l.professor
                          : l.student,
                    ),
                  ),
                if (account?.className case final className?) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: Text(
                      className,
                      textDirection: contentDirection(className),
                    ),
                  ),
                  if (account?.studentId case final studentId?) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.badge_outlined),
                      title: Text(l.studentId),
                      subtitle: Text(
                        studentId,
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeading(l.language),
          Card(
            child: RadioGroup<Locale>(
              groupValue: language,
              onChanged: (value) {
                if (value != null) {
                  ref.read(languageProvider.notifier).select(value);
                }
              },
              child: Column(
                children: [
                  RadioListTile(
                    value: const Locale('en'),
                    title: Text(l.english),
                  ),
                  RadioListTile(
                    value: const Locale('fa'),
                    title: Text(l.persian),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeading(l.appearance),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: mode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(appearanceProvider.notifier).select(value);
                }
              },
              child: Column(
                children: [
                  RadioListTile(
                    value: ThemeMode.system,
                    title: Text(l.useDeviceSetting),
                    secondary: const Icon(MoonIcons.media_monitor_24_regular),
                  ),
                  RadioListTile(
                    value: ThemeMode.light,
                    title: Text(l.light),
                    secondary: const Icon(MoonIcons.other_sun_24_regular),
                  ),
                  RadioListTile(
                    value: ThemeMode.dark,
                    title: Text(l.dark),
                    secondary: const Icon(MoonIcons.other_moon_24_regular),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l.about),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.go('/profile/settings/about'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: Text(l.howItWorks),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/welcome'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ClassDropButton.outlined(
            onPressed: _signingOut ? null : _signOut,
            icon: Icons.logout,
            label: _signingOut ? l.loading : l.signOut,
          ),
        ],
      ),
    );
  }
}
