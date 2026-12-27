import 'package:material_ui/material_ui.dart';

import '../../Feature/domain/reader/reader.dart';
import '../localization.dart';

abstract final class R {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
  static const touch = 48.0,
      dialogWidth = 380.0,
      radius = 20.0,
      rule = 1.0,
      corner = 26.0,
      icon = 22.0,
      body = 18.0;
  static const playSize = 56.0, thumb = 6.0, trackHeight = 3.0;
  static const downloadDiameter = 32.0, downloadCountSize = 8.0;
  static const downloadDashes = 10, downloadStroke = 2.25, downloadGap = .32;
  static const loaderSize = 96.0, loaderTurn = Duration(milliseconds: 1800);
  static const flip = Duration(milliseconds: 420),
      turn = Duration(milliseconds: 250),
      autoHide = Duration(seconds: 3);
  static const perspective = .0012,
      lineHeight = 1.78,
      mushafLineHeight = 1.69,
      canvas = 640.0,
      editionSheet = .86,
      handle = 40.0,
      emblem = 76.0,
      compactSheet = 280.0;
  // Optical offsets in em for the bundled Amiri Quran font.
  static const verseLift = .2, maxLineRatio = .12, maxPageInset = .09;
  static const heading = 12.0, quarterStroke = .65, quarterInset = 1.5;
  static const parallelArabic = 28.0;
  static const tajweedEmblem = 24.0;
  static const folio = 14.0,
      markDiameter = .66,
      markText = .36,
      lineGap = .08,
      openingWidth = .51,
      openingSize = .40,
      bannerHeight = .89,
      bannerText = 1.25,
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

extension RecordingColors on ColorScheme {
  Color get recordingRemoval =>
      Color(brightness == Brightness.dark ? 0xffda5555 : 0xffd94c4c);
  Color get onRecordingRemoval => const Color(0xffffffff);
}

ThemeData readingTheme(bool dark) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xff388fda),
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: Color(dark ? 0xff89cdff : 0xff285747),
        onPrimary: Color(dark ? 0xff040b15 : 0xfffffefa),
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
        Color(dark ? 0x8559759f : 0x80a9c6eb),
        Color(dark ? 0xff040b15 : 0xfff0ebe1),
        Color(dark ? 0xfff1f7ff : 0xff090907),
        Color(dark ? 0xffbed4ee : 0xff626a79),
      ),
    ],
  );
}

extension ReaderContext on BuildContext {
  String verseCount(int count) {
    final String form;
    if (locale == AppLocales.russian) {
      form = switch (count % 100) {
        >= 11 && <= 14 => LocaleKeys.verseMany,
        _ => switch (count % 10) {
          1 => LocaleKeys.verseOne,
          2 || 3 || 4 => LocaleKeys.verseFew,
          _ => LocaleKeys.verseMany,
        },
      };
    } else {
      form = count == 1 ? LocaleKeys.verseOne : LocaleKeys.verseMany;
    }
    return '$count ${form.tr(context: this)}';
  }

  String language(String name) {
    final code = name
        .split(',')
        .first
        .trim()
        .toLowerCase()
        .replaceAll(' ', '_');
    final key = '${LocaleKeys.language}.$code';
    return key.trExists(context: this) ? key.tr(context: this) : name;
  }

  Color get tajweedEmblemInk => colors.brightness == Brightness.dark
      ? const Color(0xffff978b)
      : const Color(0xffad362c);

  Color tajweedInk(TajweedRule rule) {
    final dark = colors.brightness == Brightness.dark;
    return switch (rule) {
      TajweedRule.silent => Color(dark ? 0xffb5c1ce : 0xff555961),
      TajweedRule.normal => Color(dark ? 0xff91cdff : 0xff14529a),
      TajweedRule.permissible => Color(dark ? 0xffa7baff : 0xff303aa4),
      TajweedRule.necessary => Color(dark ? 0xffc0acff : 0xff200d87),
      TajweedRule.obligatory => Color(dark ? 0xffa9caff : 0xff193894),
      TajweedRule.qalqalah => Color(dark ? 0xffffa69d : 0xffac091b),
      TajweedRule.ikhfaShafawi => Color(dark ? 0xfffface3 : 0xff990479),
      TajweedRule.ikhfa => Color(dark ? 0xffebb1ff : 0xff79058d),
      TajweedRule.iqlab => Color(dark ? 0xff7be8ff : 0xff005b74),
      TajweedRule.idgham => Color(dark ? 0xff86efb2 : 0xff096032),
      TajweedRule.ghunnah => Color(dark ? 0xffffc181 : 0xff923b00),
    };
  }

  Paper get paper => Theme.of(this).extension<Paper>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
}
