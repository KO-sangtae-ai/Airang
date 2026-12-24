enum AppLanguage {
  ko('ko', 'ko-KR', '🇰🇷', '한국어'),
  en('en', 'en-US', '🇺🇸', 'English'),
  ja('ja', 'ja-JP', '🇯🇵', '日本語'),
  zh('zh', 'zh-CN', '🇨🇳', '中文'),
  vi('vi', 'vi-VN', '🇻🇳', 'Tiếng Việt'),
  es('es', 'es-ES', '🇪🇸', 'Español'),
  fil('fil', 'fil-PH', '🇵🇭', 'Filipino'),
  ru('ru', 'ru-RU', '🇷🇺', 'Русский');

  final String code;
  final String ttsLocale;
  final String flag;
  final String nativeName;

  const AppLanguage(this.code, this.ttsLocale, this.flag, this.nativeName);

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (lang) => lang.code == code,
      orElse: () => AppLanguage.ko,
    );
  }
}

class AppStrings {
  final AppLanguage language;

  const AppStrings(this.language);

  String _pick(Map<AppLanguage, String> map) {
    return map[language] ?? map[AppLanguage.ko]!;
  }

  String get appTitle => _pick({
        AppLanguage.ko: '엄마아빠 동화',
        AppLanguage.en: 'Mom & Dad Stories',
        AppLanguage.ja: 'ママパパ絵本',
        AppLanguage.zh: '爸妈绘本',
        AppLanguage.vi: 'Truyện Ba Mẹ',
        AppLanguage.es: 'Cuentos de Mamá y Papá',
        AppLanguage.fil: 'Kuwento ni Nanay at Tatay',
        AppLanguage.ru: 'Сказки мамы и папы',
      });

  String get parentMenu => _pick({
        AppLanguage.ko: '부모 메뉴',
        AppLanguage.en: 'Parents',
        AppLanguage.ja: '保護者メニュー',
        AppLanguage.zh: '家长菜单',
        AppLanguage.vi: 'Phụ huynh',
        AppLanguage.es: 'Padres',
        AppLanguage.fil: 'Magulang',
        AppLanguage.ru: 'Родителям',
      });

  String get settings => _pick({
        AppLanguage.ko: '설정',
        AppLanguage.en: 'Settings',
        AppLanguage.ja: '設定',
        AppLanguage.zh: '设置',
        AppLanguage.vi: 'Cài đặt',
        AppLanguage.es: 'Ajustes',
        AppLanguage.fil: 'Mga Setting',
        AppLanguage.ru: 'Настройки',
      });

  String get languageSettingTitle => _pick({
        AppLanguage.ko: '언어 선택',
        AppLanguage.en: 'Language',
        AppLanguage.ja: '言語の選択',
        AppLanguage.zh: '选择语言',
        AppLanguage.vi: 'Chọn ngôn ngữ',
        AppLanguage.es: 'Idioma',
        AppLanguage.fil: 'Pumili ng Wika',
        AppLanguage.ru: 'Выбор языка',
      });

  String get languageSettingDesc => _pick({
        AppLanguage.ko: '앱 화면의 모든 메뉴 언어가 바로 바뀝니다.',
        AppLanguage.en: 'Updates all app menus and labels immediately.',
        AppLanguage.ja: 'アプリ内のメニュー言語がすぐに切り替わります。',
        AppLanguage.zh: '立即切换应用内的菜单语言。',
        AppLanguage.vi: 'Thay đổi ngay ngôn ngữ hiển thị trong ứng dụng.',
        AppLanguage.es: 'Actualiza inmediatamente el idioma de la aplicación.',
        AppLanguage.fil: 'Agad na binabago ang wika ng lahat ng menu.',
        AppLanguage.ru: 'Мгновенно меняет язык всех меню приложения.',
      });

  String get searchHint => _pick({
        AppLanguage.ko: '동화책 제목 검색...',
        AppLanguage.en: 'Search storybooks...',
        AppLanguage.ja: '絵本タイトルを検索...',
        AppLanguage.zh: '搜索绘本标题...',
        AppLanguage.vi: 'Tìm tên truyện...',
        AppLanguage.es: 'Buscar cuentos...',
        AppLanguage.fil: 'Maghanap ng kuwento...',
        AppLanguage.ru: 'Поиск сказок...',
      });

  String totalBooks(int count) => _pick({
        AppLanguage.ko: '전체 동화책 $count권',
        AppLanguage.en: '$count storybooks',
        AppLanguage.ja: '全 $count 冊',
        AppLanguage.zh: '共 $count 本',
        AppLanguage.vi: 'Tổng $count truyện',
        AppLanguage.es: '$count cuentos',
        AppLanguage.fil: '$count na kuwento',
        AppLanguage.ru: 'Всего сказок: $count',
      });

