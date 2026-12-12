import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/localization.dart';
import '../core/theme.dart';
import '../data/models.dart';

class ContributionHeatmap extends StatelessWidget {
  const ContributionHeatmap({super.key, required this.counts});

  final Map<DateTime, int> counts;
  static const _weeks = 52;
  static const _pitch = 15.0;

  @override
  Widget build(BuildContext context) {
    final today = classroomDay();
    final saturday = today.subtract(Duration(days: (today.weekday + 1) % 7));
    final first = saturday.subtract(const Duration(days: (_weeks - 1) * 7));
    final l = context.l10n;
    final months = DateFormat.MMM(l.localeName);
    final dates = DateFormat.yMMMEd(l.localeName);
    final colors = Theme.of(context).colorScheme;
    final scale = [
      colors.surfaceContainerHigh,
      Color.lerp(colors.surfaceContainerHigh, colors.primary, 0.30)!,
      Color.lerp(colors.surfaceContainerHigh, colors.primary, 0.52)!,
      Color.lerp(colors.surfaceContainerHigh, colors.primary, 0.76)!,
      colors.primary,
    ];
    final columns = List.generate(
      _weeks,
      (index) => first.add(Duration(days: index * 7)),
    );
    final total = counts.entries
        .where(
          (entry) => !entry.key.isBefore(first) && !entry.key.isAfter(today),
        )
        .fold(0, (sum, entry) => sum + entry.value);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.yearlyEvents(total),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _weeks * _pitch,
                    height: 20,
                    child: Stack(
                      children: [
                        for (var i = 1; i < _weeks - 2; i++)
                          if (columns[i].month != columns[i - 1].month)
                            PositionedDirectional(
                              start: i * _pitch,
                              child: Text(
                                months.format(columns[i]),
                                style: metadataStyle(context),
                              ),
                            ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      for (final start in columns)
                        Column(
                          children: [
                            for (var row = 0; row < 7; row++)
                              _day(
                                start.add(Duration(days: row)),
                                today,
                                dates,
                                scale,
                                l,
                              ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.less, style: metadataStyle(context)),
                for (final shade in scale)
                  ExcludeSemantics(child: _swatch(shade)),
                Text(l.more, style: metadataStyle(context)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(
    DateTime day,
    DateTime today,
    DateFormat format,
    List<Color> scale,
    AppLocalizations l,
  ) {
    if (day.isAfter(today)) return const SizedBox.square(dimension: _pitch);
    final count = counts[day] ?? 0;
    return SizedBox.square(
      dimension: _pitch,
      child: Tooltip(
        triggerMode: TooltipTriggerMode.tap,
        message: l.eventsOnDate(format.format(day), count),
        child: Center(child: _swatch(scale[count.clamp(0, 4)])),
      ),
    );
  }

  Widget _swatch(Color color) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );
}
