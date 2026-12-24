import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/app_strings.dart';
import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/bgm_service.dart';
import '../services/reading_progress_service.dart';
import '../services/settings_service.dart';
import '../services/translation_service.dart';
import '../services/tts_service.dart';
import '../services/narrator_photo_service.dart';
import '../widgets/animated_narrator_avatar.dart';
import '../widgets/highlight_story_text.dart';

class ReaderScreen extends StatefulWidget {
  final StoryBook book;
  final AudioService audioService;
  final List<StoryBook>? playlist;
  final ReaderVoice? initialVoice;
  final bool forceContinuousPlay;

  const ReaderScreen({
    super.key,
    required this.book,
    required this.audioService,
    this.playlist,
    this.initialVoice,
    this.forceContinuousPlay = false,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final PageController _pageController;
  final TtsService _ttsService = TtsService();
  final BgmService _bgmService = BgmService();

  int _currentPage = 0;
  ReaderVoice _selectedVoice = ReaderVoice.aiFemale;
  bool _autoPlay = true;
  bool _continuousPlay = true;
  bool _bedtimeDim = false;
  bool _isPlaying = false;
  bool _hasCurrentAudio = true;
  bool _autoTranslate = false;
  bool _isTranslating = false;
  bool _babyLocked = false;
  bool _screenOffMode = false;
  double _unlockProgress = 0.0;
  Timer? _unlockHoldTimer;
  final Map<int, String> _translatedPages = {};
  Map<String, String> _narratorPhotos = {};

  Timer? _sleepTimer;
  int _sleepRemainingSeconds = 0;
  double _baseBgmVolume = 0.16;

  @override
  void initState() {
    super.initState();
    if (widget.initialVoice != null) {
      _selectedVoice = widget.initialVoice!;
    }
    _pageController = PageController();
    WakelockPlus.enable();
    _initReaderState();
  }

  Future<void> _initReaderState() async {
    await ReadingProgressService.instance.ensureLoaded();
    if (!mounted) return;
    final photos = await NarratorPhotoService.instance.loadAllPhotos();
    if (!mounted) return;
    _narratorPhotos = photos;
    final savedPage = ReadingProgressService.instance.getLastPage(widget.book.id);
    final resumePage =
        (savedPage > 0 && savedPage < widget.book.pages.length) ? savedPage : 0;

    final lang = SettingsService.instance.currentLanguage;
    setState(() {
      _continuousPlay = widget.forceContinuousPlay
          ? true
          : ReadingProgressService.instance.continuousPlay;
      _currentPage = resumePage;
      _autoTranslate = lang != AppLanguage.ko;
    });

    if (resumePage > 0 && _pageController.hasClients) {
      _pageController.jumpToPage(resumePage);
    }

    if (resumePage > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('${resumePage + 1}페이지부터 이어서 들려드려요.'),
        ),
      );
    }

    await _prepareAndPlayPage();
  }

  void _handlePageFinished() {
    if (!mounted) return;
    setState(() => _isPlaying = false);
    if (!_autoPlay) return;

    if (_currentPage < widget.book.pages.length - 1) {
      _goToPage(_currentPage + 1);
      return;
    }

    // 마지막 페이지 완료 시 이어듣기 기록 초기화 후 연속 재생 처리
    ReadingProgressService.instance.clearLastPage(widget.book.id);
    if (_continuousPlay) {
      _openNextBookInPlaylist();
    }
  }

