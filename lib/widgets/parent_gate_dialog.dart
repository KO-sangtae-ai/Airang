import 'dart:async';

import 'package:flutter/material.dart';

/// 3세 이하 유아가 실수로 부모 모드에 들어가지 않도록 2.5초 길게 누르기 잠금을 제공합니다.
class ParentGateDialog extends StatefulWidget {
  const ParentGateDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const ParentGateDialog(),
    );
    return result ?? false;
  }

  @override
  State<ParentGateDialog> createState() => _ParentGateDialogState();
}

class _ParentGateDialogState extends State<ParentGateDialog> {
  static const _holdDurationMs = 2500;
  static const _tickMs = 50;

  Timer? _timer;
  int _elapsedMs = 0;

  double get _progress => (_elapsedMs / _holdDurationMs).clamp(0.0, 1.0);

  void _startHold() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: _tickMs), (timer) {
      setState(() {
        _elapsedMs += _tickMs;
      });
      if (_elapsedMs >= _holdDurationMs) {
        timer.cancel();
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      }
    });
  }

  void _cancelHold() {
    _timer?.cancel();
    if (mounted) {
      setState(() {
        _elapsedMs = 0;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: const Color(0xFFFFFBF5),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_rounded,
                size: 42,
                color: Color(0xFFFF7043),
              ),
              const SizedBox(height: 12),
              const Text(
                '엄마·아빠 전용 공간',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                '녹음 화면으로 들어가려면\n아래 버튼을 2.5초간 꾹 눌러주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTapDown: (_) => _startHold(),
                onTapUp: (_) => _cancelHold(),
                onTapCancel: _cancelHold,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _progress > 0
                        ? const Color(0xFFFFCCBC)
                        : const Color(0xFFFFE0B2),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 100,
                        height: 100,
                        child: CircularProgressIndicator(
                          value: _progress,
                          strokeWidth: 7,
                          backgroundColor: Colors.white60,
                          color: const Color(0xFFFF5722),
                        ),
                      ),
                      Text(
                        _progress > 0 ? '누르는 중...' : '꾹 누르기',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFFBF360C),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('닫기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
