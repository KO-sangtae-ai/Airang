enum KoreanDialect {
  gyeongsang('경상도', 0.48, 0.86),
  jeolla('전라도', 0.40, 0.96),
  chungcheong('충청도', 0.32, 0.90),
  gangwon('강원도', 0.39, 1.06),
  jeju('제주도', 0.45, 1.12);

  final String label;
  final double speechRate;
  final double pitch;

  const KoreanDialect(this.label, this.speechRate, this.pitch);

  /// 표준어 동화 문장의 어휘와 종결어미를 해당 지역 사투리로 폭넓게 변환합니다.
  /// (안드로이드 기본 TTS에는 지역 사투리 전용 음성이 없어 어휘·어미·속도·음높이 프리셋으로 표현)
  String transformText(String text) {
    var result = text.replaceAll('\n', ' ');
    switch (this) {
      case KoreanDialect.gyeongsang:
        result = _applyRules(result, [
          (RegExp(r'정말|진짜로?|아주|매우|너무'), '억수로'),
          (RegExp(r'빨리|어서'), '얼른'),
          (RegExp(r'뭐야\?|무엇이야\?'), '뭐꼬?'),
          (RegExp(r'어디야\?'), '어디꼬?'),
          (RegExp(r'할래\?'), '할래, 마?'),
          (RegExp(r'살았어요|살았습니다|살았답니다'), '살았데이'),
          (RegExp(r'있었어요|있었습니다|있었답니다'), '있었데이'),
          (RegExp(r'없었어요|없었습니다|없었답니다'), '없었데이'),
          (RegExp(r'말했어요|말했습니다|말했답니다'), '말했다 아이가'),
          (RegExp(r'갔어요|갔습니다|갔답니다'), '갔데이'),
          (RegExp(r'왔어요|왔습니다|왔답니다'), '왔데이'),
          (RegExp(r'했어요|했습니다|했답니다'), '했다 아이가'),
          (RegExp(r'졌어요|졌습니다|졌답니다'), '졌데이'),
          (RegExp(r'났어요|났습니다|났답니다'), '났데이'),
          (RegExp(r'웠어요|웠습니다|웠답니다'), '웠데이'),
          (RegExp(r'었어요|었습니다|었답니다'), '었데이'),
          (RegExp(r'았어요|았습니다|았답니다'), '았데이'),
          (RegExp(r'였어요|였습니다|였답니다'), '였데이'),
          (RegExp(r'이에요|예요'), '이라예'),
          (RegExp(r'거예요'), '거라예'),
          (RegExp(r'잘 자요'), '잘 자라'),
          (RegExp(r'재미있었어'), '억수로 재미있었데이'),
          (RegExp(r'네요'), '네예'),
          (RegExp(r'지요|죠'), '제'),
          (RegExp(r'군요'), '군예'),
          (RegExp(r'어요|아요'), '어예'),
          (RegExp(r'습니다|답니다'), '니더'),
        ]);
        break;
      case KoreanDialect.jeolla:
        result = _applyRules(result, [
          (RegExp(r'정말|진짜로?|아주|매우|너무'), '징하게'),
          (RegExp(r'어서'), '허벌나게 얼른'),
          (RegExp(r'뭐야\?|무엇이야\?'), '뭐시여?'),
          (RegExp(r'할래\?'), '허실랑가?'),
          (RegExp(r'살았어요|살았습니다|살았답니다'), '살았당께요'),
          (RegExp(r'있었어요|있었습니다|있었답니다'), '있었당께요'),
          (RegExp(r'없었어요|없었습니다|없었답니다'), '없었당께요'),
          (RegExp(r'말했어요|말했습니다|말했답니다'), '말허셨당께'),
          (RegExp(r'갔어요|갔습니다|갔답니다'), '갔당께요'),
          (RegExp(r'왔어요|왔습니다|왔답니다'), '왔당께요'),
          (RegExp(r'했어요|했습니다|했답니다'), '허셨당께'),
          (RegExp(r'졌어요|졌습니다|졌답니다'), '졌당께요'),
          (RegExp(r'났어요|났습니다|났답니다'), '났당께요'),
          (RegExp(r'웠어요|웠습니다|웠답니다'), '웠당께요'),
          (RegExp(r'었어요|었습니다|었답니다'), '었당께요'),
          (RegExp(r'았어요|았습니다|았답니다'), '았당께요'),
          (RegExp(r'였어요|였습니다|였답니다'), '였당께요'),
          (RegExp(r'이에요|예요'), '잉께요'),
          (RegExp(r'거예요'), '거랑께요'),
          (RegExp(r'잘 자요'), '포근히 잘 자랑께'),
          (RegExp(r'재미있었어'), '징하게 재미있었당께'),
          (RegExp(r'네요'), '네잉'),
          (RegExp(r'지요|죠'), '잉'),
          (RegExp(r'군요'), '그려잉'),
          (RegExp(r'어요|아요'), '어랑께요'),
          (RegExp(r'습니다|답니다'), '당께요'),
        ]);
        break;
      case KoreanDialect.chungcheong:
        result = _applyRules(result, [
          (RegExp(r'정말|진짜로?|아주|매우|너무'), '참말로'),
          (RegExp(r'빨리|어서'), '천천히 어여'),
          (RegExp(r'뭐야\?|무엇이야\?'), '뭐유?'),
          (RegExp(r'할래\?'), '할려유?'),
          (RegExp(r'살았어요|살았습니다|살았답니다'), '살았슈'),
          (RegExp(r'있었어요|있었습니다|있었답니다'), '있었슈'),
          (RegExp(r'없었어요|없었습니다|없었답니다'), '없었슈'),
          (RegExp(r'말했어요|말했습니다|말했답니다'), '말했슈'),
          (RegExp(r'갔어요|갔습니다|갔답니다'), '갔슈'),
          (RegExp(r'왔어요|왔습니다|왔답니다'), '왔슈'),
          (RegExp(r'했어요|했습니다|했답니다'), '했슈'),
          (RegExp(r'졌어요|졌습니다|졌답니다'), '졌슈'),
          (RegExp(r'났어요|났습니다|났답니다'), '났슈'),
          (RegExp(r'웠어요|웠습니다|웠답니다'), '웠슈'),
          (RegExp(r'었어요|었습니다|었답니다'), '었슈'),
          (RegExp(r'았어요|았습니다|았답니다'), '았슈'),
          (RegExp(r'였어요|였습니다|였답니다'), '였슈'),
          (RegExp(r'이에요|예요'), '유'),
          (RegExp(r'거예요'), '거유'),
          (RegExp(r'잘 자요'), '편안히 잘 자유'),
          (RegExp(r'재미있었어'), '참말로 재미있었슈'),
          (RegExp(r'네요'), '네유'),
          (RegExp(r'지요|죠'), '유'),
          (RegExp(r'군요'), '구만유'),
          (RegExp(r'어요|아요'), '어유'),
          (RegExp(r'습니다|답니다'), '슈'),
        ]);
        break;
      case KoreanDialect.gangwon:
        result = _applyRules(result, [
          (RegExp(r'정말|진짜로?|아주|매우|너무'), '디게'),
          (RegExp(r'빨리|어서'), '얼렁'),
          (RegExp(r'뭐야\?|무엇이야\?'), '뭐래요?'),
          (RegExp(r'할래\?'), '할래나?'),
          (RegExp(r'살았어요|살았습니다|살았답니다'), '살았드래요'),
          (RegExp(r'있었어요|있었습니다|있었답니다'), '있었드래요'),
          (RegExp(r'없었어요|없었습니다|없었답니다'), '없었드래요'),
          (RegExp(r'말했어요|말했습니다|말했답니다'), '말했드래요'),
          (RegExp(r'갔어요|갔습니다|갔답니다'), '갔드래요'),
          (RegExp(r'왔어요|왔습니다|왔답니다'), '왔드래요'),
          (RegExp(r'했어요|했습니다|했답니다'), '했드래요'),
          (RegExp(r'졌어요|졌습니다|졌답니다'), '졌드래요'),
          (RegExp(r'났어요|났습니다|났답니다'), '났드래요'),
          (RegExp(r'웠어요|웠습니다|웠답니다'), '웠드래요'),
          (RegExp(r'었어요|었습니다|었답니다'), '었드래요'),
          (RegExp(r'았어요|았습니다|았답니다'), '았드래요'),
          (RegExp(r'였어요|였습니다|였답니다'), '였드래요'),
          (RegExp(r'이에요|예요'), '래요'),
          (RegExp(r'거예요'), '거드래요'),
          (RegExp(r'잘 자요'), '잘 주무시드래요'),
          (RegExp(r'재미있었어'), '디게 재미있었드래요'),
          (RegExp(r'네요'), '네드래요'),
          (RegExp(r'지요|죠'), '드래요'),
          (RegExp(r'군요'), '군드래요'),
          (RegExp(r'어요|아요'), '드래요'),
          (RegExp(r'습니다|답니다'), '드래요'),
        ]);
        break;
      case KoreanDialect.jeju:
        result = _applyRules(result, [
          (RegExp(r'정말|진짜로?|아주|매우|너무'), '곱닥허게'),
          (RegExp(r'어서'), '혼저'),
          (RegExp(r'뭐야\?|무엇이야\?'), '무사?'),
          (RegExp(r'할래\?'), '허쿠가?'),
          (RegExp(r'살았어요|살았습니다|살았답니다'), '살았수다'),
          (RegExp(r'있었어요|있었습니다|있었답니다'), '있었수다'),
          (RegExp(r'없었어요|없었습니다|없었답니다'), '없었수다'),
          (RegExp(r'말했어요|말했습니다|말했답니다'), '말했수다'),
          (RegExp(r'갔어요|갔습니다|갔답니다'), '갔수다'),
          (RegExp(r'왔어요|왔습니다|왔답니다'), '왔수다'),
          (RegExp(r'했어요|했습니다|했답니다'), '했수다'),
          (RegExp(r'졌어요|졌습니다|졌답니다'), '졌수다'),
          (RegExp(r'났어요|났습니다|났답니다'), '났수다'),
          (RegExp(r'웠어요|웠습니다|웠답니다'), '웠수다'),
          (RegExp(r'었어요|었습니다|었답니다'), '었수다'),
          (RegExp(r'았어요|았습니다|았답니다'), '았수다'),
          (RegExp(r'였어요|였습니다|였답니다'), '였수다'),
          (RegExp(r'이에요|예요'), '우다'),
          (RegExp(r'거예요'), '거우다'),
          (RegExp(r'잘 자요'), '편안허게 잘 자수다'),
          (RegExp(r'재미있었어'), '참 재미있었수다'),
          (RegExp(r'네요'), '네수다'),
          (RegExp(r'지요|죠'), '주'),
          (RegExp(r'군요'), '구다'),
          (RegExp(r'어요|아요'), '수다'),
          (RegExp(r'습니다|답니다'), '수다'),
        ]);
        break;
    }
    return result;
  }

  String _applyRules(String input, List<(RegExp, String)> rules) {
    var out = input;
    for (final (pattern, replacement) in rules) {
      out = out.replaceAll(pattern, replacement);
    }
    return out;
  }
}
