import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../common/assets.dart';

abstract final class R {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
  static const touch = 48.0,
      radius = 20.0,
      rule = 1.0,
      corner = 26.0,
      icon = 22.0,
      body = 18.0;
  static const flip = Duration(milliseconds: 420),
      turn = Duration(milliseconds: 250),
      autoHide = Duration(seconds: 3);
  static const perspective = .0012,
      lineHeight = 1.78,
      arabic = 43.5,
      canvas = 640.0,
      sheet = .7;
  // Optical offsets in em for the bundled Amiri Quran font.
  static const titleLift = .41, verseLift = .2, maxLineRatio = .132;
  static const folio = 14.0,
      markScale = .85,
      markText = .49,
      lineGap = .17,
      bannerHeight = .79,
      textHeight = 1.52,
      zoom = 4.0;
  static const speeds = [.75, 1.0, 1.25, 1.5];
}

class Paper extends ThemeExtension<Paper> {
  const Paper(
    this.page,
    this.gold,
    this.highlight,
    this.edge,
    this.ink,
    this.label,
  );
  final Color page, gold, highlight, edge, ink, label;
  @override
  Paper copyWith({
    Color? page,
    Color? gold,
    Color? highlight,
    Color? edge,
    Color? ink,
    Color? label,
  }) => Paper(
    page ?? this.page,
    gold ?? this.gold,
    highlight ?? this.highlight,
    edge ?? this.edge,
    ink ?? this.ink,
    label ?? this.label,
  );
  @override
  Paper lerp(Paper? other, double t) => other == null
      ? this
      : Paper(
          Color.lerp(page, other.page, t)!,
          Color.lerp(gold, other.gold, t)!,
          Color.lerp(highlight, other.highlight, t)!,
          Color.lerp(edge, other.edge, t)!,
          Color.lerp(ink, other.ink, t)!,
          Color.lerp(label, other.label, t)!,
        );
}

ThemeData readingTheme(bool dark) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xff388fda),
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: Color(dark ? 0xff89cdff : 0xff285747),
        surface: Color(dark ? 0xff102439 : 0xfffefcf5),
        onSurface: Color(dark ? 0xfff1f7ff : 0xff202c26),
        onSurfaceVariant: Color(dark ? 0xffbed4ee : 0xff52635a),
        outline: Color(dark ? 0xff426788 : 0xffd7d7c8),
        error: Color(dark ? 0xfff0a5a0 : 0xffa73431),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Color(dark ? 0xff040b15 : 0xfff3efe6),
    iconTheme: const IconThemeData(size: R.icon),
    extensions: [
      Paper(
        Color(dark ? 0xff0b1d33 : 0xfffffefa),
        Color(dark ? 0xff65bcff : 0xff007e60),
        Color(dark ? 0xa1358ed9 : 0xcdc7efd8),
        Color(dark ? 0xff040b15 : 0xfff0ebe1),
        Color(dark ? 0xfff1f7ff : 0xff090907),
        Color(dark ? 0xffbed4ee : 0xff626a79),
      ),
    ],
  );
}

class ReaderCopy {
  const ReaderCopy(this.strings);

  final Map<String, String> strings;

  static Future<ReaderCopy> load() async {
    final labels = jsonDecode(
      await rootBundle.loadString(ReaderAssets.ru, cache: false),
    ) as Map;
    return ReaderCopy(labels.cast<String, String>());
  }
}

extension ReaderContext on BuildContext {
  ReaderCopy get copy => Localizations.of<ReaderCopy>(this, ReaderCopy)!;
  String t(String key) => copy.strings[key]!;
  Paper get paper => Theme.of(this).extension<Paper>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
}

class ReaderDelegate extends LocalizationsDelegate<ReaderCopy> {
  const ReaderDelegate();
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'ru';
  @override
  Future<ReaderCopy> load(Locale locale) => ReaderCopy.load();
  @override
  bool shouldReload(ReaderDelegate old) => false;
}
