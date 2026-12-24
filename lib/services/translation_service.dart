import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../l10n/app_strings.dart';

/// 무료 공개 웹 번역 엔드포인트(API 키 불필요)로 동화 본문을 자동 번역하고,
/// 기기 내부 JSON에 캐시해 한 번 번역된 페이지는 오프라인에서도 바로 읽어줍니다.
class TranslationService {
  TranslationService._();

  static final TranslationService instance = TranslationService._();
  static const _cacheFileName = 'translations_cache.json';

  Map<String, String> _cache = {};
  bool _loaded = false;

  String _googleTargetCode(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.ko:
        return 'ko';
      case AppLanguage.en:
        return 'en';
      case AppLanguage.ja:
        return 'ja';
      case AppLanguage.zh:
        return 'zh-CN';
      case AppLanguage.vi:
        return 'vi';
      case AppLanguage.es:
        return 'es';
      case AppLanguage.fil:
        return 'tl';
      case AppLanguage.ru:
        return 'ru';
    }
  }

  Future<File> _getCacheFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_cacheFileName');
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    try {
      final file = await _getCacheFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        if (raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          _cache = decoded.map((k, v) => MapEntry(k, v.toString()));
        }
      }
    } catch (_) {
      _cache = {};
    }
    _loaded = true;
  }

  Future<void> _saveCache() async {
    try {
      final file = await _getCacheFile();
      await file.writeAsString(jsonEncode(_cache));
    } catch (_) {}
  }

  String? getCached(String text, AppLanguage target) {
    final key = '${target.code}::$text';
    return _cache[key];
  }

  /// 성공 시 번역문 반환, 오프라인·실패 시 원문 그대로 반환합니다.
  Future<String> translate(String text, AppLanguage target) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || target == AppLanguage.ko) return text;

    await _ensureLoaded();
    final key = '${target.code}::$trimmed';
    final cached = _cache[key];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.https(
        'translate.googleapis.com',
        '/translate_a/single',
        {
          'client': 'gtx',
          'sl': 'auto',
          'tl': _googleTargetCode(target),
          'dt': 't',
          'q': trimmed,
        },
      );
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return text;

      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! List || decoded.isEmpty || decoded[0] is! List) {
        return text;
      }

      final buffer = StringBuffer();
      for (final segment in decoded[0] as List) {
        if (segment is List && segment.isNotEmpty && segment[0] != null) {
          buffer.write(segment[0].toString());
        }
      }

      final translated = buffer.toString().trim();
      if (translated.isNotEmpty) {
        _cache[key] = translated;
        await _saveCache();
        return translated;
      }
      return text;
    } catch (_) {
      return text;
    } finally {
      client.close(force: true);
    }
  }
}
