import 'package:flutter/widgets.dart';

export 'package:easy_localization/easy_localization.dart'
    show
        EasyLocalization,
        BuildContextEasyLocalizationExtension,
        StringTranslateExtension;

export '../generated/locale_keys.g.dart';

abstract final class AppLocales {
  static const english = Locale('en');
  static const russian = Locale('ru');
  static const supported = [english, russian];
}
