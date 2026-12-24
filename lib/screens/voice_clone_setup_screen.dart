import 'dart:async';

import 'package:flutter/material.dart';

import '../models/storybook.dart';
import '../services/audio_service.dart';
import '../services/voice_clone_service.dart';

/// 무료 오픈소스 AI 음성 복제용 10초 부모 목소리 샘플 & 서버 주소 설정 화면
class VoiceCloneSetupScreen extends StatefulWidget {
  final AudioService audioService;
  final VoiceCloneService voiceCloneService;

  const VoiceCloneSetupScreen({
    super.key,
    required this.audioService,
    required this.voiceCloneService,
  });

  @override
  State<VoiceCloneSetupScreen> createState() => _VoiceCloneSetupScreenState();
}

class _VoiceCloneSetupScreenState extends State<VoiceCloneSetupScreen> {
  final _urlController = TextEditingController();
  final _channelController = TextEditingController();
  bool _syncing = false;
  final Map<VoiceRole, bool> _hasSample = {};
  VoiceRole? _recordingRole;
  VoiceRole? _playingRole;
  int _recordSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final url = await widget.voiceCloneService.loadServerUrl();
    final channel = await widget.voiceCloneService.loadSyncChannel();
    final mom = await widget.voiceCloneService.hasSample(VoiceRole.mom);
    final dad = await widget.voiceCloneService.hasSample(VoiceRole.dad);
    if (!mounted) return;
    setState(() {
      _urlController.text = url;
      _channelController.text = channel;
      _hasSample[VoiceRole.mom] = mom;
      _hasSample[VoiceRole.dad] = dad;
    });
  }

  Future<void> _saveUrl() async {
    await widget.voiceCloneService.saveSyncChannel(_channelController.text);
    await widget.voiceCloneService.saveServerUrl(_urlController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI 음성 서버 설정이 저장됐어요.')),
    );
  }

  Future<void> _autoFetchUrl() async {
    setState(() => _syncing = true);
    await widget.voiceCloneService.saveSyncChannel(_channelController.text);
    final found = await widget.voiceCloneService.fetchLatestServerUrlFromSync();
    if (!mounted) return;
    setState(() => _syncing = false);
    if (found != null) {
      setState(() => _urlController.text = found);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('최신 Colab 주소를 자동으로 가져왔어요!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('최근 24시간 내 Colab 주소가 없어요. Colab 칸을 먼저 실행해 주세요.'),
        ),
      );
    }
  }

  Future<void> _toggleRecordSample(VoiceRole role) async {
    if (_recordingRole == role) {
      await widget.audioService.stopRecording();
      _timer?.cancel();
      setState(() => _recordingRole = null);
      await _loadState();
      return;
    }

    if (_recordingRole != null) {
      await widget.audioService.stopRecording();
      _timer?.cancel();
    }

    final path = await widget.voiceCloneService.getSamplePath(role);
    final started = await widget.audioService.startRecordingToPath(path);
    if (!mounted) return;
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('마이크 권한을 허용해 주세요.')),
      );
      return;
    }

    setState(() {
      _playingRole = null;
      _recordingRole = role;
      _recordSeconds = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _recordSeconds++);
      }
    });
  }

  Future<void> _togglePlaySample(VoiceRole role) async {
    if (_playingRole == role) {
      await widget.audioService.stopPlayback();
      setState(() => _playingRole = null);
      return;
    }

    final path = await widget.voiceCloneService.getSamplePath(role);
    setState(() => _playingRole = role);
    final started = await widget.audioService.playFilePath(
      path,
      onCompleted: () {
        if (mounted) setState(() => _playingRole = null);
      },
    );
    if (!started && mounted) {
      setState(() => _playingRole = null);
    }
  }

  Future<void> _deleteSample(VoiceRole role) async {
    if (_playingRole == role) {
      await widget.audioService.stopPlayback();
      setState(() => _playingRole = null);
    }
    await widget.voiceCloneService.deleteSample(role);
    await _loadState();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _urlController.dispose();
    _channelController.dispose();
    widget.audioService.stopRecording();
    widget.audioService.stopPlayback();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 목소리 샘플 (10초)'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            elevation: 0,
            color: const Color(0xFFFFF8E1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '10초 녹음 추천 문장',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '"안녕하세요. 오늘은 재미있는 동화책을 함께 읽어볼까요? '
                    '반짝반짝 별빛 아래서 따뜻하고 포근한 꿈을 꾸어요."',
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '조용한 곳에서 8~15초 정도 또렷하게 녹음할수록 AI 목소리가 자연스러워져요.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final role in VoiceRole.values) ...[
            _buildSampleCard(role),
            const SizedBox(height: 12),
          ],
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '무료 오픈소스 AI 서버 주소 (XTTS-v2)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '함께 드린 Colab 노트북이나 내 PC 서버를 켠 뒤 주소를 입력하세요.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      hintText: 'https://xxxxx.trycloudflare.com',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _channelController,
                    decoration: InputDecoration(
                      labelText: '자동 동기화 채널명 (Colab과 동일)',
                      hintText: VoiceCloneService.defaultSyncChannel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: _syncing ? null : _autoFetchUrl,
                        icon: _syncing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.sync_rounded),
                        label: const Text('최신 주소 자동 가져오기'),
                      ),
                      FilledButton.icon(
                        onPressed: _saveUrl,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('저장'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleCard(VoiceRole role) {
    final isRecording = _recordingRole == role;
    final isPlaying = _playingRole == role;
    final hasFile = _hasSample[role] ?? false;

    return Card(
      elevation: 0,
      color: role.lightColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(role.icon, size: 32, color: role.color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${role.label} 10초 샘플',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: role.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isRecording
                        ? '녹음 중... ${_recordSeconds}초 (권장 8~15초)'
                        : hasFile
                            ? '샘플 저장 완료'
                            : '아직 샘플이 없습니다',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: isRecording ? Colors.red : role.color,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _toggleRecordSample(role),
              icon: Icon(isRecording ? Icons.stop_rounded : Icons.mic_rounded),
              tooltip: isRecording ? '녹음 종료' : '10초 녹음',
            ),
            if (hasFile && !isRecording) ...[
              const SizedBox(width: 4),
              IconButton.filledTonal(
                onPressed: () => _togglePlaySample(role),
                icon: Icon(
                  isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
                tooltip: '미리 듣기',
              ),
              IconButton(
                onPressed: () => _deleteSample(role),
                icon: const Icon(Icons.delete_outline_rounded),
                tooltip: '삭제',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
