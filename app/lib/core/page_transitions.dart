import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

const _slideDuration = Duration(milliseconds: 240);
const _slideCurve = Curves.easeOutCubic;

final classDropPageTransitions = PageTransitionsTheme(
  builders: {
    for (final platform in TargetPlatform.values)
      platform: _ClassDropPageTransition(
        kIsWeb
            ? null
            : switch (platform) {
                TargetPlatform.android =>
                  const PredictiveBackPageTransitionsBuilder(),
                TargetPlatform.iOS ||
                TargetPlatform.macOS => const CupertinoPageTransitionsBuilder(),
                _ => null,
              },
      ),
  },
);

class _ClassDropPageTransition extends PageTransitionsBuilder {
  const _ClassDropPageTransition(this.nativeTransition);

  final PageTransitionsBuilder? nativeTransition;

  @override
  Duration get transitionDuration =>
      nativeTransition?.transitionDuration ?? _slideDuration;

  @override
  Duration get reverseTransitionDuration =>
      nativeTransition?.reverseTransitionDuration ?? _slideDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition {
    final delegate = nativeTransition?.delegatedTransition;
    return delegate == null
        ? null
        : (context, animation, secondaryAnimation, allowSnapshotting, child) =>
              MediaQuery.disableAnimationsOf(context)
              ? child
              : delegate(
                  context,
                  animation,
                  secondaryAnimation,
                  allowSnapshotting,
                  child,
                );
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return nativeTransition?.buildTransitions(
          route,
          context,
          animation,
          secondaryAnimation,
          child,
        ) ??
        SlideTransition(
          position: animation
              .drive(CurveTween(curve: _slideCurve))
              .drive(Tween(begin: const Offset(1, 0), end: Offset.zero)),
          textDirection: Directionality.of(context),
          child: child,
        );
  }
}

class SlidingBranchContainer extends StatefulWidget {
  const SlidingBranchContainer({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<SlidingBranchContainer> createState() => _SlidingBranchContainerState();
}

class _SlidingBranchContainerState extends State<SlidingBranchContainer>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: _slideDuration,
    value: 1,
  );
  int? _outgoingIndex;
  double _direction = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _progress.value = 1;
  }

  @override
  void didUpdateWidget(SlidingBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == oldWidget.index) return;
    _outgoingIndex = oldWidget.index;
    _direction = widget.index > oldWidget.index ? 1 : -1;
    if (!MediaQuery.disableAnimationsOf(context)) _progress.forward(from: 0);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context) == TextDirection.ltr
        ? _direction
        : -_direction;
    return ClipRect(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) {
          final progress = _slideCurve.transform(_progress.value);
          return Stack(
            fit: StackFit.expand,
            children: [
              // Keep branch navigators mounted while their tabs are hidden.
              for (final (index, child) in widget.children.indexed)
                _branch(
                  child,
                  index: index,
                  progress: progress,
                  direction: direction,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _branch(
    Widget child, {
    required int index,
    required double progress,
    required double direction,
  }) {
    final active = index == widget.index;
    final departing = index == _outgoingIndex && _progress.isAnimating;
    return Offstage(
      key: ValueKey(index),
      offstage: !active && !departing,
      child: TickerMode(
        enabled: active,
        child: ExcludeFocus(
          excluding: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: IgnorePointer(
              ignoring: !active,
              child: FractionalTranslation(
                translation: Offset(
                  direction * (active ? 1 - progress : -progress),
                  0,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
