import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/app_strings.dart';
import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/bgm_service.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';

class ReaderScreen extends StatefulWidget {
  final StoryBook book;
  final AudioService audioService;

  const ReaderScreen({
    super.key,
    required this.book,
    required this.audioService,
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
  bool _bedtimeDim = false;
  bool _isPlaying = false;
  bool _hasCurrentAudio = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WakelockPlus.enable();
    _prepareAndPlayPage();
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
      final spokenText =
          dialect != null ? dialect.transformText(page.text) : page.text;
      final locale = dialect != null ? 'ko-KR' : lang.ttsLocale;

      setState(() {
        _isPlaying = true;
        _hasCurrentAudio = true;
      });
      await _ttsService.speak(
        spokenText,
        locale: locale,
        female: _selectedVoice == ReaderVoice.aiFemale,
        speechRate: dialect?.speechRate,
        pitch: dialect?.pitch,
        onCompleted: () {
          if (!mounted) return;
          setState(() => _isPlaying = false);
          if (_autoPlay && _currentPage < widget.book.pages.length - 1) {
            _goToPage(_currentPage + 1);
          }
        },
      );
      return;
    }

    final role = _selectedVoice.recordedRole!;
    setState(() => _isPlaying = true);
    final started = await widget.audioService.playRecording(
      widget.book.id,
      _currentPage,
      role,
      onCompleted: () {
        if (!mounted) return;
        setState(() => _isPlaying = false);
        if (_autoPlay && _currentPage < widget.book.pages.length - 1) {
          _goToPage(_currentPage + 1);
        }
      },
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

        return Scaffold(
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
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _selectedVoice.color,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _showVoiceCategoryPicker(s),
                            icon: Icon(_selectedVoice.icon, size: 18),
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _selectedVoice.localizedLabel(s),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down_rounded),
                              ],
                            ),
                          ),
                          const Spacer(),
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

                    // 본문 페이지 뷰 (그림 탭하면 다시 듣기)
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: pages.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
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
                                  Text(
                                    item.text,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 23,
                                      height: 1.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2E2A27),
                                    ),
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
            ],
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
