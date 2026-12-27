import 'package:al_furqan/core/public_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('About links use the published HTTPS pages and localized anchors', () {
    for (final lang in ['en', 'ru']) {
      expect(
        PublicPage.privacy.url(lang).toString(),
        'https://162.243.53.45/privacy#$lang',
      );
      expect(
        PublicPage.support.url(lang).toString(),
        'https://162.243.53.45/support#$lang',
      );
    }
  });
}
