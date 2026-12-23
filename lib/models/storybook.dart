import 'package:flutter/material.dart';

enum StoryLength {
  short,
  long;

  String get label => this == StoryLength.short ? '단편' : '장편';

  Color get color =>
      this == StoryLength.short ? const Color(0xFF43A047) : const Color(0xFF5E35B1);

  Color get lightColor =>
      this == StoryLength.short ? const Color(0xFFE8F5E9) : const Color(0xFFEDE7F6);

  static StoryLength fromKey(String? key) {
    return key == 'long' ? StoryLength.long : StoryLength.short;
  }
}

enum VoiceRole {
  mom,
  dad;

  String get label {
    switch (this) {
      case VoiceRole.mom:
        return '엄마';
      case VoiceRole.dad:
        return '아빠';
    }
  }

  String get fileKey => name;

  Color get color {
    switch (this) {
      case VoiceRole.mom:
        return const Color(0xFFE91E63);
      case VoiceRole.dad:
        return const Color(0xFF1E88E5);
    }
  }

  Color get lightColor {
    switch (this) {
      case VoiceRole.mom:
        return const Color(0xFFFCE4EC);
      case VoiceRole.dad:
        return const Color(0xFFE3F2FD);
    }
  }

  IconData get icon {
    switch (this) {
      case VoiceRole.mom:
        return Icons.face_3_rounded;
      case VoiceRole.dad:
        return Icons.face_rounded;
    }
  }
}

/// 동화 읽기 화면에서 선택할 수 있는 4가지 음성 모드
enum ReaderVoice {
  aiFemale,
  aiMale,
  mom,
  dad;

  String get label {
    switch (this) {
      case ReaderVoice.aiFemale:
        return 'AI 여자';
      case ReaderVoice.aiMale:
        return 'AI 남자';
      case ReaderVoice.mom:
        return '엄마';
      case ReaderVoice.dad:
        return '아빠';
    }
  }

  bool get isAi => this == ReaderVoice.aiFemale || this == ReaderVoice.aiMale;

  VoiceRole? get recordedRole {
    switch (this) {
      case ReaderVoice.mom:
        return VoiceRole.mom;
      case ReaderVoice.dad:
        return VoiceRole.dad;
      case ReaderVoice.aiFemale:
      case ReaderVoice.aiMale:
        return null;
    }
  }

  Color get color {
    switch (this) {
      case ReaderVoice.aiFemale:
        return const Color(0xFF8E24AA);
      case ReaderVoice.aiMale:
        return const Color(0xFF00897B);
      case ReaderVoice.mom:
        return const Color(0xFFE91E63);
      case ReaderVoice.dad:
        return const Color(0xFF1E88E5);
    }
  }

  IconData get icon {
    switch (this) {
      case ReaderVoice.aiFemale:
        return Icons.record_voice_over_rounded;
      case ReaderVoice.aiMale:
        return Icons.spatial_audio_off_rounded;
      case ReaderVoice.mom:
        return Icons.face_3_rounded;
      case ReaderVoice.dad:
        return Icons.face_rounded;
    }
  }
}

class StoryPage {
  final int index;
  final String text;
  final String illustrationEmoji;
  final Color backgroundColor;
  final Color accentColor;
  final String? imageAssetPath;

  const StoryPage({
    required this.index,
    required this.text,
    required this.illustrationEmoji,
    required this.backgroundColor,
    required this.accentColor,
    this.imageAssetPath,
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'text': text,
        'illustrationEmoji': illustrationEmoji,
        'backgroundColor': backgroundColor.value,
        'accentColor': accentColor.value,
        'imageAssetPath': imageAssetPath,
      };

  factory StoryPage.fromJson(Map<String, dynamic> json) => StoryPage(
        index: (json['index'] as num).toInt(),
        text: json['text'] as String,
        illustrationEmoji: (json['illustrationEmoji'] as String?) ?? '📖',
        backgroundColor: Color((json['backgroundColor'] as num).toInt()),
        accentColor: Color((json['accentColor'] as num).toInt()),
        imageAssetPath: json['imageAssetPath'] as String?,
      );
}

class StoryBook {
  final String id;
  final String title;
  final String subtitle;
  final String coverEmoji;
  final Color coverColor;
  final List<StoryPage> pages;
  final bool isCustom;
  final StoryLength length;

  const StoryBook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.coverEmoji,
    required this.coverColor,
    required this.pages,
    this.isCustom = false,
    this.length = StoryLength.short,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'coverEmoji': coverEmoji,
        'coverColor': coverColor.value,
        'pages': pages.map((p) => p.toJson()).toList(),
        'isCustom': isCustom,
        'length': length.name,
      };

  factory StoryBook.fromJson(Map<String, dynamic> json) => StoryBook(
        id: json['id'] as String,
        title: json['title'] as String,
        subtitle: (json['subtitle'] as String?) ?? '',
        coverEmoji: (json['coverEmoji'] as String?) ?? '📘',
        coverColor: Color((json['coverColor'] as num).toInt()),
        pages: (json['pages'] as List<dynamic>)
            .map((e) => StoryPage.fromJson(e as Map<String, dynamic>))
            .toList(),
        isCustom: (json['isCustom'] as bool?) ?? true,
        length: StoryLength.fromKey(json['length'] as String?),
      );
}
