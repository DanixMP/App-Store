import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/localization.dart';
import '../core/theme.dart';
import 'banner_patterns.dart';
import 'controls.dart';
import 'layout.dart';

sealed class BannerStudioResult {
  const BannerStudioResult();
}

class BannerStudioChoice extends BannerStudioResult {
  const BannerStudioChoice(this.design);

  final BannerDesign design;
}

class BannerStudioRemoval extends BannerStudioResult {
  const BannerStudioRemoval();
}

/// Opens the banner studio. Returns `null` when the sheet is dismissed without
/// a change, a [BannerStudioChoice] when a design is approved, or a
/// [BannerStudioRemoval] when the current banner should be cleared.
Future<BannerStudioResult?> showBannerStudio(
  BuildContext context, {
  required BannerDesign initial,
  required bool hasBanner,
}) => showDialog<BannerStudioResult>(
  context: context,
  builder: (_) => _BannerStudioDialog(initial: initial, hasBanner: hasBanner),
);

class _BannerStudioDialog extends StatefulWidget {
  const _BannerStudioDialog({required this.initial, required this.hasBanner});

  final BannerDesign initial;
  final bool hasBanner;

  @override
  State<_BannerStudioDialog> createState() => _BannerStudioDialogState();
}

class _BannerStudioDialogState extends State<_BannerStudioDialog> {
  final _random = math.Random();
  late BannerDesign _design = widget.initial;

  void _shuffle() {
    final patterns = BannerPattern.values;
    final palettes = BannerPalette.values;
    var pattern = patterns[_random.nextInt(patterns.length)];
    if (pattern == _design.pattern) {
      pattern = patterns[(pattern.index + 1) % patterns.length];
    }
    var palette = palettes[_random.nextInt(palettes.length)];
    if (palette == _design.palette) {
      palette = palettes[(palettes.indexOf(palette) + 1) % palettes.length];
    }
    setState(
      () => _design = BannerDesign(
        pattern: pattern,
        palette: palette,
        seed: _random.nextInt(1 << 20),
      ),
    );
  }

