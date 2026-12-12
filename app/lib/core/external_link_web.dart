import 'package:url_launcher/url_launcher.dart';
import 'package:web/web.dart';

Future<bool> openExternalLink(Uri link, {bool download = false}) async {
  if (!download) return launchUrl(link, mode: LaunchMode.externalApplication);

  final body = document.body;
  if (body == null) return false;
  final anchor = HTMLAnchorElement()
    ..href = link.toString()
    ..download = ''
    ..rel = 'noreferrer';
  body.append(anchor);
  anchor.click();
  anchor.remove();
  return true;
}
