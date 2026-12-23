import 'dart:async';

import 'package:flutter/material.dart';

import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/book_storage_service.dart';
import 'add_book_screen.dart';

class ParentRecordScreen extends StatefulWidget {
  final AudioService audioService;
  final BookStorageService bookStorageService;

  const ParentRecordScreen({
    super.key,
    required this.audioService,
    required this.bookStorageService,
  });

  @override
  State<ParentRecordScreen> createState() => _ParentRecordScreenState();
}

class _ParentRecordScreenState extends State<ParentRecordScreen> {
  List<StoryBook> _books = [];
  int _selectedBookIndex = 0;
  String? _activeRecordingKey;
  String? _activePlayingKey;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  final Map<String, bool> _existsMap = {};

  StoryBook? get _book =>
      _books.isEmpty ? null : _books[_selectedBookIndex.clamp(0, _books.length - 1)];

  String _key(String bookId, int pageIndex, VoiceRole role) =>
      '${bookId}_${pageIndex}_${role.fileKey}';

  @override
  void initState() {
    super.initState();
    _loadBooksAndStatus();
  }

  Future<void> _loadBooksAndStatus({bool selectLast = false}) async {
    final loaded = await widget.bookStorageService.loadAllBooks();
    final map = <String, bool>{};

    for (final book in loaded) {
      for (final page in book.pages) {
        for (final role in VoiceRole.values) {
          map[_key(book.id, page.index, role)] =
              await widget.audioService.hasRecording(
            book.id,
            page.index,
            role,
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _books = loaded;
      if (selectLast && _books.isNotEmpty) {
        _selectedBookIndex = _books.length - 1;
      } else if (_selectedBookIndex >= _books.length) {
        _selectedBookIndex = _books.isEmpty ? 0 : _books.length - 1;
      }
      _existsMap
        ..clear()
        ..addAll(map);
    });
  }

  Future<void> _openAddBook() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddBookScreen(
          bookStorageService: widget.bookStorageService,
        ),
      ),
    );
    if (added == true) {
      await _loadBooksAndStatus(selectLast: true);
    }
  }

  Future<void> _confirmDeleteBook(StoryBook book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('동화책 삭제'),
        content: Text('"${book.title}" 동화책을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.bookStorageService.deleteCustomBook(book.id);
      await _loadBooksAndStatus();
    }
  }

  Future<void> _toggleRecord(StoryPage page, VoiceRole role) async {
    final book = _book;
    if (book == null) return;
    final targetKey = _key(book.id, page.index, role);

    if (_activeRecordingKey == targetKey) {
      await widget.audioService.stopRecording();
      _stopTimer();
      setState(() => _activeRecordingKey = null);
      await _loadBooksAndStatus();
      return;
    }

    if (_activeRecordingKey != null) {
      await widget.audioService.stopRecording();
      _stopTimer();
    }

    final started = await widget.audioService.startRecording(
      book.id,
      page.index,
      role,
    );

    if (!mounted) return;
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('마이크 권한을 허용해 주세요.')),
      );
      return;
    }

    setState(() {
      _activePlayingKey = null;
      _activeRecordingKey = targetKey;
      _recordSeconds = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _recordSeconds++);
      }
    });
  }

  Future<void> _togglePlay(StoryPage page, VoiceRole role) async {
    final book = _book;
    if (book == null) return;
    final targetKey = _key(book.id, page.index, role);

    if (_activePlayingKey == targetKey) {
      await widget.audioService.stopPlayback();
      setState(() => _activePlayingKey = null);
      return;
    }

    setState(() => _activePlayingKey = targetKey);
    final started = await widget.audioService.playRecording(
      book.id,
      page.index,
      role,
      onCompleted: () {
        if (mounted) {
          setState(() => _activePlayingKey = null);
        }
      },
    );
    if (!started && mounted) {
      setState(() => _activePlayingKey = null);
    }
  }

  Future<void> _delete(StoryPage page, VoiceRole role) async {
    final book = _book;
    if (book == null) return;
    final targetKey = _key(book.id, page.index, role);
    if (_activePlayingKey == targetKey) {
      await widget.audioService.stopPlayback();
      setState(() => _activePlayingKey = null);
    }
    await widget.audioService.deleteRecording(book.id, page.index, role);
    await _loadBooksAndStatus();
  }

  void _stopTimer() {
    _recordTimer?.cancel();
    _recordTimer = null;
  }

  @override
  void dispose() {
    _stopTimer();
    widget.audioService.stopRecording();
    widget.audioService.stopPlayback();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;

    return Scaffold(
      appBar: AppBar(
        title: const Text('부모 메뉴 · 녹음 & 동화'),
        backgroundColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: _openAddBook,
              icon: const Icon(Icons.add_rounded),
              label: const Text('동화 추가'),
            ),
          ),
        ],
      ),
      body: book == null
          ? const Center(child: Text('동화책이 없습니다.'))
          : Column(
              children: [
                // 동화책 선택 칩
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: _books.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = _books[index];
                      final selected = index == _selectedBookIndex;
                      return ChoiceChip(
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedBookIndex = index),
                        label: Text('${item.coverEmoji} ${item.title}'),
                      );
                    },
                  ),
                ),
                if (book.isCustom)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _confirmDeleteBook(book),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        label: const Text(
                          '이 동화책 삭제',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                // 페이지별 녹음 카드 리스트
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: book.pages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final page = book.pages[index];
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    page.illustrationEmoji,
                                    style: const TextStyle(fontSize: 34),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${index + 1}페이지',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black54,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          page.text,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildRoleControl(
                                      book,
                                      page,
                                      VoiceRole.mom,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildRoleControl(
                                      book,
                                      page,
                                      VoiceRole.dad,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildRoleControl(StoryBook book, StoryPage page, VoiceRole role) {
    final key = _key(book.id, page.index, role);
    final isRecording = _activeRecordingKey == key;
    final isPlaying = _activePlayingKey == key;
    final hasFile = _existsMap[key] ?? false;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: role.lightColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(role.icon, size: 16, color: role.color),
              const SizedBox(width: 4),
              Text(
                '${role.label} 목소리',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: role.color,
                  fontSize: 13,
                ),
              ),
              if (hasFile && !isRecording) ...[
                const SizedBox(width: 4),
                const Icon(Icons.check_circle, size: 14, color: Colors.green),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: isRecording ? Colors.red : role.color,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _toggleRecord(page, role),
                icon:
                    Icon(isRecording ? Icons.stop_rounded : Icons.mic_rounded),
                tooltip: isRecording ? '녹음 종료' : '녹음 시작',
              ),
              if (isRecording) ...[
                const SizedBox(width: 8),
                Text(
                  '${_recordSeconds}초',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ] else if (hasFile) ...[
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  onPressed: () => _togglePlay(page, role),
                  icon: Icon(
                    isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  ),
                  tooltip: '미리 듣기',
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => _delete(page, role),
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: Colors.black54,
                  tooltip: '삭제',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
