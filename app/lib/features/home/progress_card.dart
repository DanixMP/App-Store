import 'package:flutter/material.dart';

import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/controls.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.classroom,
    required this.member,
    this.onTap,
  });

  final Classroom classroom;
  final Member? member;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final colors = theme.colorScheme;
    final percent = (classroom.completion * 100).round();
    final current = member;
    final targetLabel = l.numberRatio(
      l.number(classroom.finished),
      l.number(classroom.target),
    );
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.insights_rounded, size: 19, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.classProgress,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    targetLabel,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  Text(l.studentsFinished),
                ],
              ),
              const SizedBox(height: 8),
              ClassDropProgressBar(
                value: classroom.completion,
                label: l.classProgress,
                valueLabel: l.percentComplete(l.number(percent)),
              ),
              if (current != null && !current.isStaff) ...[
                const SizedBox(height: 9),
                Text(
                  l.yourProgress(
                    l.numberRatio(
                      l.number(classroom.validApps(current.id)),
                      l.number(classroom.rules.requiredApps),
                    ),
                  ),
                  style: metadataStyle(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