  void _close([BannerStudioResult? result]) =>
      Navigator.of(context).pop(result);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: colors.surfaceContainerLow,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: screen.height * 0.94,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.bannerStudio, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          l.bannerStudioDescription,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.close,
                    onPressed: _close,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      image: true,
                      label:
                          '${l.bannerPreview}: '
                          '${_patternName(l, _design.pattern)}, '
                          '${_paletteName(l, _design.palette)}',
                      child: ExcludeSemantics(
                        child: AspectRatio(
                          aspectRatio: 3,
                          child: BannerPatternView(
                            _design,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.brush_outlined,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${_patternName(l, _design.pattern)} · '
                            '${_paletteName(l, _design.palette)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: metadataStyle(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SectionHeading(l.bannerPresets),
                    GridView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 170,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.7,
                          ),
                      itemCount: bannerPresets.length,
                      itemBuilder: (context, index) {
                        final preset = bannerPresets[index];
                        final selected =
                            preset.pattern == _design.pattern &&
                            preset.palette == _design.palette;
                        return _PresetTile(
                          design: preset,
                          selected: selected,
                          onTap: () => setState(() => _design = preset),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    SectionHeading(
                      l.bannerCustom,
                      trailing: ClassDropButton.text(
                        onPressed: _shuffle,
                        icon: Icons.casino_outlined,
                        label: l.bannerShuffle,
                      ),
                    ),
                    Text(l.bannerPattern, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final pattern in BannerPattern.values)
                          _PatternPill(
                            pattern: pattern,
                            design: _design,
                            selected: pattern == _design.pattern,
                            onTap: () => setState(
                              () =>
                                  _design = _design.copyWith(pattern: pattern),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(l.bannerColors, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final palette in BannerPalette.values)
                          _PaletteSwatch(
                            palette: palette,
                            selected: palette == _design.palette,
                            onTap: () => setState(
                              () =>
                                  _design = _design.copyWith(palette: palette),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.hasBanner)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ClassDropButton.text(
                        onPressed: () => _close(const BannerStudioRemoval()),
                        icon: Icons.delete_outline,
                        label: l.removeBanner,
                      ),
                    ),
                  if (widget.hasBanner) const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ClassDropButton.text(
                          onPressed: _close,
                          label: l.cancel,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ClassDropButton(
                          onPressed: () => _close(BannerStudioChoice(_design)),
                          icon: Icons.check_rounded,
                          label: l.bannerUse,
                        ),
                      ),
                    ],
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

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.design,
    required this.selected,
    required this.onTap,
  });

  final BannerDesign design;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = _patternName(l, design.pattern);
    return _ChoiceSurface(
      label: '$name · ${_paletteName(l, design.palette)}',
      selected: selected,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ExcludeSemantics(child: BannerPatternView(design))),
          Container(
            color: colors.surfaceContainerLowest,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle, size: 16, color: colors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PatternPill extends StatelessWidget {
  const _PatternPill({
    required this.pattern,
    required this.design,
    required this.selected,
    required this.onTap,
  });

  final BannerPattern pattern;
  final BannerDesign design;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return _ChoiceSurface(
      label: _patternName(l, pattern),
      selected: selected,
      onTap: onTap,
      borderRadius: const BorderRadius.all(Radius.circular(999)),
      child: ColoredBox(
        color: selected
            ? colors.primary.withValues(alpha: 0.10)
            : colors.surfaceContainerLowest,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 12, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: SizedBox(
                    width: 28,
                    height: 20,
                    child: BannerPatternView(
                      BannerDesign(
                        pattern: pattern,
                        palette: design.palette,
                        seed: design.seed,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  _patternName(l, pattern),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(Icons.check_rounded, size: 15, color: colors.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final BannerPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return _ChoiceSurface(
      label: _paletteName(l, palette),
      selected: selected,
      onTap: onTap,
      borderRadius: const BorderRadius.all(Radius.circular(14)),
      child: SizedBox.square(
        dimension: 46,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                palette.background,
                palette.secondary,
                palette.primary,
                palette.accent,
              ],
              stops: const [0, 0.42, 0.74, 1],
            ),
          ),
          child: selected
              ? Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.surfaceContainerLowest,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Shared accessible, focus-visible surface for every banner choice.
class _ChoiceSurface extends StatefulWidget {
  const _ChoiceSurface({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.borderRadius,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  State<_ChoiceSurface> createState() => _ChoiceSurfaceState();
}

class _ChoiceSurfaceState extends State<_ChoiceSurface> {
  bool _active = false;

  void _setActive(bool value) {
    if (value != _active) setState(() => _active = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final borderColor = _active
        ? colors.onSurface
        : widget.selected
        ? colors.primary
        : colors.outlineVariant;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      onTap: widget.onTap,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onFocusChange: _setActive,
            onHover: _setActive,
            customBorder: RoundedRectangleBorder(
              borderRadius: widget.borderRadius,
            ),
            focusColor: colors.primary.withValues(alpha: 0.10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: widget.borderRadius,
                border: Border.all(
                  color: borderColor,
                  width: _active || widget.selected ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

String _patternName(AppLocalizations l, BannerPattern pattern) =>
    switch (pattern) {
      BannerPattern.waves => l.bannerPatternWaves,
      BannerPattern.dots => l.bannerPatternDots,
      BannerPattern.grid => l.bannerPatternGrid,
      BannerPattern.stripes => l.bannerPatternStripes,
      BannerPattern.arches => l.bannerPatternArches,
      BannerPattern.checkers => l.bannerPatternCheckers,
      BannerPattern.confetti => l.bannerPatternConfetti,
      BannerPattern.rings => l.bannerPatternRings,
    };

String _paletteName(AppLocalizations l, BannerPalette palette) =>
    switch (palette.id) {
      'meadow' => l.bannerPaletteMeadow,
      'tide' => l.bannerPaletteTide,
      'dusk' => l.bannerPaletteDusk,
      'clay' => l.bannerPaletteClay,
      'moss' => l.bannerPaletteMoss,
      'ink' => l.bannerPaletteInk,
      'rose' => l.bannerPaletteRose,
      'citrus' => l.bannerPaletteCitrus,
      _ => palette.id,
    };
