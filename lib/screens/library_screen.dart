import 'package:flutter/material.dart';

import '../data/sample_books.dart';
import '../models/storybook.dart';
import '../services/audio_service.dart';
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
  final Map<String, Map<VoiceRole, int>> _recordingCounts = {};

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    for (final book in sampleBooks) {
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
      _recordingCounts[book.id] = {
        VoiceRole.mom: momCount,
        VoiceRole.dad: dadCount,
      };
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _openParentMode() async {
    final unlocked = await ParentGateDialog.show(context);
    if (!unlocked || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParentRecordScreen(audioService: _audioService),
      ),
    );
    await _loadCounts();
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
    await _loadCounts();
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          '엄마아빠 동화',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: _openParentMode,
              icon: const Icon(Icons.mic_rounded),
              label: const Text('부모 녹음'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '어떤 동화를 들어볼까요?',
                style: TextStyle(fontSize: 18, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  itemCount: sampleBooks.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 340,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.95,
                  ),
                  itemBuilder: (context, index) {
                    final book = sampleBooks[index];
                    final counts = _recordingCounts[book.id] ?? {};
                    final momCount = counts[VoiceRole.mom] ?? 0;
                    final dadCount = counts[VoiceRole.dad] ?? 0;

                    return _BookCard(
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

class _BookCard extends StatelessWidget {
  final StoryBook book;
  final int momCount;
  final int dadCount;
  final VoidCallback onTap;

  const _BookCard({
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
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Center(
                  child: Text(
                    book.coverEmoji,
                    style: const TextStyle(fontSize: 78),
                  ),
                ),
              ),
              Column(
                children: [
                  Text(
                    book.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.subtitle,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _VoiceBadge(
                        role: VoiceRole.mom,
                        count: momCount,
                        total: total,
                      ),
                      const SizedBox(width: 8),
                      _VoiceBadge(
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

class _VoiceBadge extends StatelessWidget {
  final VoiceRole role;
  final int count;
  final int total;

  const _VoiceBadge({
    required this.role,
    required this.count,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.85),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(role.icon, size: 14, color: role.color),
          const SizedBox(width: 4),
          Text(
            '${role.label} $count/$total',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: role.color,
            ),
          ),
        ],
      ),
    );
  }
}
