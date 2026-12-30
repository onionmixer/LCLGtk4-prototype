# LCL GTK4 위젯셋 개발 안내

갱신: 2026-12-30 (`92896c6`). 지난 세션의 기록은 `HISTORY_LCL_GTK4_DEV.md`, 구현할 때 지킬 규칙은 `GTK4_LCL_RULES.md` 에 있다.

## 1. 프로젝트 개요

### 1.1 목표
Lazarus Component Library(LCL)에 GTK4 위젯셋을 만들어, Lazarus 프로그램과 Lazarus IDE 가 GTK4 위젯으로 돌게 한다.

### 1.2 현재 상태
- Lazarus IDE 와 tomboy-ng 가 GTK4 로 돈다. 표준 컨트롤, 메뉴, 대화상자, 트레이 아이콘, 폼 디자이너가 구현돼 있다.
- qt5 를 기준으로 전수 검토하고 고쳤다(`REVIEW_GTK4_VS_QT5_PARITY.md`, `PLAN_GTK4_PARITY_FIXES.md`). gtk2 와 qt5 가 다르면 qt5 를 따른다.
- 동작 표(qt5 와 비교, 2707칸)는 실패 0이다: 결과가 같은 칸 1462, 이벤트만 다른 칸 813, 알려진 차이 427, qt5 와 gtk4 가 모두 실패한 칸 5(`PLAN_GTK4_TEST_MATRIX.md` §13, 관문 t12).
- 열린 항목은 `TODO.md`, 패키지와 브랜치 상태는 `HANDOFF_NEXT_SESSION.md` 에 있다.
- 대부분 X11 에서 쟀다. Wayland 는 §5 의 한계가 있고 넓게 재지 않았다.

### 1.3 기본 전략
**GTK3 백엔드를 기반(fork)으로 GTK4로 마이그레이션**하는 전략을 채택한다.
- GTK3 → GTK4 간 API 유사성이 높아 가장 효율적
- GTK3 백엔드: 약 30,000줄 코드 + 103,000줄 바인딩
- GTK2 및 Qt5 백엔드의 설계 패턴도 참조

---

## 2. 아키텍처

### 2.1 LCL 위젯셋 등록 구조

```
LCL 핵심 (lcl/)
  ├── interfacebase.pp     → TWidgetSet 추상 기본 클래스
  ├── lclplatformdef.pas   → TLCLPlatform 열거형 (lpGtk, lpGtk2, lpGtk3, ...)
  ├── forms.pp             → CreateWidgetset() / FreeWidgetset()
  └── widgetset/           → WSClasses 추상 기본 클래스들

인터페이스 구현 (lcl/interfaces/<backend>/)
  ├── interfaces.pp        → 진입점: CreateWidgetset(TXxxWidgetSet)
  ├── <backend>int.pas     → TXxxWidgetSet 클래스 정의
  ├── <backend>widgets.pas → 위젯 래퍼 클래스 계층
  ├── <backend>objects.pas → GDI 객체 래퍼 (Font, Brush, Pen, DC, Region)
  ├── <backend>wsfactory.pas → RegisterXxx 팩토리 함수들
  ├── <backend>ws*.pp      → 각 컴포넌트별 WS 구현
  └── <backend>bindings/   → 네이티브 라이브러리 바인딩 (GTK3 패턴)
```

### 2.2 아키텍처 결정 사항

**C 스텁은 없다**: GTK3 에서 옮겨 올 때 쓰던 `gtk3_stubs.c` 는 2026-02 에 지웠다(`225b2f4`). GTK4 API 를 직접 부른다.

**GTK4 호환 바인딩** (`gtk4bindings/lazgtk4_compat.pas`): GTK4 전용 함수의 Pascal 바인딩. `gtk4_` 접두사로 충돌을 피한다. `lazgtk4.pas` 에는 GTK3 의 타입 계층(`TGtkContainer`, `TGtkBin`)이 호환용으로 남아 있다.

