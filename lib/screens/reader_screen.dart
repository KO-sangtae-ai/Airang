import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/storybook.dart';
import '../services/audio_service.dart';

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
  int _currentPage = 0;
  VoiceRole _selectedRole = VoiceRole.mom;
  bool _autoPlay = true;
  bool _bedtimeDim = false;
  bool _isPlaying = false;
  bool _hasCurrentAudio = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WakelockPlus.enable();
    _prepareAndPlayPage();
  }

  Future<void> _prepareAndPlayPage() async {
    final hasAudio = await widget.audioService.hasRecording(
      widget.book.id,
      _currentPage,
      _selectedRole,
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
    setState(() => _isPlaying = true);
    final started = await widget.audioService.playRecording(
      widget.book.id,
      _currentPage,
      _selectedRole,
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
    await widget.audioService.stopPlayback();
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _switchVoice(VoiceRole role) async {
    if (_selectedRole == role) {
      await _playCurrentPage();
      return;
    }
    await widget.audioService.stopPlayback();
    setState(() => _selectedRole = role);
    await _prepareAndPlayPage();
  }

  @override
  void dispose() {
    widget.audioService.stopPlayback();
    WakelockPlus.disable();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.book.pages;
    final page = pages[_currentPage];

    return Scaffold(
      backgroundColor: page.backgroundColor,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // 상단 컨트롤 바
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 10),
                      // 엄마 / 아빠 목소리 전환
                      _VoiceToggleChip(
                        role: VoiceRole.mom,
                        selected: _selectedRole == VoiceRole.mom,
                        onTap: () => _switchVoice(VoiceRole.mom),
                      ),
                      const SizedBox(width: 8),
                      _VoiceToggleChip(
                        role: VoiceRole.dad,
                        selected: _selectedRole == VoiceRole.dad,
                        onTap: () => _switchVoice(VoiceRole.dad),
                      ),
                      const Spacer(),
                      // 자동 넘김 토글
                      IconButton.filledTonal(
                        tooltip: '자동 넘김',
                        isSelected: _autoPlay,
                        onPressed: () => setState(() => _autoPlay = !_autoPlay),
                        icon: Icon(
                          _autoPlay
                              ? Icons.autorenew_rounded
                              : Icons.pause_circle_outline_rounded,
                        ),
                      ),
                      const SizedBox(width: 6),
                      // 잠자리 화면 어둡게 토글
                      IconButton.filledTonal(
                        tooltip: '잠자리 어둡게',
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
                                  color: Colors.white.withOpacity( 0.72),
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
                                    color: Colors.white.withOpacity( 0.8),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '아직 ${_selectedRole.label} 목소리가 없어요. 부모 녹음에서 추가해 주세요.',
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

          // 잠자리 모드 어둡게 오버레이 (터치하면 다시 밝아짐)
          if (_bedtimeDim)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _bedtimeDim = false),
                child: Container(
                  color: Colors.black.withOpacity( 0.72),
                  alignment: Alignment.center,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bedtime_rounded, color: Colors.white54, size: 48),
                      SizedBox(height: 12),
                      Text(
                        '화면이 어둡게 재생 중이에요\n터치하면 밝아집니다',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VoiceToggleChip extends StatelessWidget {
  final VoiceRole role;
  final bool selected;
  final VoidCallback onTap;

  const _VoiceToggleChip({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      avatar: Icon(
        role.icon,
        size: 18,
        color: selected ? Colors.white : role.color,
      ),
      label: Text(role.label),
      selectedColor: role.color,
      backgroundColor: Colors.white.withOpacity( 0.85),
      labelStyle: TextStyle(
        color: selected ? Colors.white : role.color,
        fontWeight: FontWeight.bold,
      ),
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
