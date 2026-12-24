import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';

import '../data/sample_books.dart';
import '../models/storybook.dart';

class FullBackupRestoreResult {
  final int addedBooks;
  final int restoredAudioFiles;

  const FullBackupRestoreResult({
    required this.addedBooks,
    required this.restoredAudioFiles,
  });
}

/// 사용자가 직접 추가한 동화책을 기기 내부 JSON 파일에 영구 저장·관리하고
/// 텍스트(JSON) 및 전체(동화책 + 목소리 녹음 파일 .zip) 백업·복원을 지원합니다.
class BookStorageService {
  static const _fileName = 'custom_books.json';
  static const _recordingsDirName = 'recordings';

  Future<Directory> _getDocDir() => getApplicationDocumentsDirectory();

  Future<File> _getFile() async {
    final dir = await _getDocDir();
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

  /// 기존 동화책의 ID(및 연결된 녹음/AI 음성 파일)는 그대로 둔 채 제목만 변경합니다.
  Future<void> renameCustomBook(String bookId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    final current = await loadCustomBooks();
    for (var i = 0; i < current.length; i++) {
      final b = current[i];
      if (b.id == bookId) {
        current[i] = StoryBook(
          id: b.id,
          title: trimmed,
          subtitle: b.subtitle,
          coverEmoji: b.coverEmoji,
          coverColor: b.coverColor,
          pages: b.pages,
          isCustom: b.isCustom,
          length: b.length,
        );
        break;
      }
    }
    await _saveCustomBooks(current);
  }

  /// 직접 추가한 동화책 전체를 JSON 문자열로 내보냅니다.
  Future<String> exportCustomBooksJson() async {
    final custom = await loadCustomBooks();
    return const JsonEncoder.withIndent('  ')
        .convert(custom.map((b) => b.toJson()).toList());
  }

  /// 백업 JSON 문자열을 읽어 기존 동화책과 중복 없이 병합합니다.
  Future<int> importCustomBooksJson(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('백업 내용이 비어 있습니다.');
    }

    final decoded = jsonDecode(trimmed);
    if (decoded is! List) {
      throw const FormatException('올바른 동화책 백업 형식이 아닙니다.');
    }

    final existing = await loadCustomBooks();
    final existingIds = existing.map((b) => b.id).toSet();
    var addedCount = 0;

    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        final book = StoryBook.fromJson(item);
        if (!existingIds.contains(book.id)) {
          existing.add(book);
          existingIds.add(book.id);
          addedCount++;
        }
      }
    }

    await _saveCustomBooks(existing);
    return addedCount;
  }

  /// 내 동화책 JSON + 모든 부모/AI 녹음 파일(`recordings/`)을 하나의 .zip 바이트로 묶어 반환합니다.
  Future<({List<int> zipBytes, int bookCount, int audioCount})>
      exportFullBackupZipBytes() async {
    final docDir = await _getDocDir();
    final archive = Archive();

    final customBooks = await loadCustomBooks();
    final booksJsonBytes = utf8.encode(
      const JsonEncoder.withIndent('  ')
          .convert(customBooks.map((b) => b.toJson()).toList()),
    );
    archive.addFile(
      ArchiveFile(_fileName, booksJsonBytes.length, booksJsonBytes),
    );

    var audioCount = 0;
    final recDir = Directory('${docDir.path}/$_recordingsDirName');
    if (await recDir.exists()) {
      final entities = await recDir.list(recursive: true).toList();
      for (final entity in entities) {
        if (entity is! File) continue;
        final relativePath = entity.path
            .substring(docDir.path.length)
            .replaceAll('\\', '/')
            .replaceFirst(RegExp(r'^/+'), '');
        final bytes = await entity.readAsBytes();
        archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
        audioCount++;
      }
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) {
      throw StateError('ZIP 백업 파일을 만들지 못했습니다.');
    }

    return (
      zipBytes: encoded,
      bookCount: customBooks.length,
      audioCount: audioCount,
    );
  }

  /// .zip 백업 파일에서 동화책 목록(중복 제외 병합)과 모든 녹음 파일을 복원합니다.
  Future<FullBackupRestoreResult> importFullBackupZipBytes(
      List<int> zipBytes) async {
    final docDir = await _getDocDir();
    final archive = ZipDecoder().decodeBytes(zipBytes);

    var addedBooks = 0;
    var restoredAudio = 0;

    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      final normalized = entry.name.replaceAll('\\', '/');
      final content = entry.content as List<int>;

      if (normalized == _fileName) {
        final rawJson = utf8.decode(content, allowMalformed: true);
        addedBooks = await importCustomBooksJson(rawJson);
      } else if (normalized.startsWith('$_recordingsDirName/') &&
          !normalized.contains('..')) {
        final outFile = File('${docDir.path}/$normalized');
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(content, flush: true);
        restoredAudio++;
      }
    }

    return FullBackupRestoreResult(
      addedBooks: addedBooks,
      restoredAudioFiles: restoredAudio,
    );
  }
}
