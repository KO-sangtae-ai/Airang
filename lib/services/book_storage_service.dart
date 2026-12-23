import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/sample_books.dart';
import '../models/storybook.dart';

/// 사용자가 직접 추가한 동화책을 기기 내부 JSON 파일에 영구 저장·관리합니다.
class BookStorageService {
  static const _fileName = 'custom_books.json';

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<List<StoryBook>> loadCustomBooks() async {
    try {
      final file = await _getFile();
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => StoryBook.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<StoryBook>> loadAllBooks() async {
    final custom = await loadCustomBooks();
    return [...sampleBooks, ...custom];
  }

  Future<void> _saveCustomBooks(List<StoryBook> books) async {
    final file = await _getFile();
    final jsonList = books.map((b) => b.toJson()).toList();
    await file.writeAsString(jsonEncode(jsonList));
  }

  Future<void> addCustomBook(StoryBook book) async {
    final current = await loadCustomBooks();
    current.add(book);
    await _saveCustomBooks(current);
  }

  Future<void> deleteCustomBook(String bookId) async {
    final current = await loadCustomBooks();
    current.removeWhere((b) => b.id == bookId);
    await _saveCustomBooks(current);
  }
}
