import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/browser_motion.dart'
    if (dart.library.js_interop) 'core/browser_motion_web.dart';
import 'core/localization.dart';
import 'core/router.dart';
import 'core/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
      child: const ClassDropApp(),
    ),
  );
}

class ClassDropApp extends ConsumerWidget {
  const ClassDropApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);
    final persian = locale.languageCode == 'fa';
    return MaterialApp.router(
      title: 'nooMarket',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => withBrowserMotionPreference(
        Semantics(
          container: true,
          localeForSubtree: Localizations.localeOf(context),
          child: child,
        ),
      ),
      theme: ClassDropTheme.build(ClassDropTheme.light, persian: persian),
      darkTheme: ClassDropTheme.build(ClassDropTheme.dark, persian: persian),
      themeMode: ref.watch(appearanceProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