**소프트웨어 캡처 추적** (`Gtk4CapturedWidget`): GTK4 에는 `gtk_grab_add/remove` 가 없어 Pascal 전역 변수로 마우스 캡처를 기억한다.

> 초기 계획(GTK3 구조, API 변경, 개발 단계, 일정)은 git `ba068a2` 에 있다.

### 2.3 LCL 컨트롤과 GTK4 위젯

| LCL | GTK4 |
|---|---|
| TListBox, TCheckListBox | GtkListView (`Columns` 가 있으면 GtkGridView) |
| TListView | GtkColumnView(`vsReport`, `vsList`), GtkGridView(`vsIcon`, `vsSmallIcon`) |
| TComboBox | 목록형은 GtkDropDown, 편집형은 GtkEntry + GtkPopover + GtkListView |
| TPageControl | GtkNotebook |
| TCustomControl 파생, TScrollBox, TForm | GtkScrolledWindow 안의 GtkFixed. LCL 이 그리는 내용은 GtkFixed 의 snapshot 에서 그린다 |
| TMainMenu, TPopupMenu | GMenu/GAction + GtkPopoverMenuBar, GtkPopoverMenu |
| TTrayIcon | StatusNotifierItem(D-Bus) 직접 구현 |

GTK4 에서 상속이 바뀐 것: GtkScrollbar 는 GtkRange 가 아니고 GtkSpinButton 은 GtkEntry 가 아니다. `PGtkRange`·`PGtkEntry` 로 바꿔 쓰면 비정상 종료한다.

---

## 3. 개발 환경

필요한 것: Free Pascal 3.2.2, `libgtk-4-dev`(이 기계는 4.6.9), glib·cairo·pango 개발 패키지. 측정에는 Xvfb, xdotool, xdpyinfo, ImageMagick, Python 3 를 쓴다.

```bash
cd lazarus
make bigide LCL_PLATFORM=gtk4      # LCL 과 IDE 를 의존 순서대로 모두 만든다(IDE = lazarus/lazarus)
./cbuild                           # 이 기계의 스크립트(추적 안 함): clean 뒤 bigide
./cbuild inc                       # 증분: make lcl + make bigide
make lcl LCL_PLATFORM=gtk2         # 다른 위젯셋이 깨지지 않았는지 확인
```

- `make clean` 뒤에 `make lcl` 만 먼저 하면 lazutils·packager 가 없어 실패한다. `make bigide` 하나로 한다.
- 행렬 하네스(`lazarus/example_gtk4_*matrix_validation` 다섯 개)와 `tools/parity/matrix` 는 그 안의 `build.sh` 로 만들고, 나머지 검증 예제는 `tools/parity/valsuite.sh` 가 한꺼번에 컴파일해 돌린다(모두 이미 만든 LCL 유닛에 링크한다). LCL 을 고쳤으면 LCL 을 먼저 만들고 시험 프로그램도 다시 만든다.

### 시험

| 무엇 | 어떻게 |
|---|---|
| 전체 관문 | `tools/parity/gates.sh <이름>` — 빌드, 메시지·마우스 행렬, 검증 예제, IDE 시작, 동작 표. 결과는 `scratch/gates/<이름>/gate.txt`. `--accept <이름>` 으로 비교 기준을 정한다 |
| 동작 표(qt5 와 비교) | `tools/parity/matrix/README.md` |
| 키, 마우스, 메시지, 클립보드, 할당 행렬 | `lazarus/example_gtk4_{key,mouse,msg,clip,alloc}matrix_validation/README.md` |
| IDE 시작 | `tools/parity/idesmoke.sh`, 창 관리자 아래는 `tools/parity/idewm.sh` |

```bash
GTK_DEBUG=interactive ./myapp      # GTK 인스펙터
GDK_BACKEND=x11 ./myapp            # X11 강제 (wayland 도 같은 방법)
```

실제 창 관리자·입력기·다중 모니터·HiDPI·Wayland 는 사용자가 실기로 본다.

