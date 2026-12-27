import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

export 'package:easy_localization/easy_localization.dart'
    show
        EasyLocalization,
        BuildContextEasyLocalizationExtension,
        StringTranslateExtension;

export '../generated/locale_keys.g.dart';

abstract final class AppLocales {
  static const english = Locale('en');
  static const russian = Locale('ru');
  static const catalog = <String, (String, String)>{
    'en': ('english', 'English'),
    'ru': ('russian', 'Русский'),
    'om': ('oromo', 'Afaan Oromoo'),
    'ak': ('asante', 'Asante Twi'),
    'az': ('azeri', 'Azərbaycanca'),
    'id': ('indonesian', 'Bahasa Indonesia'),
    'ms': ('malay', 'Bahasa Melayu'),
    'bm': ('bambara', 'Bamanankan'),
    'bs': ('bosnian', 'Bosanski'),
    'ceb': ('bisayan', 'Cebuano'),
    'yao': ('yau', 'Chiyao'),
    'de': ('german', 'Deutsch'),
    'es': ('spanish', 'Español'),
    'fil': ('tagalog', 'Filipino'),
    'fr': ('french', 'Français'),
    'ff': ('fulah', 'Fulfulde'),
    'ha': ('hausa', 'Hausa'),
    'hr': ('croatian', 'Hrvatski'),
    'it': ('italian', 'Italiano'),
    'rw': ('kinyarwanda', 'Kinyarwanda'),
    'rn': ('rundi', 'Kirundi'),
    'sw': ('swahili', 'Kiswahili'),
    'lt': ('lithuanian', 'Lietuvių'),
    'ln': ('lingala', 'Lingála'),
    'lg': ('ganda', 'Luganda'),
    'mdh': ('maguindanaon', 'Maguindanaon'),
    'mos': ('moore', 'Mooré'),
    'mrw': ('maranao', 'Mëranaw'),
    'nl': ('dutch', 'Nederlands'),
    'nb': ('norwegian', 'Norsk bokmål'),
    'uz': ('uzbek', 'O‘zbekcha'),
    'pl': ('polish', 'Polski'),
    'pt': ('portuguese', 'Português'),
    'aa': ('afar', 'Qafar af'),
    'ro': ('romanian', 'Română'),
    'sq': ('albanian', 'Shqip'),
    'so': ('somali', 'Soomaali'),
    'fi': ('finnish', 'Suomi'),
    'sv': ('swedish', 'Svenska'),
    'kab': ('amazigh', 'Taqbaylit'),
    'vi': ('vietnamese', 'Tiếng Việt'),
    'tr': ('turkish', 'Türkçe'),
    'yo': ('yoruba', 'Yorùbá'),
    'cs': ('czech', 'Čeština'),
    'bg': ('bulgarian', 'Български'),
    'ky': ('kyrgyz', 'Кыргызча'),
    'mk': ('macedonian', 'Македонски'),
    'ce': ('chechen', 'Нохчийн'),
    'sr': ('serbian', 'Српски'),
    'tt': ('tatar', 'Татарча'),
    'tg': ('tajik', 'Тоҷикӣ'),
    'uk': ('ukrainian', 'Українська'),
    'kk': ('kazakh', 'Қазақша'),
    'he': ('hebrew', 'עברית'),
    'ug': ('uighur', 'ئۇيغۇرچە'),
    'ur': ('urdu', 'اردو'),
    'ar': ('arabic', 'العربية'),
    'prs': ('dari', 'دری'),
    'sd': ('sindhi', 'سنڌي'),
    'fa': ('persian', 'فارسی'),
    'ps': ('pashto', 'پښتو'),
    'ckb': ('kurdish', 'کوردیی ناوەندی'),
    'dv': ('divehi', 'ދިވެހި'),
    'ne': ('nepali', 'नेपाली'),
    'mr': ('marathi', 'मराठी'),
    'hi': ('hindi', 'हिन्दी'),
    'as': ('assamese', 'অসমীয়া'),
    'bn': ('bengali', 'বাংলা'),
    'pa': ('punjabi', 'ਪੰਜਾਬੀ'),
    'gu': ('gujarati', 'ગુજરાતી'),
    'ta': ('tamil', 'தமிழ்'),
    'te': ('telugu', 'తెలుగు'),
    'kn': ('kannada', 'ಕನ್ನಡ'),
    'ml': ('malayalam', 'മലയാളം'),
    'si': ('sinhala', 'සිංහල'),
    'th': ('thai', 'ไทย'),
    'ka': ('georgian', 'ქართული'),
    'am': ('amharic', 'አማርኛ'),
    'km': ('central_khmer', 'ខ្មែរ'),
    'ja': ('japanese', '日本語'),
    'zh': ('chinese', '简体中文'),
    'ko': ('korean', '한국어'),
  };
  // Edition languages remain searchable even before their UI is ready.
  static const pending = {
    'aa',
    'ce',
    'kab',
    'ff',
    'bm',
    'mos',
    'dv',
    'mdh',
    'mrw',
    'yao',
  };
  static final supported = List<Locale>.unmodifiable(
    catalog.keys
        .where((code) => !pending.contains(code))
        .map((code) => Locale(code)),
  );
  static Locale forDevice(List<Locale> preferences) {
    for (final locale in preferences) {
      final language = Locale(locale.languageCode);
      if (supported.contains(language)) return language;
    }
    return english;
  }

  static String nativeName(Locale locale) => catalog[locale.languageCode]!.$2;
  static String languageKey(Locale locale) =>
      'language.${catalog[locale.languageCode]!.$1}';
  static const rtl = {
    'ar',
    'he',
    'fa',
    'ur',
    'ps',
    'sd',
    'ckb',
    'dv',
    'ug',
    'prs',
  };
  static const directional = _Fallback(
    GlobalWidgetsLocalizations.delegate,
    widgets: true,
  );
  static const delegates = [
    _Fallback(GlobalMaterialLocalizations.delegate),
    _Fallback(GlobalCupertinoLocalizations.delegate),
    _Fallback(GlobalWidgetsLocalizations.delegate),
  ];
}

// Keep the app locale even when Flutter lacks system strings for it.
class _Fallback<T> extends LocalizationsDelegate<T> {
  const _Fallback(this.delegate, {this.widgets = false});
  final LocalizationsDelegate<T> delegate;
  final bool widgets;
  @override
  bool isSupported(Locale locale) =>
      !widgets || AppLocales.rtl.contains(locale.languageCode);
  @override
  Future<T> load(Locale locale) => delegate.load(
    widgets && AppLocales.rtl.contains(locale.languageCode)
        ? const Locale('ar')
        : AppLocales.english,
  );
  @override
  bool shouldReload(_Fallback<T> old) => false;
}
