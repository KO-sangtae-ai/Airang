import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';

/// 관리자 전용: PIN 확인 후 현재 10분마다 갱신되는 10자리 인증키 조회 및 복사
class OwnerKeyScreen extends StatefulWidget {
  const OwnerKeyScreen({super.key});

  @override
  State<OwnerKeyScreen> createState() => _OwnerKeyScreenState();
}

class _OwnerKeyScreenState extends State<OwnerKeyScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _pinController = TextEditingController();

  bool _unlocked = false;
  String? _pinError;
  Timer? _timer;
  String _currentKey = '';
  int _remainingSeconds = 0;

  void _checkPin() {
    if (_authService.verifyOwnerPin(_pinController.text)) {
      setState(() {
        _unlocked = true;
        _pinError = null;
      });
      _refreshKey();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _refreshKey();
      });
    } else {
      setState(() => _pinError = '관리자 PIN이 일치하지 않습니다.');
    }
  }

  void _refreshKey() {
    if (!mounted) return;
    setState(() {
      _currentKey = _authService.getCurrentKey();
      _remainingSeconds = _authService.secondsUntilNextRefresh();
    });
  }

  String _formatRemaining(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _copyKey() async {
    await Clipboard.setData(ClipboardData(text: _currentKey));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('인증키가 복사됐어요! 메일이나 카톡으로 보내세요.'),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('관리자 인증키 조회'),
        backgroundColor: Colors.transparent,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: _unlocked ? _buildKeyView() : _buildPinView(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.admin_panel_settings_rounded,
          size: 48,
          color: Color(0xFFFF7043),
        ),
        const SizedBox(height: 12),
        const Text(
          '나만 볼 수 있는 메뉴',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          '관리자 PIN을 입력해 주세요.',
          style: TextStyle(fontSize: 13, color: Colors.black54),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: '관리자 PIN',
            errorText: _pinError,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onSubmitted: (_) => _checkPin(),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: _checkPin,
            child: const Text('확인'),
          ),
        ),
      ],
    );
  }

  Widget _buildKeyView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          '현재 발급된 10자리 인증키',
          style: TextStyle(fontSize: 15, color: Colors.black54),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(16),
          ),
          child: SelectableText(
            _currentKey,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              letterSpacing: 3,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
              color: Color(0xFFBF360C),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.timer_outlined, size: 16, color: Colors.black54),
            const SizedBox(width: 4),
            Text(
              '다음 재생성까지 ${_formatRemaining(_remainingSeconds)}',
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: _copyKey,
            icon: const Icon(Icons.copy_rounded),
            label: const Text('인증키 복사'),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '10분마다 자동 변경되며, 발송 직후 지연 시간을 고려해\n직전 10분 키도 잠시 동안 함께 인정됩니다.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.black45),
        ),
      ],
    );
  }
}
