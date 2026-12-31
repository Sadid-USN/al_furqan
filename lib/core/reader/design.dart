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
  static const toolbarWide = 460.0, pageLabelWidth = 92.0;
  static const playSize = 56.0,
      audioButton = 44.0,
      audioIcon = 28.0,
      trackHeight = 3.0;
  static const downloadDiameter = 32.0, downloadCountSize = 8.0;
  static const downloadDashes = 10, downloadStroke = 2.25, downloadGap = .32;
  static const woodTurn = Duration(milliseconds: 1150), woodRing = 2.0;
  static const loaderSize = 96.0, loaderTurn = Duration(milliseconds: 1800);
  static const waveWidth = 308.0,
      waveHeight = 112.0,
      waveBars = 14,
      waveStroke = 4.0,
      waveMic = 60.0;
  static const bookWidth = 102.0,
      bookAspect = .67,
      shelfDepth = 24.0,
      medallion = 58.0,
      coverBadge = 24.0;
  static const librarySerif = 'Georgia';
  static const libraryFallback = ['serif'];
  static const micPulse = Duration(milliseconds: 950);
  static const waveTravel = Duration(milliseconds: 440),
      waveAttack = Duration(milliseconds: 80),
      waveRelease = Duration(milliseconds: 300);
  static const caretPause = Duration(milliseconds: 420),
      caretCycle = Duration(milliseconds: 900);
  static const searchSwitch = Duration(milliseconds: 320);
  static const flip = Duration(milliseconds: 420),
      turn = Duration(milliseconds: 250),
      panelIn = Duration(milliseconds: 420),
      panelOut = Duration(milliseconds: 320),
      autoHide = Duration(seconds: 4);
  static const panelTravel = .65, panelFadeEnd = .45;
  static const perspective = .0012,
      lineHeight = 1.78,
      mushafLineHeight = 1.52,
      canvas = 640.0,
      searchSheetHeight = .86,
      handle = 40.0,
      emblem = 76.0,
      compactSheet = 280.0;
  // Optical offsets in em for the bundled Amiri Quran font.
  static const verseLift = .2, maxLineRatio = .108, maxPageInset = .19;
  static const heading = 12.0, quarterStroke = .65, quarterInset = 1.5;
  static const parallelArabic = 28.0;
  static const tajweedEmblem = 24.0;
  static const folio = 14.0,
      markDiameter = .61,
      markAspect = .78,
      markText = .37,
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

// Warm graphite with a subtle edge, shared by the page and its safe areas.
const _nightPaper = Paper(
  Color(0xff282623),
  Color(0xffcfb287),
  Color(0x40b58c5f),
  Color(0xff252320),
  Color(0xffd8cdbb),
  Color(0xffb6aa97),
);

const _dayPaper = Paper(
  Color(0xfffffefa),
  Color(0xff007e60),
  Color(0x80a9c6eb),
  Color(0xfff0ebe1),
  Color(0xff090907),
  Color(0xff626a79),
);

ThemeData readingTheme(bool dark) {
  final paper = dark ? _nightPaper : _dayPaper;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: dark ? paper.gold : const Color(0xff388fda),
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? paper.gold : const Color(0xff285747),
        onPrimary: dark ? paper.edge : paper.page,
        surface: Color(dark ? 0xff322f2a : 0xfffefcf5),
        onSurface: dark ? paper.ink : const Color(0xff202c26),
        onSurfaceVariant: dark ? paper.label : const Color(0xff52635a),
        outline: Color(dark ? 0xff5d564c : 0xffd7d7c8),
        error: Color(dark ? 0xfff0a5a0 : 0xffa73431),
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? paper.edge : const Color(0xfff3efe6),
    iconTheme: const IconThemeData(size: R.icon),
    extensions: [paper],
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
      TajweedRule.silent => Color(dark ? 0xffb5b1aa : 0xff555961),
      TajweedRule.normal => Color(dark ? 0xff91bce1 : 0xff14529a),
      TajweedRule.permissible => Color(dark ? 0xffa5b2ee : 0xff303aa4),
      TajweedRule.necessary => Color(dark ? 0xffbca6df : 0xff200d87),
      TajweedRule.obligatory => Color(dark ? 0xff96b3eb : 0xff193894),
      TajweedRule.qalqalah => Color(dark ? 0xffe89d90 : 0xffac091b),
      TajweedRule.ikhfaShafawi => Color(dark ? 0xffe7a4cc : 0xff990479),
      TajweedRule.ikhfa => Color(dark ? 0xffd3a8df : 0xff79058d),
      TajweedRule.iqlab => Color(dark ? 0xff8dcfd5 : 0xff005b74),
      TajweedRule.idgham => Color(dark ? 0xff94ceaa : 0xff096032),
      TajweedRule.ghunnah => Color(dark ? 0xffe9b67d : 0xff923b00),
    };
  }

  Color get mushafBackground =>
      colors.brightness == Brightness.light ? Colors.white : paper.edge;
  Color get mushafInk => colors.brightness == Brightness.light
      ? const Color(0xff201e1c)
      : paper.ink;
  Paper get paper => Theme.of(this).extension<Paper>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
}

