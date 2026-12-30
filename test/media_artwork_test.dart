import 'package:al_furqan/Feature/data/reader/media_controls.dart';
import 'package:al_furqan/Feature/domain/reader/audio.dart';
import 'package:al_furqan/Feature/domain/reader/reader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Now Playing keeps the local artwork across pauses and verse changes',
    () {
      final icon = Uri.file('/Test Bundle/AppIcon.png');
      final controls = ReaderMediaControls(artwork: icon);
      void publish(Playback status, int verse, Duration? duration) {
        final Recording track = (
          id: verse,
          ref: (surah: 1, ayah: verse),
          voice: (id: 1, name: 'Test', style: null),
          url: Uri.https('example.org', '/test.mp3'),
          times: const [],
        );
        controls.update(
          status,
          track,
          Duration.zero,
          duration,
          1,
          previous: false,
          next: true,
        );
        final item = controls.mediaItem.value!;
        expect(item.artUri, icon);
        expect(item.artist, track.voice.name);
        expect(item.title, contains(track.ref.key));
        expect(item.duration, duration);
      }

      const duration = Duration(seconds: 4);
      publish(Playback.loading, 1, null);
      publish(Playback.playing, 1, duration);
      publish(Playback.paused, 1, duration);
      publish(Playback.playing, 2, duration);
    },
  );
}
