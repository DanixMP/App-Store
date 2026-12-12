import 'package:url_launcher/url_launcher.dart';

Future<bool> openExternalLink(Uri link, {bool download = false}) =>
    launchUrl(link, mode: LaunchMode.externalApplication);
