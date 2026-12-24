import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 동화책별 마지막 읽던 페이지(이어듣기)와 연속 재생 설정을 로컬 JSON으로 저장합니다.
class ReadingProgressService {
  ReadingProgressService._();

  static final ReadingProgressService instance = ReadingProgressService._();
  static const _fileName = 'reading_progress.json';

  Map<String, int> _lastPages = {};
  bool _continuousPlay = true;
  bool _loaded = false;

  bool get continuousPlay => _continuousPlay;

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final file = await _getFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        if (raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          final pages = decoded['pages'];
          if (pages is Map<String, dynamic>) {
            _lastPages = pages.map(
              (k, v) => MapEntry(k, (v as num).toInt()),
            );
          }
          if (decoded['continuousPlay'] is bool) {
            _continuousPlay = decoded['continuousPlay'] as bool;
          }
        }
      }
    } catch (_) {
      // 손상된 파일일 경우 기본값으로 시작
    }
    _loaded = true;
  }

  Future<void> _save() async {
    try {
      final file = await _getFile();
      await file.writeAsString(
        jsonEncode({
          'pages': _lastPages,
          'continuousPlay': _continuousPlay,
        }),
      );
    } catch (_) {}
  }

  int getLastPage(String bookId) => _lastPages[bookId] ?? 0;

  Future<void> saveLastPage(String bookId, int pageIndex) async {
    await ensureLoaded();
    _lastPages[bookId] = pageIndex;
    await _save();
  }

  Future<void> clearLastPage(String bookId) async {
    await ensureLoaded();
    if (_lastPages.remove(bookId) != null) {
      await _save();
    }
  }

  Future<void> setContinuousPlay(bool value) async {
    await ensureLoaded();
    _continuousPlay = value;
    await _save();
  }
}