---

## 4. 참고 자료
- GTK4 API: `https://docs.gtk.org/gtk4/` | 마이그레이션: `https://docs.gtk.org/gtk4/migrating-3to4.html`
- GTK2 백엔드: `lcl/interfaces/gtk2/` (WinAPI 매핑 참고)
- GTK3 백엔드: `lcl/interfaces/gtk3/` (기반 코드)
- Qt5 백엔드: `lcl/interfaces/qt5/` (이벤트 처리, 액션 기반 메뉴 참고)

---

## 5. 구현할 수 없거나 하지 않는 것

| 항목 | 까닭 |
|---|---|
| `SetWindowRgn` | GTK4 에 모양 있는 창이 없다. 0 을 돌려준다 |
| `SetCursorPos` (Wayland) | Wayland 는 포인터 이동을 허용하지 않는다. X11 에서는 된다 |
| 드래그 이미지 (Wayland) | 창을 포인터 자리에 놓을 수 없다. X11 에서는 된다. 끌기 자체는 둘 다 된다 |
| 팝업 창의 정확한 위치 (Wayland) | override-redirect 창이 X11 전용이다 |
| 메뉴 항목의 오른쪽 정렬 | GtkPopoverMenuBar 에 없다. `SetRightJustify` 는 False 를 돌려준다 |
| MDI | GTK 에 없다 |
| 글꼴 대화상자의 적용 단추 | GtkFontChooserDialog 에 없다 |
| `PeekMessage` | GLib 메인 루프는 메시지를 하나씩 내주지 않는다(qt5 도 같다) |
| `EnableScrollBar`, `SetTextCharacterExtra` | gtk2 에도 구현이 없다 |
| `LM_MOUSEENTER`·`LM_MOUSELEAVE` | 고치지 않기로 했다(2026-12-25 사용자 결정) |
| Lazarus IDE(`ide/`) 수정 | 하지 않는다(2026-12-29 사용자 결정) |

나머지 알려진 차이는 `tools/parity/matrix/known.txt` 와 `PLAN_GTK4_TEST_MATRIX.md` 에 있다.

## 6. 문서 안내

| 문서 | 내용 |
|---|---|
| `HANDOFF_NEXT_SESSION.md` | 다음 세션이 처음 읽을 것: 지금 상태, 남은 일, 작업 방식 |
| `GTK4_LCL_RULES.md` | 구현 규칙과 함정(키, 편집란, 입력기, 콤보, 목록, 노트북, 마우스, 포커스, 스크롤, 그리기 …) |
| `TODO.md` | 열린 항목 |
| `PLAN_GTK4_TEST_MATRIX.md` | 수정 기준, 동작 표, 2026-12-29 이후의 수정 |
| `REVIEW_GTK4_VS_QT5_PARITY.md`, `PLAN_GTK4_PARITY_FIXES.md` | qt5 대비 전수 검토의 등록부와 수정 기록(N-번호) |
| `PLAN_GTK4_KEY_PREDISPATCH.md`, `PLAN_GTK4_SCROLLFIXED_ALLOCATION.md`, `PLAN_GTK4_SCROLLBAR_DRAG_SELECTS.md` | 2026-09 의 세 수정: 설계, 측정, 결과 |
| `HISTORY_LCL_GTK4_DEV.md`, `HISTORY_HANDOFF.md`, `HISTORY_TODO.md` | 지난 기록 |
| `ANAYLIZE_gtk4_need_implementation.md`, `lazarus/LCL_WIDGETSET_IMPLEMENTATION_AUDIT.md`, `lazarus/PLAN_GTK4_*` | 2026-03 ~ 07 의 구현 조사(그때의 기록) |

옛 절 번호: 이 문서의 §5–§12 를 가리키는 말은 `HISTORY_LCL_GTK4_DEV.md` 의 같은 번호를 본다. §12 의 구현 규칙은 `GTK4_LCL_RULES.md` 에 있다.
