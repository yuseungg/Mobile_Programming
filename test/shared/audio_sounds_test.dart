// 소리를 실제로 내는 쪽 — AudioSounds (lib/app/audio_sounds.dart)
// 플러그인 없이 통로(SoundChannel)를 갈아 끼워, 어떤 실패에도 부른 쪽이 멈추지 않는지 본다.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/audio_sounds.dart';
import 'package:yeobaek/app/sounds.dart';

class _FakeChannel implements SoundChannel {
  _FakeChannel({this.failLoad = false, this.failPlay = false});

  final bool failLoad;
  final bool failPlay;
  String? loaded;
  var plays = 0;

  @override
  Future<void> load(String asset) async {
    if (failLoad) throw Exception('load');
    loaded = asset;
  }

  @override
  Future<void> play() async {
    if (failPlay) throw Exception('play');
    plays++;
  }
}

void main() {
  test('기본값은 소리 없음 — 테스트와 소리 넣기 전 모두 SilentSounds', () {
    expect(appSounds, isA<SilentSounds>());
  });

  test('소리마다 통로를 미리 올려 두고, 넘길 때마다 돌려 가며 한 번씩 낸다', () async {
    final channels = <_FakeChannel>[];
    final sounds = AudioSounds(newChannel: () {
      final channel = _FakeChannel();
      channels.add(channel);
      return channel;
    });
    await pumpEventQueue();

    // 쪽 넘기기 3개 + 책 펼치기 3개, 각자 자기 파일
    expect(channels.map((c) => c.loaded), [
      ...List.filled(3, AudioSounds.pageTurnAsset),
      ...List.filled(3, AudioSounds.bookOpenAsset),
    ]);

    // 빠르게 네 번 넘기면 세 통로를 돌아 첫 통로가 두 번
    for (var i = 0; i < 4; i++) {
      sounds.pageTurn();
    }
    sounds.bookOpen();
    await pumpEventQueue();
    expect(channels.map((c) => c.plays), [2, 1, 1, 1, 0, 0]);
  });

  test('파일을 못 올리거나 재생이 실패해도 던지지 않고 넘어감', () async {
    final sounds = AudioSounds(
      newChannel: () => _FakeChannel(failLoad: true, failPlay: true),
    );
    await pumpEventQueue();
    expect(sounds.pageTurn, returnsNormally);
    expect(sounds.bookOpen, returnsNormally);
    await pumpEventQueue(); // 뒤에서 난 실패도 새어 나오지 않음 (새면 테스트가 실패)
  });

  test('플레이어를 만들지조차 못해도 (플러그인 없음) 던지지 않음', () async {
    final sounds = AudioSounds(newChannel: () => throw UnsupportedError('no plugin'));
    expect(sounds.pageTurn, returnsNormally);
    expect(sounds.bookOpen, returnsNormally);
    await pumpEventQueue();
  });

  test('일부 통로만 실패하면 나머지로 소리를 냄', () async {
    var made = 0;
    final channels = <_FakeChannel>[];
    final sounds = AudioSounds(newChannel: () {
      final channel = _FakeChannel(failLoad: made++ == 0); // 쪽 넘기기 첫 통로만 실패
      channels.add(channel);
      return channel;
    });
    await pumpEventQueue();
    for (var i = 0; i < 3; i++) {
      sounds.pageTurn();
    }
    await pumpEventQueue();
    expect(channels.take(3).map((c) => c.plays), [0, 1, 1]);
  });

  test('소리 파일이 pubspec에 등록된 자리에 있고 짧다 (0.3~0.5초 권장 — 크기로 가늠)', () {
    for (final asset in [AudioSounds.pageTurnAsset, AudioSounds.bookOpenAsset]) {
      final file = File('assets/$asset');
      expect(file.existsSync(), isTrue, reason: asset);
      // 96kbps 모노 0.5초 ≈ 6KB. 원본(7초, 224KB)을 통째로 넣으면 걸린다
      expect(file.lengthSync(), lessThan(16 * 1024), reason: asset);
    }
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/sounds/'));
  });
}
