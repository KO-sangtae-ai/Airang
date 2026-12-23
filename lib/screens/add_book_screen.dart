import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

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
  static const int _maxPages = 20;
  // 한국어 동화 낭독 기준: 30초 ≈ 약 140자
  static const int _targetCharsPer30Sec = 140;

  static const List<String> _emojis = [
    '🐰', '🧸', '🐶', '🐱', '🦁', '🐘', '🐥', '🌙',
    '⭐', '🚗', '🚂', '🌈', '🌸', '🍎', '🐠', '🦋',
  ];

  static const List<Color> _coverColors = [
    Color(0xFFFFE0B2), Color(0xFFF8BBD0), Color(0xFFBBDEFB),
    Color(0xFFC8E6C9), Color(0xFFE1BEE7), Color(0xFFFFF9C4),
  ];

  static const List<Color> _pageColors = [
    Color(0xFFFFF3E0), Color(0xFFFCE4EC), Color(0xFFE3F2FD),
    Color(0xFFE8F5E9), Color(0xFFEDE7F6), Color(0xFFFFFDE7),
  ];

  static const List<Color> _accentColors = [
    Color(0xFFFB8C00), Color(0xFFE91E63), Color(0xFF1E88E5),
    Color(0xFF43A047), Color(0xFF7E57C2), Color(0xFFFBC02D),
  ];

  final _titleController = TextEditingController();
  final _bulkPasteController = TextEditingController();
  String _coverEmoji = '🐰';
  Color _coverColor = _coverColors[0];
  StoryLength _selectedLength = StoryLength.short;
  bool _saving = false;
  bool _loadingFile = false;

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

  /// 긴 문장을 문장 경계 기준으로 나누어 최대 20페이지(약 30초/페이지)로 맞춥니다.
  List<String> _splitIntoMax20Pages(String rawText) {
    final cleaned = rawText
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    if (cleaned.isEmpty) return [];

    // 문장 단위 분리
    final rawSentences = cleaned
        .split(RegExp(r'(?<=[.!?…。！？])\s+|\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (rawSentences.isEmpty) return [cleaned];

    final totalChars = rawSentences.fold<int>(0, (sum, s) => sum + s.length);
    final balancedTarget = (totalChars / _maxPages).ceil();
    final targetChars = balancedTarget > _targetCharsPer30Sec
        ? balancedTarget
        : _targetCharsPer30Sec;

    final chunks = <String>[];
    final buf = StringBuffer();

    for (final sentence in rawSentences) {
      if (buf.isEmpty) {
        buf.write(sentence);
      } else if (buf.length + 1 + sentence.length <= targetChars ||
          chunks.length >= _maxPages - 1) {
        // 이미 19페이지가 찼다면 남은 문장은 마지막(20번째) 페이지에 모음
        buf.write(' ');
        buf.write(sentence);
      } else {
        chunks.add(buf.toString().trim());
        buf
          ..clear()
          ..write(sentence);
      }
    }

    if (buf.isNotEmpty) {
      chunks.add(buf.toString().trim());
    }

    return chunks;
  }

  Future<void> _pickAndImportFile() async {
    if (_loadingFile) return;
    setState(() => _loadingFile = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'pdf'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final ext = (file.extension ?? '').toLowerCase();
      final bytes = file.bytes ??
          (file.path != null ? await File(file.path!).readAsBytes() : null);

      if (bytes == null || bytes.isEmpty) {
        throw Exception('파일 내용을 읽을 수 없어요.');
      }

      String extracted = '';
      if (ext == 'txt') {
        extracted = utf8.decode(bytes, allowMalformed: true);
      } else if (ext == 'pdf') {
        final doc = PdfDocument(inputBytes: bytes);
        try {
          extracted = PdfTextExtractor(doc).extractText();
        } finally {
          doc.dispose();
        }
      } else {
        throw Exception('TXT 또는 PDF 파일만 업로드할 수 있어요.');
      }

      extracted = extracted.trim();
      if (extracted.isEmpty) {
        throw Exception('파일에서 글자를 찾지 못했어요. (스캔 이미지 PDF는 지원되지 않아요.)');
      }

      final baseTitle = file.name.replaceAll(RegExp(r'\.(txt|pdf)$', caseSensitive: false), '');
      if (_titleController.text.trim().isEmpty && baseTitle.isNotEmpty) {
        _titleController.text = baseTitle;
      }

      _bulkPasteController.text = extracted;
      final chunks = _splitIntoMax20Pages(extracted);
      _applyChunks(chunks, forceLong: true);

      if (!mounted) return;
      final avgSec = ((extracted.length / chunks.length) / 4.6).round();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '파일을 불러와 장편 ${chunks.length}페이지로 나눴어요! (페이지당 약 $avgSec초)',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('업로드 실패: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingFile = false);
      }
    }
  }

  void _applyChunks(List<String> chunks, {bool forceLong = false}) {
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

      if (forceLong || chunks.length >= 8) {
        _selectedLength = StoryLength.long;
      }
    });
  }

  void _addPage() {
    if (_pages.length >= _maxPages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('최대 20페이지까지 만들 수 있어요.')),
      );
      return;
    }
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

    final chunks = _splitIntoMax20Pages(raw);
    _applyChunks(chunks, forceLong: raw.length >= 500 || chunks.length >= 8);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${chunks.length}페이지(${_selectedLength.label})로 자동 나누기를 완료했어요!',
        ),
      ),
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
      subtitle: '${_selectedLength.label} 동화 · ${validPages.length}쪽',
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
          // 1. 제목, 단편/장편 구분 및 표지 설정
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
                      hintText: '예: 흥부와 놀부',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('동화 길이 구분', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: StoryLength.values.map((len) {
                      final selected = _selectedLength == len;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(
                          len == StoryLength.short ? '단편 (짧은 동화)' : '장편 (최대 20쪽)',
                        ),
                        selectedColor: len.color,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : len.color,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => setState(() => _selectedLength = len),
                      );
                    }).toList(),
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

          // 2. TXT / PDF 파일 업로드 또는 긴 글 자동 분할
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
                    '전래동화 TXT·PDF 파일을 올리거나 전체 글을 붙여넣으면, '
                    '페이지당 약 30초 분량으로 최대 20페이지까지 장편으로 자동 나뉘어요.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _loadingFile ? null : _pickAndImportFile,
                      icon: _loadingFile
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.upload_file_rounded),
                      label: Text(
                        _loadingFile ? '파일 읽는 중...' : 'TXT / PDF 파일 업로드 (장편)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _bulkPasteController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: '또는 여기에 전래동화 전체 문장을 붙여넣어 주세요.',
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
                      label: const Text('페이지 자동 나누기 (최대 20쪽)'),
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
                '2. 페이지별 내용 (${_pages.length}/$_maxPages쪽 · ${_selectedLength.label})',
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
                        const SizedBox(width: 8),
                        Text(
                          '${_pages[i].textController.text.length}자',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black45,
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
                      onChanged: (_) => setState(() {}),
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
