import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api.dart';
import '../../core/external_link.dart'
    if (dart.library.js_interop) '../../core/external_link_web.dart';
import '../../core/localization.dart';
import '../../data/classroom.dart';
import '../../data/models.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import '../../widgets/project_widgets.dart';
import '../../widgets/screenshot_viewer.dart';
import 'project_facts.dart';

enum _ProjectAction { edit, hide, delete }

class ProjectScreen extends ConsumerWidget {
  const ProjectScreen({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final viewer = ref.watch(currentMemberProvider);
    final project = classroom.project(id);
    final isOwner = project != null && project.ownerId == viewer?.id;
    final canModerate = viewer?.isStaff ?? false;
    if (project == null || (project.hidden && !isOwner && !canModerate)) {
      return Scaffold(
        appBar: AppBar(
          leading: const RouteBackButton('/apps'),
          title: Text(l.buildDetails),
        ),
        body: PageList(
          children: [
            EmptyState(
              icon: Icons.apps_outlined,
              title: l.buildUnavailable,
              message: l.buildNotInCatalog,
            ),
          ],
        ),
      );
    }

    final author = classroom.member(project.ownerId);
    return ProjectDetails(
      project: project,
      isOwner: isOwner,
      canModerate: canModerate,
      author: author == null
          ? null
          : TextButton(
              onPressed: () => context.push('/users/${author.id}'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(
                author.name,
                textDirection: contentDirection(author.name),
              ),
            ),
    );
  }
}

class ProjectDetails extends ConsumerWidget {
  const ProjectDetails({
    super.key,
    required this.project,
    this.author,
    this.backRoute = '/apps',
    this.isOwner = false,
    this.canModerate = false,
    this.classId,
    this.onChanged,
  });

  final Project project;
  final Widget? author;
  final String backRoute;
  final bool isOwner;
  final bool canModerate;
  final int? classId;
  final VoidCallback? onChanged;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    _ProjectAction action,
  ) async {
    final store = ref.read(classroomStoreProvider.notifier);
    final l = context.l10n;
    try {
      switch (action) {
        case _ProjectAction.edit:
          context.push('/apps/${project.id}/edit');
        case _ProjectAction.hide:
          await store.setProjectHidden(
            project.id,
            !project.hidden,
            classId: classId,
          );
          if (context.mounted) {
            showNotice(
              context,
              project.hidden
                  ? context.l10n.buildVisible
                  : context.l10n.buildHidden,
            );
            onChanged?.call();
          }
        case _ProjectAction.delete:
          final allowed = await confirmAction(
            context,
            title: l.deleteBuildQuestion,
            message: l.deleteBuildMessage(project.title),
            action: l.deleteBuild,
          );
          if (allowed && context.mounted) {
            await store.deleteProject(project.id, classId: classId);
            if (!context.mounted) return;
            showNotice(context, context.l10n.buildDeleted);
            onChanged?.call();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(backRoute);
            }
          }
      }
    } catch (error) {
      if (context.mounted) showNotice(context, apiErrorMessage(context, error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final build = project.build;
    final buildUrl = build?.url;
    final videoUrl = project.demoFile?.url ?? project.demoLink;
    final repository = project.repository;
    return Scaffold(
      appBar: AppBar(
        leading: RouteBackButton(backRoute),
        title: Text(l.buildDetails),
        actions: [
          if (isOwner || canModerate)
            PopupMenuButton<_ProjectAction>(
              tooltip: l.buildActions,
              onSelected: (action) => _act(context, ref, action),
              itemBuilder: (context) => [
                if (isOwner)
                  PopupMenuItem(
                    value: _ProjectAction.edit,
                    child: Text(l.editBuild),
                  ),
                if (canModerate)
                  PopupMenuItem(
                    value: _ProjectAction.hide,
                    child: Text(
                      project.hidden ? l.showToClass : l.hideFromClass,
                    ),
                  ),
                PopupMenuItem(
                  value: _ProjectAction.delete,
                  child: Text(l.deleteBuild),
                ),
              ],
            ),
        ],
      ),
      body: PageList(
        maxWidth: 744,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProjectIcon(project, size: 72),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        project.title,
                        style: theme.textTheme.headlineMedium,
                        textDirection: contentDirection(project.title),
                      ),
                    ),
                    ?author,
                    if (project.hidden)
                      StatusBadge(
                        l.hiddenFromClass,
                        icon: Icons.visibility_off_outlined,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ProjectFactsCard(project: project),
          if (buildUrl != null || repository != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (buildUrl != null)
                  ClassDropButton(
                    onPressed: () => _open(context, buildUrl, download: true),
                    icon: Icons.download_rounded,
                    label: l.downloadBuild,
                  ),
                if (repository != null)
                  ClassDropButton.outlined(
                    onPressed: () => _open(context, repository),
                    icon: Icons.open_in_new,
                    label: l.openRepository,
                  ),
              ],
            ),
          ],
          if (videoUrl != null) ...[
            const SizedBox(height: 26),
            SectionHeading(l.demoVideo),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ClassDropButton.outlined(
                onPressed: () => _open(context, videoUrl),
                icon: Icons.play_circle_outline,
                label: l.openVideo,
              ),
            ),
          ],
          const SizedBox(height: 26),
          SectionHeading(l.screenshots),
          if (project.screenshots.isEmpty)
            Text(l.noScreenshots)
          else
            SizedBox(
              height: 244,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: project.screenshots.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final screenshot = project.screenshots[index];
                  void open() => showScreenshotViewer(
                    context,
                    screenshots: project.screenshots,
                    initialIndex: index,
                  );
                  return SizedBox(
                    width: 142,
                    child: Semantics(
                      button: true,
                      label: l.screenshotNumber(l.number(index + 1)),
                      onTap: open,
                      child: ExcludeSemantics(
                        child: Card(
                          child: InkWell(
                            onTap: open,
                            child: ArtworkView(screenshot),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 26),
          SectionHeading(l.aboutBuild),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                project.description,
                textDirection: contentDirection(project.description),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    Uri link, {
    bool download = false,
  }) async {
    try {
      if (await openExternalLink(link, download: download)) return;
    } on Exception {
      // Some devices have no handler for external links.
    }
    if (context.mounted) showNotice(context, context.l10n.linkFailed);
  }
}