  String searchResults(int count) => _pick({
        AppLanguage.ko: '검색 결과 $count권',
        AppLanguage.en: '$count results',
        AppLanguage.ja: '検索結果 $count 冊',
        AppLanguage.zh: '搜索结果 $count 本',
        AppLanguage.vi: 'Kết quả: $count',
        AppLanguage.es: '$count resultados',
        AppLanguage.fil: '$count resulta',
        AppLanguage.ru: 'Найдено: $count',
      });

  String noSearchResult(String query) => _pick({
        AppLanguage.ko: '"$query" 검색 결과가 없어요.',
        AppLanguage.en: 'No stories found for "$query".',
        AppLanguage.ja: '"$query" の検索結果がありません。',
        AppLanguage.zh: '未找到“$query”相关绘本。',
        AppLanguage.vi: 'Không tìm thấy "$query".',
        AppLanguage.es: 'Sin resultados para "$query".',
        AppLanguage.fil: 'Walang nahanap para sa "$query".',
        AppLanguage.ru: 'По запросу «$query» ничего не найдено.',
      });

  String pageUnit(int count) => _pick({
        AppLanguage.ko: '$count쪽',
        AppLanguage.en: '$count p.',
        AppLanguage.ja: '$countページ',
        AppLanguage.zh: '$count页',
        AppLanguage.vi: '$count trang',
        AppLanguage.es: '$count págs.',
        AppLanguage.fil: '$count pah.',
        AppLanguage.ru: '$count стр.',
      });

  String get mom => _pick({
        AppLanguage.ko: '엄마',
        AppLanguage.en: 'Mom',
        AppLanguage.ja: 'ママ',
        AppLanguage.zh: '妈妈',
        AppLanguage.vi: 'Mẹ',
        AppLanguage.es: 'Mamá',
        AppLanguage.fil: 'Nanay',
        AppLanguage.ru: 'Мама',
      });

  String get dad => _pick({
        AppLanguage.ko: '아빠',
        AppLanguage.en: 'Dad',
        AppLanguage.ja: 'パパ',
        AppLanguage.zh: '爸爸',
        AppLanguage.vi: 'Bố',
        AppLanguage.es: 'Papá',
        AppLanguage.fil: 'Tatay',
        AppLanguage.ru: 'Папа',
      });

  String get aiFemale => _pick({
        AppLanguage.ko: 'AI 여자',
        AppLanguage.en: 'AI Female',
        AppLanguage.ja: 'AI 女性',
        AppLanguage.zh: 'AI 女声',
        AppLanguage.vi: 'AI Nữ',
        AppLanguage.es: 'IA Mujer',
        AppLanguage.fil: 'AI Babae',
        AppLanguage.ru: 'ИИ Женский',
      });

  String get aiMale => _pick({
        AppLanguage.ko: 'AI 남자',
        AppLanguage.en: 'AI Male',
        AppLanguage.ja: 'AI 男性',
        AppLanguage.zh: 'AI 男声',
        AppLanguage.vi: 'AI Nam',
        AppLanguage.es: 'IA Hombre',
        AppLanguage.fil: 'AI Lalaki',
        AppLanguage.ru: 'ИИ Мужской',
      });

  String get chooseVoice => _pick({
        AppLanguage.ko: '읽어줄 목소리 선택',
        AppLanguage.en: 'Choose Voice',
        AppLanguage.ja: '読み上げ音声を選択',
        AppLanguage.zh: '选择朗读声音',
        AppLanguage.vi: 'Chọn giọng đọc',
        AppLanguage.es: 'Elegir voz',
        AppLanguage.fil: 'Pumili ng Boses',
        AppLanguage.ru: 'Выбрать голос',
      });

  String get categoryParent => _pick({
        AppLanguage.ko: '부모 목소리',
        AppLanguage.en: 'Parent Voices',
        AppLanguage.ja: '保護者の声',
        AppLanguage.zh: '父母声音',
        AppLanguage.vi: 'Giọng ba mẹ',
        AppLanguage.es: 'Voces de padres',
        AppLanguage.fil: 'Boses ng Magulang',
        AppLanguage.ru: 'Голоса родителей',
      });

  String get categoryAi => _pick({
        AppLanguage.ko: '기본 AI 음성',
        AppLanguage.en: 'Default AI Voices',
        AppLanguage.ja: '基本AI音声',
        AppLanguage.zh: '默认AI声音',
        AppLanguage.vi: 'Giọng AI mặc định',
        AppLanguage.es: 'Voces IA básicas',
        AppLanguage.fil: 'Default na Boses ng AI',
        AppLanguage.ru: 'Стандартные голоса ИИ',
      });

