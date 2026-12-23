import 'package:flutter_tts/flutter_tts.dart';

/// 기기 내장 무료 TTS를 사용해 한국어 AI 여자·남자 목소리로 동화를 읽어주는 서비스.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  List<Map<String, String>> _koreanVoices = [];
  void Function()? _onCompleted;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;

    await _tts.setLanguage('ko-KR');
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(false);

    _tts.setCompletionHandler(() {
      _onCompleted?.call();
    });
    _tts.setCancelHandler(() {
      // 사용자가 페이지를 넘겼을 때는 자동 넘김을 호출하지 않음
    });

    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is List) {
        _koreanVoices = rawVoices
            .whereType<Map>()
            .map((v) => v.map(
                  (key, value) => MapEntry(key.toString(), value.toString()),
                ))
            .where((v) {
              final locale = (v['locale'] ?? '').toLowerCase();
              return locale.startsWith('ko');
            })
            .toList();
      }
    } catch (_) {
      _koreanVoices = [];
    }
  }

  Map<String, String>? _pickVoice({required bool female}) {
    if (_koreanVoices.isEmpty) return null;

    final keywords = female
        ? ['female', 'woman', 'kof', 'kor-x-kob', 'kr-female', 'sunhi', 'yuna']
        : ['male', 'man', 'kom', 'kor-x-koc', 'kr-male', 'injoon', 'hyunsu'];

    for (final voice in _koreanVoices) {
      final name = (voice['name'] ?? '').toLowerCase();
      if (keywords.any(name.contains)) {
        return voice;
      }
    }

    // 이름에 성별 표기가 없을 때도 서로 다른 목소리를 최대한 선택
    if (_koreanVoices.length >= 2) {
      return female ? _koreanVoices[0] : _koreanVoices[1];
    }
    return _koreanVoices.first;
  }

  Future<void> speak(
    String text, {
    required bool female,
    void Function()? onCompleted,
  }) async {
    await _ensureInit();
    await stop();

    _onCompleted = onCompleted;

    final chosen = _pickVoice(female: female);
    if (chosen != null && chosen['name'] != null && chosen['locale'] != null) {
      try {
        await _tts.setVoice({
          'name': chosen['name']!,
          'locale': chosen['locale']!,
        });
      } catch (_) {
        await _tts.setLanguage('ko-KR');
      }
    }

    // 유아 동화 듣기에 편안한 속도와 부드러운 음높이 차이
    await _tts.setSpeechRate(0.44);
    await _tts.setPitch(female ? 1.12 : 0.78);

    await _tts.speak(text.replaceAll('\n', ' '));
  }

  Future<void> stop() async {
    _onCompleted = null;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
  }
}
