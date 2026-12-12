import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moon_design/moon_design.dart';

enum _ButtonVariant { filled, outlined, text }

class ClassDropButton extends StatelessWidget {
  const ClassDropButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.selected,
  }) : _variant = _ButtonVariant.filled;

  const ClassDropButton.outlined({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : _variant = _ButtonVariant.outlined,
       trailingIcon = null,
       selected = null;

  const ClassDropButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected,
  }) : _variant = _ButtonVariant.text,
       trailingIcon = null;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool? selected;
  final _ButtonVariant _variant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final filled = _variant == _ButtonVariant.filled;
    final foreground = switch (_variant) {
      _ButtonVariant.filled => colors.onPrimary,
      _ButtonVariant.outlined => colors.onSurface,
      _ButtonVariant.text => colors.onSurfaceVariant,
    };
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scaledFont = MediaQuery.textScalerOf(context).scale(13);

    // Moon handles pointer and keyboard activation; expose the screen-reader
    // tap action alongside its button semantics.
    return MergeSemantics(
      child: Semantics(
        onTap: onPressed,
        selected: selected,
        child: MoonButton(
          onTap: onPressed,
          showBorder: _variant == _ButtonVariant.outlined,
          borderColor: colors.outline,
          backgroundColor: filled ? colors.primary : null,
          textColor: foreground,
          hoverEffectColor: foreground.withValues(alpha: 0.12),
          focusEffectColor: colors.outline,
          showScaleEffect: !reduceMotion,
          hoverEffectDuration: reduceMotion ? Duration.zero : null,
          focusEffectDuration: reduceMotion ? Duration.zero : null,
          height: math.max(48, 2 * scaledFont * (18 / 13) + 12),
          padding: EdgeInsets.symmetric(
            horizontal: _variant == _ButtonVariant.text ? 10 : 14,
          ),
          gap: 4,
          leading: icon == null ? null : Icon(icon, size: 18),
          trailing: trailingIcon == null ? null : Icon(trailingIcon, size: 18),
          label: Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormNotice extends StatelessWidget {
  const FormNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: MoonAlert(
        show: true,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : null,
        backgroundColor: colors.errorContainer,
        color: colors.onErrorContainer,
        leading: const Icon(MoonIcons.notifications_error_24_regular, size: 20),
        label: Text(message),
      ),
    );
  }
}

class ClassDropProgressBar extends StatelessWidget {
  const ClassDropProgressBar({
    super.key,
    required this.label,
    this.value,
    this.valueLabel,
  });

  final String label;
  final double? value;
  final String? valueLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final staticLoading =
        value == null && MediaQuery.disableAnimationsOf(context);
    const radius = BorderRadius.all(Radius.circular(4));
    return MoonLinearProgressIndicator(
      value: staticLoading ? 0.3 : value,
      color: colors.primary,
      backgroundColor: colors.surfaceContainerHighest,
      minHeight: value == null ? 4 : 7,
      containerRadius: radius,
      progressRadius: radius,
      semanticsLabel: label,
      semanticsValue: staticLoading ? '' : valueLabel,
    );
  }
}