  Future<void> _openNextBookInPlaylist() async {
    final list = widget.playlist;
    if (list == null || list.length <= 1) return;
    final currentIdx = list.indexWhere((b) => b.id == widget.book.id);
    if (currentIdx == -1 || currentIdx >= list.length - 1) return;

    final nextBook = list[currentIdx + 1];
    await _stopAll();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          book: nextBook,
          audioService: widget.audioService,
          playlist: list,
          initialVoice: _selectedVoice,
          forceContinuousPlay: widget.forceContinuousPlay,
        ),
      ),
    );
  }

  String? get _activeNarratorPhotoPath {
    if (_selectedVoice == ReaderVoice.mom) {
      return _narratorPhotos[NarratorPhotoService.keyMom] ??
          _narratorPhotos[NarratorPhotoService.keyFamily];
    }
    if (_selectedVoice == ReaderVoice.dad) {
      return _narratorPhotos[NarratorPhotoService.keyDad] ??
          _narratorPhotos[NarratorPhotoService.keyFamily];
    }
    return _narratorPhotos[NarratorPhotoService.keyFamily];
  }

  String _formatRemaining(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _cancelSleepTimer() {
    _sleepTimer?.cancel();
    _unlockHoldTimer?.cancel();
    _sleepTimer = null;
    if (_bgmService.isPlaying && _baseBgmVolume > 0) {
      _bgmService.setVolume(_baseBgmVolume);
    }
    if (mounted) {
      setState(() => _sleepRemainingSeconds = 0);
    }
  }

  void _startSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    if (minutes <= 0) {
      _cancelSleepTimer();
      return;
    }
    _baseBgmVolume = _bgmService.volume;
    setState(() => _sleepRemainingSeconds = minutes * 60);

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final next = _sleepRemainingSeconds - 1;
      if (next <= 0) {
        timer.cancel();
        _sleepTimer = null;
        await _stopAll();
        await _bgmService.stop();
        if (!mounted) return;
        setState(() {
          _sleepRemainingSeconds = 0;
          _isPlaying = false;
          _autoPlay = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('수면 타이머가 끝나 동화 읽기를 멈췄어요. 잘 자요!')),
        );
        return;
      }

      // 마지막 60초 동안 배경음 볼륨을 서서히 줄임 (페이드아웃)
      if (next <= 60 && _bgmService.isPlaying) {
        final ratio = next / 60.0;
        final faded = (_baseBgmVolume * ratio).clamp(0.0, _baseBgmVolume);
        await _bgmService.setVolume(faded == 0 ? 0.01 : faded);
      }

      setState(() => _sleepRemainingSeconds = next);
    });
  }

  Future<void> _stopAll() async {
    await widget.audioService.stopPlayback();
    await _ttsService.stop();
  }

  Future<void> _prepareAndPlayPage() async {
    if (_selectedVoice.isAi) {
      if (!mounted) return;
      setState(() => _hasCurrentAudio = true);
      await _playCurrentPage();
      return;
    }

    final role = _selectedVoice.recordedRole!;
    final hasAudio = await widget.audioService.hasRecording(
      widget.book.id,
      _currentPage,
      role,
    );
    if (!mounted) return;
    setState(() {
      _hasCurrentAudio = hasAudio;
      _isPlaying = false;
    });

    if (hasAudio) {
      await _playCurrentPage();
    }
  }

  Future<void> _playCurrentPage() async {
    await _stopAll();
    if (!mounted) return;

    final page = widget.book.pages[_currentPage];
    final lang = SettingsService.instance.currentLanguage;

    if (_selectedVoice.isAi) {
      final dialect = _selectedVoice.dialect;
      String baseText = page.text;

      if (dialect == null &&
          _autoTranslate &&
          lang != AppLanguage.ko) {
        final cached = _translatedPages[_currentPage];
        if (cached != null) {
          baseText = cached;
        } else {
          setState(() => _isTranslating = true);
          final translated = await TranslationService.instance.translate(
            page.text,
            lang,
          );
          if (!mounted) return;
          setState(() {
            _isTranslating = false;
            _translatedPages[_currentPage] = translated;
          });
          baseText = translated;
        }
      }

      final spokenText =
          dialect != null ? dialect.transformText(baseText) : baseText;
      final locale = dialect != null ? 'ko-KR' : lang.ttsLocale;

      setState(() {
        _isPlaying = true;
        _hasCurrentAudio = true;
      });
      await _ttsService.speak(
        spokenText,
        locale: locale,
        female: _selectedVoice == ReaderVoice.aiFemale || dialect != null,
        speechRate: dialect?.speechRate,
        pitch: dialect?.pitch,
        volume: SettingsService.instance.maxOutputVolume,
        onCompleted: _handlePageFinished,
      );
      return;
    }

    final role = _selectedVoice.recordedRole!;
    setState(() => _isPlaying = true);
    final started = await widget.audioService.playRecording(
      widget.book.id,
      _currentPage,
      role,
      volume: SettingsService.instance.maxOutputVolume,
      onCompleted: _handlePageFinished,
    );

    if (!started && mounted) {
      setState(() {
        _isPlaying = false;
        _hasCurrentAudio = false;
      });
    }
  }

  Future<void> _goToPage(int index) async {
    if (index < 0 || index >= widget.book.pages.length) return;
    await _stopAll();
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _switchVoice(ReaderVoice voice) async {
    await _stopAll();
    setState(() => _selectedVoice = voice);
    await _prepareAndPlayPage();
  }

  Future<void> _showVoiceCategoryPicker(AppStrings s) async {
    final chosen = await showModalBottomSheet<ReaderVoice>(
      context: context,
      backgroundColor: const Color(0xFFFFFBF5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.chooseVoice,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _buildCategorySection(
                ctx,
                s,
                title: s.categoryParent,
                voices: const [ReaderVoice.mom, ReaderVoice.dad],
              ),
              const SizedBox(height: 14),
              _buildCategorySection(
                ctx,
                s,
                title: s.categoryAi,
                voices: const [ReaderVoice.aiFemale, ReaderVoice.aiMale],
              ),
              const SizedBox(height: 14),
              _buildCategorySection(
                ctx,
                s,
                title: s.categoryDialect,
                voices: const [
                  ReaderVoice.dialectGyeongsang,
                  ReaderVoice.dialectJeolla,
                  ReaderVoice.dialectChungcheong,
                  ReaderVoice.dialectGangwon,
                  ReaderVoice.dialectJeju,
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (chosen != null) {
      await _switchVoice(chosen);
    }
  }

  Widget _buildCategorySection(
    BuildContext ctx,
    AppStrings s, {
    required String title,
    required List<ReaderVoice> voices,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: voices.map((voice) {
            final selected = _selectedVoice == voice;
            return ChoiceChip(
              selected: selected,
              onSelected: (_) => Navigator.of(ctx).pop(voice),
              avatar: Icon(
                voice.icon,
                size: 16,
                color: selected ? Colors.white : voice.color,
              ),
              label: Text(voice.localizedLabel(s)),
              selectedColor: voice.color,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: selected ? Colors.white : voice.color,
                fontWeight: FontWeight.bold,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _speakSoundWord(String word) async {
    if (_babyLocked) return;
    await _stopAll();
    if (!mounted) return;
    setState(() => _isPlaying = false);
    await _ttsService.speak(
      word,
      locale: 'ko-KR',
      female: true,
      speechRate: 0.34,
      pitch: 1.08,
      volume: SettingsService.instance.maxOutputVolume,
    );
  }

  void _startUnlockHold() {
    _unlockHoldTimer?.cancel();
    const totalMs = 3000;
    const stepMs = 50;
    var elapsed = 0;
    setState(() => _unlockProgress = 0.02);

    _unlockHoldTimer = Timer.periodic(
      const Duration(milliseconds: stepMs),
      (timer) {
        elapsed += stepMs;
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (elapsed >= totalMs) {
          timer.cancel();
          _unlockHoldTimer = null;
          setState(() {
            _babyLocked = false;
            _unlockProgress = 0.0;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 1),
              content: Text('아기 잠금이 해제되었어요.'),
            ),
          );
          return;
        }
        setState(() => _unlockProgress = elapsed / totalMs);
      },
    );
  }

  void _cancelUnlockHold() {
    _unlockHoldTimer?.cancel();
    _unlockHoldTimer = null;
    if (mounted && _unlockProgress > 0) {
      setState(() => _unlockProgress = 0.0);
    }
  }

  void _toggleScreenOffMode(bool enable) {
    setState(() => _screenOffMode = enable);
    if (enable) {
      WakelockPlus.disable();
    } else {
      WakelockPlus.enable();
    }
  }

  Future<void> _showSleepAndPlaylistSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFBF5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final timerOptions = [0, 10, 20, 30];
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.black12,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text(
                        '수면 타이머',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      if (_sleepRemainingSeconds > 0)
                        Text(
                          '남은 시간 ${_formatRemaining(_sleepRemainingSeconds)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5E35B1),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '종료 전 마지막 1분 동안 배경음이 서서히 작아져요.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: timerOptions.map((m) {
                      final active = (m == 0 && _sleepRemainingSeconds == 0) ||
                          (m > 0 &&
                              _sleepRemainingSeconds > 0 &&
                              (_sleepRemainingSeconds / 60).ceil() <= m &&
                              (_sleepRemainingSeconds / 60).ceil() >
                                  (m == 10 ? 0 : m - 10));
                      return ChoiceChip(
                        selected: active,
                        label: Text(
                          m == 0 ? '끄기' : '$m분',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: active ? Colors.white : Colors.black87,
                          ),
                        ),
                        selectedColor: const Color(0xFF5E35B1),
                        onSelected: (_) {
                          _startSleepTimer(m);
                          setSheetState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      '연속 재생 (다음 동화책 자동 듣기)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      '현재 동화책이 끝나면 서재의 다음 동화책으로 이어져요.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _continuousPlay,
                    onChanged: (val) async {
                      await ReadingProgressService.instance
                          .setContinuousPlay(val);
                      if (mounted) setState(() => _continuousPlay = val);
                      setSheetState(() {});
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      '귀 보호 최대 음량 제한 (65%)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      '갑작스러운 큰 소리로부터 아이 귀를 보호해요.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: SettingsService.instance.earSafeLimit,
                    onChanged: (val) async {
                      await SettingsService.instance.setEarSafeLimit(val);
                      await widget.audioService
                          .setVolume(SettingsService.instance.maxOutputVolume);
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            setState(() => _babyLocked = true);
                          },
                          icon: const Icon(Icons.lock_rounded, size: 18),
                          label: const Text('아기 잠금 켜기'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _toggleScreenOffMode(true);
                          },
                          icon: const Icon(Icons.visibility_off_rounded,
                              size: 18),
                          label: const Text('화면 끄고 듣기'),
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
    );
  }

  Future<void> _showBgmPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFBF5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentTrack = _bgmService.currentTrack;
          final currentVolume = _bgmService.volume;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.black12,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '잔잔한 배경음 설정',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '엄마·아빠 목소리 뒤에 작게 깔려 수면 분위기를 도와줘요.',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: BgmTrack.values.map((track) {
                      final selected = currentTrack == track;
                      return ChoiceChip(
                        selected: selected,
                        avatar: Icon(
                          track.icon,
                          size: 18,
                          color: selected ? Colors.white : Colors.brown,
                        ),
                        label: Text(
                          track.label,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                        selectedColor: const Color(0xFF7E57C2),
                        onSelected: (_) async {
                          await _bgmService.setTrack(track);
                          setSheetState(() {});
                          if (mounted) setState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  if (currentTrack != BgmTrack.none) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Icon(Icons.volume_down_rounded, size: 20),
                        Expanded(
                          child: Slider(
                            value: currentVolume,
                            min: 0.05,
                            max: 0.45,
                            divisions: 8,
                            label: '${(currentVolume * 100).round()}%',
                            onChanged: (val) async {
                              _baseBgmVolume = val;
                              await _bgmService.setVolume(val);
                              setSheetState(() {});
                            },
                          ),
                        ),
                        const Icon(Icons.volume_up_rounded, size: 20),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _stopAll();
    _ttsService.dispose();
    _bgmService.dispose();
    WakelockPlus.disable();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.book.pages;
    final page = pages[_currentPage];

    return ValueListenableBuilder<AppLanguage>(
      valueListenable: SettingsService.instance.languageNotifier,
      builder: (context, lang, _) {
        final s = AppStrings(lang);

        return PopScope(
          canPop: !_babyLocked && !_screenOffMode,
          child: Scaffold(
          backgroundColor: page.backgroundColor,
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    // 깔끔한 상단 컨트롤 바 (가로 스크롤 제거 → 카테고리 버튼 1개!)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _selectedVoice.color,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: () => _showVoiceCategoryPicker(s),
                              icon: Icon(_selectedVoice.icon, size: 16),
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _selectedVoice.localizedLabel(s),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.arrow_drop_down_rounded,
                                      size: 18),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton.filledTonal(
                            tooltip: '수면 타이머 · 연속 재생',
                            isSelected: _sleepRemainingSeconds > 0,
                            onPressed: _showSleepAndPlaylistSheet,
                            icon: Icon(
                              _sleepRemainingSeconds > 0
                                  ? Icons.timer_rounded
                                  : Icons.timer_outlined,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filledTonal(
                            tooltip: '배경음',
                            isSelected: _bgmService.isPlaying,
                            onPressed: _showBgmPicker,
                            icon: Icon(
                              _bgmService.isPlaying
                                  ? Icons.music_note_rounded
                                  : Icons.music_off_rounded,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filledTonal(
                            tooltip: s.autoPlayTooltip,
                            isSelected: _autoPlay,
                            onPressed: () =>
                                setState(() => _autoPlay = !_autoPlay),
                            icon: Icon(
                              _autoPlay
                                  ? Icons.autorenew_rounded
                                  : Icons.pause_circle_outline_rounded,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filledTonal(
                            tooltip: s.bedtimeTooltip,
                            isSelected: _bedtimeDim,
                            onPressed: () =>
                                setState(() => _bedtimeDim = !_bedtimeDim),
                            icon: Icon(
                              _bedtimeDim
                                  ? Icons.bedtime_rounded
                                  : Icons.bedtime_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 사투리 선택 시 현재 적용 지역 배지 표시
                    if (_selectedVoice.dialect != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedVoice.color.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.map_rounded,
                                size: 14,
                                color: _selectedVoice.color,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${_selectedVoice.dialect!.label} 사투리 어미·억양 적용 중',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedVoice.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // 다른 언어 선택 시 자동 번역 읽기 토글 배지
                    if (lang != AppLanguage.ko)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            setState(() => _autoTranslate = !_autoTranslate);
                            _playCurrentPage();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _autoTranslate
                                  ? const Color(0xFF1E88E5).withOpacity(0.14)
                                  : Colors.black.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.translate_rounded,
                                  size: 14,
                                  color: _autoTranslate
                                      ? const Color(0xFF1565C0)
                                      : Colors.black54,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _isTranslating
                                      ? '${lang.flag} 번역 중...'
                                      : '${lang.flag} ${lang.nativeName} 자동 번역 ${_autoTranslate ? "ON" : "OFF"}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _autoTranslate
                                        ? const Color(0xFF1565C0)
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // 본문 페이지 뷰 (그림 탭하면 다시 듣기)
                    Expanded(
                      child: PageView.builder(
                        physics: _babyLocked
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        controller: _pageController,
                        itemCount: pages.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                          ReadingProgressService.instance
                              .saveLastPage(widget.book.id, index);
                          _prepareAndPlayPage();
                        },
                        itemBuilder: (context, index) {
                          final item = pages[index];
                          return GestureDetector(
                            onTap: _playCurrentPage,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 8,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_activeNarratorPhotoPath != null)
                                    AnimatedNarratorAvatar(
                                      photoPath: _activeNarratorPhotoPath!,
                                      isPlaying: _isPlaying,
                                      accentColor: _selectedVoice.color,
                                      pageEmoji: item.illustrationEmoji,
                                    )
                                  else
                                    Container(
                                      width: 190,
                                      height: 190,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.72),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        item.illustrationEmoji,
                                        style: const TextStyle(fontSize: 108),
                                      ),
                                    ),
                                  const SizedBox(height: 24),
                                  Builder(
                                    builder: (context) {
                                      final activeDialect = _selectedVoice.dialect;
                                      final isTranslated = _autoTranslate &&
                                          lang != AppLanguage.ko &&
                                          activeDialect == null &&
                                          _translatedPages[index] != null;
                                      final displayText = activeDialect != null
                                          ? activeDialect.transformText(item.text)
                                          : (isTranslated
                                              ? _translatedPages[index]!
                                              : item.text);
                                      final showOriginal =
                                          (activeDialect != null || isTranslated) &&
                                              displayText != item.text;

                                      return Column(
                                        children: [
                                          HighlightStoryText(
                                            text: displayText,
                                            enabled: !isTranslated,
                                            baseStyle: const TextStyle(
                                              fontSize: 23,
                                              height: 1.55,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF2E2A27),
                                            ),
                                            onWordTap: _speakSoundWord,
                                          ),
                                          if (showOriginal) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              item.text,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                height: 1.4,
                                                color: Colors.black45,
                                              ),
                                            ),
                                          ],
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  if (!_hasCurrentAudio)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.8),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        s.noVoiceYet(
                                          _selectedVoice.localizedLabel(s),
                                        ),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    )
                                  else
                                    Icon(
                                      _isPlaying
                                          ? Icons.graphic_eq_rounded
                                          : Icons.touch_app_rounded,
                                      color: page.accentColor,
                                      size: 28,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // 하단 큰 페이지 이동 버튼
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _BigNavButton(
                            icon: Icons.chevron_left_rounded,
                            enabled: _currentPage > 0,
                            onTap: () => _goToPage(_currentPage - 1),
                          ),
                          Text(
                            '${_currentPage + 1} / ${pages.length}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          _BigNavButton(
                            icon: Icons.chevron_right_rounded,
                            enabled: _currentPage < pages.length - 1,
                            onTap: () => _goToPage(_currentPage + 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (_bedtimeDim)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => setState(() => _bedtimeDim = false),
                    child: Container(
                      color: Colors.black.withOpacity(0.72),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bedtime_rounded,
                            color: Colors.white54,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.bedtimeOverlay,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              // 아기 터치 잠금 오버레이 (3초 길게 눌러야 해제)
              if (_babyLocked)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: Container(
                      color: Colors.black.withOpacity(0.08),
                      alignment: Alignment.topCenter,
                      padding: const EdgeInsets.only(top: 56),
                      child: GestureDetector(
                        onTapDown: (_) => _startUnlockHold(),
                        onTapUp: (_) => _cancelUnlockHold(),
                        onTapCancel: _cancelUnlockHold,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.72),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: _unlockProgress > 0
                                    ? CircularProgressIndicator(
                                        value: _unlockProgress,
                                        strokeWidth: 2.5,
                                        color: Colors.amberAccent,
                                      )
                                    : const Icon(
                                        Icons.lock_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _unlockProgress > 0
                                    ? '계속 누르고 있으면 풀려요...'
                                    : '아기 잠금 중 · 3초 길게 눌러 해제',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // 차량·유모차·수면용 화면 끄고 듣기 (OLED 블랙 눈 보호)
              if (_screenOffMode)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onDoubleTap: () => _toggleScreenOffMode(false),
                    child: Container(
                      color: Colors.black,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bedtime_rounded,
                            color: Colors.white.withOpacity(0.28),
                            size: 44,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            '소리만 재생 중이에요',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.36),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '화면을 두 번 톡톡 누르면 켜져요',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.24),
                              fontSize: 13,
                            ),
                          ),
                          if (_sleepRemainingSeconds > 0) ...[
                            const SizedBox(height: 12),
                            Text(
                              '수면 타이머 ${_formatRemaining(_sleepRemainingSeconds)}',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.26),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          ),
        );
      },
    );
  }
}

class _BigNavButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _BigNavButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 54,
      child: FilledButton.tonal(
        onPressed: enabled ? onTap : null,
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Icon(icon, size: 34),
      ),
    );
  }
}
