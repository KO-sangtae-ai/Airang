class MatchedIllustration {
  final String emoji;
  final String label;
  final String category;

  const MatchedIllustration({
    required this.emoji,
    required this.label,
    required this.category,
  });
}

class _KeywordRule {
  final List<String> keywords;
  final MatchedIllustration illustration;

  const _KeywordRule(this.keywords, this.illustration);
}

/// PDF·TXT·붙여넣기 본문에서 키워드를 찾아 페이지에 어울리는 삽화(이모지)를 자동 매칭합니다.
class IllustrationMatcher {
  static const List<_KeywordRule> _rules = [
    // 동물 (동화 주인공 우선 매칭)
    _KeywordRule(['토끼', '깡충'], MatchedIllustration(emoji: '🐰', label: '토끼', category: '동물')),
    _KeywordRule(['거북이', '거북', '자라'], MatchedIllustration(emoji: '🐢', label: '거북이', category: '동물')),
    _KeywordRule(['곰돌이', '아기 곰', '엄마 곰', '곰'], MatchedIllustration(emoji: '🐻', label: '곰', category: '동물')),
    _KeywordRule(['강아지', '멍멍', '개'], MatchedIllustration(emoji: '🐶', label: '강아지', category: '동물')),
    _KeywordRule(['고양이', '야옹'], MatchedIllustration(emoji: '🐱', label: '고양이', category: '동물')),
    _KeywordRule(['호랑이', '범', '어흥'], MatchedIllustration(emoji: '🐯', label: '호랑이', category: '동물')),
    _KeywordRule(['늑대', '이리'], MatchedIllustration(emoji: '🐺', label: '늑대', category: '동물')),
    _KeywordRule(['구미호'], MatchedIllustration(emoji: '🦊', label: '구미호', category: '동물')),
    _KeywordRule(['여우'], MatchedIllustration(emoji: '🦊', label: '여우', category: '동물')),
    _KeywordRule(['제비', '까치'], MatchedIllustration(emoji: '🐦‍⬛', label: '까치', category: '동물')),
    _KeywordRule(['참새', '새'], MatchedIllustration(emoji: '🐦', label: '참새', category: '동물')),
    _KeywordRule(['닭', '꼬끼오', '병아리'], MatchedIllustration(emoji: '🐔', label: '닭', category: '동물')),
    _KeywordRule(['오리'], MatchedIllustration(emoji: '🦆', label: '오리', category: '동물')),
    _KeywordRule(['거위'], MatchedIllustration(emoji: '🪿', label: '거위', category: '동물')),
    _KeywordRule(['염소'], MatchedIllustration(emoji: '🐐', label: '염소', category: '동물')),
    _KeywordRule(['소', '황소', '송아지'], MatchedIllustration(emoji: '🐮', label: '소', category: '동물')),
    _KeywordRule(['말', '망아지'], MatchedIllustration(emoji: '🐴', label: '말', category: '동물')),
    _KeywordRule(['쥐', '생쥐'], MatchedIllustration(emoji: '🐭', label: '쥐', category: '동물')),
    _KeywordRule(['물고기', '잉어', '금붕어'], MatchedIllustration(emoji: '🐠', label: '물고기', category: '동물')),
    _KeywordRule(['나비'], MatchedIllustration(emoji: '🦋', label: '나비', category: '동물')),
    _KeywordRule(['돼지', '멧돼지'], MatchedIllustration(emoji: '🐷', label: '돼지', category: '동물')),
    _KeywordRule(['사자'], MatchedIllustration(emoji: '🦁', label: '사자', category: '동물')),
    _KeywordRule(['코끼리'], MatchedIllustration(emoji: '🐘', label: '코끼리', category: '동물')),
    _KeywordRule(['원숭이'], MatchedIllustration(emoji: '🐵', label: '원숭이', category: '동물')),
    _KeywordRule(['용', '이무기'], MatchedIllustration(emoji: '🐉', label: '용', category: '동물')),

    // 인물
    _KeywordRule(['도깨비', '방망이'], MatchedIllustration(emoji: '👹', label: '도깨비', category: '인물')),
    _KeywordRule(['귀신', '유령'], MatchedIllustration(emoji: '👻', label: '귀신', category: '인물')),
    _KeywordRule(['혹부리'], MatchedIllustration(emoji: '🧓', label: '혹부리 영감', category: '인물')),
    _KeywordRule(['할아버지', '영감', '노인'], MatchedIllustration(emoji: '👴', label: '할아버지', category: '인물')),
    _KeywordRule(['할머니'], MatchedIllustration(emoji: '👵', label: '할머니', category: '인물')),
    _KeywordRule(['아기', '아가', '어린아이'], MatchedIllustration(emoji: '👶', label: '아기', category: '인물')),
    _KeywordRule(['흥부', '놀부', '선비', '나무꾼', '사또', '아저씨', '아버지', '아빠'], MatchedIllustration(emoji: '👨', label: '남자', category: '인물')),
    _KeywordRule(['심청', '콩쥐', '팥쥐', '어머니', '엄마', '아내', '부인', '선녀'], MatchedIllustration(emoji: '👩', label: '여자', category: '인물')),
    _KeywordRule(['임금', '왕자', '왕'], MatchedIllustration(emoji: '👑', label: '임금님', category: '인물')),
    _KeywordRule(['공주', '소녀', '여자아이', '딸'], MatchedIllustration(emoji: '👧', label: '여자아이', category: '인물')),
    _KeywordRule(['소년', '남자아이', '아들', '도련님'], MatchedIllustration(emoji: '👦', label: '남자아이', category: '인물')),
    _KeywordRule(['나그네', '길손', '떠났'], MatchedIllustration(emoji: '🚶', label: '나그네', category: '인물')),
    _KeywordRule(['눈사람'], MatchedIllustration(emoji: '⛄', label: '눈사람', category: '인물')),
    _KeywordRule(['허수아비', '농부'], MatchedIllustration(emoji: '🧑‍🌾', label: '허수아비', category: '인물')),

    // 장소·자연·소품
    _KeywordRule(['초가집', '기와집', '대궐', '마을', '집'], MatchedIllustration(emoji: '🏡', label: '초가집', category: '기타')),
    _KeywordRule(['산속', '산골', '고개', '산'], MatchedIllustration(emoji: '⛰️', label: '산속', category: '기타')),
    _KeywordRule(['바다', '파도', '용궁', '연못', '강물', '강'], MatchedIllustration(emoji: '🌊', label: '강', category: '기타')),
    _KeywordRule(['시냇물', '냇물', '우물', '물'], MatchedIllustration(emoji: '💧', label: '시냇물', category: '기타')),
    _KeywordRule(['박을', '박씨', '박이', '호박', '보물', '금화', '은화', '금은보화', '금', '돈'], MatchedIllustration(emoji: '💰', label: '보물', category: '기타')),
    _KeywordRule(['과실나무', '감나무', '사과나무', '나무', '숲'], MatchedIllustration(emoji: '🌳', label: '과실나무', category: '기타')),
    _KeywordRule(['사과', '복숭아', '열매', '떡', '밥', '쌀'], MatchedIllustration(emoji: '🍎', label: '사과', category: '기타')),
    _KeywordRule(['들판', '벼', '밭', '곡식', '논'], MatchedIllustration(emoji: '🌾', label: '들판', category: '기타')),
    _KeywordRule(['보름달', '둥근 달'], MatchedIllustration(emoji: '🌕', label: '보름달', category: '기타')),
    _KeywordRule(['초승달', '밤하늘', '밤', '자장', '잠'], MatchedIllustration(emoji: '🌙', label: '초승달', category: '기타')),
    _KeywordRule(['달님', '달'], MatchedIllustration(emoji: '🌜', label: '달', category: '기타')),
    _KeywordRule(['햇님', '아침', '햇살', '해'], MatchedIllustration(emoji: '☀️', label: '해', category: '기타')),
    _KeywordRule(['별님', '별'], MatchedIllustration(emoji: '⭐', label: '별', category: '기타')),
    _KeywordRule(['꽃', '벚꽃', '진달래'], MatchedIllustration(emoji: '🌸', label: '꽃', category: '기타')),
    _KeywordRule(['무지개', '비'], MatchedIllustration(emoji: '🌈', label: '무지개', category: '기타')),
    _KeywordRule(['돌하루방', '바위', '돌'], MatchedIllustration(emoji: '🗿', label: '돌하루방', category: '기타')),
  ];

