import 'dart:io';

import 'package:flutter/material.dart';

/// 동화 재생 중 사진 속 인물이 부드럽게 숨 쉬고 들썩이며 음성 파형 링이 퍼지는 오프라인 아바타 위젯
class AnimatedNarratorAvatar extends StatefulWidget {
  final String photoPath;
  final bool isPlaying;
  final Color accentColor;
  final String pageEmoji;
  final double size;

  const AnimatedNarratorAvatar({
    super.key,
    required this.photoPath,
    required this.isPlaying,
    required this.accentColor,
    required this.pageEmoji,
    this.size = 196,
  });

  @override
  State<AnimatedNarratorAvatar> createState() => _AnimatedNarratorAvatarState();
}

class _AnimatedNarratorAvatarState extends State<AnimatedNarratorAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _rippleAnim;
  late final Animation<double> _tiltAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnim = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _rippleAnim = Tween<double>(begin: 0.96, end: 1.18).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _tiltAnim = Tween<double>(begin: -0.02, end: 0.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.isPlaying) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedNarratorAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
      _controller.animateTo(0.0, duration: const Duration(milliseconds: 220));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size + 42,
      height: widget.size + 42,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final ringOpacity = widget.isPlaying
              ? (1.0 - _controller.value).clamp(0.12, 0.45)
              : 0.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              // 음성 재생 중 퍼지는 부드러운 파동 링
              if (widget.isPlaying)
                Transform.scale(
                  scale: _rippleAnim.value,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.accentColor.withOpacity(ringOpacity * 0.55),
                    ),
                  ),
                ),

              // 부드럽게 숨 쉬고 살짝 고개 기울이는 인물 사진
              Transform.rotate(
                angle: widget.isPlaying ? _tiltAnim.value : 0.0,
                child: Transform.scale(
                  scale: widget.isPlaying ? _scaleAnim.value : 1.0,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.isPlaying
                            ? widget.accentColor
                            : Colors.white,
                        width: widget.isPlaying ? 4.5 : 3.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.file(
                        File(widget.photoPath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.white,
                          alignment: Alignment.center,
                          child: Text(
                            widget.pageEmoji,
                            style: const TextStyle(fontSize: 96),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 오른쪽 위: 현재 페이지 동화 삽화 이모지 배지
              Positioned(
                top: 10,
                right: 12,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.pageEmoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
              ),

              // 오른쪽 아래: 말하는 중임을 알려주는 작은 파형 배지
              if (widget.isPlaying)
                Positioned(
                  bottom: 14,
                  right: 18,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: widget.accentColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
