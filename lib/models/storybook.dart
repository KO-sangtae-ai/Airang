import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/dialect_service.dart';

enum StoryLength {
  short,
  long;

  String get label {
    switch (this) {
      case StoryLength.short:
        return '단편';
      case StoryLength.long:
        return '장편';
    }
  }

  String get fullLabel {
    switch (this) {
      case StoryLength.short:
        return '단편 (짧은 동화)';
      case StoryLength.long:
        return '장편 (최대 20쪽)';
    }
  }

  Color get badgeColor {
    switch (this) {
      case StoryLength.short:
        return const Color(0xFF43A047);
      case StoryLength.long:
        return const Color(0xFF5E35B1);
    }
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

/// 동화 읽기 화면에서 카테고리로 선택할 수 있는 음성 목록
enum ReaderVoice {
  mom,
  dad,
  aiFemale,
  aiMale,
  dialectGyeongsang,
  dialectJeolla,
  dialectChungcheong,
  dialectGangwon,
  dialectJeju;

  String localizedLabel(AppStrings s) {
    switch (this) {
      case ReaderVoice.mom:
        return s.mom;
      case ReaderVoice.dad:
        return s.dad;
      case ReaderVoice.aiFemale:
        return s.aiFemale;
      case ReaderVoice.aiMale:
        return s.aiMale;
      case ReaderVoice.dialectGyeongsang:
        return s.dialectGyeongsang;
      case ReaderVoice.dialectJeolla:
        return s.dialectJeolla;
      case ReaderVoice.dialectChungcheong:
        return s.dialectChungcheong;
      case ReaderVoice.dialectGangwon:
        return s.dialectGangwon;
      case ReaderVoice.dialectJeju:
        return s.dialectJeju;
    }
  }

  bool get isRecorded => this == ReaderVoice.mom || this == ReaderVoice.dad;

  bool get isAi => !isRecorded;

  KoreanDialect? get dialect {
    switch (this) {
      case ReaderVoice.dialectGyeongsang:
        return KoreanDialect.gyeongsang;
      case ReaderVoice.dialectJeolla:
        return KoreanDialect.jeolla;
      case ReaderVoice.dialectChungcheong:
        return KoreanDialect.chungcheong;
      case ReaderVoice.dialectGangwon:
        return KoreanDialect.gangwon;
      case ReaderVoice.dialectJeju:
        return KoreanDialect.jeju;
      default:
        return null;
    }
  }

  VoiceRole? get recordedRole {
    switch (this) {
      case ReaderVoice.mom:
        return VoiceRole.mom;
      case ReaderVoice.dad:
        return VoiceRole.dad;
      default:
        return null;
    }
  }

  Color get color {
    switch (this) {
      case ReaderVoice.mom:
        return const Color(0xFFE91E63);
      case ReaderVoice.dad:
        return const Color(0xFF1E88E5);
      case ReaderVoice.aiFemale:
        return const Color(0xFF8E24AA);
      case ReaderVoice.aiMale:
        return const Color(0xFF00897B);
      case ReaderVoice.dialectGyeongsang:
        return const Color(0xFFD84315);
      case ReaderVoice.dialectJeolla:
        return const Color(0xFF2E7D32);
      case ReaderVoice.dialectChungcheong:
        return const Color(0xFFEF6C00);
      case ReaderVoice.dialectGangwon:
        return const Color(0xFF0277BD);
      case ReaderVoice.dialectJeju:
        return const Color(0xFFF57F17);
    }
  }

  IconData get icon {
    switch (this) {
      case ReaderVoice.mom:
        return Icons.face_3_rounded;
      case ReaderVoice.dad:
        return Icons.face_rounded;
      case ReaderVoice.aiFemale:
        return Icons.record_voice_over_rounded;
      case ReaderVoice.aiMale:
        return Icons.spatial_audio_off_rounded;
      default:
        return Icons.map_rounded;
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
  final StoryLength? _lengthOverride;

  const StoryBook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.coverEmoji,
    required this.coverColor,
    required this.pages,
    this.isCustom = false,
    StoryLength? length,
  }) : _lengthOverride = length;

  StoryLength get length =>
      _lengthOverride ??
      (pages.length > 7 ? StoryLength.long : StoryLength.short);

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

  factory StoryBook.fromJson(Map<String, dynamic> json) {
    final pages = (json['pages'] as List<dynamic>)
        .map((e) => StoryPage.fromJson(e as Map<String, dynamic>))
        .toList();
    final lengthName = json['length'] as String?;
    StoryLength? parsedLength;
    if (lengthName == StoryLength.long.name) {
      parsedLength = StoryLength.long;
    } else if (lengthName == StoryLength.short.name) {
      parsedLength = StoryLength.short;
    }
    return StoryBook(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: (json['subtitle'] as String?) ?? '',
      coverEmoji: (json['coverEmoji'] as String?) ?? '📘',
      coverColor: Color((json['coverColor'] as num).toInt()),
      pages: pages,
      isCustom: (json['isCustom'] as bool?) ?? true,
      length: parsedLength,
    );
  }
}
