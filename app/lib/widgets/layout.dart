import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:moon_design/moon_design.dart';

import '../core/api.dart';
import '../core/localization.dart';
import '../core/theme.dart';
import '../data/classroom.dart';
import '../data/models.dart';
import '../data/session.dart';
import 'controls.dart';

TextDirection contentDirection(
  String value, [
  TextDirection fallback = TextDirection.ltr,
]) => value.trim().isEmpty
    ? fallback
    : (Bidi.detectRtlDirectionality(value)
          ? TextDirection.rtl
          : TextDirection.ltr);

class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.maxWidth = 920});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SafeArea(
          top: false,
          bottom: false,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            // Scroll behind the compact navigation but clear it at the end.
            padding: EdgeInsets.fromLTRB(
              ClassDropTheme.pageInset,
              20,
              ClassDropTheme.pageInset,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}

class ClassDropMark extends StatelessWidget {
  const ClassDropMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: const CustomPaint(painter: _MarkPainter()),
    ),
  );
}

/// nooMarket's mark: a storefront awning over two posts, reading as an “n”.
class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  static const _tile = Color(0xFF212529);
  static const _ink = Color(0xFFF8F9FA);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final tile = Paint()..color = _tile;
    final ink = Paint()..color = _ink;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(s * 0.25)),
      tile,
    );

    const left = 0.235;
    const right = 0.765;
    const top = 0.272;
    const bottom = 0.762;
    const stroke = 0.152;
    final width = (right - left) * s;
    final half = width / 2;
    final cx = (left + right) / 2 * s;
    final inner = half - stroke * s;

    canvas.drawArc(
      Rect.fromLTWH(cx - half, top * s, width, width),
      math.pi,
      math.pi,
      true,
      ink,
    );
    // Carve the arch's inner opening back to the tile colour.
    canvas.drawArc(
      Rect.fromLTWH(cx - inner, (top + stroke) * s, inner * 2, inner * 2),
      math.pi,
      math.pi,
      true,
      tile,
    );
    for (final x in [left * s, (right - stroke) * s]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x,
            (top + half / s - stroke / 2) * s,
            stroke * s,
            (bottom - top - half / s + stroke / 2) * s,
          ),
          Radius.circular(stroke * s * 0.18),
        ),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) => false;
}

class ClassroomHeader extends ConsumerWidget implements PreferredSizeWidget {
  const ClassroomHeader({
    super.key,
    this.search = true,
    this.switchClass = false,
  });

  final bool search;
  final bool switchClass;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final member = ref.watch(currentMemberProvider);
    final viewer = ref.watch(sessionProvider).value;
    final className = viewer?.className;
    final l = context.l10n;
    return AppBar(
      toolbarHeight: preferredSize.height,
      automaticallyImplyLeading: false,
      titleSpacing: ClassDropTheme.pageInset,
      title: Row(
        children: [
          const ClassDropMark(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'nooMarket',
                  style: theme.textTheme.titleMedium,
                  textDirection: TextDirection.ltr,
                ),
                if (className != null)
                  Text(
                    className,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textDirection: contentDirection(className),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
      actionsPadding: const EdgeInsetsDirectional.only(end: 12),
      actions: [
        if (switchClass && viewer != null && viewer.classChoices.length > 1)
          PopupMenuButton<int>(
            tooltip: l.switchClass,
            icon: const Icon(Icons.swap_horiz_rounded),
            itemBuilder: (_) => [
              for (final entry in viewer.classChoices.entries)
                CheckedPopupMenuItem(
                  value: entry.key,
                  checked: entry.key == viewer.classId,
                  child: Text(
                    entry.value,
                    textDirection: contentDirection(entry.value),
                  ),
                ),
            ],
            onSelected: (id) async {
              try {
                await ref
                    .read(sessionProvider.notifier)
                    .selectClass(viewer, id);
              } catch (error) {
                if (context.mounted)
                  showNotice(context, apiErrorMessage(context, error));
              }
            },
          ),
        if (search)
          IconButton(
            tooltip: l.searchClassApps,
            onPressed: () => context.go('/apps?search=1'),
            icon: const Icon(MoonIcons.generic_search_24_regular),
          ),
        if (member != null)
          IconButton(
            tooltip: l.openYourProfile,
            onPressed: () => context.go('/profile'),
            icon: MemberAvatar(member: member, diameter: 34),
          ),
      ],
      shape: Border(bottom: BorderSide(color: colors.outlineVariant)),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            container: true,
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, this.description, {super.key});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(title, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.accent = false, this.icon});

  final String label;
  final bool accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = accent
        ? colors.onSecondaryContainer
        : colors.onSurfaceVariant;
    final scaledFont = MediaQuery.textScalerOf(context).scale(11);
    return MoonTag(
      backgroundColor: accent
          ? colors.secondaryContainer
          : colors.surfaceContainerHigh,
      height: math.max(26, scaledFont * (14 / 11) + 10),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      gap: 0,
      leading: icon == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(end: 5),
              child: Icon(icon, size: 15, color: foreground),
            ),
      label: Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

class ArtworkView extends StatelessWidget {
  const ArtworkView(
    this.artwork, {
    super.key,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.image_outlined,
  });

  final Artwork? artwork;
  final BoxFit fit;
  final IconData fallbackIcon;

  static ImageProvider<Object>? providerFor(Artwork? artwork) {
    final url = artwork?.url;
    if (url != null) return NetworkImage(url.toString());
    final bytes = artwork?.bytes;
    return bytes == null ? null : MemoryImage(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.surfaceContainerHigh,
      child: Center(child: Icon(fallbackIcon, color: colors.primary, size: 26)),
    );
    final provider = providerFor(artwork);
    if (provider == null) return placeholder;
    final description = artwork!.description;
    return Image(
      image: provider,
      fit: fit,
      semanticLabel: description,
      excludeFromSemantics: description.isEmpty,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.member, this.diameter = 40});

  final Member member;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initials = member.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((part) => part.characters.firstOrNull ?? '')
        .join();
    return SizedBox.square(
      dimension: diameter,
      child: ClipOval(
        child: member.avatar == null
            ? ColoredBox(
                color: colors.primaryContainer,
                child: Center(
                  child: Text(
                    initials.toUpperCase(),
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontSize: diameter * 0.34,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
            : ArtworkView(member.avatar, fallbackIcon: Icons.person_outline),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 28),
            const SizedBox(height: 10),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              Center(child: action!),
            ],
          ],
        ),
      ),
    );
  }
}

class RouteBackButton extends StatelessWidget {
  const RouteBackButton(this.fallback, {super.key});

  final String fallback;

  @override
  Widget build(BuildContext context) => BackButton(
    onPressed: () => context.canPop() ? context.pop() : context.go(fallback),
  );
}

void showNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            ClassDropButton.text(
              onPressed: () => Navigator.of(context).pop(false),
              label: context.l10n.cancel,
            ),
            ClassDropButton(
              onPressed: () => Navigator.of(context).pop(true),
              label: action,
            ),
          ],
        ),
      ) ??
      false;
}
