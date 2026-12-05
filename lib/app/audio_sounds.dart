// 주인: C — 효과음을 실제로 내는 쪽. lib/app/sounds.dart의 [AppSounds] 구현 (audioplayers)
//
// 소리 파일 (assets/sounds/) — Pixabay 무료 효과음 lenspulse 584919(7.15초, 종이 소리 세 번)에서 잘라 씀
//   - page_turn.mp3  0.35초 — 첫째 소리 0.13~0.48초. 가볍게 한 번 「샤락」
//   - book_open.mp3  0.45초 — 둘째 소리 2.86~3.31초. 더 크고 두 번 스치는 소리라 표지 넘김에
//   둘 다 모노 · 44.1kHz · 96kbps, 앞 0.01초 · 끝 0.05초 페이드
//
// 지키는 것
//   - 기다리지 않는다. 부르면 바로 돌아오고 재생은 뒤에서 한다 (AppSounds 약속)
//   - 소리가 안 나도 화면은 멈추지 않는다. 플러그인 · 파일 · 재생 실패는 모두 여기서 먹는다
//   - 쪽을 빠르게 연달아 넘겨도 앞 소리를 끊지 않게 플레이어를 몇 개 돌려 쓴다
//   - 안드로이드: 효과음 용도(sonification)로 내고 오디오 포커스를 가져가지 않는다 —
//     기본값(media · gain)이면 쪽 넘길 때마다 다른 앱의 음악이 멈춘다
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'sounds.dart';

/// 소리 하나를 내는 통로. 테스트에서 플러그인 없이 갈아 끼우려고 따로 둔다.
abstract interface class SoundChannel {
  /// 파일을 미리 올려 둔다. 처음 넘길 때 늦지 않게.
  Future<void> load(String asset);

  /// 처음부터 한 번 낸다.
  Future<void> play();
}

class AudioSounds implements AppSounds {
  AudioSounds({SoundChannel Function()? newChannel})
      : _newChannel = newChannel ?? _AudioPlayerChannel.new {
    _pageTurn = _SoundPool(pageTurnAsset, _newChannel);
    _bookOpen = _SoundPool(bookOpenAsset, _newChannel);
  }

  /// AssetSource 경로 — assets/ 아래부터
  static const pageTurnAsset = 'sounds/page_turn.mp3';
  static const bookOpenAsset = 'sounds/book_open.mp3';

  final SoundChannel Function() _newChannel;
  late final _SoundPool _pageTurn;
  late final _SoundPool _bookOpen;

  @override
  void bookOpen() => _bookOpen.play();

  @override
  void pageTurn() => _pageTurn.play();
}

/// 같은 소리를 내는 통로 몇 개를 돌려 쓴다 — 0.35초 소리를 0.2초마다 넘겨도 겹쳐 난다
class _SoundPool {
  _SoundPool(String asset, SoundChannel Function() newChannel) {
    for (var i = 0; i < size; i++) {
      final channel = _quietly(newChannel);
      if (channel == null) continue;
      _channels.add(channel);
      _ready.add(_load(channel, asset));
    }
  }

  static const size = 3;

  final _channels = <SoundChannel>[];
  final _ready = <Future<bool>>[];
  var _next = 0;

  void play() {
    if (_channels.isEmpty) return;
    final index = _next;
    _next = (_next + 1) % _channels.length;
    unawaited(_play(index));
  }

  Future<void> _play(int index) async {
    try {
      if (!await _ready[index]) return; // 못 올린 통로는 조용히 건너뜀
      await _channels[index].play();
    } catch (error) {
      debugPrint('[sounds] 소리를 내지 못함: $error');
    }
  }

  static Future<bool> _load(SoundChannel channel, String asset) async {
    try {
      await channel.load(asset);
      return true;
    } catch (error) {
      debugPrint('[sounds] $asset 을(를) 올리지 못함: $error');
      return false;
    }
  }

  static T? _quietly<T>(T Function() make) {
    try {
      return make();
    } catch (error) {
      debugPrint('[sounds] 플레이어를 만들지 못함: $error');
      return null;
    }
  }
}

/// audioplayers로 내는 통로
class _AudioPlayerChannel implements SoundChannel {
  final _player = AudioPlayer();

  /// 안드로이드는 효과음 용도 · 포커스 없음, iOS는 무음 스위치를 따르고 다른 소리와 섞임
  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> load(String asset) async {
    // 짧은 효과음용 — 안드로이드는 SoundPool에 미리 올려 두고 바로 낸다.
    // 웹 · Windows처럼 저지연 모드가 없는 곳에서 실패해도 일반 모드로 계속 간다
    try {
      await _player.setPlayerMode(PlayerMode.lowLatency);
    } catch (_) {}
    try {
      await _player.setAudioContext(_context);
    } catch (_) {}
    await _player.setReleaseMode(ReleaseMode.stop); // 끝나도 파일은 붙잡아 둠 — 다시 낼 때 안 읽음
    await _player.setSource(AssetSource(asset));
  }

  @override
  Future<void> play() async {
    await _player.stop(); // 처음 자리로
    await _player.resume();
  }
}
