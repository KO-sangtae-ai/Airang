import 'package:flutter/material.dart';

import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/book_storage_service.dart';
import '../widgets/parent_gate_dialog.dart';
import 'parent_record_screen.dart';
import 'reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final AudioService _audioService = AudioService();
  final BookStorageService _bookStorageService = BookStorageService();
  final TextEditingController _searchController = TextEditingController();

  List<StoryBook> _books = [];
  String _searchQuery = '';
  StoryLength? _lengthFilter; // null = 전체
  final Map<String, Map<VoiceRole, int>> _recordingCounts = {};

  List<StoryBook> get _filteredBooks {
    final query = _searchQuery.trim().toLowerCase();
    return _books.where((book) {
      if (_lengthFilter != null && book.length != _lengthFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return book.title.toLowerCase().contains(query) ||
          book.subtitle.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _reloadBooksAndCounts();
  }

  Future<void> _reloadBooksAndCounts() async {
    final loadedBooks = await _bookStorageService.loadAllBooks();
    final counts = <String, Map<VoiceRole, int>>{};

    for (final book in loadedBooks) {
      final momCount = await _audioService.countRecordings(
        book.id,
        book.pages.length,
        VoiceRole.mom,
      );
      final dadCount = await _audioService.countRecordings(
        book.id,
        book.pages.length,
        VoiceRole.dad,
      );
      counts[book.id] = {
        VoiceRole.mom: momCount,
        VoiceRole.dad: dadCount,
      };
    }

    if (mounted) {
      setState(() {
        _books = loadedBooks;
        _recordingCounts
          ..clear()
          ..addAll(counts);
      });
    }
  }

  Future<void> _openParentMode() async {
    final unlocked = await ParentGateDialog.show(context);
    if (!unlocked || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParentRecordScreen(
          audioService: _audioService,
          bookStorageService: _bookStorageService,
        ),
      ),
    );
    await _reloadBooksAndCounts();
  }

  Future<void> _openBook(StoryBook book) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: book,
          audioService: _audioService,
        ),
      ),
    );
    await _reloadBooksAndCounts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final books = _filteredBooks;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          '엄마아빠 동화',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: _openParentMode,
              icon: const Icon(Icons.settings_rounded, size: 18),
              label: const Text('부모 메뉴'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 동화책 검색창
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: '동화책 제목 검색...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                          tooltip: '지우기',
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // 전체 / 단편 / 장편 필터
              Row(
                children: [
                  ChoiceChip(
                    selected: _lengthFilter == null,
                    label: const Text('전체'),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _lengthFilter = null),
                  ),
                  const SizedBox(width: 6),
                  for (final len in StoryLength.values) ...[
                    ChoiceChip(
                      selected: _lengthFilter == len,
                      label: Text(len.label),
                      selectedColor: len.color,
                      labelStyle: TextStyle(
                        color: _lengthFilter == len ? Colors.white : len.color,
                        fontWeight: FontWeight.bold,
                      ),
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _lengthFilter = len),
                    ),
                    const SizedBox(width: 6),
                  ],
                  const Spacer(),
                  Text(
                    '${books.length}권',
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 동화책 카드 그리드
              Expanded(
                child: books.isEmpty
                    ? const Center(
                        child: Text(
                          '조건에 맞는 동화책이 없어요.',
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.black54,
                          ),
                        ),
                      )
                    : GridView.builder(
                        itemCount: books.length,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 190,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemBuilder: (context, index) {
                          final book = books[index];
                          final counts = _recordingCounts[book.id] ?? {};
                          final momCount = counts[VoiceRole.mom] ?? 0;
                          final dadCount = counts[VoiceRole.dad] ?? 0;

                          return _CompactBookCard(
                            book: book,
                            momCount: momCount,
                            dadCount: dadCount,
                            onTap: () => _openBook(book),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactBookCard extends StatelessWidget {
  final StoryBook book;
  final int momCount;
  final int dadCount;
  final VoidCallback onTap;

  const _CompactBookCard({
    required this.book,
    required this.momCount,
    required this.dadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final total = book.pages.length;

    return Material(
      color: book.coverColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: book.length.color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      book.length.label,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: Text(
                    book.coverEmoji,
                    style: const TextStyle(fontSize: 42),
                  ),
                ),
              ),
              Column(
                children: [
                  Text(
                    book.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$total쪽',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _MiniVoiceBadge(
                        role: VoiceRole.mom,
                        count: momCount,
                        total: total,
                      ),
                      _MiniVoiceBadge(
                        role: VoiceRole.dad,
                        count: dadCount,
                        total: total,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniVoiceBadge extends StatelessWidget {
  final VoiceRole role;
  final int count;
  final int total;

  const _MiniVoiceBadge({
    required this.role,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(role.icon, size: 11, color: role.color),
          const SizedBox(width: 2),
          Text(
            '${role.label} $count/$total',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: role.color,
            ),
          ),
        ],
      ),
    );
  }
}
