import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import 'document_language.dart'
    if (dart.library.js_interop) 'document_language_web.dart';
import 'theme.dart';

export '../l10n/generated/app_localizations.dart';

extension ClassDropLocalization on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

extension ClassDropNumberFormat on AppLocalizations {
  String fileSize(int bytes) {
    final format = NumberFormat.decimalPatternDigits(
      locale: localeName,
      decimalDigits: 1,
    );
    return bytes < 1024 * 1024
        ? sizeKb(format.format(bytes / 1024))
        : sizeMb(format.format(bytes / (1024 * 1024)));
  }
}

String latinDigits(String value) => value.replaceAllMapped(
  RegExp(r'[۰-۹٠-٩]'),
  (match) => (match[0]!.codeUnitAt(0) & 0xf).toString(),
);

final languageProvider = NotifierProvider<Language, Locale>(Language.new);

class Language extends Notifier<Locale> {
  static const _key = 'classdrop.language';

  @override
  Locale build() {
    final locale = ref.watch(preferencesProvider).getString(_key) == 'fa'
        ? const Locale('fa')
        : const Locale('en');
    setDocumentLanguage(locale.languageCode);
    return locale;
  }

  Future<void> select(Locale locale) async {
    setDocumentLanguage(locale.languageCode);
    state = locale;
    await ref.read(preferencesProvider).setString(_key, locale.languageCode);
  }
}

class LanguageMenu extends ConsumerWidget {
  const LanguageMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(languageProvider);
    return PopupMenuButton<Locale>(
      tooltip: context.l10n.language,
      icon: const Icon(Icons.language_rounded),
      initialValue: selected,
      onSelected: ref.read(languageProvider.notifier).select,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: const Locale('en'),
          child: Semantics(
            localeForSubtree: const Locale('en'),
            container: true,
            child: const Text('English'),
          ),
        ),
        PopupMenuItem(
          value: const Locale('fa'),
          child: Semantics(
            localeForSubtree: const Locale('fa'),
            container: true,
            child: const Text('فارسی'),
          ),
        ),
      ],
    );
  }
}
