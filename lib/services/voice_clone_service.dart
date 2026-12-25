import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../models/storybook.dart';
import 'audio_service.dart';

/// 무료 오픈소스 음성 복제 서버(XTTS-v2 등)와 통신해
/// 부모의 약 10초 샘플 음성으로 동화책 페이지별 음성을 생성합니다.
/// 무료 ntfy.sh 채널을 통해 Colab의 최신 서버 주소를 자동으로 가져옵니다.
class VoiceCloneService {
  static const _configFileName = 'clone_server_url.txt';
  static const _channelFileName = 'clone_sync_channel.txt';
  static const defaultSyncChannel = 'airang-tts-ko-2026-sync-!hgbr0501';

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

  Future<File> _getChannelFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_channelFileName');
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

  Future<String> loadSyncChannel() async {
    try {
      final file = await _getChannelFile();
      if (!await file.exists()) return defaultSyncChannel;
      final value = (await file.readAsString()).trim();
      return value.isEmpty ? defaultSyncChannel : value;
    } catch (_) {
      return defaultSyncChannel;
    }
  }

  Future<void> saveSyncChannel(String channel) async {
    final cleaned = channel
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final file = await _getChannelFile();
    await file.writeAsString(
      cleaned.isEmpty ? defaultSyncChannel : cleaned,
    );
  }

  /// 지인(일반 사용자)에게 노출되는 서버 오류를 친절한 안내 문구로 바꿉니다.
  static String friendlyErrorMessage(Object error) {
    final msg = error.toString();
    if (msg.contains('1033') ||
        msg.contains('(530)') ||
        msg.contains('(502)') ||
        msg.contains('Failed host lookup') ||
        msg.contains('SocketException') ||
        msg.contains('Connection refused') ||
        msg.contains('TimeoutException')) {
      return '지금은 AI 음성 서버가 쉬고 있어요. 기본 AI 음성(8개국어·사투리)이나 엄마·아빠 직접 녹음을 이용해 주세요.';
    }
    if (msg.contains('샘플을 녹음해 주세요')) {
      return msg.replaceFirst('Bad state: ', '');
    }
    return 'AI 음성을 만들지 못했어요. 잠시 후 다시 시도하거나 직접 녹음을 이용해 주세요.';
  }

  /// 현재 Colab 서버가 켜져 있는지(/health) 확인합니다. 끊겨 있으면 자동 동기화 채널에서 한 번 더 찾아봅니다.
  Future<bool> checkServerOnline() async {
    var url = await loadServerUrl();
    if (url.isNotEmpty && await _pingHealth(url)) {
      return true;
    }
    final refreshed = await fetchLatestServerUrlFromSync();
    if (refreshed != null && refreshed.isNotEmpty) {
      return _pingHealth(refreshed);
    }
    return false;
  }

  Future<bool> _pingHealth(String serverUrl) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.parse('$serverUrl/health');
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// 무료 ntfy.sh 채널에서 Colab이 자동 업로드한 가장 최근 서버 주소를 읽어와 저장합니다.
  Future<String?> fetchLatestServerUrlFromSync() async {
    final channel = await loadSyncChannel();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.parse('https://ntfy.sh/$channel/json?poll=1&since=24h');
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;

      final body = await utf8.decoder.bind(res).join();
      final lines = body
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final urlPattern = RegExp(r'https://[a-zA-Z0-9.-]+(?:trycloudflare\.com|pinggy\.(?:net|link|io))');
      for (final line in lines.reversed) {
        try {
          final obj = jsonDecode(line) as Map<String, dynamic>;
          final message = (obj['message'] ?? '').toString().trim();
          final m = urlPattern.firstMatch(message);
          if (m != null) {
            final foundUrl = m.group(0)!;
            await saveServerUrl(foundUrl);
            return foundUrl;
          }
        } catch (_) {}
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// 한 페이지 텍스트를 부모 샘플 음성으로 합성해 로컬에 저장합니다.
  /// 기존 주소가 만료(530/502/연결 실패)되면 ntfy 자동 동기화 채널에서 새 주소를 받아 1회 재시도합니다.
  Future<void> clonePage({
    required AudioService audioService,
    required String bookId,
    required int pageIndex,
    required String text,
    required VoiceRole role,
  }) async {
    var serverUrl = await loadServerUrl();
    if (serverUrl.isEmpty) {
      serverUrl = (await fetchLatestServerUrlFromSync()) ?? '';
    }
    if (serverUrl.isEmpty) {
      throw StateError(
        'Colab 서버 주소를 찾지 못했어요. Colab 실행 칸이 켜져 있는지 확인해 주세요.',
      );
    }

    final samplePath = await getSamplePath(role);
    final sampleFile = File(samplePath);
    if (!sampleFile.existsSync()) {
      throw StateError('먼저 ${role.label}의 10초 음성 샘플을 녹음해 주세요.');
    }

    try {
      await _sendCloneRequest(
        serverUrl: serverUrl,
        sampleFile: sampleFile,
        audioService: audioService,
        bookId: bookId,
        pageIndex: pageIndex,
        text: text,
        role: role,
      );
    } on HttpException catch (e) {
      final isDeadTunnel = e.message.contains('(530)') ||
          e.message.contains('(502)') ||
          e.message.contains('(404)');
      if (!isDeadTunnel) rethrow;
      final refreshed = await fetchLatestServerUrlFromSync();
      if (refreshed == null || refreshed == serverUrl) rethrow;
      await _sendCloneRequest(
        serverUrl: refreshed,
        sampleFile: sampleFile,
        audioService: audioService,
        bookId: bookId,
        pageIndex: pageIndex,
        text: text,
        role: role,
      );
    } on SocketException {
      final refreshed = await fetchLatestServerUrlFromSync();
      if (refreshed == null || refreshed == serverUrl) rethrow;
      await _sendCloneRequest(
        serverUrl: refreshed,
        sampleFile: sampleFile,
        audioService: audioService,
        bookId: bookId,
        pageIndex: pageIndex,
        text: text,
        role: role,
      );
    }
  }

  Future<void> _sendCloneRequest({
    required String serverUrl,
    required File sampleFile,
    required AudioService audioService,
    required String bookId,
    required int pageIndex,
    required String text,
    required VoiceRole role,
  }) async {
    final uri = Uri.parse('$serverUrl/clone-tts');
    final boundary =
        '----StoryBookBoundary${DateTime.now().millisecondsSinceEpoch}';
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

      final response =
          await request.close().timeout(const Duration(seconds: 120));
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
