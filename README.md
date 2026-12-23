# 엄마아빠 동화 (Flutter MVP)

3세 이하 유아를 위한 **엄마·아빠 목소리 동화책 읽어주기 앱**의 안드로이드 우선 MVP 소스코드입니다.
모든 녹음 음성은 기기 내부에 로컬로 저장되어 오프라인에서도 안전하게 재생됩니다.

## 실행 방법 (Android)

1. Flutter SDK가 설치된 환경에서 기본 플랫폼 폴더를 생성합니다.
   ```bash
   flutter create .
   ```
   (기존 `lib/`, `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`을 덮어쓰지 않도록 확인하거나, 새 Flutter 프로젝트 생성 후 이 폴더의 파일들을 복사해 넣으세요.)

2. 패키지를 내려받습니다.
   ```bash
   flutter pub get
   ```

3. 안드로이드 기기나 에뮬레이터를 연결하고 실행합니다.
   ```bash
   flutter run
   ```

4. 테스트용 APK 빌드:
   ```bash
   flutter build apk --release
   ```

## 포함된 기능
- **서재 화면 (`library_screen.dart`)**: 동화책별 엄마·아빠 녹음 진행률 배지(`엄마 2/4`, `아빠 4/4`) 표시
- **아이용 동화 읽기 (`reader_screen.dart`)**: 큼직한 터치 버튼, 그림 탭으로 다시 듣기, 엄마/아빠 목소리 즉시 전환, 자동 넘김, 잠자리 화면 어둡게 모드, 화면 꺼짐 방지
- **부모 녹음 스튜디오 (`parent_record_screen.dart`)**: 페이지별 엄마·아빠 녹음/중지/타이머/미리 듣기/삭제
- **부모 잠금 게이트 (`parent_gate_dialog.dart`)**: 2.5초 꾹 누르기로 유아 오작동 방지

## 추후 확장 팁
- **실제 그림책 일러스트 넣기**: `pubspec.yaml`의 `flutter: assets:`에 `assets/books/`를 추가하고 `StoryPage.imageAssetPath`에 경로를 넣어 `Image.asset`으로 표시하면 됩니다.
- **iOS 확장**: `ios/Runner/Info.plist`에 `NSMicrophoneUsageDescription` 문구만 추가하면 같은 코드로 빌드됩니다.
- **AI 음성 복제 (2단계)**: `AudioService`에 TTS 생성 로직을 추가하고, 생성된 `.m4a` 파일을 같은 경로 규칙(`page_{index}_{role}.m4a`)으로 저장하면 UI 변경 없이 바로 재생됩니다.


## PC 설치 없이 GitHub에서 APK 자동 빌드하기

이 압축 파일에는 `.github/workflows/build-apk.yml`이 포함되어 있어 PC에 Flutter나 Android Studio를 설치하지 않아도 `.apk`를 만들 수 있습니다.

1. GitHub에서 새 저장소(Repository)를 만듭니다 (Public 또는 Private 모두 가능).
2. 압축을 푼 `parent_storybook_app` **안의 모든 파일과 `.github` 숨김 폴더**를 저장소 루트에 업로드(또는 push)합니다.
3. 저장소 상단 **Actions** 탭 → **Build Android APK**를 클릭합니다. (업로드 직후 자동 시작되며, 수동 실행 시 **Run workflow** 버튼을 누르세요.)
4. 빌드가 초록색 체크로 끝나면 해당 실행 화면 하단 **Artifacts** → `parent-storybook-apk`를 내려받아 압축을 풀면 `app-release.apk`가 나옵니다. 이 파일을 안드로이드 폰에 옮겨 설치하세요.
