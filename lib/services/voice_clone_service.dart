import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../models/storybook.dart';
import 'audio_service.dart';

class VoiceCloneService {
  static const _configFileName = 'clone_server_url.txt';

  Future<String> getSamplePath(VoiceRole role) async {
    final dir = await getApplicationDocumentsDirectory();
    final sampleDir = Directory('${dir.path}/voice_samples');
    if (!await sampleDir.exists()) {
      await sampleDir.create(recursive: true);
    }
    return '${sampleDir.path}/sample_${role.fileKey}.m4a';
  }

  Future<bool> hasSample(VoiceRole role) async {
    final path = await getSamplePath(role);
    final file = File(path);
    return file.existsSync() && file.lengthSync() > 0;
  }

  Future<void> deleteSample(VoiceRole role) async {
    final path = await getSamplePath(role);
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<File> _getConfigFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_configFileName');
  }

  Future<String> loadServerUrl() async {
    try {
      final file = await _getConfigFile();
      if (!await file.exists()) return '';
      return (await file.readAsString()).trim();
    } catch (_) {
      return '';
    }
  }

  Future<void> saveServerUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    final file = await _getConfigFile();
    await file.writeAsString(normalized);
  }

  Future<void> clonePage({
    required AudioService audioService,
    required String bookId,
    required int pageIndex,
    required String text,
    required VoiceRole role,
  }) async {
    final serverUrl = await loadServerUrl();
    if (serverUrl.isEmpty) {
      throw StateError('먼저 AI 목소리 샘플 화면에서 서버 주소를 입력해 주세요.');
    }

    final samplePath = await getSamplePath(role);
    final sampleFile = File(samplePath);
    if (!sampleFile.existsSync()) {
      throw StateError('먼저 ${role.label}의 10초 음성 샘플을 녹음해 주세요.');
    }

    final uri = Uri.parse('$serverUrl/clone-tts');
    final boundary = '----StoryBookBoundary${DateTime.now().millisecondsSinceEpoch}';
    final sampleBytes = await sampleFile.readAsBytes();

    final bodyBuilder = BytesBuilder();
    void addField(String name, String value) {
      bodyBuilder.add(utf8.encode(
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="$name"\r\n\r\n'
        '$value\r\n',
      ));
    }

    addField('text', text.replaceAll('\n', ' '));
    addField('language', 'ko');

    bodyBuilder.add(utf8.encode(
      '--$boundary\r\n'
      'Content-Disposition: form-data; name="reference_audio"; filename="sample.m4a"\r\n'
      'Content-Type: audio/mp4\r\n\r\n',
    ));
    bodyBuilder.add(sampleBytes);
    bodyBuilder.add(utf8.encode('\r\n--$boundary--\r\n'));

    final payload = bodyBuilder.toBytes();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);

    try {
      final request = await client.postUrl(uri);
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );
      request.contentLength = payload.length;
      request.add(payload);

      final response = await request.close().timeout(const Duration(seconds: 120));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errText = await utf8.decoder.bind(response).join();
        throw HttpException('서버 오류 (${response.statusCode}): $errText');
      }

      final audioBytes = <int>[];
      await for (final chunk in response) {
        audioBytes.addAll(chunk);
      }

      if (audioBytes.isEmpty) {
        throw const HttpException('서버에서 빈 음성 파일을 반환했습니다.');
      }

      final contentType =
          (response.headers.contentType?.mimeType ?? '').toLowerCase();
      final ext = contentType.contains('wav') ? 'wav' : 'm4a';

      await audioService.deleteRecording(bookId, pageIndex, role);
      final outPath = await audioService.getRecordingPath(
        bookId,
        pageIndex,
        role,
        ext: ext,
      );
      await File(outPath).writeAsBytes(audioBytes, flush: true);
    } finally {
      client.close(force: true);
    }
  }
}
