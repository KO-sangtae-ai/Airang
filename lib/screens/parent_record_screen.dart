import 'dart:async';

import 'package:flutter/material.dart';

import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/book_storage_service.dart';
import 'add_book_screen.dart';

/// 부모 메뉴 1단계: 가로 스크롤 대신 세로 목록으로 동화책을 선택하는 화면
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
  final Map<String, Map<VoiceRole, int>> _counts = {};

  @override
  void initState() {
    super.initState();
    _loadBooksAndCounts();
  }

  Future<void> _loadBooksAndCounts() async {
    final loaded = await widget.bookStorageService.loadAllBooks();
    final map = <String, Map<VoiceRole, int>>{};

    for (final book in loaded) {
      map[book.id] = {
        VoiceRole.mom: await widget.audioService.countRecordings(
          book.id,
          book.pages.length,
          VoiceRole.mom,
        ),
        VoiceRole.dad: await widget.audioService.countRecordings(
          book.id,
          book.pages.length,
          VoiceRole.dad,
        ),
      };
    }

    if (!mounted) return;
    setState(() {
      _books = loaded;
      _counts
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
      await _loadBooksAndCounts();
    }
  }

  Future<void> _openBookRecorder(StoryBook book) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParentBookRecordScreen(
          book: book,
          audioService: widget.audioService,
        ),
      ),
    );
    await _loadBooksAndCounts();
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
      await _loadBooksAndCounts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('부모 메뉴 · 동화 목록'),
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
      body: _books.isEmpty
          ? const Center(child: Text('동화책이 없습니다.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: _books.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final book = _books[index];
                final total = book.pages.length;
                final momCount = _counts[book.id]?[VoiceRole.mom] ?? 0;
                final dadCount = _counts[book.id]?[VoiceRole.dad] ?? 0;

                return Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: ListTile(
                    onTap: () => _openBookRecorder(book),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    leading: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: book.coverColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        book.coverEmoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                    title: Text(
                      book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '$total쪽',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          _CountChip(
                            role: VoiceRole.mom,
                            count: momCount,
                            total: total,
                          ),
                          _CountChip(
                            role: VoiceRole.dad,
                            count: dadCount,
                            total: total,
                          ),
                        ],
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (book.isCustom)
                          IconButton(
                            onPressed: () => _confirmDeleteBook(book),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            tooltip: '삭제',
                          ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.black45,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final VoiceRole role;
  final int count;
  final int total;

  const _CountChip({
    required this.role,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: role.lightColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${role.label} $count/$total',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: role.color,
        ),
      ),
    );
  }
}

/// 부모 메뉴 2단계: 선택한 동화책의 페이지별 엄마·아빠 녹음 화면
class ParentBookRecordScreen extends StatefulWidget {
  final StoryBook book;
  final AudioService audioService;

  const ParentBookRecordScreen({
    super.key,
    required this.book,
    required this.audioService,
  });

  @override
  State<ParentBookRecordScreen> createState() => _ParentBookRecordScreenState();
}

class _ParentBookRecordScreenState extends State<ParentBookRecordScreen> {
  String? _activeRecordingKey;
  String? _activePlayingKey;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  final Map<String, bool> _existsMap = {};

  String _key(int pageIndex, VoiceRole role) =>
      '${widget.book.id}_${pageIndex}_${role.fileKey}';

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    final map = <String, bool>{};
    for (final page in widget.book.pages) {
      for (final role in VoiceRole.values) {
        map[_key(page.index, role)] = await widget.audioService.hasRecording(
          widget.book.id,
          page.index,
          role,
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _existsMap
        ..clear()
        ..addAll(map);
    });
  }

  Future<void> _toggleRecord(StoryPage page, VoiceRole role) async {
    final targetKey = _key(page.index, role);

    if (_activeRecordingKey == targetKey) {
      await widget.audioService.stopRecording();
      _stopTimer();
      setState(() => _activeRecordingKey = null);
      await _refreshStatus();
      return;
    }

    if (_activeRecordingKey != null) {
      await widget.audioService.stopRecording();
      _stopTimer();
    }

    final started = await widget.audioService.startRecording(
      widget.book.id,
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
    final targetKey = _key(page.index, role);

    if (_activePlayingKey == targetKey) {
      await widget.audioService.stopPlayback();
      setState(() => _activePlayingKey = null);
      return;
    }

    setState(() => _activePlayingKey = targetKey);
    final started = await widget.audioService.playRecording(
      widget.book.id,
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
    final targetKey = _key(page.index, role);
    if (_activePlayingKey == targetKey) {
      await widget.audioService.stopPlayback();
      setState(() => _activePlayingKey = null);
    }
    await widget.audioService.deleteRecording(
      widget.book.id,
      page.index,
      role,
    );
    await _refreshStatus();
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
    final book = widget.book;

    return Scaffold(
      appBar: AppBar(
        title: Text('${book.coverEmoji} ${book.title}'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                        child: _buildRoleControl(page, VoiceRole.mom),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildRoleControl(page, VoiceRole.dad),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRoleControl(StoryPage page, VoiceRole role) {
    final key = _key(page.index, role);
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
