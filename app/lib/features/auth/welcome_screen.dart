import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moon_design/moon_design.dart';

import '../../core/localization.dart';
import '../../core/theme.dart';
import '../../widgets/controls.dart';
import '../../widgets/layout.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.onFinish});

  final Future<void> Function() onFinish;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  // Use one timeline for the slides and final button, as in
  // introduction_animation/introduction_animation_screen.dart.
  late final _timeline = AnimationController(vsync: this);
  int _index = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _timeline.dispose();
    super.dispose();
  }

  void _goToPage(int index, int lastIndex) {
    if (_finishing || _timeline.isAnimating) return;
    if (index > lastIndex) {
      _finish();
      return;
    }

    setState(() => _index = index);
    final position = index / lastIndex;
    if (MediaQuery.disableAnimationsOf(context)) {
      _timeline.value = position;
    } else {
      _timeline.animateTo(
        position,
        duration: const Duration(milliseconds: 440),
        curve: Curves.fastOutSlowIn,
      );
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    try {
      await widget.onFinish();
    } finally {
      _finishing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final slides = [
      (
        l.welcomeShare,
        l.welcomeShareDescription,
        MoonIcons.chart_dashboard_24_regular,
        MoonIcons.generic_upload_24_regular,
      ),
      (
        l.welcomeVideo,
        l.welcomeVideoDescription,
        MoonIcons.media_play_24_regular,
        MoonIcons.media_video_24_regular,
      ),
      (
        l.welcomeChat,
        l.welcomeChatDescription,
        MoonIcons.chat_chat_24_regular,
        MoonIcons.chart_bar_vertical_24_regular,
      ),
    ];
    final lastIndex = slides.length - 1;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: _index == 0
            ? null
            : IconButton(
                tooltip: l.back,
                onPressed: () => _goToPage(_index - 1, lastIndex),
                icon: const BackButtonIcon(),
              ),
        title: const Row(
          children: [
            ClassDropMark(size: 32),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'nooMarket',
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsetsDirectional.only(end: 8),
        actions: [
          const LanguageMenu(),
          ClassDropButton.text(onPressed: _finish, label: l.skip),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
            child: Column(
              children: [
                Expanded(
                  child: ClipRect(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final (index, (title, description, icon, badge))
                            in slides.indexed)
                          _WelcomeSlide(
                            timeline: _timeline,
                            index: index,
                            lastIndex: lastIndex,
                            active: index == _index,
                            title: title,
                            description: description,
                            icon: icon,
                            badge: badge,
                          ),
                      ],
                    ),
                  ),
                ),
                _WelcomeControls(
                  timeline: _timeline,
                  index: _index,
                  lastIndex: lastIndex,
                  onNext: () => _goToPage(_index + 1, lastIndex),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide({
    required this.timeline,
    required this.index,
    required this.lastIndex,
    required this.active,
    required this.title,
    required this.description,
    required this.icon,
    required this.badge,
  });

  final Animation<double> timeline;
  final int index;
  final int lastIndex;
  final bool active;
  final String title;
  final String description;
  final IconData icon;
  final IconData badge;

  Animation<Offset> _slide(double distance) => Tween<Offset>(
    begin: Offset(index * distance, 0),
    end: Offset((index - lastIndex) * distance, 0),
  ).animate(timeline);

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final theme = Theme.of(context);

    return IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: SlideTransition(
          position: _slide(1),
          textDirection: direction,
          child: LayoutBuilder(
            builder: (context, viewport) {
              final artworkHeight = (viewport.maxHeight * 0.46)
                  .clamp(100.0, 244.0)
                  .toDouble();
              final titleStyle = viewport.maxWidth >= 520
                  ? theme.textTheme.displayLarge
                  : theme.textTheme.headlineMedium;
              final copy = Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: titleStyle,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );

              return SingleChildScrollView(
                primary: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ClassDropTheme.pageInset,
                        vertical: 16,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SlideTransition(
                              position: _slide(0.55),
                              textDirection: direction,
                              child: _WelcomeArtwork(
                                height: artworkHeight,
                                icon: icon,
                                badge: badge,
                              ),
                            ),
                            const SizedBox(height: 24),
                            SlideTransition(
                              position: _slide(0.25),
                              textDirection: direction,
                              child: copy,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WelcomeArtwork extends StatelessWidget {
  const _WelcomeArtwork({
    required this.height,
    required this.icon,
    required this.badge,
  });

  final double height;
  final IconData icon;
  final IconData badge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final windowInk = colors.onSurface;
    final windowFill = colors.surfaceContainerLowest;

    return ExcludeSemantics(
      child: Container(
        width: double.infinity,
        height: height,
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: colors.surfaceContainerHigh,
          shape: MoonSquircleBorder(
            borderRadius: MoonSquircleBorderRadius(
              cornerRadius: ClassDropTheme.cardRadius,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 224,
            height: 132,
            child: Stack(
              children: [
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  end: 18,
                  bottom: 10,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: windowFill,
                      shape: MoonSquircleBorder(
                        borderRadius: MoonSquircleBorderRadius(
                          cornerRadius: 12,
                        ),
                        side: BorderSide(color: colors.outlineVariant),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              12,
                              4,
                              0,
                              4,
                            ),
                            child: Icon(
                              MoonIcons.other_3_dots_horizontal_24_regular,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Divider(height: 1, color: colors.outlineVariant),
                        Expanded(child: Icon(icon, size: 52, color: windowInk)),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.bottomEnd,
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    child: Icon(badge),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeControls extends StatelessWidget {
  const _WelcomeControls({
    required this.timeline,
    required this.index,
    required this.lastIndex,
    required this.onNext,
  });

  final Animation<double> timeline;
  final int index;
  final int lastIndex;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final action = index == lastIndex ? l.getStarted : l.next;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final extraButtonHeight = 40 * math.max(0.0, textScale - 1);
    final dotDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final finalTransition = Interval((lastIndex - 1) / lastIndex, 1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                for (var page = 0; page <= lastIndex; page++)
                  AnimatedContainer(
                    duration: dotDuration,
                    width: page == index ? 22 : 7,
                    height: 7,
                    decoration: ShapeDecoration(
                      color: page == index ? colors.primary : colors.outline,
                      shape: const StadiumBorder(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              l.stepCount(l.number(index + 1), l.number(lastIndex + 1)),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: timeline,
            builder: (context, _) {
              final expansion = finalTransition.transform(timeline.value);
              final arrowAlignment = const Interval(
                0,
                0.55,
              ).transform(expansion);
              final labelOpacity = const Interval(0.55, 1).transform(expansion);

              return SizedBox(
                width: 56 + 176 * textScale * expansion,
                child: Tooltip(
                  message: action,
                  excludeFromSemantics: true,
                  child: MergeSemantics(
                    child: Semantics(
                      onTap: onNext,
                      child: MoonButton(
                        semanticLabel: action,
                        onTap: onNext,
                        height: 56 + extraButtonHeight * expansion,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        borderRadius: BorderRadius.circular(
                          28 - 12 * expansion,
                        ),
                        backgroundColor: colors.primary,
                        textColor: colors.onPrimary,
                        hoverEffectColor: colors.onPrimary.withValues(
                          alpha: 0.12,
                        ),
                        focusEffectColor: colors.outline,
                        showScaleEffect: !reduceMotion,
                        hoverEffectDuration: reduceMotion
                            ? Duration.zero
                            : null,
                        focusEffectDuration: reduceMotion
                            ? Duration.zero
                            : null,
                        label: Flexible(
                          child: ExcludeSemantics(
                            child: Stack(
                              alignment: AlignmentDirectional.centerStart,
                              children: [
                                if (labelOpacity > 0)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 32,
                                    ),
                                    child: Opacity(
                                      opacity: labelOpacity,
                                      child: Text(
                                        l.getStarted,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                Align(
                                  alignment: AlignmentDirectional(
                                    arrowAlignment,
                                    0,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_rounded,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