  static const List<MatchedIllustration> _fallbacks = [
    MatchedIllustration(emoji: '🏡', label: '초가집', category: '기타'),
    MatchedIllustration(emoji: '🌳', label: '과실나무', category: '기타'),
    MatchedIllustration(emoji: '⛰️', label: '산속', category: '기타'),
    MatchedIllustration(emoji: '☀️', label: '해', category: '기타'),
    MatchedIllustration(emoji: '🌙', label: '초승달', category: '기타'),
    MatchedIllustration(emoji: '🌾', label: '들판', category: '기타'),
  ];

  /// 본문에서 가장 많이 등장한 키워드의 삽화를 고르며, 바로 앞 페이지와 겹치면 차순위 키워드를 우선 선택합니다.
  static MatchedIllustration matchForText(
    String text, {
    int pageIndex = 0,
    String? previousEmoji,
  }) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      return _fallbacks[pageIndex % _fallbacks.length];
    }

    final scored = <({MatchedIllustration item, int score})>[];
    for (final rule in _rules) {
      var hits = 0;
      for (final kw in rule.keywords) {
        var offset = 0;
        while (true) {
          final idx = normalized.indexOf(kw, offset);
          if (idx == -1) break;
          hits++;
          offset = idx + kw.length;
        }
      }
      if (hits > 0) {
        scored.add((item: rule.illustration, score: hits));
      }
    }

    if (scored.isEmpty) {
      return _fallbacks[pageIndex % _fallbacks.length];
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    // 직전 페이지와 같은 이모지 반복을 피하기 위해 차선 후보가 있으면 선택
    if (previousEmoji != null &&
        scored.length > 1 &&
        scored.first.item.emoji == previousEmoji) {
      return scored[1].item;
    }

    return scored.first.item;
  }
}
