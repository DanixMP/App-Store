import 'package:web/web.dart';

void setDocumentLanguage(String languageCode) {
  document.documentElement?.setAttribute('lang', languageCode);
}
