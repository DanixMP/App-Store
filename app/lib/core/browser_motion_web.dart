import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

Widget withBrowserMotionPreference(Widget child) =>
    _BrowserMotion(child: child);

class _BrowserMotion extends StatefulWidget {
  const _BrowserMotion({required this.child});

  final Widget child;

  @override
  State<_BrowserMotion> createState() => _BrowserMotionState();
}

class _BrowserMotionState extends State<_BrowserMotion> {
  late final _preference = web.window.matchMedia(
    '(prefers-reduced-motion: reduce)',
  );
  late final _onChange = ((web.Event _) => setState(() {})).toJS;

  @override
  void initState() {
    super.initState();
    _preference.addEventListener('change', _onChange);
  }

  @override
  void dispose() {
    _preference.removeEventListener('change', _onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Make the browser preference available to Flutter's motion checks.
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        disableAnimations: media.disableAnimations || _preference.matches,
      ),
      child: widget.child,
    );
  }
}
