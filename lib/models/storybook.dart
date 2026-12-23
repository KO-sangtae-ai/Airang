import 'package:flutter/material.dart';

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
}

class StoryBook {
  final String id;
  final String title;
  final String subtitle;
  final String coverEmoji;
  final Color coverColor;
  final List<StoryPage> pages;

  const StoryBook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.coverEmoji,
    required this.coverColor,
    required this.pages,
  });
}
