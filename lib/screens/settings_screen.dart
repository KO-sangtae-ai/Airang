import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: SettingsService.instance.languageNotifier,
      builder: (context, selectedLang, _) {
        final s = AppStrings(selectedLang);

        return Scaffold(
          appBar: AppBar(
            title: Text(s.settings),
            backgroundColor: Colors.transparent,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // 귀 보호 최대 음량 제한 설정
              ValueListenableBuilder<bool>(
                valueListenable: SettingsService.instance.earSafeNotifier,
                builder: (context, earSafe, _) {
                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: SwitchListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      secondary: const Icon(
                        Icons.hearing_rounded,
                        color: Color(0xFF43A047),
                      ),
                      title: const Text(
                        '귀 보호 최대 음량 제한 (65%)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        '아기가 실수로 볼륨을 크게 올려도 동화·배경음 소리를 부드럽게 제한해요.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: earSafe,
                      onChanged: (val) =>
                          SettingsService.instance.setEarSafeLimit(val),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.languageSettingTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.languageSettingDesc,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              for (final lang in AppLanguage.values) ...[
                Card(
                  elevation: 0,
                  color: lang == selectedLang
                      ? const Color(0xFFFFE0B2)
                      : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    leading: Text(
                      lang.flag,
                      style: const TextStyle(fontSize: 26),
                    ),
                    title: Text(
                      lang.nativeName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: lang == selectedLang
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: lang == selectedLang
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFFFF5722),
                          )
                        : null,
                    onTap: () async {
                      await SettingsService.instance.setLanguage(lang);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(AppStrings(lang).languageSaved),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}
