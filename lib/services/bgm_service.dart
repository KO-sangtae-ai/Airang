import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

enum BgmTrack {
  none,
  musicBox,
  softRain;

  String get label {
    switch (this) {
      case BgmTrack.none:
        return '배경음 끄기';
      case BgmTrack.musicBox:
        return '오르골 자장가';
      case BgmTrack.softRain:
        return '잔잔한 빗소리';
    }
  }

  String? get assetPath {
    switch (this) {
      case BgmTrack.none:
        return null;
      case BgmTrack.musicBox:
        return 'assets/audio/musicbox_lullaby.wav';
      case BgmTrack.softRain:
        return 'assets/audio/soft_rain.wav';
    }
  }

  IconData get icon {
    switch (this) {
      case BgmTrack.none:
        return Icons.music_off_rounded;
      case BgmTrack.musicBox:
        return Icons.music_note_rounded;
      case BgmTrack.softRain:
        return Icons.water_drop_rounded;
    }
  }
}

/// 동화 읽기 중 목소리 뒤에 작게 깔리는 오프라인 배경음(BGM) 서비스
class BgmService {
  final AudioPlayer _player = AudioPlayer();

  BgmTrack _currentTrack = BgmTrack.none;
  double _volume = 0.16;

  BgmTrack get currentTrack => _currentTrack;
  double get volume => _volume;
  bool get isPlaying => _currentTrack != BgmTrack.none;

  Future<void> setTrack(BgmTrack track) async {
    _currentTrack = track;
    final asset = track.assetPath;
    if (asset == null) {
      await _player.stop();
      return;
    }

    try {
      await _player.setAsset(asset);
      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(_volume);
      await _player.play();
    } catch (_) {
      _currentTrack = BgmTrack.none;
    }
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.05, 0.45);
    await _player.setVolume(_volume);
  }

  Future<void> stop() async {
    _currentTrack = BgmTrack.none;
    await _player.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
