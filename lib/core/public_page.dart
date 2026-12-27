import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

enum PublicPage {
  privacy('/privacy'),
  support('/support');

  const PublicPage(this.path);
  final String path;
  static const _host = '162.243.53.45';

  Uri url(String language) => Uri(
    scheme: 'https',
    host: _host,
    path: path,
    fragment: language == 'ru' ? 'ru' : 'en',
  );

  Future<bool> open(String language) async {
    try {
      return await launchUrl(
        url(language),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
