import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import 'library_screen.dart';

/// 앱을 처음 실행할 때 사용법 GIF와 10자리 인증키 입력창을 함께 보여주는 화면
class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key});

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _keyController = TextEditingController();
  bool _obscure = true;
  bool _checking = false;
  String? _errorText;

  Future<void> _submit() async {
    final input = _keyController.text.trim();
    if (input.isEmpty) {
      setState(() => _errorText = '인증키 10자리를 입력해 주세요.');
      return;
    }

    setState(() {
      _checking = true;
      _errorText = null;
    });

    final valid = _authService.validateKey(input);
    if (!valid) {
      setState(() {
        _checking = false;
        _errorText = '인증키가 올바르지 않거나 유효 시간이 지났어요.';
      });
      return;
    }

    await _authService.markActivated();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LibraryScreen()),
    );
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 인증키 입력 영역 위 튜토리얼 GIF
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/tutorial.gif',
                        height: 300,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 10자리 인증키 입력 카드
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.vpn_key_rounded,
                            size: 44,
                            color: Color(0xFFFF7043),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '엄마아빠 동화 인증',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '관리자에게 받은 10자리 인증키를\n입력하면 앱을 사용할 수 있어요.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.black54),
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            controller: _keyController,
                            obscureText: _obscure,
                            maxLength: 10,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              labelText: '10자리 인증키',
                              hintText: '영문·숫자·특수문자 포함',
                              errorText: _errorText,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: '붙여넣기',
                                    icon: const Icon(Icons.paste_rounded, size: 20),
                                    onPressed: () async {
                                      final data =
                                          await Clipboard.getData('text/plain');
                                      if (data?.text != null) {
                                        _keyController.text = data!.text!.trim();
                                      }
                                    },
                                  ),
                                  IconButton(
                                    tooltip: _obscure ? '보기' : '숨기기',
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_rounded
                                          : Icons.visibility_off_rounded,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ],
                              ),
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton(
                              onPressed: _checking ? null : _submit,
                              child: const Text(
                                '인증하고 시작하기',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
