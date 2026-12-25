import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 서버 없이 10분마다 동일한 10자리 인증키(대문자·소문자·숫자·특수문자 포함)를
/// 생성·검증하고, 현재 기기의 인증 완료 상태를 로컬에 저장합니다.
class AuthService {
  static const int windowSeconds = 600; // 10분
  static const String _flagFileName = 'auth_activated.flag';

  /// 나만의 비밀 시드와 관리자 PIN (빌드 전에 원하시는 값으로 바꿔 사용하세요)
  static const String _masterSecret = '!!hgbr0501';
  static const String ownerPin = '!!hgbr0501';

  static const String _upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const String _lower = 'abcdefghijkmnopqrstuvwxyz';
  static const String _digits = '23456789';
  static const String _special = '!@#\$%&*?-';
  static const String _all = '$_upper$_lower$_digits$_special';

  Future<File> _getFlagFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_flagFileName');
  }

  Future<bool> isActivated() async {
    try {
      final file = await _getFlagFile();
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  Future<void> markActivated() async {
    final file = await _getFlagFile();
    await file.writeAsString(DateTime.now().toUtc().toIso8601String());
  }

  bool verifyOwnerPin(String input) => input.trim() == ownerPin;

  int currentWindowIndex([DateTime? now]) {
    final time = (now ?? DateTime.now()).toUtc();
    return (time.millisecondsSinceEpoch ~/ 1000) ~/ windowSeconds;
  }

  /// 다음 키 재생성까지 남은 초
  int secondsUntilNextRefresh([DateTime? now]) {
    final time = (now ?? DateTime.now()).toUtc();
    final epochSec = time.millisecondsSinceEpoch ~/ 1000;
    return windowSeconds - (epochSec % windowSeconds);
  }

  /// 현재 10분 구간의 10자리 인증키 (영문 대/소문자 + 숫자 + 특수문자 필수 포함)
  String getCurrentKey([DateTime? now]) {
    return _generateKeyForWindow(currentWindowIndex(now));
  }

  /// 입력한 키가 현재 10분 구간 또는 직전 10분 구간(이메일 전달 지연 배려)과 일치하는지 확인
  bool validateKey(String input, [DateTime? now]) {
    final cleaned = input.trim();
    if (cleaned == ownerPin) return true; //본인 관리자 PIN으로도 바로 잠금 해제
    if (cleaned.length != 10) return false;
    final win = currentWindowIndex(now);
    return cleaned == _generateKeyForWindow(win) ||
        cleaned == _generateKeyForWindow(win - 1);
  }

  /// 순수 Dart 32비트 시드 믹싱(xorshift + FNV-1a)으로 모든 기기에서 동일한 키 생성
  String _generateKeyForWindow(int windowIndex) {
    final bytes = utf8.encode('$_masterSecret:$windowIndex');
    var state = 0x811c9dc5;
    for (final b in bytes) {
      state ^= b;
      state = (state * 0x01000193) & 0xFFFFFFFF;
    }
    if (state == 0) state = 0x9E3779B9;

    int nextInt(int max) {
      state ^= (state << 13) & 0xFFFFFFFF;
      state ^= (state >> 17) & 0xFFFFFFFF;
      state ^= (state << 5) & 0xFFFFFFFF;
      state &= 0xFFFFFFFF;
      return state % max;
    }

    // 추가 워밍업
    for (var i = 0; i < 8; i++) {
      nextInt(1000);
    }

    final chars = <String>[
      _upper[nextInt(_upper.length)],
      _lower[nextInt(_lower.length)],
      _digits[nextInt(_digits.length)],
      _special[nextInt(_special.length)],
    ];

    while (chars.length < 10) {
      chars.add(_all[nextInt(_all.length)]);
    }

    // 결정적 셔플 (Fisher-Yates)
    for (var i = chars.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }

    return chars.join();
  }
}
