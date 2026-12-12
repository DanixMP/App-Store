import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../widgets/contribution_heatmap.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import '../../widgets/project_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final member = ref.watch(currentMemberProvider);
    final featured = classroom.published.firstOrNull;
    final projects = classroom.published.take(4).toList();
    return Scaffold(
      appBar: const ClassroomHeader(switchClass: true),
      body: PageList(
        children: [
          _MarketHero(classroom: classroom, member: member, projects: projects),
          const SizedBox(height: 24),
          if (featured == null)
            EmptyState(
              icon: Icons.apps_rounded,
              title: l.noApps,
              message: l.publishFirstBuild,
              action: ClassDropButton(
                onPressed: () => context.go('/publish'),
                label: l.publishApp,
              ),
            )
          else ...[
            SectionHeading(
              l.featuredBuild,
              trailing: ClassDropButton.text(
                onPressed: () => context.go('/apps'),
                label: l.browseApps,
              ),
            ),
            _Spotlight(
              project: featured,
              author: classroom.member(featured.ownerId)?.name ?? l.classmate,
            ),
            if (projects.length >= 4) ...[
              const SizedBox(height: 24),
              SectionHeading(l.quickPicks),
              _QuickPicks(projects: projects),
            ],
            if (projects.length > 1) ...[
              const SizedBox(height: 24),
              SectionHeading(l.latestBuilds),
              for (final project in projects.skip(1)) ...[
                ProjectRow(
                  project: project,
                  author:
                      classroom.member(project.ownerId)?.name ?? l.classmate,
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
          const SizedBox(height: 18),
          SectionHeading(l.classContributions),
          ContributionHeatmap(counts: classroom.activity()),
        ],
      ),
    );
  }
}

/// The home anchor: the nooMarket marque, class completion, and primary moves.
class _MarketHero extends StatelessWidget {
  const _MarketHero({
    required this.classroom,
    required this.member,
    required this.projects,
  });

  final Classroom classroom;
  final Member? member;
  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final ink = ClassDropTheme.dark;
    final percent = (classroom.completion * 100).round();
    final ratio = l.numberRatio(
      l.number(classroom.finished),
      l.number(classroom.target),
    );
    final viewer = member;
    final shelf = projects.take(3).toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(ClassDropTheme.cardRadius + 4),
      child: ColoredBox(
        color: ink.surface,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MarketBackdrop(
                  scallop: ink.onSurface.withValues(alpha: 0.06),
                  ring: ink.onSurface.withValues(alpha: 0.14),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final showShelf =
                    constraints.maxWidth >= 320 &&
                    shelf.length > 1 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 21;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const ClassDropMark(size: 34),
                          const SizedBox(width: 10),
                          Text(
                            'nooMarket',
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: ink.onSurface,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const Spacer(),
                          if (showShelf) _IconShelf(projects: shelf),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${l.number(percent)}%',
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: ink.onSurface,
                              fontWeight: FontWeight.w600,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l.classProgress,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: ink.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$ratio ${l.studentsFinished}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: ink.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        label: l.classProgress,
                        value: l.percentComplete(l.number(percent)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 7,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColoredBox(
                                  color: ink.onSurface.withValues(alpha: 0.16),
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: FractionallySizedBox(
                                    widthFactor: classroom.completion,
                                    heightFactor: 1,
                                    child: ColoredBox(color: ink.onSurface),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (viewer != null && !viewer.isStaff) ...[
                        const SizedBox(height: 10),
                        Text(
                          l.yourProgress(
                            l.numberRatio(
                              l.number(classroom.validApps(viewer.id)),
                              l.number(classroom.rules.requiredApps),
                            ),
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: ink.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: () => context.go('/apps'),
                            icon: const Icon(
                              Icons.storefront_rounded,
                              size: 18,
                            ),
                            label: Text(l.browseApps),
                            style: FilledButton.styleFrom(
                              backgroundColor: ink.onSurface,
                              foregroundColor: ink.surface,
                              minimumSize: const Size(0, 46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/progress'),
                            icon: const Icon(Icons.insights_rounded, size: 18),
                            label: Text(l.classProgress),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: ink.onSurface,
                              side: BorderSide(
                                color: ink.onSurface.withValues(alpha: 0.32),
                              ),
                              minimumSize: const Size(0, 46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      ClassDropTheme.cardRadius + 4,
                    ),
                    border: Border.all(
                      color: ink.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconShelf extends StatelessWidget {
  const _IconShelf({required this.projects});

  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    const size = 34.0;
    const step = 22.0;
    return ExcludeSemantics(
      child: SizedBox(
        width: size + 4 + step * (projects.length - 1),
        height: size + 4,
        child: Stack(
          children: [
            for (var index = projects.length - 1; index >= 0; index--)
              PositionedDirectional(
                start: index * step,
                top: 2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: ClassDropTheme.dark.surface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: ProjectIcon(projects[index], size: size),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A scalloped awning and market rings, echoing the nooMarket mark.
class _MarketBackdrop extends CustomPainter {
  const _MarketBackdrop({required this.scallop, required this.ring});

  final Color scallop;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final awning = Paint()..color = scallop;
    final radius = size.width / 14;
    for (var x = radius; x < size.width + radius; x += radius * 2) {
      canvas.drawCircle(Offset(x, 0), radius, awning);
    }
    final line = Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(
      Offset(size.width * 0.94, size.height * 0.98),
      size.width * 0.42,
      line,
    );
    canvas.drawCircle(
      Offset(size.width * 1.06, size.height * 0.18),
      size.width * 0.22,
      line,
    );
  }

  @override
  bool shouldRepaint(covariant _MarketBackdrop oldDelegate) =>
      oldDelegate.scallop != scallop || oldDelegate.ring != ring;
}

class _Spotlight extends StatelessWidget {
  const _Spotlight({required this.project, required this.author});

  final Project project;
  final String author;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l = context.l10n;
    final build = project.build;
    final previewColors = ClassDropTheme.dark;
    final titleStyle = theme.textTheme.titleLarge!;
    final authorStyle = theme.textTheme.labelSmall!;
    final scaler = MediaQuery.textScalerOf(context);
    final captionHeight =
        14 +
        2 * scaler.scale(titleStyle.fontSize!) * titleStyle.height! +
        scaler.scale(authorStyle.fontSize!) * authorStyle.height!;
    return Card(
      child: InkWell(
        onTap: () => context.push('/apps/${project.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final mediaHeight = math.max(
                  (constraints.maxWidth * 9 / 16).clamp(188.0, 304.0),
                  captionHeight + 92,
                );
                final captionStart = 1 - captionHeight / mediaHeight;
                return SizedBox(
                  height: mediaHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (project.preview case final preview?)
                        ArtworkView(
                          preview,
                          fallbackIcon: Icons.terminal_rounded,
                        )
                      else
                        ColoredBox(
                          color: colors.primaryContainer,
                          child: Icon(
                            Icons.terminal_rounded,
                            color: colors.onPrimaryContainer,
                            size: 34,
                          ),
                        ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              previewColors.scrim.withValues(alpha: 0.02),
                              previewColors.scrim.withValues(alpha: 0.08),
                              previewColors.scrim.withValues(alpha: 0.80),
                              previewColors.scrim.withValues(alpha: 0.96),
                            ],
                            stops: [0, captionStart / 3, captionStart, 1],
                          ),
                        ),
                      ),
                      if (project.preview != null)
                        PositionedDirectional(
                          start: 13,
                          top: 13,
                          child: StatusBadge(
                            l.buildPreview,
                            accent: true,
                            icon: Icons.photo_library_outlined,
                          ),
                        ),
                      PositionedDirectional(
                        start: 14,
                        end: 14,
                        bottom: 14,
                        child: Row(
                          children: [
                            ProjectIcon(project, size: 46),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    project.title,
                                    style: titleStyle.copyWith(
                                      color: previewColors.onSurface,
                                    ),
                                    textDirection: contentDirection(
                                      project.title,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    author,
                                    style: authorStyle.copyWith(
                                      color: previewColors.onSurfaceVariant,
                                    ),
                                    textDirection: contentDirection(author),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            DecoratedBox(
                              decoration: ShapeDecoration(
                                color: colors.onPrimaryContainer,
                                shape: const StadiumBorder(),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  color: colors.primaryContainer,
                                  size: 19,
                                  semanticLabel: l.viewApp,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.description,
                    textDirection: contentDirection(project.description),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (build != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${build.extension} · ${l.fileSize(build.bytes)}',
                      style: metadataStyle(context),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPicks extends StatelessWidget {
  const _QuickPicks({required this.projects});

  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
        final columns = largeText || maxWidth < 312
            ? 1
            : (maxWidth >= 720 ? 4 : 2);
        final tileWidth = (maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final project in projects)
              SizedBox(
                width: tileWidth,
                child: Card(
                  child: InkWell(
                    onTap: () => context.push('/apps/${project.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ProjectIcon(project, size: 38),
                          const SizedBox(height: 8),
                          Text(
                            project.title,
                            textDirection: contentDirection(project.title),
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (project.build case final file?) ...[
                            const SizedBox(height: 3),
                            Text(
                              '${file.extension} · ${l.fileSize(file.bytes)}',
                              style: metadataStyle(context),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
