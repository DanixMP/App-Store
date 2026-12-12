import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moon_design/moon_design.dart';

import '../core/localization.dart';
import '../core/theme.dart';
import '../data/admin.dart';
import '../data/classroom.dart';
import '../data/session.dart';

class ClassroomShell extends ConsumerWidget {
  const ClassroomShell({super.key, required this.navigation});

  final StatefulNavigationShell navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final viewer = ref.watch(sessionProvider).value;
    final destinations = [
      (label: l.home, icon: MoonIcons.generic_home_24_regular),
      (label: l.apps, icon: MoonIcons.software_dashboard_24_regular),
      (label: l.publish, icon: MoonIcons.generic_upload_24_regular),
      (label: l.chats, icon: MoonIcons.chat_chat_24_regular),
      (label: l.profile, icon: MoonIcons.generic_user_24_regular),
      if (viewer?.isStaff == true)
        (label: l.adminNav, icon: MoonIcons.security_shield_24_regular),
    ];
    if (navigation.currentIndex >= destinations.length) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final expanded = width >= 840;
    void select(int index) {
      final reselecting = index == navigation.currentIndex;
      if (!reselecting) {
        ScaffoldMessenger.of(context).clearSnackBars();
      }
      navigation.goBranch(index, initialLocation: reselecting);
      if (viewer != null &&
          viewer.isStaff &&
          index == destinations.length - 1) {
        ref.invalidate(adminOverviewProvider(viewer));
      } else {
        ref.read(classroomStoreProvider.notifier).refresh();
      }
    }

    if (expanded) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: Directionality.of(context) == TextDirection.rtl,
              left: Directionality.of(context) == TextDirection.ltr,
              child: NavigationRail(
                backgroundColor: colors.surfaceContainerLowest,
                scrollable: true,
                selectedIndex: navigation.currentIndex,
                onDestinationSelected: select,
                labelType: NavigationRailLabelType.all,
                indicatorColor: colors.primary.withValues(alpha: 0.14),
                destinations: [
                  for (final item in destinations)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      label: Text(item.label),
                    ),
                ],
              ),
            ),
            VerticalDivider(width: 1, color: colors.outlineVariant),
            Expanded(child: Semantics(container: true, child: navigation)),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: navigation,
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: _CurvedClassroomNavigation(
                    destinations: destinations,
                    selectedIndex: navigation.currentIndex,
                    onSelected: select,
                    showAllLabels: viewer?.isStaff != true || width >= 350,
                  ),
                ),
              ),
            ),
    );
  }
}

class _CurvedClassroomNavigation extends StatelessWidget {
  const _CurvedClassroomNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.showAllLabels,
  });

  final List<({String label, IconData icon})> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool showAllLabels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final barColor = colors.surfaceContainerLow;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final labelStyle = theme.textTheme.labelSmall!;
    final labelHeight =
        MediaQuery.textScalerOf(context).scale(labelStyle.fontSize!) *
        (labelStyle.height ?? 1.3);
    const curveHeight = 48.0;
    const topInset = 8.0;
    const bottomInset = 8.0;
    final tabStyle =
        TextButton.styleFrom(
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.fromLTRB(2, 0, 2, bottomInset),
          textStyle: labelStyle,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          splashFactory: reduceMotion ? NoSplash.splashFactory : null,
          animationDuration: reduceMotion ? Duration.zero : null,
        ).copyWith(
          side: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.focused)
                ? BorderSide(color: colors.primary, width: 2)
                : BorderSide.none;
          }),
        );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(ClassDropTheme.dockRadius),
      ),
      child: SizedBox(
        height: topInset + curveHeight + labelHeight.ceil() + bottomInset,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // The package draws a second copy of the selected item. Keep its
            // icons decorative so each tab has one focus and semantics target.
            Positioned.fill(
              top: topInset,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CurvedNavigationBar(
                        key: ValueKey((destinations.length, reduceMotion)),
                        index: selectedIndex,
                        height: curveHeight,
                        color: barColor,
                        buttonBackgroundColor: colors.secondaryContainer,
                        backgroundColor: Colors.transparent,
                        animationCurve: Curves.easeOutCubic,
                        animationDuration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        items: [
                          for (final item in destinations)
                            Icon(item.icon, size: 24, color: colors.onSurface),
                        ],
                      ),
                      Expanded(child: ColoredBox(color: barColor)),
                    ],
                  ),
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in destinations.indexed)
                    Expanded(
                      child: Tooltip(
                        // The button already exposes this label to screen readers.
                        richMessage: WidgetSpan(
                          child: ExcludeSemantics(child: Text(item.label)),
                        ),
                        excludeFromSemantics: true,
                        preferBelow: false,
                        verticalOffset: 44,
                        child: MergeSemantics(
                          child: Semantics(
                            label: item.label,
                            selected: index == selectedIndex,
                            child: TextButton(
                              onPressed: () => onSelected(index),
                              style: tabStyle.copyWith(
                                foregroundColor: WidgetStatePropertyAll(
                                  index == selectedIndex
                                      ? colors.onSurface
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              child: showAllLabels || index == selectedIndex
                                  ? ExcludeSemantics(
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
