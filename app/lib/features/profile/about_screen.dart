import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization.dart';
import '../../widgets/layout.dart';
import 'rose_screen.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late final _version = rootBundle
      .loadString('pubspec.yaml')
      .then(
        (manifest) => RegExp(
          r'''^version:[ \t]*['"]?([^\s'"#]+)''',
          multiLine: true,
        ).firstMatch(manifest)?.group(1),
      );
  int _versionTaps = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.of(context)) _versionTaps = 0;
  }

  void _tapVersion() {
    if (++_versionTaps != 10) return;
    _versionTaps = 0;
    Navigator.of(
      context,
      rootNavigator: true,
    ).push<void>(MaterialPageRoute(builder: (_) => const RoseScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const RouteBackButton('/profile/settings'),
        title: Text(l.about),
      ),
      body: PageList(
        maxWidth: 600,
        children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: ClassDropMark(size: 60),
          ),
          const SizedBox(height: 16),
          PageHeading('nooMarket', l.aboutDescription),
          const SizedBox(height: 28),
          TapRegion(
            onTapOutside: (_) => _versionTaps = 0,
            child: Card(
              child: FutureBuilder<String?>(
                future: _version,
                builder: (context, snapshot) {
                  final version = snapshot.data;
                  return ListTile(
                    title: Text(l.appVersion),
                    subtitle: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        version ??
                            (snapshot.connectionState == ConnectionState.done
                                ? l.versionUnavailable
                                : l.loading),
                        textDirection: version == null
                            ? null
                            : TextDirection.ltr,
                      ),
                    ),
                    onFocusChange: (focused) {
                      if (!focused) _versionTaps = 0;
                    },
                    onTap: _tapVersion,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
