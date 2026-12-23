import 'package:flutter/material.dart';

import '../models/storybook.dart';

const List<StoryBook> sampleBooks = [
  StoryBook(
    id: 'bear_sleep',
    title: '아기 곰의 코 자는 시간',
    subtitle: '잠자리 동화 · 4쪽',
    coverEmoji: '🧸',
    coverColor: Color(0xFFFFE0B2),
    pages: [
      StoryPage(
        index: 0,
        text: '해가 쏙 들어가고, 반짝반짝 달님이 떴어요.\n아기 곰이 하품을 크게 해요. 아~암!',
        illustrationEmoji: '🌙',
        backgroundColor: Color(0xFFEDE7F6),
        accentColor: Color(0xFF7E57C2),
      ),
      StoryPage(
        index: 1,
        text: '보들보들 이불을 폭 덮고,\n사랑하는 인형 친구를 꼭 안아 주었어요.',
        illustrationEmoji: '🧸',
        backgroundColor: Color(0xFFFFF3E0),
        accentColor: Color(0xFFFB8C00),
      ),
      StoryPage(
        index: 2,
        text: '창밖에서 별님들이 속삭여요.\n"아기 곰아, 오늘 하루도 참 잘했어."',
        illustrationEmoji: '✨',
        backgroundColor: Color(0xFFE3F2FD),
        accentColor: Color(0xFF1E88E5),
      ),
      StoryPage(
        index: 3,
        text: '새근새근, 쿨쿨.\n아기 곰이 예쁜 꿈나라로 떠났답니다. 잘 자요!',
        illustrationEmoji: '😴',
        backgroundColor: Color(0xFFE8F5E9),
        accentColor: Color(0xFF43A047),
      ),
    ],
  ),
  StoryBook(
    id: 'puppy_walk',
    title: '멍멍이의 햇살 산책',
    subtitle: '놀이 동화 · 4쪽',
    coverEmoji: '🐶',
    coverColor: Color(0xFFC8E6C9),
    pages: [
      StoryPage(
        index: 0,
        text: '아침 햇살이 쨍! 반가워요.\n아기 멍멍이가 꼬리를 살랑살랑 흔들어요.',
        illustrationEmoji: '🐶',
        backgroundColor: Color(0xFFFFFDE7),
        accentColor: Color(0xFFFBC02D),
      ),
      StoryPage(
        index: 1,
        text: '아장아장 풀밭을 걸어가니,\n노란 나비가 팔랑팔랑 날아와요.',
        illustrationEmoji: '🦋',
        backgroundColor: Color(0xFFE8F5E9),
        accentColor: Color(0xFF43A047),
      ),
      StoryPage(
        index: 2,
        text: '빨간 꽃도 킁킁, 파란 꽃도 킁킁.\n향긋한 꽃내음에 기분이 좋아졌어요!',
        illustrationEmoji: '🌸',
        backgroundColor: Color(0xFFFCE4EC),
        accentColor: Color(0xFFE91E63),
      ),
      StoryPage(
        index: 3,
        text: '집에 돌아와 물 한 모금 꿀꺽!\n엄마 아빠 품에서 폭 쉬어요. 참 재미있었죠?',
        illustrationEmoji: '🏡',
        backgroundColor: Color(0xFFE0F7FA),
        accentColor: Color(0xFF00ACC1),
      ),
    ],
  ),
];
