import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models/storybook.dart';
import '../services/book_storage_service.dart';
import '../services/illustration_matcher.dart';

class _IconOption {
  final String emoji;
  final String label;

  const _IconOption(this.emoji, this.label);
}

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
  String label;
  String category;

  _DraftPage({
    String initialText = '',
    this.emoji = '🌙',
    this.label = '달',
    this.category = '기타',
  }) : textController = TextEditingController(text: initialText);

  void dispose() => textController.dispose();
}

class _AddBookScreenState extends State<AddBookScreen> {
  static const int _maxLongPages = 20;
  static const int _targetCharsPerPage = 100;
  static const int _maxSentencesPerPage = 3;

  static const Map<String, List<_IconOption>> _categories = {
    '인물': [
      _IconOption('👶', '아기'),
      _IconOption('👦', '남자아이'),
      _IconOption('👧', '여자아이'),
      _IconOption('👨', '남자'),
      _IconOption('👩', '여자'),
      _IconOption('👴', '할아버지'),
      _IconOption('👵', '할머니'),
      _IconOption('🧓', '혹부리 영감'),
      _IconOption('🚶', '나그네'),
      _IconOption('👹', '도깨비'),
      _IconOption('👻', '귀신'),
      _IconOption('⛄', '눈사람'),
      _IconOption('🧑‍🌾', '허수아비'),
    ],
    '동물': [
      _IconOption('🐶', '강아지'),
      _IconOption('🐱', '고양이'),
      _IconOption('🐔', '닭'),
      _IconOption('🐐', '염소'),
      _IconOption('🐴', '말'),
      _IconOption('🐯', '호랑이'),
      _IconOption('🐺', '늑대'),
      _IconOption('🦊', '여우'),
      _IconOption('🦊', '구미호'),
      _IconOption('🐮', '소'),
      _IconOption('🐭', '쥐'),
      _IconOption('🦆', '오리'),
      _IconOption('🪿', '거위'),
      _IconOption('🐦', '참새'),
      _IconOption('🐦‍⬛', '까치'),
    ],
    '기타': [
      _IconOption('☀️', '해'),
      _IconOption('🌜', '달'),
      _IconOption('💧', '시냇물'),
      _IconOption('🌊', '강'),
      _IconOption('🌙', '초승달'),
      _IconOption('🌕', '보름달'),
      _IconOption('🏡', '초가집'),
      _IconOption('🗿', '돌하루방'),
      _IconOption('⛰️', '산속'),
      _IconOption('🌾', '들판'),
      _IconOption('🌳', '과실나무'),
    ],
  };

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

  StoryLength _selectedLength = StoryLength.short;
  String _selectedCoverCategory = '인물';
  String _coverEmoji = '👶';
  String _coverLabel = '아기';
  Color _coverColor = _coverColors[0];
  bool _saving = false;
  bool _importingFile = false;

