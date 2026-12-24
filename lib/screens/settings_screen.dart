import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/narrator_photo_service.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, String> _photos = {};

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final loaded = await NarratorPhotoService.instance.loadAllPhotos();
    if (!mounted) return;
    setState(() => _photos = loaded);
  }

  Future<void> _pickPhoto(String key, String label) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      List<int>? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
      if (bytes == null || bytes.isEmpty) return;

      await NarratorPhotoService.instance.savePhoto(
        key,
        bytes,
        ext: file.extension ?? 'jpg',
      );
      await _loadPhotos();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label 사진을 등록했어요! 동화 읽을 때 함께 움직여요.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('사진 등록에 실패했어요: $e')),
      );
    }
  }

  Future<void> _removePhoto(String key, String label) async {
    await NarratorPhotoService.instance.deletePhoto(key);
    await _loadPhotos();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label 사진을 삭제했어요.')),
    );
  }

  Widget _buildPhotoTile(String key, String label, String subtitle, Color color) {
    final path = _photos[key];
    return Expanded(
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _pickPhoto(key, label),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withOpacity(0.12),
                    border: Border.all(color: color.withOpacity(0.45), width: 2),
                  ),
                  child: path != null
                      ? ClipOval(
                          child: Image.file(
                            File(path),
                            fit: BoxFit.cover,
                          ),
                        )
                      : Icon(Icons.add_a_photo_rounded, color: color, size: 26),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10, color: Colors.black54),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              if (path != null)
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _removePhoto(key, label),
                  child: const Text(
                    '삭제',
                    style: TextStyle(fontSize: 11, color: Colors.redAccent),
                  ),
                )
              else
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _pickPhoto(key, label),
                  child: const Text('등록', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        ),
      ),
    );
  }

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

              // 동화 읽어주는 인물 사진 등록 (오프라인 반응형 아바타)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '동화 읽어주는 사진 등록',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '사진을 등록하면 동화 재생 중 목소리 박자에 맞춰 사진이 부드럽게 움직이고 파동이 퍼져요. (기기 내부 오프라인 저장)',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildPhotoTile(
                    NarratorPhotoService.keyMom,
                    '엄마 사진',
                    '엄마 음성 시',
                    const Color(0xFFE91E63),
                  ),
                  const SizedBox(width: 8),
                  _buildPhotoTile(
                    NarratorPhotoService.keyDad,
                    '아빠 사진',
                    '아빠 음성 시',
                    const Color(0xFF1E88E5),
                  ),
                  const SizedBox(width: 8),
                  _buildPhotoTile(
                    NarratorPhotoService.keyFamily,
                    '가족 사진',
                    'AI·사투리 시',
                    const Color(0xFFFB8C00),
                  ),
                ],
              ),
              const SizedBox(height: 20),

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
