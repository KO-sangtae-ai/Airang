enum KoreanDialect {
  gyeongsang('경상도', 0.45, 0.92),
  jeolla('전라도', 0.42, 0.98),
  chungcheong('충청도', 0.36, 0.95),
  gangwon('강원도', 0.41, 1.03),
  jeju('제주도', 0.43, 1.06);

  final String label;
  final double speechRate;
  final double pitch;

  const KoreanDialect(this.label, this.speechRate, this.pitch);

  /// 표준어 동화 문장의 어미를 해당 지역 사투리 느낌으로 가볍게 바꿔 줍니다.
  /// (안드로이드 기본 TTS에는 사투리 전용 음성이 없으므로 어미·속도·억양 프리셋으로 표현)
  String transformText(String text) {
    var result = text.replaceAll('\n', ' ');
    switch (this) {
      case KoreanDialect.gyeongsang:
        result = result
            .replaceAll('살았어요.', '살았데이.')
            .replaceAll('했어요.', '했다 아이가.')
            .replaceAll('갔어요.', '갔데이.')
            .replaceAll('왔어요.', '왔데이.')
            .replaceAll('좋아졌어요!', '참 좋아졌데이!')
            .replaceAll('재미있었어!"', '억수로 재미있었데이!"')
            .replaceAll('잘 자요!', '잘 자라!')
            .replaceAll('예요.', '이라예.')
            .replaceAll('어요.', '어예.')
            .replaceAll('아요.', '아예.');
        break;
      case KoreanDialect.jeolla:
        result = result
            .replaceAll('살았어요.', '살았당께요.')
            .replaceAll('했어요.', '허셨당께.')
            .replaceAll('갔어요.', '갔당께요.')
            .replaceAll('왔어요.', '왔당께요.')
            .replaceAll('좋아졌어요!', '아주 좋아졌당께!')
            .replaceAll('재미있었어!"', '진짜 재미있었당께!"')
            .replaceAll('잘 자요!', '포근히 잘 자랑께!')
            .replaceAll('예요.', '잉께요.')
            .replaceAll('어요.', '어랑께요.')
            .replaceAll('아요.', '아랑께요.');
        break;
      case KoreanDialect.chungcheong:
        result = result
            .replaceAll('살았어요.', '살았슈.')
            .replaceAll('했어요.', '했슈.')
            .replaceAll('갔어요.', '갔슈.')
            .replaceAll('왔어요.', '왔슈.')
            .replaceAll('좋아졌어요!', '참말로 좋아졌슈!')
            .replaceAll('재미있었어!"', '참 재미있었슈!"')
            .replaceAll('잘 자요!', '편안히 잘 자유!')
            .replaceAll('예요.', '유.')
            .replaceAll('어요.', '어유.')
            .replaceAll('아요.', '아유.');
        break;
      case KoreanDialect.gangwon:
        result = result
            .replaceAll('살았어요.', '살았드래요.')
            .replaceAll('했어요.', '했드래요.')
            .replaceAll('갔어요.', '갔드래요.')
            .replaceAll('왔어요.', '왔드래요.')
            .replaceAll('좋아졌어요!', '참말 좋아졌드래요!')
            .replaceAll('재미있었어!"', '디게 재미있었드래요!"')
            .replaceAll('잘 자요!', '잘 주무시드래요!')
            .replaceAll('예요.', '래요.')
            .replaceAll('어요.', '드래요.')
            .replaceAll('아요.', '드래요.');
        break;
      case KoreanDialect.jeju:
        result = result
            .replaceAll('살았어요.', '살았수다.')
            .replaceAll('했어요.', '했수다.')
            .replaceAll('갔어요.', '갔수다.')
            .replaceAll('왔어요.', '왔수다.')
            .replaceAll('좋아졌어요!', '곱닥허게 좋아졌수다!')
            .replaceAll('재미있었어!"', '혼저 옵서, 참 재미있었수다!"')
            .replaceAll('잘 자요!', '편안허게 잘 자수다!')
            .replaceAll('예요.', '우다.')
            .replaceAll('어요.', '수다.')
            .replaceAll('아요.', '수다.');
        break;
    }
    return result;
  }
}
