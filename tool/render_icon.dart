import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:al_furqan/common/assets.dart';
import 'package:al_furqan/common/book_mark.dart';
import 'package:al_furqan/core/reader/design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _directory = 'assets/design/app_icon';
const _size = 1024;

Future<Image> _read(String name) async {
  final codec = await instantiateImageCodec(
    File('$_directory/${name}_source.png').readAsBytesSync(),
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

void _art(Canvas canvas, Image source, double size) {
  canvas.drawImageRect(
    source,
    Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
    Rect.fromLTWH(0, 0, size, size),
    Paint()..filterQuality = FilterQuality.high,
  );
}

Future<img.Image> _render(int pixels, void Function(Canvas) draw) async {
  final recorder = PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(pixels, pixels);
  picture.dispose();
  final bytes = await image.toByteData(format: ImageByteFormat.rawStraightRgba);
  image.dispose();
  return img.Image.fromBytes(
    width: pixels,
    height: pixels,
    bytes: bytes!.buffer,
    numChannels: 4,
  );
}

void _save(String path, img.Image data, {bool opaque = false}) {
  File(path).writeAsBytesSync(
    img.encodePng(opaque ? data.convert(numChannels: 3) : data),
  );
}

// Android themed icons use only the alpha of this simplified silhouette.
void _monochrome(Canvas c) {
  c.translate(512, 0);
  final stroke = Paint()
    ..color = const Color(0xffffffff)
    ..strokeWidth = 50
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final fill = Paint()..color = const Color(0xffffffff);
  for (final side in [-1.0, 1.0]) {
    c.save();
    c.scale(side, 1);
    c.drawPath(
      Path()
        ..moveTo(0, 64)
        ..cubicTo(104, 166, 441, 235, 441, 516)
        ..lineTo(441, 602),
      stroke,
    );
    c.drawPath(
      Path()
        ..moveTo(0, 223)
        ..cubicTo(96, 223, 147, 296, 147, 377)
        ..lineTo(147, 414),
      stroke,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(57, 354, 116, 152),
        const Radius.circular(40),
      ),
      fill,
    );
    c.drawPath(
      Path()
        ..moveTo(18, 634)
        ..quadraticBezierTo(100, 552, 281, 520)
        ..lineTo(358, 619)
        ..quadraticBezierTo(127, 664, 18, 747)
        ..close(),
      fill,
    );
    c.drawPath(
      Path()
        ..moveTo(402, 670)
        ..lineTo(0, 818)
        ..lineTo(-308, 958),
      stroke,
    );
    c.restore();
  }
}

void main() {
  test('Export launcher layers and the animated reader preview', () async {
    final icon = await _read('launcher');
    final loader = await _read('loader');
    const pixels = 1024.0;
    final master = await _render(_size, (c) => _art(c, icon, pixels));
    _save('$_directory/al_furqan.png', master, opaque: true);
    _save(
      '$_directory/background.png',
      await _render(
        _size,
        (c) => c.drawColor(const Color(0xfffbf1e5), BlendMode.src),
      ),
      opaque: true,
    );
    // Blend the outside margin into the full-bleed adaptive background.
    for (final p in master) {
      final edge = math.min(math.min(p.x, p.y), _size - 1 - math.max(p.x, p.y));
      p.a = 255 * (edge / 44).clamp(0, 1);
    }
    _save('$_directory/book.png', master);
    _save('$_directory/monochrome.png', await _render(_size, _monochrome));
    _save(
      ReaderAssets.loader,
      await _render(384, (c) => _art(c, loader, 384)),
      opaque: true,
    );
    icon.dispose();

    const frames = 45;
    const width = 192;
    final gif = img.GifEncoder();
    for (var i = 0; i < frames; i++) {
      final frame = await _render(width, (c) {
        c.scale(width / BookMark.extent);
        _art(c, loader, BookMark.extent);
        BookMark.draw(c, i / frames);
      });
      gif.addFrame(
        frame,
        duration: R.loaderTurn.inMilliseconds ~/ 10 ~/ frames,
      );
    }
    loader.dispose();
    File('$_directory/loader.gif').writeAsBytesSync(gif.finish()!);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
