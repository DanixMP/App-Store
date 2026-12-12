import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moon_design/moon_design.dart';

import '../../core/localization.dart';
import '../../data/classroom.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';
import '../../widgets/project_widgets.dart';

enum _BuildFilter {
  all(null),
  apk('APK'),
  zip('ZIP');

  const _BuildFilter(this.extension);

  final String? extension;
}

class AppsScreen extends ConsumerStatefulWidget {
  const AppsScreen({super.key, this.focusSearch = false});

  final bool focusSearch;

  @override
  ConsumerState<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends ConsumerState<AppsScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  _BuildFilter _filter = _BuildFilter.all;

  @override
  void didUpdateWidget(covariant AppsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusSearch && !oldWidget.focusSearch) {
      _searchFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _search.clear();
      _filter = _BuildFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final classroom = ref.watch(classroomProvider);
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final chipHeight = math.max(
      34.0,
      MediaQuery.textScalerOf(context).scale(14) * (20 / 14) + 12,
    );
    final query = _search.text.trim().toLowerCase();
    final matches = classroom.published.where((project) {
      final author = classroom.member(project.ownerId);
      final searchable =
          '${project.title} ${project.description} ${author?.name ?? ''} ${author?.username ?? ''}';
      final extension = _filter.extension;
      return (extension == null || project.build?.extension == extension) &&
          searchable.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: const ClassroomHeader(search: false, switchClass: true),
      body: PageList(
        children: [
          PageHeading(l.classApps, l.classAppsDescription),
          const SizedBox(height: 18),
          TextField(
            controller: _search,
            focusNode: _searchFocus,
            autofocus: widget.focusSearch,
            textInputAction: TextInputAction.search,
            textDirection: contentDirection(
              _search.text,
              Directionality.of(context),
            ),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.searchAppsOrAuthors,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l.clearSearch,
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final filter in _BuildFilter.values)
                Builder(
                  builder: (context) {
                    final selected = filter == _filter;
                    void select() => setState(() => _filter = filter);
                    return MergeSemantics(
                      child: Semantics(
                        button: true,
                        selected: selected,
                        onTap: select,
                        child: MoonChip(
                          onTap: select,
                          isActive: selected,
                          showBorder: true,
                          borderColor: colors.outline,
                          backgroundColor: colors.surfaceContainerLowest,
                          activeBackgroundColor: colors.secondaryContainer,
                          activeColor: colors.onSecondaryContainer,
                          focusEffectColor: colors.outline,
                          activeEffectDuration: reduceMotion
                              ? Duration.zero
                              : null,
                          focusEffectDuration: reduceMotion
                              ? Duration.zero
                              : null,
                          height: chipHeight,
                          ensureMinimalTouchTargetSize: true,
                          minTouchTargetSize: 48,
                          leading: selected
                              ? const Icon(Icons.check, size: 16)
                              : null,
                          label: Flexible(
                            child: Text(filter.extension ?? l.allApps),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (matches.isEmpty)
            EmptyState(
              icon: Icons.search_off_rounded,
              title: classroom.published.isEmpty ? l.noApps : l.noMatchingApps,
              message: classroom.published.isEmpty
                  ? l.publishedBuildsHere
                  : l.trySearch,
              action: query.isNotEmpty || _filter != _BuildFilter.all
                  ? ClassDropButton.text(
                      onPressed: _clearFilters,
                      label: l.clearFilters,
                    )
                  : null,
            )
          else ...[
            Semantics(
              liveRegion: true,
              child: Text(l.appCount(matches.length)),
            ),
            const SizedBox(height: 10),
            for (final project in matches) ...[
              ProjectRow(
                project: project,
                author: classroom.member(project.ownerId)?.name ?? l.classmate,
                description: true,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}
