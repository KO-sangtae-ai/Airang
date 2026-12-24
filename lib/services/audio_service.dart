import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../models/storybook.dart';

/// 녹음, 로컬 파일 저장, 재생을 전담하는 오디오 서비스.
/// 저장 경로 규칙: {앱 문서 폴더}/recordings/{bookId}/page_{pageIndex}_{voiceRole}.(m4a|wav)
class AudioService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  StreamSubscription<PlayerState>? _playerStateSub;
  bool _isRecording = false;
  bool _isPlaying = false;

  bool get isRecording => _isRecording;
  bool get isPlaying => _isPlaying;

  Future<bool> ensureMicPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<String> getRecordingPath(
    String bookId,
    int pageIndex,
    VoiceRole role, {
    String ext = 'm4a',
  }) async {
    final baseDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${baseDir.path}/recordings/$bookId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return '${dir.path}/page_${pageIndex}_${role.fileKey}.$ext';
  }

  Future<String?> _findExistingPath(
    String bookId,
    int pageIndex,
    VoiceRole role,
  ) async {
    for (final ext in ['m4a', 'wav']) {
      final path = await getRecordingPath(bookId, pageIndex, role, ext: ext);
      final file = File(path);
      if (file.existsSync() && file.lengthSync() > 0) {
        return path;
      }
    }
    return null;
  }

  Future<bool> hasRecording(
    String bookId,
    int pageIndex,
    VoiceRole role,
  ) async {
    return (await _findExistingPath(bookId, pageIndex, role)) != null;
  }

  Future<int> countRecordings(
    String bookId,
    int totalPages,
    VoiceRole role,
  ) async {
    var count = 0;
    for (var i = 0; i < totalPages; i++) {
      if (await hasRecording(bookId, i, role)) {
        count++;
      }
    }
    return count;
  }

  Future<bool> startRecording(
    String bookId,
    int pageIndex,
    VoiceRole role,
  ) async {
    await stopPlayback();

    final allowed = await ensureMicPermission();
    if (!allowed) return false;

    final path = await getRecordingPath(bookId, pageIndex, role, ext: 'm4a');
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
      ),
      path: path,
    );
    _isRecording = true;
    return true;
  }

  Future<bool> startRecordingToPath(String path) async {
    await stopPlayback();
    final allowed = await ensureMicPermission();
    if (!allowed) return false;

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
      ),
      path: path,
    );
    _isRecording = true;
    return true;
  }

  Future<String?> stopRecording() async {
    if (!_isRecording) return null;
    final path = await _recorder.stop();
    _isRecording = false;
    return path;
  }

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume.clamp(0.0, 1.0));
  }

  Future<bool> playRecording(
    String bookId,
    int pageIndex,
    VoiceRole role, {
    double volume = 1.0,
    void Function()? onCompleted,
  }) async {
    final path = await _findExistingPath(bookId, pageIndex, role);
    if (path == null) return false;
    return playFilePath(path, volume: volume, onCompleted: onCompleted);
  }

  Future<bool> playFilePath(
    String path, {
    double volume = 1.0,
    void Function()? onCompleted,
  }) async {
    await stopPlayback();
    final file = File(path);
    if (!file.existsSync() || file.lengthSync() == 0) return false;

    await _player.setFilePath(path);
    await _player.setVolume(volume.clamp(0.0, 1.0));

    _playerStateSub?.cancel();
    _playerStateSub = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _isPlaying = false;
        onCompleted?.call();
      }
    });

    _isPlaying = true;
    await _player.play();
    return true;
  }

  Future<void> stopPlayback() async {
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    if (_player.playing || _isPlaying) {
      await _player.stop();
    }
    _isPlaying = false;
  }

  Future<void> deleteRecording(
    String bookId,
    int pageIndex,
    VoiceRole role,
  ) async {
    for (final ext in ['m4a', 'wav']) {
      final path = await getRecordingPath(bookId, pageIndex, role, ext: ext);
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<void> dispose() async {
    await _playerStateSub?.cancel();
    await _recorder.dispose();
    await _player.dispose();
  }
}
