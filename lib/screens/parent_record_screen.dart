import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/book_storage_service.dart';
import '../services/voice_clone_service.dart';
import 'add_book_screen.dart';
import 'owner_key_screen.dart';
import 'voice_clone_setup_screen.dart';

/// 부모 메뉴 1단계: 세로 목록으로 동화책을 선택하고 AI 샘플·백업·인증키를 관리하는 화면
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
  final VoiceCloneService _voiceCloneService = VoiceCloneService();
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

  Future<void> _openVoiceCloneSetup() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VoiceCloneSetupScreen(
          audioService: widget.audioService,
          voiceCloneService: _voiceCloneService,
        ),
      ),
    );
  }

  Future<void> _openBackupDialog() async {
    final importController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('동화책 백업 · 복원'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '동화책과 엄마·아빠 녹음 목소리 파일까지 한 번에 .zip 파일로 저장하거나 복원할 수 있어요.',
                  style: TextStyle(fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      try {
                        final exported = await widget.bookStorageService
                            .exportFullBackupZipBytes();
                        if (exported.bookCount == 0 &&
                            exported.audioCount == 0) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('백업할 동화책이나 녹음 파일이 아직 없어요.'),
                            ),
                          );
                          return;
                        }
                        final now = DateTime.now();
                        final stamp =
                            '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
                        final savedPath = await FilePicker.platform.saveFile(
                          dialogTitle: '전체 백업 파일 저장 (동화책 + 목소리)',
                          fileName: 'airang_backup_$stamp.zip',
                          type: FileType.custom,
                          allowedExtensions: const ['zip'],
                          bytes: Uint8List.fromList(exported.zipBytes),
                        );
                        if (savedPath == null || !mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '전체 백업 저장 완료! (동화책 ${exported.bookCount}권 · 음성 ${exported.audioCount}개)',
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('전체 백업 저장에 실패했어요: $e'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.folder_zip_rounded),
                    label: const Text('전체 백업 저장 (.zip · 목소리 포함)'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      try {
                        final picked = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: const ['zip'],
                          withData: true,
                        );
                        if (picked == null || picked.files.isEmpty) return;
                        final file = picked.files.first;
                        List<int>? bytes = file.bytes;
                        if (bytes == null && file.path != null) {
                          bytes = await File(file.path!).readAsBytes();
                        }
                        if (bytes == null || bytes.isEmpty) return;
                        final result = await widget.bookStorageService
                            .importFullBackupZipBytes(bytes);
                        await _loadBooksAndCounts();
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '복원 완료! 동화책 ${result.addedBooks}권 · 음성 ${result.restoredAudioFiles}개',
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('백업 파일을 복원하지 못했어요: $e'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.unarchive_rounded),
                    label: const Text('전체 백업 복원 (.zip 불러오기)'),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 10),
                const Text(
                  '글자만 간단히 백업 (기존 방식)',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final customBooks =
                          await widget.bookStorageService.loadCustomBooks();
                      if (customBooks.isEmpty) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('아직 직접 추가한 동화책이 없어요.'),
                          ),
                        );
                        return;
                      }
                      final json = await widget.bookStorageService
                          .exportCustomBooksJson();
                      await Clipboard.setData(ClipboardData(text: json));
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '동화책 ${customBooks.length}권 백업 데이터를 복사했어요! 메모장이나 카톡에 저장해 두세요.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('백업 복사 (내 동화책 전체)'),
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 10),
                const Text(
                  '백업 복원하기',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: importController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: '복사해 둔 백업 텍스트를 여기에 붙여넣어 주세요.',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        final data = await Clipboard.getData('text/plain');
                        if (data?.text != null) {
                          importController.text = data!.text!;
                        }
                      },
                      icon: const Icon(Icons.paste_rounded, size: 18),
                      label: const Text('붙여넣기'),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: () async {
                        try {
                          final added = await widget.bookStorageService
                              .importCustomBooksJson(importController.text);
                          await _loadBooksAndCounts();
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                added > 0
                                    ? '동화책 $added권을 복원했어요!'
                                    : '새로 복원할 동화책이 없어요(이미 모두 있어요).',
                              ),
                            ),
                          );
                        } catch (_) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('백업 형식이 올바르지 않아요. 다시 확인해 주세요.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: const Text('복원하기'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('닫기'),
          ),
        ],
      ),
    );

    importController.dispose();
  }

  Future<void> _openBookRecorder(StoryBook book) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParentBookRecordScreen(
          book: book,
          audioService: widget.audioService,
          voiceCloneService: _voiceCloneService,
        ),
      ),
    );
    await _loadBooksAndCounts();
  }

  Future<void> _renameBook(StoryBook book) async {
    final controller = TextEditingController(text: book.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('동화 제목 수정'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: '새 제목',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newTitle != null && newTitle.isNotEmpty) {
      await widget.bookStorageService.renameCustomBook(book.id, newTitle);
      await _loadBooksAndCounts();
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
      await _loadBooksAndCounts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text(
          '부모 메뉴',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OwnerKeyScreen()),
              );
            },
            icon: const Icon(Icons.vpn_key_rounded),
            tooltip: '관리자 인증키',
          ),
          IconButton(
            onPressed: _openBackupDialog,
            icon: const Icon(Icons.save_alt_rounded),
            tooltip: '백업 · 복원',
          ),
          IconButton.filledTonal(
            onPressed: _openAddBook,
            icon: const Icon(Icons.add_rounded),
            tooltip: '동화 추가',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // 목록 맨 위: 눈에 확 띄는 AI 목소리 샘플(10초) 설정 카드
          Card(
            elevation: 0,
            color: const Color(0xFFFFF3E0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ListTile(
              onTap: _openVoiceCloneSetup,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFF7043),
                foregroundColor: Colors.white,
                child: Icon(Icons.record_voice_over_rounded),
              ),
              title: const Text(
                'AI 목소리 샘플 (10초) 등록',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              subtitle: const Text(
                '10초 샘플 녹음 · AI 서버 주소 설정',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.black45,
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_books.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('동화책이 없습니다.')),
            )
          else
            for (final book in _books) ...[
              _buildBookTile(book),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildBookTile(StoryBook book) {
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
            if (book.isCustom) ...[
              IconButton(
                onPressed: () => _renameBook(book),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: Colors.black54,
                  size: 20,
                ),
                tooltip: '제목 수정',
              ),
              IconButton(
                onPressed: () => _confirmDeleteBook(book),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
                tooltip: '삭제',
              ),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.black45,
            ),
          ],
        ),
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

/// 부모 메뉴 2단계: 선택한 동화책의 페이지별 엄마·아빠 녹음 및 AI 전체생성 화면
class ParentBookRecordScreen extends StatefulWidget {
  final StoryBook book;
  final AudioService audioService;
  final VoiceCloneService voiceCloneService;

  const ParentBookRecordScreen({
    super.key,
    required this.book,
    required this.audioService,
    required this.voiceCloneService,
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
  bool _cloning = false;
  String _cloneStatus = '';

  String _key(int pageIndex, VoiceRole role) =>
      '${widget.book.id}_${pageIndex}_${role.fileKey}';

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _generateAllWithAi(VoiceRole role) async {
    if (_cloning) return;
    setState(() {
      _cloning = true;
      _cloneStatus = '${role.label} AI 음성 준비 중...';
    });
    await WakelockPlus.enable();

    try {
      final pages = widget.book.pages;
      var generatedCount = 0;
      var skippedCount = 0;

      for (var i = 0; i < pages.length; i++) {
        if (!mounted) return;
        final exists = await widget.audioService.hasRecording(
          widget.book.id,
          pages[i].index,
          role,
        );
        if (exists) {
          skippedCount++;
          continue;
        }
        setState(() {
          _cloneStatus =
              '${role.label} AI 음성 이어서 생성 중 (${i + 1}/${pages.length})...';
        });
        await widget.voiceCloneService.clonePage(
          audioService: widget.audioService,
          bookId: widget.book.id,
          pageIndex: pages[i].index,
          text: pages[i].text,
          role: role,
        );
        generatedCount++;
        await _refreshStatus();
      }
      await _refreshStatus();
      if (!mounted) return;
      final message = generatedCount == 0
          ? '${role.label} AI 음성이 이미 모든 페이지(${pages.length}쪽)에 있어요!'
          : skippedCount > 0
              ? '${role.label} AI 음성 $generatedCount쪽을 이어서 생성했어요! (기존 $skippedCount쪽 유지)'
              : '${role.label} AI 동화 음성 $generatedCount쪽을 모두 생성했어요!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(VoiceCloneService.friendlyErrorMessage(e)),
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      await WakelockPlus.disable();
      if (mounted) {
        setState(() {
          _cloning = false;
          _cloneStatus = '';
        });
      }
    }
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _cloning
                            ? null
                            : () => _generateAllWithAi(VoiceRole.mom),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('엄마 AI 전체생성'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: _cloning
                            ? null
                            : () => _generateAllWithAi(VoiceRole.dad),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('아빠 AI 전체생성'),
                      ),
                    ),
                  ],
                ),
                if (_cloning) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _cloneStatus,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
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
          ),
        ],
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
