import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/localization.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'layout.dart';

class ProjectIcon extends StatelessWidget {
  const ProjectIcon(this.project, {super.key, this.size = 48});

  final Project project;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size < 52 ? 12 : 18),
      child: ArtworkView(project.icon, fallbackIcon: Icons.terminal_rounded),
    ),
  );
}

class ProjectRow extends StatelessWidget {
  const ProjectRow({
    super.key,
    required this.project,
    required this.author,
    this.description = false,
  });

  final Project project;
  final String author;
  final bool description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final build = project.build;
    return Card(
      child: InkWell(
        onTap: () => context.push('/apps/${project.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ProjectIcon(project),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      style: theme.textTheme.titleMedium,
                      textDirection: contentDirection(project.title),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      author,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textDirection: contentDirection(author),
                    ),
                    if (description) ...[
                      const SizedBox(height: 5),
                      Text(
                        project.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: contentDirection(project.description),
                      ),
                    ],
                    if (project.hidden || build != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        project.hidden
                            ? l.hiddenFromClass
                            : '${build!.extension} · ${l.fileSize(build.bytes)}',
                        style: metadataStyle(context),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
