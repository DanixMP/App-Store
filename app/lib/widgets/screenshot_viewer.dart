import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/localization.dart';
import '../data/models.dart';
import 'layout.dart';

const _viewerSurface = Color(0xFF101214);
const _viewerInk = Color(0xFFF8F9FA);

/// Opens an immersive, swipeable screenshot lightbox.
void showScreenshotViewer(
  BuildContext context, {
  required List<Artwork> screenshots,
  int initialIndex = 0,
}) {
  if (screenshots.isEmpty) return;
  final index = initialIndex.clamp(0, screenshots.length - 1);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0xE6101214),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240),
    pageBuilder: (context, _, _) =>
        _ScreenshotViewer(screenshots: screenshots, initialIndex: index),
    transitionBuilder: (context, animation, _, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _ScreenshotViewer extends StatefulWidget {
  const _ScreenshotViewer({
    required this.screenshots,
    required this.initialIndex,
  });

  final List<Artwork> screenshots;
  final int initialIndex;

  @override
  State<_ScreenshotViewer> createState() => _ScreenshotViewerState();
}

class _ScreenshotViewerState extends State<_ScreenshotViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _current = widget.initialIndex;
  bool _zoomed = false;
  int _zoomReset = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.screenshots.length || index == _current) {
      return;
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _pages.animateToPage(
      index,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final nextKey = rtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;
    final previousKey = rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    if (key == nextKey) {
      _goTo(_current + 1);
      return KeyEventResult.handled;
    }
    if (key == previousKey) {
      _goTo(_current - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final total = widget.screenshots.length;
    final muted = _viewerInk.withValues(alpha: 0.64);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Material(
        color: _viewerSurface,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(6, 4, 14, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      tooltip: l.close,
                      color: _viewerInk,
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.screenshotNumber(l.number(_current + 1)),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: _viewerInk,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (total > 1)
                            Text(
                              l.numberRatio(
                                l.number(_current + 1),
                                l.number(total),
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  itemCount: total,
                  onPageChanged: (index) => setState(() {
                    _current = index;
                    _zoomed = false;
                    _zoomReset++;
                  }),
                  itemBuilder: (context, index) => _ZoomPage(
                    artwork: widget.screenshots[index],
                    label: l.screenshotNumber(l.number(index + 1)),
                    zoomReset: _zoomReset,
                    onZoomChanged: (zoomed) {
                      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                    },
                  ),
                ),
              ),
              if (total > 1)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 10),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _current == 0
                            ? null
                            : () => _goTo(_current - 1),
                        tooltip: l.back,
                        color: _viewerInk,
                        disabledColor: _viewerInk.withValues(alpha: 0.24),
                        icon: Icon(
                          rtl
                              ? Icons.chevron_right_rounded
                              : Icons.chevron_left_rounded,
                        ),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var index = 0; index < total; index++)
                              Semantics(
                                button: true,
                                selected: index == _current,
                                label: l.screenshotNumber(l.number(index + 1)),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _goTo(index),
                                  child: SizedBox(
                                    height: 40,
                                    child: Center(
                                      child: AnimatedContainer(
                                        duration: reduceMotion
                                            ? Duration.zero
                                            : const Duration(milliseconds: 180),
                                        curve: Curves.easeOutCubic,
                                        width: index == _current ? 18 : 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: index == _current
                                              ? _viewerInk
                                              : _viewerInk.withValues(
                                                  alpha: 0.34,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _current == total - 1
                            ? null
                            : () => _goTo(_current + 1),
                        tooltip: l.next,
                        color: _viewerInk,
                        disabledColor: _viewerInk.withValues(alpha: 0.24),
                        icon: Icon(
                          rtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage({
    required this.artwork,
    required this.label,
    required this.zoomReset,
    required this.onZoomChanged,
  });

  final Artwork artwork;
  final String label;
  final int zoomReset;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> {
  final _controller = TransformationController();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncZoom);
  }

  void _syncZoom() {
    final zoomed = _controller.value.getMaxScaleOnAxis() > 1.02;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    widget.onZoomChanged(zoomed);
  }

  @override
  void didUpdateWidget(covariant _ZoomPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.zoomReset != oldWidget.zoomReset) {
      _controller.removeListener(_syncZoom);
      _controller.value = _controller.value.clone()..setIdentity();
      _zoomed = false;
      _controller.addListener(_syncZoom);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_syncZoom);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: widget.label,
    child: InteractiveViewer(
      transformationController: _controller,
      minScale: 1,
      maxScale: 4,
      panEnabled: _zoomed,
      child: SizedBox.expand(
        child: ExcludeSemantics(
          child: ArtworkView(widget.artwork, fit: BoxFit.contain),
        ),
      ),
    ),
  );
}
