import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 엄마·아빠·가족(할머니·할아버지 등) 사진을 앱 내부 폴더에 로컬 저장·조회하는 서비스
class NarratorPhotoService {
  NarratorPhotoService._();
  static final NarratorPhotoService instance = NarratorPhotoService._();

  static const String keyMom = 'mom';
  static const String keyDad = 'dad';
  static const String keyFamily = 'family';

  static const List<String> allKeys = [keyMom, keyDad, keyFamily];

  Future<Directory> _getDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/narrator_photos');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String?> getPhotoPath(String key) async {
    final dir = await _getDir();
    for (final ext in ['jpg', 'jpeg', 'png', 'webp']) {
      final f = File('${dir.path}/$key.$ext');
      if (f.existsSync() && f.lengthSync() > 0) {
        return f.path;
      }
    }
    return null;
  }

  Future<Map<String, String>> loadAllPhotos() async {
    final result = <String, String>{};
    for (final key in allKeys) {
      final path = await getPhotoPath(key);
      if (path != null) {
        result[key] = path;
      }
    }
    return result;
  }

  Future<String> savePhoto(String key, List<int> bytes, {String ext = 'jpg'}) async {
    await deletePhoto(key);
    final dir = await _getDir();
    final safeExt = ext.toLowerCase().replaceAll('.', '');
    final finalExt =
        ['jpg', 'jpeg', 'png', 'webp'].contains(safeExt) ? safeExt : 'jpg';
    final file = File('${dir.path}/$key.$finalExt');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> deletePhoto(String key) async {
    final dir = await _getDir();
    for (final ext in ['jpg', 'jpeg', 'png', 'webp']) {
      final f = File('${dir.path}/$key.$ext');
      if (await f.exists()) {
        await f.delete();
      }
    }
  }
}