  final List<_DraftPage> _pages = [
    _DraftPage(emoji: '🌙', label: '초승달', category: '기타'),
    _DraftPage(emoji: '🌕', label: '보름달', category: '기타'),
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
    if (_pages.length >= _maxLongPages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('장편 동화는 최대 20페이지까지 만들 수 있어요.')),
      );
      return;
    }
    setState(() {
      _pages.add(_DraftPage(emoji: '🏡', label: '초가집', category: '기타'));
    });
  }

  void _removePage(int index) {
    if (_pages.length <= 1) return;
    setState(() {
      final removed = _pages.removeAt(index);
      removed.dispose();
    });
  }

  void _applyChunksToPages(List<String> chunks, {bool forceLong = false}) {
    final limited = chunks.take(_maxLongPages).toList();

    final matchedPages = <_DraftPage>[];
    String? prevEmoji;
    for (var i = 0; i < limited.length; i++) {
      final matched = IllustrationMatcher.matchForText(
        limited[i],
        pageIndex: i,
        previousEmoji: prevEmoji,
      );
      prevEmoji = matched.emoji;
      matchedPages.add(
        _DraftPage(
          initialText: limited[i],
          emoji: matched.emoji,
          label: matched.label,
          category: matched.category,
        ),
      );
    }

    // 제목 또는 첫 페이지 본문을 기준으로 표지 그림도 자동 추천
    final coverSeed = _titleController.text.trim().isNotEmpty
        ? '${_titleController.text.trim()} ${limited.first}'
        : limited.first;
    final coverMatch = IllustrationMatcher.matchForText(coverSeed);

    setState(() {
      for (final p in _pages) {
        p.dispose();
      }
      _pages
        ..clear()
        ..addAll(matchedPages);
      _coverEmoji = coverMatch.emoji;
      _coverLabel = coverMatch.label;
      if (_categories.containsKey(coverMatch.category)) {
        _selectedCoverCategory = coverMatch.category;
      }
      if (forceLong || limited.length > 7) {
        _selectedLength = StoryLength.long;
      }
    });
  }

  List<String> _splitTextIntoStoryPages(String raw) {
    final normalized = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();
    if (normalized.isEmpty) return [];

    // PDF 줄바꿈으로 쪼개진 문장을 자연스럽게 이어 붙이기
    final collapsed = normalized
        .replaceAll(RegExp(r'\n{2,}'), '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join(' ')
        .trim();

    if (collapsed.length <= _targetCharsPerPage) {
      return [collapsed];
    }

    // 문장 종결부호(. ! ? … 및 닫는 따옴표) 기준으로 세밀하게 분리
    final sentences = collapsed
        .split(RegExp(r'(?<=[.!?…。！？]["”’\x27)]?)\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    // 문장부호가 거의 없는 원고라면 길이 기준으로 먼저 나눔
    if (sentences.length <= 2 && collapsed.length > _targetCharsPerPage * 2) {
      return _splitEvenlyByLength(collapsed, _targetCharsPerPage);
    }

    // 유아가 듣기 좋게 페이지당 약 2~3문장(약 100자 안팎)으로 묶기
    final pages = <String>[];
    final buffer = StringBuffer();
    var sentenceCount = 0;

    for (final sentence in sentences) {
      final wouldExceedChars = buffer.isNotEmpty &&
          buffer.length + sentence.length + 1 > _targetCharsPerPage;
      final wouldExceedSentences =
          buffer.isNotEmpty && sentenceCount >= _maxSentencesPerPage;

      if (wouldExceedChars || wouldExceedSentences) {
        pages.add(buffer.toString().trim());
        buffer.clear();
        sentenceCount = 0;
      }

      if (buffer.isNotEmpty) buffer.write(' ');
      buffer.write(sentence);
      sentenceCount++;
    }
    if (buffer.isNotEmpty) {
      pages.add(buffer.toString().trim());
    }

    if (pages.length <= _maxLongPages) return pages;

    // 20쪽을 초과하면 문장 경계를 유지하면서 최대 20쪽으로 균등 분배
    final targetChunk = (collapsed.length / _maxLongPages).ceil();
    final balanced = <String>[];
    final bBuf = StringBuffer();
    for (final sentence in sentences) {
      if (bBuf.isNotEmpty &&
          bBuf.length + sentence.length + 1 > targetChunk &&
          balanced.length < _maxLongPages - 1) {
        balanced.add(bBuf.toString().trim());
        bBuf.clear();
      }
      if (bBuf.isNotEmpty) bBuf.write(' ');
      bBuf.write(sentence);
    }
    if (bBuf.isNotEmpty) {
      balanced.add(bBuf.toString().trim());
    }
    return balanced;
  }

  List<String> _splitEvenlyByLength(String text, int chunkSize) {
    final result = <String>[];
    var start = 0;
    final maxTotal = text.length;
    final effectiveSize =
        (maxTotal / _maxLongPages).ceil() > chunkSize
            ? (maxTotal / _maxLongPages).ceil()
            : chunkSize;

    while (start < maxTotal && result.length < _maxLongPages) {
      var end = start + effectiveSize;
      if (end >= maxTotal || result.length == _maxLongPages - 1) {
        final tail = text.substring(start).trim();
        if (tail.isNotEmpty) result.add(tail);
        break;
      }
      final spaceIdx = text.lastIndexOf(' ', end);
      if (spaceIdx > start + (effectiveSize ~/ 2)) {
        end = spaceIdx;
      }
      final piece = text.substring(start, end).trim();
      if (piece.isNotEmpty) result.add(piece);
      start = end + 1;
    }
    return result;
  }

  /// Syncfusion 순수 Dart PDF 추출기 (한글 CMap/ToUnicode·압축 스트림 지원)
  String _extractTextFromPdfBytes(List<int> bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final text = PdfTextExtractor(document).extractText();
      return text
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n')
          .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
          .trim();
    } finally {
      document.dispose();
    }
  }

  Future<void> _importFromFile() async {
    setState(() => _importingFile = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['txt', 'pdf'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final fileName = file.name;
      final ext = (file.extension ?? '').toLowerCase();

      List<int>? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }

      if (bytes == null || bytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('파일 내용을 읽을 수 없어요. 다시 선택해 주세요.')),
        );
        return;
      }

      final extracted = ext == 'pdf'
          ? _extractTextFromPdfBytes(bytes)
          : utf8.decode(bytes, allowMalformed: true);

      final chunks = _splitTextIntoStoryPages(extracted);
      if (chunks.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ext == 'pdf'
                  ? '이 PDF는 이미지 스캔본이거나 글자 추출이 어려워요. TXT 파일이나 붙여넣기를 이용해 주세요.'
                  : 'TXT 파일 안에 글이 비어 있어요.',
            ),
          ),
        );
        return;
      }

      _bulkPasteController.text = chunks.join('\n\n');
      _applyChunksToPages(chunks, forceLong: true);

      if (_titleController.text.trim().isEmpty) {
        final titleFromFile = fileName.replaceAll(RegExp(r'\.(txt|pdf)$', caseSensitive: false), '');
        _titleController.text = titleFromFile;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$fileName에서 ${chunks.length}페이지로 자동 나누기를 완료했어요!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('파일 불러오기 중 문제가 생겼어요: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _importingFile = false);
      }
    }
  }

  void _splitBulkTextIntoPages() {
    final raw = _bulkPasteController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('먼저 동화 글을 붙여넣어 주세요.')),
      );
      return;
    }

    final chunks = _splitTextIntoStoryPages(raw);
    if (chunks.isEmpty) return;

    _applyChunksToPages(chunks);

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
      length: _selectedLength,
    );

    await widget.bookStorageService.addCustomBook(book);

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Widget _buildCategoryIconPicker({
    required String selectedCategory,
    required String selectedEmoji,
    required String selectedLabel,
    required ValueChanged<String> onCategoryChanged,
    required ValueChanged<_IconOption> onIconSelected,
  }) {
    final options = _categories[selectedCategory] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: _categories.keys.map((category) {
            final isSelected = selectedCategory == category;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: isSelected,
                label: Text(
                  category,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
                selectedColor: const Color(0xFFFF7043),
                onSelected: (_) => onCategoryChanged(category),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((opt) {
            final isSelected =
                selectedEmoji == opt.emoji && selectedLabel == opt.label;
            return ChoiceChip(
              selected: isSelected,
              avatar: Text(opt.emoji, style: const TextStyle(fontSize: 18)),
              label: Text(
                opt.label,
                style: const TextStyle(fontSize: 12),
              ),
              selectedColor: const Color(0xFFFFE0B2),
              onSelected: (_) => onIconSelected(opt),
            );
          }).toList(),
        ),
      ],
    );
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
                      hintText: '예: 혹부리 영감과 도깨비',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '동화 길이 구분',
                    style: TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: StoryLength.values.map((len) {
                      final selected = _selectedLength == len;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(
                          len.fullLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                        selectedColor: len.badgeColor,
                        onSelected: (_) => setState(() => _selectedLength = len),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text(
                        '선택된 표지 그림: ',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                      Text(
                        '$_coverEmoji $_coverLabel',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildCategoryIconPicker(
                    selectedCategory: _selectedCoverCategory,
                    selectedEmoji: _coverEmoji,
                    selectedLabel: _coverLabel,
                    onCategoryChanged: (cat) {
                      setState(() => _selectedCoverCategory = cat);
                    },
                    onIconSelected: (opt) {
                      setState(() {
                        _coverEmoji = opt.emoji;
                        _coverLabel = opt.label;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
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

          // 2. TXT / PDF 파일 업로드 & 전체 글 붙여넣기 자동 분할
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
                    '간편 입력: 파일 업로드 · 자동 20페이지 분할',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '전래동화 TXT·PDF 파일을 올리거나 전체 글을 붙여넣으면, 페이지당 약 30초 분량으로 최대 20페이지까지 장편으로 자동 나뉘어요.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _importingFile ? null : _importFromFile,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF795548),
                      ),
                      icon: _importingFile
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.upload_file_rounded),
                      label: Text(
                        _importingFile
                            ? '파일 불러오는 중...'
                            : 'TXT / PDF 파일 업로드 (장편)',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bulkPasteController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText:
                          '옛날 옛적에 혹부리 영감이 살았어요.\n\n산속에서 도깨비들을 만났답니다.',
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
                          '${i + 1}페이지 · ${_pages[i].emoji} ${_pages[i].label}',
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
                    const SizedBox(height: 10),
                    _buildCategoryIconPicker(
                      selectedCategory: _pages[i].category,
                      selectedEmoji: _pages[i].emoji,
                      selectedLabel: _pages[i].label,
                      onCategoryChanged: (cat) {
                        setState(() => _pages[i].category = cat);
                      },
                      onIconSelected: (opt) {
                        setState(() {
                          _pages[i].emoji = opt.emoji;
                          _pages[i].label = opt.label;
                        });
                      },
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
