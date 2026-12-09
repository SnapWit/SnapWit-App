# SnapWit

SnapWit Flutter 앱. Android를 먼저 만들고 iOS로 확장합니다.

- 패키지명: `com.snapwit.app`
- 상태관리 `flutter_riverpod`, 라우팅 `go_router` (후보, 확정 아님)
- 글꼴: Noto Sans KR (`google_fonts`, 첫 실행 때 내려받음)

## 실행

```
flutter pub get
flutter run
```

## 구조

```
lib/
  app/       앱, 라우터, 하단 탭 틀
  theme/     색상, 치수, 글자, 테마
  features/  홈, 숏츠, 기록, 설정
  shared/    공용 위젯
```
