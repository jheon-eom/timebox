# Timebox

## 구현 화면
<img width="350" height="750" alt="스크린샷 2026-03-22 오후 2 49 34" src="https://github.com/user-attachments/assets/368fd2d4-5274-4b1c-9bc3-04d44e33eeb1" />
<img width="350" height="750" alt="스크린샷 2026-03-22 오후 2 47 50" src="https://github.com/user-attachments/assets/347d5081-f418-4412-ad1f-fed911c78816" />
<img width="350" height="750" alt="스크린샷 2026-03-22 오후 2 48 12" src="https://github.com/user-attachments/assets/348b35e5-bb95-4079-9f84-6c28348171ba" />
<img width="350" height="750" alt="스크린샷 2026-03-22 오후 2 48 38" src="https://github.com/user-attachments/assets/c0f10525-c8d5-4172-be49-ecc4b5c1de94" />
<img width="350" height="750" alt="스크린샷 2026-03-22 오후 2 48 28" src="https://github.com/user-attachments/assets/16f152f0-9e33-4b2c-9422-c43ef308cd45" />

## 설명
개인 할 일을 우선순위(Top 3)와 타임라인(30분 슬롯)으로 관리하는 Flutter 앱입니다.

## 주요 기능

- `Tasks` 탭
- 할 일 추가, 수정, 삭제
- 스와이프 액션으로 편집/삭제
- 탭으로 우선순위 지정 및 해제 (최대 3개)
- `Timeline` 탭
- 30분 단위 슬롯에 할 일 배치
- 우선순위에 따른 블록 스타일 구분
- 동일 할 일 중복 배치 가능
- `Settings` 탭
- 하루 시작/종료 시간 설정 (00:00~24:00)
- 설정 저장 시 스낵바 피드백

## 기술 스택

- Flutter
- Dart SDK `^3.10.3` (`pubspec.yaml`)

## 실행 방법

1. Flutter SDK 설치 및 환경 변수 설정
2. 프로젝트 루트에서 의존성 설치

```bash
flutter pub get
```

3. 앱 실행

```bash
flutter run
```

## 테스트

```bash
flutter test
```

현재 `test/widget_test.dart`는 기본 Counter 템플릿 테스트가 남아 있어, 현 UI와 맞지 않아 실패합니다.  
실제 앱에 맞는 위젯 테스트로 교체가 필요합니다.

## 프로젝트 구조

```text
lib/
  main.dart        # 앱 전체 UI/로직 (Tasks, Timeline, Settings)
test/
  widget_test.dart # 기본 템플릿 테스트(현재 앱과 불일치)
android/           # Android 플랫폼 코드
ios/               # iOS 플랫폼 코드
web/               # Web 리소스
```

## 현재 동작 특성

- 데이터는 메모리 내 상태로만 관리됩니다.
- 앱 재시작 시 할 일/타임라인 데이터는 유지되지 않습니다.
- 할 일을 삭제하면 해당 할 일의 타임라인 블록도 함께 제거됩니다.
