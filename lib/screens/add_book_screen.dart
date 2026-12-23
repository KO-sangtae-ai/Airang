import 'package:flutter/material.dart';

import '../models/storybook.dart';
import '../services/book_storage_service.dart';

class AddBookScreen extends StatefulWidget {
  final BookStorageService bookStorageService;

  const AddBookScreen({
    super.key,
    required this.bookStorageService,
  });

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _DraftPage {
  final TextEditingController textController;
  String emoji;

  _DraftPage({String initialText = '', this.emoji = '📖'})
      : textController = TextEditingController(text: initialText);

  void dispose() => textController.dispose();
}

class _AddBookScreenState extends State<AddBookScreen> {
  static const List<String> _emojis = [
    '🐰',
    '🧸',
    '🐶',
    '🐱',
    '🦁',
    '🐘',
    '🐥',
    '🌙',
    '⭐',
    '🚗',
    '🚂',
    '🌈',
    '🌸',
    '🍎',
    '🐠',
    '🦋',
  ];

  static const List<Color> _coverColors = [
    Color(0xFFFFE0B2),
    Color(0xFFF8BBD0),
    Color(0xFFBBDEFB),
    Color(0xFFC8E6C9),
    Color(0xFFE1BEE7),
    Color(0xFFFFF9C4),
  ];

  static const List<Color> _pageColors = [
    Color(0xFFFFF3E0),
    Color(0xFFFCE4EC),
    Color(0xFFE3F2FD),
    Color(0xFFE8F5E9),
    Color(0xFFEDE7F6),
    Color(0xFFFFFDE7),
  ];

  static const List<Color> _accentColors = [
    Color(0xFFFB8C00),
    Color(0xFFE91E63),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFF7E57C2),
    Color(0xFFFBC02D),
  ];

  final _titleController = TextEditingController();
  final _bulkPasteController = TextEditingController();
  String _coverEmoji = '🐰';
  Color _coverColor = _coverColors[0];
  bool _saving = false;

  final List<_DraftPage> _pages = [
    _DraftPage(emoji: '🌙'),
    _DraftPage(emoji: '✨'),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _bulkPasteController.dispose();
    for (final p in _pages) {
      p.dispose();
    }
    super.dispose();
  }

  void _addPage() {
    setState(() {
      _pages.add(_DraftPage(emoji: _emojis[_pages.length % _emojis.length]));
    });
  }

  void _removePage(int index) {
    if (_pages.length <= 1) return;
    setState(() {
      final removed = _pages.removeAt(index);
      removed.dispose();
    });
  }

  void _splitBulkTextIntoPages() {
    final raw = _bulkPasteController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 동화 글을 붙여넣어 주세요.')),
      );
      return;
    }

    // 빈 줄(엔터 2번) 기준으로 페이지 자동 나누기
    final chunks = raw
        .split(RegExp(r'\n\s*\n+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (chunks.isEmpty) return;

    setState(() {
      for (final p in _pages) {
        p.dispose();
      }
      _pages
        ..clear()
        ..addAll(
          List.generate(
            chunks.length,
            (i) => _DraftPage(
              initialText: chunks[i],
              emoji: _emojis[i % _emojis.length],
            ),
          ),
        );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${chunks.length}페이지로 자동 나누기를 완료했어요!')),
    );
  }

  Future<void> _saveBook() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('동화 제목을 입력해 주세요.')),
      );
      return;
    }

    final validPages = <StoryPage>[];
    for (var i = 0; i < _pages.length; i++) {
      final text = _pages[i].textController.text.trim();
      if (text.isEmpty) continue;
      validPages.add(
        StoryPage(
          index: validPages.length,
          text: text,
          illustrationEmoji: _pages[i].emoji,
          backgroundColor: _pageColors[validPages.length % _pageColors.length],
          accentColor: _accentColors[validPages.length % _accentColors.length],
        ),
      );
    }

    if (validPages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('최소 1페이지 이상 글을 입력해 주세요.')),
      );
      return;
    }

    setState(() => _saving = true);

    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final book = StoryBook(
      id: id,
      title: title,
      subtitle: '내가 추가한 동화 · ${validPages.length}쪽',
      coverEmoji: _coverEmoji,
      coverColor: _coverColor,
      pages: validPages,
      isCustom: true,
    );

    await widget.bookStorageService.addCustomBook(book);

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('새 동화책 추가'),
        backgroundColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveBook,
              icon: const Icon(Icons.check_rounded),
              label: const Text('저장'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // 1. 제목 및 표지 설정
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. 제목과 표지 꾸미기',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: '동화 제목',
                      hintText: '예: 토끼의 달님 여행',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('표지 그림', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _emojis.map((emoji) {
                      final selected = _coverEmoji == emoji;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(emoji, style: const TextStyle(fontSize: 20)),
                        onSelected: (_) => setState(() => _coverEmoji = emoji),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('표지 색상', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: _coverColors.map((color) {
                      final selected = _coverColor == color;
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () => setState(() => _coverColor = color),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? const Color(0xFFFF5722)
                                    : Colors.black12,
                                width: selected ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 2. 전체 글 한 번에 붙여넣기 (선택)
          Card(
            elevation: 0,
            color: const Color(0xFFFFF8E1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '간편 입력: 전체 글 한 번에 나누기',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '문단 사이를 빈 줄(엔터 2번)로 띄워서 붙여넣으면 자동으로 페이지가 나뉘어요.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bulkPasteController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText:
                          '옛날 옛적에 아기 토끼가 살았어요.\n\n달님을 보러 산을 올랐답니다.',
                      fillColor: Colors.white,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: _splitBulkTextIntoPages,
                      icon: const Icon(Icons.auto_fix_high_rounded),
                      label: const Text('페이지 자동 나누기'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 3. 페이지별 내용 입력
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '2. 페이지별 내용 (${_pages.length}쪽)',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: _addPage,
                icon: const Icon(Icons.add_rounded),
                label: const Text('페이지 추가'),
              ),
            ],
          ),
          const SizedBox(height: 6),

          for (var i = 0; i < _pages.length; i++) ...[
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${i + 1}페이지',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                        const Spacer(),
                        if (_pages.length > 1)
                          IconButton(
                            onPressed: () => _removePage(i),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            tooltip: '페이지 삭제',
                          ),
                      ],
                    ),
                    TextField(
                      controller: _pages[i].textController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: '이 페이지에서 읽어줄 문장을 적어주세요.',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _emojis.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 4),
                        itemBuilder: (context, emojiIndex) {
                          final emoji = _emojis[emojiIndex];
                          final selected = _pages[i].emoji == emoji;
                          return ChoiceChip(
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            label: Text(emoji),
                            onSelected: (_) =>
                                setState(() => _pages[i].emoji = emoji),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveBook,
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text(
                '동화책 저장하기',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
