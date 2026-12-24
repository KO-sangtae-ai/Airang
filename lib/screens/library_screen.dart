import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/book_storage_service.dart';
import '../services/settings_service.dart';
import '../widgets/parent_gate_dialog.dart';
import 'parent_record_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';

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
  StoryLength? _selectedLengthFilter;
  bool _selectMode = false;
  final List<String> _selectedBookIds = [];
  final Map<String, Map<VoiceRole, int>> _recordingCounts = {};

  List<StoryBook> get _filteredBooks {
    final query = _searchQuery.trim().toLowerCase();
    return _books.where((book) {
      if (_selectedLengthFilter != null &&
          book.length != _selectedLengthFilter) {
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

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _toggleSelectMode() {
    setState(() {
      _selectMode = !_selectMode;
      if (!_selectMode) _selectedBookIds.clear();
    });
  }

  void _toggleBookSelection(StoryBook book) {
    setState(() {
      if (_selectedBookIds.contains(book.id)) {
        _selectedBookIds.remove(book.id);
      } else {
        _selectedBookIds.add(book.id);
      }
    });
  }

  Future<void> _startSelectedPlaylist() async {
    if (_selectedBookIds.isEmpty) return;
    final byId = {for (final b in _books) b.id: b};
    final playlist = _selectedBookIds
        .map((id) => byId[id])
        .whereType<StoryBook>()
        .toList();
    if (playlist.isEmpty) return;

    setState(() {
      _selectMode = false;
      _selectedBookIds.clear();
    });

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: playlist.first,
          audioService: _audioService,
          playlist: playlist,
          forceContinuousPlay: true,
        ),
      ),
    );
    await _reloadBooksAndCounts();
  }

  Future<void> _openBook(StoryBook book) async {
    if (_selectMode) {
      _toggleBookSelection(book);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: book,
          audioService: _audioService,
          playlist: _filteredBooks,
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

    return ValueListenableBuilder<AppLanguage>(
      valueListenable: SettingsService.instance.languageNotifier,
      builder: (context, lang, _) {
        final s = AppStrings(lang);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              s.appTitle,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                onPressed: _openSettings,
                icon: const Icon(Icons.language_rounded),
                tooltip: s.settings,
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: _openParentMode,
                  icon: const Icon(Icons.settings_rounded, size: 18),
                  label: Text(s.parentMenu),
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
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: s.searchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                              tooltip: s.clearTooltip,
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
                  Row(
                    children: [
                      ChoiceChip(
                        selected: _selectedLengthFilter == null,
                        label: const Text('전체'),
                        onSelected: (_) =>
                            setState(() => _selectedLengthFilter = null),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        selected: _selectedLengthFilter == StoryLength.short,
                        label: const Text('단편'),
                        onSelected: (_) => setState(
                          () => _selectedLengthFilter = StoryLength.short,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        selected: _selectedLengthFilter == StoryLength.long,
                        label: const Text('장편'),
                        onSelected: (_) => setState(
                          () => _selectedLengthFilter = StoryLength.long,
                        ),
                      ),
                      const Spacer(),
                      ActionChip(
                        avatar: Icon(
                          _selectMode
                              ? Icons.close_rounded
                              : Icons.playlist_play_rounded,
                          size: 18,
                          color: _selectMode
                              ? const Color(0xFFD84315)
                              : const Color(0xFF5E35B1),
                        ),
                        label: Text(
                          _selectMode ? '취소' : '선택 듣기',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _selectMode
                                ? const Color(0xFFD84315)
                                : const Color(0xFF5E35B1),
                          ),
                        ),
                        onPressed: _toggleSelectMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        _selectMode
                            ? '순서대로 들을 동화책을 눌러 주세요 (${_selectedBookIds.length}권 선택)'
                            : (_searchQuery.trim().isEmpty
                                ? s.totalBooks(books.length)
                                : s.searchResults(books.length)),
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: books.isEmpty
                        ? Center(
                            child: Text(
                              s.noSearchResult(_searchQuery.trim()),
                              style: const TextStyle(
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
                              childAspectRatio: 0.88,
                            ),
                            itemBuilder: (context, index) {
                              final book = books[index];
                              final counts = _recordingCounts[book.id] ?? {};
                              final momCount = counts[VoiceRole.mom] ?? 0;
                              final dadCount = counts[VoiceRole.dad] ?? 0;

                              final selIdx = _selectedBookIds.indexOf(book.id);
                              return _CompactBookCard(
                                book: book,
                                strings: s,
                                momCount: momCount,
                                dadCount: dadCount,
                                selectMode: _selectMode,
                                selectionOrder: selIdx >= 0 ? selIdx + 1 : null,
                                onTap: () => _openBook(book),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: _selectMode
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                    child: SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF5E35B1),
                        ),
                        onPressed: _selectedBookIds.isEmpty
                            ? null
                            : _startSelectedPlaylist,
                        icon: const Icon(Icons.playlist_play_rounded),
                        label: Text(
                          _selectedBookIds.isEmpty
                              ? '들을 동화책을 선택해 주세요'
                              : '선택한 ${_selectedBookIds.length}권 연속 듣기 시작',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _CompactBookCard extends StatelessWidget {
  final StoryBook book;
  final AppStrings strings;
  final int momCount;
  final int dadCount;
  final bool selectMode;
  final int? selectionOrder;
  final VoidCallback onTap;

  const _CompactBookCard({
    required this.book,
    required this.strings,
    required this.momCount,
    required this.dadCount,
    required this.selectMode,
    required this.selectionOrder,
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
        child: Stack(
          children: [
            if (selectMode)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: selectionOrder != null
                        ? const Color(0xFF5E35B1)
                        : Colors.white.withOpacity(0.9),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF5E35B1),
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selectionOrder != null
                      ? Text(
                          '$selectionOrder',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: book.length.badgeColor,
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
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        book.coverEmoji,
                        style: const TextStyle(fontSize: 44),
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
                        strings.pageUnit(total),
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black54),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          _MiniVoiceBadge(
                            label: strings.mom,
                            icon: VoiceRole.mom.icon,
                            color: VoiceRole.mom.color,
                            count: momCount,
                            total: total,
                          ),
                          _MiniVoiceBadge(
                            label: strings.dad,
                            icon: VoiceRole.dad.icon,
                            color: VoiceRole.dad.color,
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
          ],
        ),
      ),
    );
  }
}

class _MiniVoiceBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final int count;
  final int total;

  const _MiniVoiceBadge({
    required this.label,
    required this.icon,
    required this.color,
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
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 2),
          Text(
            '$label $count/$total',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
