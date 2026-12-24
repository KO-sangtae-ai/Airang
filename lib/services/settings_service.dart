import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../l10n/app_strings.dart';

/// 앱 UI 언어 설정 및 귀 보호 음량 제한을 기기에 저장하고 모든 화면에 알리는 서비스
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _fileName = 'settings.json';
  final ValueNotifier<AppLanguage> languageNotifier =
      ValueNotifier<AppLanguage>(AppLanguage.ko);
  final ValueNotifier<bool> earSafeNotifier = ValueNotifier<bool>(true);

  AppLanguage get currentLanguage => languageNotifier.value;
  bool get earSafeLimit => earSafeNotifier.value;
  double get maxOutputVolume => earSafeLimit ? 0.65 : 1.0;
  AppStrings get strings => AppStrings(currentLanguage);

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<void> _save() async {
    try {
      final file = await _getFile();
      await file.writeAsString(
        jsonEncode({
          'language': languageNotifier.value.code,
          'earSafeLimit': earSafeNotifier.value,
        }),
      );
    } catch (_) {}
  }

  Future<void> load() async {
    try {
      final file = await _getFile();
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      languageNotifier.value =
          AppLanguage.fromCode(decoded['language'] as String?);
      if (decoded['earSafeLimit'] is bool) {
        earSafeNotifier.value = decoded['earSafeLimit'] as bool;
      }
    } catch (_) {
      languageNotifier.value = AppLanguage.ko;
      earSafeNotifier.value = true;
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    languageNotifier.value = language;
    await _save();
  }

  Future<void> setEarSafeLimit(bool enabled) async {
    earSafeNotifier.value = enabled;
    await _save();
  }
}
