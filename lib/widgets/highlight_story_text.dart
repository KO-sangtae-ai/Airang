import 'package:flutter/material.dart';

/// 3세 미만 아이의 언어 발달을 돕기 위해 동화 속 의성어·의태어·반복어를 강조하고,
/// 해당 단어를 터치하면 천천히 또박또박 다시 들려주는 위젯입니다.
class HighlightStoryText extends StatelessWidget {
  final String text;
  final TextStyle baseStyle;
  final ValueChanged<String> onWordTap;
  final bool enabled;

  const HighlightStoryText({
    super.key,
    required this.text,
    required this.baseStyle,
    required this.onWordTap,
    this.enabled = true,
  });

  static final RegExp _soundWordPattern = RegExp(
    r'(깡충깡충|엉금엉금|칙칙폭폭|부릉부릉|토닥토닥|보글보글|사각사각|반짝반짝|방긋방긋|'
    r'콩닥콩닥|데굴데굴|아장아장|살랑살랑|소곤소곤|두근두근|새근새근|포근포근|'
    r'오물오물|냠냠|꿀꺽꿀꺽|찰랑찰랑|졸졸졸|삐약삐약|개굴개굴|꿀꿀|'
    r'멍멍|야옹|어흥|꼬끼오|짹짹|음메|매애|히힝|꽉꽉|찍찍|'
    r'쿨쿨|코오|첨벙|퐁당|폴짝|딩동|빵빵|뚝딱|주르륵|졸졸|'
    r'으쓱|휘익|쿵|휙|톡톡|똑똑|방귀|웃음|하하|호호|히히|깔깔|'
    r'까까|맘마|짝짝|뽀뽀|도리도리|곤지곤지|잼잼|([가-힣]{2})\2)',
  );

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return Text(text, textAlign: TextAlign.center, style: baseStyle);
    }

    final matches = _soundWordPattern.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text, textAlign: TextAlign.center, style: baseStyle);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, m.start)));
      }
      final word = m.group(0)!;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(
            onTap: () => onWordTap(word),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE082).withOpacity(0.85),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFFFB300),
                  width: 1,
                ),
              ),
              child: Text(
                word,
                style: baseStyle.copyWith(
                  color: const Color(0xFFBF360C),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      );
      cursor = m.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      textAlign: TextAlign.center,
    );
  }
}
