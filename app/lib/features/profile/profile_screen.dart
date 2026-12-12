import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../data/session.dart';
import '../../widgets/contribution_heatmap.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import '../../widgets/project_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.memberId});

  final String? memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final viewer = ref.watch(sessionProvider).value;
    final member = classroom.member(
      memberId == null ? viewer?.id : int.tryParse(memberId!),
    );
    final ownProfile = member != null && viewer?.id == member.id;
    final PreferredSizeWidget appBar = memberId == null
        ? const ClassroomHeader(search: false)
        : AppBar(
            leading: const RouteBackButton('/apps'),
            title: Text(l.classmateProfile),
          );
    if (member == null) {
      return Scaffold(
        appBar: appBar,
        body: PageList(
          children: [
            EmptyState(
              icon: Icons.person_off_outlined,
              title: l.profileUnavailable,
              message: l.profileNotInClass,
            ),
          ],
        ),
      );
    }
    final projects = classroom.projects.where(
      (project) =>
          project.ownerId == member.id && (ownProfile || !project.hidden),
    );
    return Scaffold(
      appBar: appBar,
      body: PageList(
        maxWidth: 860,
        children: [
          _ProfileCard(
            member: member,
            classroom: classroom,
            ownProfile: ownProfile,
            className: viewer?.className,
          ),
          const SizedBox(height: 24),
          SectionHeading(l.contributions),
          ContributionHeatmap(counts: classroom.activity(memberId: member.id)),
          const SizedBox(height: 24),
          SectionHeading(
            ownProfile ? l.myApps : l.publishedApps,
            trailing: ownProfile && viewer?.classId != null
                ? ClassDropButton.text(
                    onPressed: () => context.go('/publish'),
                    label: l.publishApp,
                  )
                : null,
          ),
          if (projects.isEmpty)
            EmptyState(
              icon: Icons.apps_outlined,
              title: l.noApps,
              message: ownProfile ? l.yourBuildsHere : l.classmateNoApps,
            )
          else
            for (final project in projects) ...[
              ProjectRow(project: project, author: member.name),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.member,
    required this.classroom,
    required this.ownProfile,
    required this.className,
  });

  final Member member;
  final Classroom classroom;
  final bool ownProfile;
  final String? className;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final colors = theme.colorScheme;
    final published = classroom.published
        .where((project) => project.ownerId == member.id)
        .length;
    final validApps = classroom.validApps(member.id);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final bannerHeight = (constraints.maxWidth / 3).clamp(
                96.0,
                180.0,
              );
              return SizedBox(
                height: bannerHeight + 40,
                child: Stack(
                  children: [
                    Positioned.fill(
                      bottom: 40,
                      child: member.banner == null
                          ? ColoredBox(color: colors.surfaceContainerHigh)
                          : Semantics(
                              image: true,
                              label: l.banner,
                              child: ExcludeSemantics(
                                child: ArtworkView(member.banner),
                              ),
                            ),
                    ),
                    PositionedDirectional(
                      start: 16,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.cardTheme.color,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: MemberAvatar(member: member, diameter: 72),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    member.name,
                    style: theme.textTheme.headlineMedium,
                    textDirection: contentDirection(member.name),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '@${member.username}',
                      style: metadataStyle(context),
                      textDirection: TextDirection.ltr,
                    ),
                    if (className case final name?) StatusBadge(name),
                    if (member.isStaff)
                      StatusBadge(
                        member.isSuperAdmin ? l.adminSuperAdmin : l.professor,
                        accent: true,
                      ),
                  ],
                ),
                if (member.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(member.bio, textDirection: contentDirection(member.bio)),
                ],
                if (ownProfile) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ClassDropButton.outlined(
                        onPressed: () => context.push('/profile/edit'),
                        icon: Icons.edit_outlined,
                        label: l.editProfile,
                      ),
                      ClassDropButton.outlined(
                        onPressed: () => context.go('/profile/settings'),
                        icon: Icons.settings_outlined,
                        label: l.settings,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 24,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _ProfileStat(l.number(published), l.publishedApps),
                    if (!member.isStaff) ...[
                      _ProfileStat(
                        l.numberRatio(
                          l.number(validApps),
                          l.number(classroom.rules.requiredApps),
                        ),
                        l.validApps,
                      ),
                      StatusBadge(
                        classroom.isFinished(member.id)
                            ? l.finished
                            : l.inProgress,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      Text(label, style: metadataStyle(context)),
    ],
  );
}
