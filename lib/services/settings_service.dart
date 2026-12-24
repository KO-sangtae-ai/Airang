import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../l10n/app_strings.dart';

/// 앱 UI 언어 설정을 기기에 저장하고 실시간으로 모든 화면에 알리는 서비스
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _fileName = 'settings.json';
  final ValueNotifier<AppLanguage> languageNotifier =
      ValueNotifier<AppLanguage>(AppLanguage.ko);

  AppLanguage get currentLanguage => languageNotifier.value;
  AppStrings get strings => AppStrings(currentLanguage);

  Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<void> load() async {
    try {
      final file = await _getFile();
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final lang = AppLanguage.fromCode(decoded['language'] as String?);
      languageNotifier.value = lang;
    } catch (_) {
      languageNotifier.value = AppLanguage.ko;
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    languageNotifier.value = language;
    try {
      final file = await _getFile();
      await file.writeAsString(jsonEncode({'language': language.code}));
    } catch (_) {}
  }
}
