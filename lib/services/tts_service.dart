import 'package:flutter_tts/flutter_tts.dart';

/// 기기 내장 무료 TTS를 사용해 다국어 및 한국어 기본·사투리 프리셋으로 동화를 읽어줍니다.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  List<Map<String, String>> _allVoices = [];
  void Function()? _onCompleted;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    _initialized = true;

    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(false);

    _tts.setCompletionHandler(() {
      _onCompleted?.call();
    });
    _tts.setCancelHandler(() {});

    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is List) {
        _allVoices = rawVoices
            .whereType<Map>()
            .map((v) => v.map(
                  (key, value) => MapEntry(key.toString(), value.toString()),
                ))
            .toList();
      }
    } catch (_) {
      _allVoices = [];
    }
  }

  Map<String, String>? _pickVoice({
    required String localePrefix,
    required bool female,
  }) {
    final matching = _allVoices.where((v) {
      final locale = (v['locale'] ?? '').toLowerCase();
      return locale.startsWith(localePrefix.toLowerCase());
    }).toList();

    if (matching.isEmpty) return null;

    final keywords = female
        ? ['female', 'woman', 'kof', 'kor-x-kob', 'sunhi', 'yuna']
        : ['male', 'man', 'kom', 'kor-x-koc', 'injoon', 'hyunsu'];

    for (final voice in matching) {
      final name = (voice['name'] ?? '').toLowerCase();
      if (keywords.any(name.contains)) {
        return voice;
      }
    }

    if (matching.length >= 2) {
      return female ? matching[0] : matching[1];
    }
    return matching.first;
  }

  Future<void> speak(
    String text, {
    String locale = 'ko-KR',
    bool female = true,
    double? speechRate,
    double? pitch,
    double? volume,
    void Function()? onCompleted,
  }) async {
    await _ensureInit();
    await stop();

    _onCompleted = onCompleted;

    try {
      await _tts.setLanguage(locale);
    } catch (_) {
      await _tts.setLanguage('ko-KR');
    }

    final prefix = locale.split('-').first;
    final chosen = _pickVoice(localePrefix: prefix, female: female);
    if (chosen != null && chosen['name'] != null && chosen['locale'] != null) {
      try {
        await _tts.setVoice({
          'name': chosen['name']!,
          'locale': chosen['locale']!,
        });
      } catch (_) {}
    }

    await _tts.setVolume((volume ?? 1.0).clamp(0.0, 1.0));
    await _tts.setSpeechRate(speechRate ?? 0.44);
    await _tts.setPitch(pitch ?? (female ? 1.12 : 0.78));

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