  String get categoryDialect => _pick({
        AppLanguage.ko: '국내 지역 사투리 (한국어)',
        AppLanguage.en: 'Korean Regional Dialects',
        AppLanguage.ja: '韓国語の方言',
        AppLanguage.zh: '韩语地区方言',
        AppLanguage.vi: 'Phương ngữ Hàn Quốc',
        AppLanguage.es: 'Dialectos de Corea',
        AppLanguage.fil: 'Mga Diyalektong Koreano',
        AppLanguage.ru: 'Корейские диалекты',
      });

  String get autoPlayTooltip => _pick({
        AppLanguage.ko: '자동 넘김',
        AppLanguage.en: 'Auto-advance',
        AppLanguage.ja: '自動めくり',
        AppLanguage.zh: '自动翻页',
        AppLanguage.vi: 'Tự chuyển trang',
        AppLanguage.es: 'Autoavanzar',
        AppLanguage.fil: 'Auto-lipat',
        AppLanguage.ru: 'Автоперелистывание',
      });

  String get bedtimeTooltip => _pick({
        AppLanguage.ko: '잠자리 어둡게',
        AppLanguage.en: 'Bedtime dim',
        AppLanguage.ja: 'おやすみ暗転',
        AppLanguage.zh: '睡前调暗',
        AppLanguage.vi: 'Chế độ ngủ',
        AppLanguage.es: 'Modo noche',
        AppLanguage.fil: 'Mode sa pagtulog',
        AppLanguage.ru: 'Ночной режим',
      });

  String get bedtimeOverlay => _pick({
        AppLanguage.ko: '화면이 어둡게 재생 중이에요\n터치하면 밝아집니다',
        AppLanguage.en: 'Playing in bedtime mode\nTap to brighten',
        AppLanguage.ja: '暗い画面で再生中です\nタップすると明るくなります',
        AppLanguage.zh: '正在暗屏播放\n轻触恢复亮度',
        AppLanguage.vi: 'Đang phát ở chế độ tối\nChạm để sáng lại',
        AppLanguage.es: 'Modo noche activo\nToca para iluminar',
        AppLanguage.fil: 'Nagpe-play sa madilim na screen\nI-tap para lumiwanag',
        AppLanguage.ru: 'Воспроизведение в ночном режиме\nНажмите, чтобы осветлить',
      });

  String noVoiceYet(String voiceLabel) => _pick({
        AppLanguage.ko: '아직 $voiceLabel 목소리가 없어요. 부모 메뉴에서 녹음하거나 AI 음성을 선택해 주세요.',
        AppLanguage.en: 'No $voiceLabel voice yet. Record in Parents menu or choose an AI voice.',
        AppLanguage.ja: '$voiceLabel の音声がまだありません。保護者メニューで録音するかAI音声を選んでください。',
        AppLanguage.zh: '还没有$voiceLabel的声音。请在家长菜单录音或选择AI声音。',
        AppLanguage.vi: 'Chưa có giọng $voiceLabel. Hãy ghi âm hoặc chọn giọng AI.',
        AppLanguage.es: 'Aún no hay voz de $voiceLabel. Graba o elige una voz IA.',
        AppLanguage.fil: 'Wala pang boses ni $voiceLabel. Mag-record o pumili ng AI voice.',
        AppLanguage.ru: 'Голос «$voiceLabel» ещё не записан. Запишите в меню или выберите ИИ.',
      });

  String get dialectGyeongsang => '경상도';
  String get dialectJeolla => '전라도';
  String get dialectChungcheong => '충청도';
  String get dialectGangwon => '강원도';
  String get dialectJeju => '제주도';

  String get clearTooltip => _pick({
        AppLanguage.ko: '지우기',
        AppLanguage.en: 'Clear',
        AppLanguage.ja: 'クリア',
        AppLanguage.zh: '清除',
        AppLanguage.vi: 'Xóa',
        AppLanguage.es: 'Borrar',
        AppLanguage.fil: 'Burahin',
        AppLanguage.ru: 'Очистить',
      });

  String get languageSaved => _pick({
        AppLanguage.ko: '언어가 변경되었어요.',
        AppLanguage.en: 'Language updated.',
        AppLanguage.ja: '言語を変更しました。',
        AppLanguage.zh: '语言已切换。',
        AppLanguage.vi: 'Đã thay đổi ngôn ngữ.',
        AppLanguage.es: 'Idioma actualizado.',
        AppLanguage.fil: 'Nabago na ang wika.',
        AppLanguage.ru: 'Язык обновлён.',
      });
}
