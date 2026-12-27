<p align="center"><img src="../Assets/logo.png" width="128" alt="MotionWall"></p>
<h1 align="center">MotionWall</h1>
<p align="center"><b>Mac 데스크탑에 생동감을.</b><br>비디오, GIF, 다이내믹 HEIC, 웹 페이지, 직접 만든 콜라주를 데스크탑과 잠금 화면의 배경화면으로.</p>
<p align="center"><a href="../README.md">English</a> · <a href="README.zh-Hant.md">繁體中文（臺灣）</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.ja.md">日本語</a> · <b>한국어</b> · <a href="README.ms.md">Bahasa Melayu</a></p>
<p align="center"><a href="https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg"><b>macOS용 다운로드</b></a><br><sub>macOS 14 이상 · Apple Silicon 및 Intel · 무료 오픈 소스</sub></p>
<p align="center"><img src="../Assets/screenshots/ko.png" width="760" alt="MotionWall 보관함"></p>

## 주요 기능

- **다양한 형식 지원**: macOS에서 재생할 수 있는 비디오(MP4, MOV 등), GIF, APNG, 다이내믹 HEIC, JPEG, PNG
- **기본 제공 배경화면**: 오로라, 바다, 밤하늘, 파스텔을 클릭 한 번으로 Mac에서 만들어 적용
- **콜라주**: 6가지 템플릿으로 시작해 이동, 크기 조절, 회전, 모서리를 자유롭게 조정하고 비디오와 GIF를 함께 사용
- **웹 페이지**: 웹 주소나 로컬 HTML 파일을 살아 있는 배경화면으로 사용하고, 페이지마다 라이트 또는 다크 선택
- **잠금 화면**: 원하는 프레임을 정지 화면으로 표시하고, macOS 26 이상에서는 동영상 재생(실험적)
- **여러 디스플레이**: 모든 디스플레이에 같은 배경화면을 쓰거나 각각 다르게 설정. 채우기, 맞추기, 늘리기, 가운데 지원
- **절전**: 저전력 모드나 배터리 사용 중에는 현재 프레임, 지정한 프레임 또는 사용자 지정 사진으로 전환하고, 데스크탑이 가려지면 일시 정지
- **로그인 시 자동 적용**: 윈도우를 열지 않고 백그라운드에서 배경화면 적용
- **6개 언어, 라이트 및 다크 모드**: 시스템 설정을 따르거나 직접 선택

## 설치

**[MotionWall.dmg](https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.dmg)** 를 다운로드하여 연 다음, MotionWall을 '응용 프로그램'으로 드래그하세요.

또는 다음 한 줄을 터미널에 붙여 넣으세요. 업데이트할 때도 같은 명령을 사용합니다.

```bash
curl -fL https://github.com/Yucheng0208/MotionWall/releases/latest/download/MotionWall.zip -o /tmp/MotionWall.zip && { pkill -x MotionWall; sleep 1; rm -rf /Applications/MotionWall.app; ditto -x -k /tmp/MotionWall.zip /Applications && open /Applications/MotionWall.app; }
```

> [!NOTE]
> MotionWall은 Apple의 공증을 받지 않았습니다. 브라우저로 다운로드한 경우 macOS가 첫 실행을 차단하므로, **시스템 설정 > 개인정보 보호 및 보안**에서 **그래도 열기**를 클릭하세요.

## 시작하기

1. **보관함**에서 기본 제공 배경화면을 클릭하거나 파일을 끌어다 놓으세요.
2. 콜라주를 만들려면 **콜라주**에서 템플릿을 고르고 빈칸에 미디어를 넣으세요.
3. 로그인할 때마다 적용하려면 **설정 > 로그인 시 자동 적용**을 켜세요.

### 움직이는 잠금 화면

macOS 26 이상이 필요합니다.

1. **시스템 설정 > 배경화면**에서 Apple Aerial을 하나 다운로드하여 선택하세요(처음 한 번만).
2. MotionWall의 **잠금 화면**에서 **동영상(실험적)** 을 선택하고 **적용**을 클릭하세요.
3. Control-Command-Q를 눌러 화면을 잠그면 볼 수 있습니다.

> [!WARNING]
> Apple이 공개하지 않은 방식을 사용하므로 macOS 업데이트 후 작동하지 않을 수 있습니다. 변경 전에 설정을 백업합니다. 앱을 삭제하기 전에 **원래 시스템 배경화면 복원**을 클릭하세요.

## 알아두기

- MKV와 WebM 비디오는 지원하지 않습니다.
- 웹 페이지 배경화면은 클릭하거나 로그인할 수 없으며, 잠금 화면에서는 정지 화면으로만 사용할 수 있습니다.
- 움직이는 잠금 화면은 모든 디스플레이가 함께 사용합니다.
- 아직 초기 버전입니다. 움직이는 잠금 화면은 macOS 27에서 재생되는 것을 확인했으며, macOS 26에서는 비디오를 불러오는 것까지만 확인했습니다.

<details>
<summary><b>잠금 화면의 작동 방식</b></summary>

macOS에는 잠금 화면 배경화면만 따로 설정하는 공개 API가 없으며, 잠금 화면은 시스템 배경화면을 표시합니다. MotionWall은 자체 윈도우에 데스크탑을 그리고 그 아래의 시스템 배경화면을 바꾸므로 둘을 다르게 할 수 있습니다.

- **정지 화면:** 공개 API인 `setDesktopImageURL`을 사용합니다.
- **동영상:** 배경화면을 HEVC로 변환하여 시스템 Aerial로 등록합니다. 이때 `~/Library/Application Support/com.apple.wallpaper` 안의 파일을 수정하고 `WallpaperAgent`를 다시 시작합니다. macOS 27에서는 `aerials/motionwall`에 있는 자체 카탈로그를 사용하며, `com.apple.wallpaper.aerial`의 두 가지 설정으로 지정합니다. 형식이 예상과 다르면 아무것도 쓰지 않습니다.
- 백업은 `~/Library/Application Support/MotionWall/Backups`에 저장됩니다.

</details>

## 소스에서 빌드하기

macOS 14 이상과 Xcode 또는 Command Line Tools(Swift 5.9 이상)가 필요합니다.

```bash
git clone https://github.com/Yucheng0208/MotionWall.git
cd MotionWall
Scripts/build-app.sh --install
```

앱을 빌드하여 '응용 프로그램'에 복사하고 엽니다. `Scripts/build-dmg.sh`는 디스크 이미지를 만들고, `swift test`는 테스트를 실행합니다(전체 Xcode 필요).

언어를 추가하려면 `Localization.swift`에 case를, `Translations.swift`에 열을, `Scripts/build-app.sh`에 언어 코드를 추가하세요.

## 감사의 말과 라이선스

시스템 배경화면 파일 형식은 [AerialDrop](https://github.com/YapWH1208/AerialDrop), [Mural](https://github.com/da-the-dev/mural), [Kumo](https://github.com/ItzSudhan/kumo)의 공개 연구를 참고했으며, 코드는 새로 작성했습니다.

Copyright (C) 2026 Yu-Cheng Chang. [GNU General Public License v3.0](../LICENSE)(`GPL-3.0-only`)에 따라 배포됩니다. 자유롭게 사용, 수정, 배포할 수 있지만, 수정한 버전을 배포할 때는 같은 라이선스로 소스 코드를 공개해야 합니다.
