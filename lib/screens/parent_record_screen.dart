import 'dart:async';

import 'package:flutter/material.dart';

import '../data/sample_books.dart';
import '../models/storybook.dart';
import '../services/audio_service.dart';

class ParentRecordScreen extends StatefulWidget {
  final AudioService audioService;

  const ParentRecordScreen({
    super.key,
    required this.audioService,
  });

  @override
  State<ParentRecordScreen> createState() => _ParentRecordScreenState();
}

class _ParentRecordScreenState extends State<ParentRecordScreen> {
  int _selectedBookIndex = 0;
  String? _activeRecordingKey;
  String? _activePlayingKey;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  final Map<String, bool> _existsMap = {};

  StoryBook get _book => sampleBooks[_selectedBookIndex];

  String _key(String bookId, int pageIndex, VoiceRole role) =>
      '${bookId}_${pageIndex}_${role.fileKey}';

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    for (final book in sampleBooks) {
      for (final page in book.pages) {
        for (final role in VoiceRole.values) {
          final exists = await widget.audioService.hasRecording(
            book.id,
            page.index,
            role,
          );
          _existsMap[_key(book.id, page.index, role)] = exists;
        }
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _toggleRecord(StoryPage page, VoiceRole role) async {
    final targetKey = _key(_book.id, page.index, role);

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
      _book.id,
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
    final targetKey = _key(_book.id, page.index, role);

    if (_activePlayingKey == targetKey) {
      await widget.audioService.stopPlayback();
      setState(() => _activePlayingKey = null);
      return;
    }

    setState(() => _activePlayingKey = targetKey);
    final started = await widget.audioService.playRecording(
      _book.id,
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
    final targetKey = _key(_book.id, page.index, role);
    if (_activePlayingKey == targetKey) {
      await widget.audioService.stopPlayback();
      setState(() => _activePlayingKey = null);
    }
    await widget.audioService.deleteRecording(_book.id, page.index, role);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('부모 목소리 녹음'),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // 동화책 선택 칩
          SizedBox(
            height: 54,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: sampleBooks.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final book = sampleBooks[index];
                final selected = index == _selectedBookIndex;
                return ChoiceChip(
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedBookIndex = index),
                  label: Text('${book.coverEmoji} ${book.title}'),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // 페이지별 녹음 카드 리스트
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: _book.pages.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final page = _book.pages[index];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
          ),
        ],
      ),
    );
  }

  Widget _buildRoleControl(StoryPage page, VoiceRole role) {
    final key = _key(_book.id, page.index, role);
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
                icon: Icon(isRecording ? Icons.stop_rounded : Icons.mic_rounded),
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