/// Wood finishes for controls and overlays, independent of the Mushaf.
extension ReaderWood on ColorScheme {
  bool get _night => brightness == Brightness.dark;
  Color get woodSheet => Color(_night ? 0xff2a201c : 0xfffff6e9);
  Color get woodCard => Color(_night ? 0xff392b24 : 0xfffffbf4);
  Color get woodSecondary => Color(_night ? 0xffd5bda6 : 0xff71543d);
  Color get woodOutline => Color(_night ? 0xff715441 : 0xffd7b996);
  Color get woodTop => Color(_night ? 0xff684532 : 0xfff3cea0);
  Color get woodBase => Color(_night ? 0xff432c21 : 0xffdca769);
  Color get foil => const Color(0xffffe3a5);
  Color get brass => const Color(0xffcc9649);
  Color get librarySelection => Color(_night ? 0xff533922 : 0xffffebbd);
  Color leather(int index) {
    const bindings = [
      Color(0xff163c32),
      Color(0xff60242b),
      Color(0xff1c3654),
      Color(0xff563324),
      Color(0xff15444a),
      Color(0xff522943),
    ];
    return bindings[index % bindings.length];
  }

  Color get recordingInk => Color(_night ? 0xffff7065 : 0xffb41521);
  Color get woodInk => Color(_night ? 0xffffedd6 : 0xff351e10);
  Color get woodEdge => Color(_night ? 0xff926d50 : 0xff976235);
  Color get woodKey => Color(_night ? 0xffedc492 : 0xff62361d);
  Color get woodOnKey => Color(_night ? 0xff321d12 : 0xfffff5e5);
  Color get woodLight => const Color(0xffffecd0);
  Color get woodShade => const Color(0xff30190e);
  Color get woodError => Color(_night ? 0xffffd4ca : 0xff711909);
}

/// The exported card keeps its own contrast independently of the reader theme.
enum CardTone {
  ivory(
    Color(0xfffffcf5),
    Color(0xfff3e7d0),
    Color(0xff77552e),
    Color(0xff35281e),
  ),
  sky(
    Color(0xffdceffc),
    Color(0xff99ccef),
    Color(0xff295578),
    Color(0xff182f43),
  ),
  sage(
    Color(0xffddf5e9),
    Color(0xff98d7bc),
    Color(0xff27594d),
    Color(0xff182f29),
  ),
  peach(
    Color(0xffffe6d9),
    Color(0xffffb591),
    Color(0xff884f43),
    Color(0xff422923),
  ),
  iris(
    Color(0xffede6ff),
    Color(0xffbca6ef),
    Color(0xff585185),
    Color(0xff2e294b),
  ),
  dusk(
    Color(0xff28394c),
    Color(0xff172637),
    Color(0xffaaccdf),
    Color(0xfff5f7fb),
  );

  const CardTone(this.page, this.edge, this.accent, this.ink);
  final Color page, edge, accent, ink;
}

abstract final class VerseStoreLinks {
  static const ios =
      'https://apps.apple.com/us/app/al-furqan-the-holy-quran/id6852504313';
  static const android =
      'https://play.google.com/store/apps/details?id=app.alfurqan.reader';
  static String forPlatform(TargetPlatform platform) =>
      platform == TargetPlatform.iOS ? ios : android;
}
