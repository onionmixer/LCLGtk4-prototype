# TODO — LCL_GTK4 의 열린 항목

갱신: 2026-12-30. 열린 것만 적는다. 끝난 항목(G, J, 그리고 H·I 가운데 고친 것)의 기록은 `HISTORY_TODO.md` 에 있다.
다음 작업으로 정해 둔 것은 없다. 무엇을 고칠지는 `PLAN_GTK4_TEST_MATRIX.md` §1 의 기준으로 정하고, 실제 사용에서 나온 문제가 먼저다.
B·E 번호는 KControls 저장소의 `CLIPBOARD_MULTIBYTE_REPORT.md` 와 같다.

## 실기로 볼 것 (사용자)

- IDE 와 tomboy-ng: 한글 입력(조합 중 Return·Space·다른 곳 누르기), 편집란·콤보 누르기와 끌어 선택하기, 목록 뷰의 화살표 키와 이름 바꾸기.
- 항목별 목록은 `PLAN_GTK4_PARITY_FIXES.md` §7.

## H. 강제 할당의 나머지 (`PLAN_GTK4_SCROLLFIXED_ALLOCATION.md` §5-C)

`allocmatrix` 로 2026-12-30 에 다시 쟀다. 모두 화면에 보이는 증상은 확인되지 않았다.

- **H1** 스크롤하지 않는 위젯에 강제로 준 크기가 GTK 가 정하는 크기와 다르다:
  - `TProgressBar`: 높이를 400 → 300 으로 줄이면 GTK 는 400 으로 되돌리려 한다(`InitializeWidget` 의 `set_size_request` 가 처음 크기로 남는다).
  - `TStatusBar`: 강제 25, GTK 16. 강제 할당이 표시를 유지하는 것일 수 있으니 건드리지 않는다.
  - `TPairSplitterSide`: 위젯셋의 `SetBounds` 를 직접 부를 때만 다르다.
  - `TStaticText` 의 2픽셀 차이는 이제 나오지 않는다.
- **H4** `FPaintArea` 의 강제 할당은 스크롤 컨테이너에서 오버레이 크기와 다르다. 그리지도 입력을 받지도 않는 위젯이라 증상이 없다.

고쳐진 것: H2(`670a720`), H3(늦게 만든 스크롤 컨트롤의 범위 — `39c35ac` 에서 배치 뒤 다시 계산한다, 다시 재서 확인).

## I. 마우스 배달의 나머지 (`PLAN_GTK4_SCROLLBAR_DRAG_SELECTS.md` §4)

"잼" 은 `mousematrix` 의 2026-12-30 결과, "소스" 는 코드만 확인한 것이다.

- **H** 힌트 창(`TGtk4HintWindow`)이 포인터 아래에 뜨면 누름을 가로챈다. `TTreeView` 의 노드 툴팁이 떠 있으면 클릭이 트리에 오지 않는다(잼: `treeview/client` 누름 0, qt5 1). qt5 의 툴팁은 입력을 받지 않는다.
- **B'** `TListView` 의 클라이언트 원점이 머리글을 포함한다(잼: 같은 점이 y=192, qt5 170).
- **B''** 노트북 탭을 누른 좌표가 탭 컨트롤 기준이다(잼: y=9, qt5 −28).
- **N** `TListBox` 의 겹침 스크롤 막대: 막대가 드러나지 않은 채로 그 자리를 누르면 목록이 눌려 줄이 선택된다(잼: `listbox/vthumb` 에서 `ItemIndex` 9 → 1, qt5 는 스크롤). `TCheckListBox` 도 같은 구조다(소스). 메모는 `6adf60e`·`7d6c8a7` 에서 고쳤다.
- **Q** 자식의 `OnMouseDown` 에서 부모가 마우스를 잡으면(`SetCaptureControl`) 부모는 이동은 받지만 뗌은 받지 못한다(소스).
- 스크롤 계열 컨트롤의 `BorderStyle` 테두리가 GtkFixed 에 붙어, 그리는 원점과 자식의 원점이 1픽셀 어긋난다. `getClientRect` 는 이 테두리와 왼쪽·위쪽 스크롤 막대를 빼지 않는다(소스).
- LCL 공통: `TWinControl.ControlAtPos` 의 재귀는 `ClientOrigin` 이 스크롤 양을 담는다고 가정한다(`wincontrol.inc`). 스크롤된 자식 안에서 어긋나며 qt5·gtk2 도 같다.

고쳐진 것: I(메모 밖에서 놓은 뗌 — 다시 재서 확인), J(폼의 스크롤 막대, N-241), L(`GetScrollbarVisible`, A-WIN-12), M(`GetScrollPos` — 메모·목록 상자 모두 다시 재서 확인), O(단추의 이동 좌표), P(단추의 누름·뗌).

## 그 밖에 적어 둔 것

- `PLAN_GTK4_TEST_MATRIX.md` §11 끝, §13 끝: 폼 안에 넣은 폼의 `ClientWidth`, 아이콘 보기의 흐름 방향, 자동 막대가 있는 목록의 `ClientWidth`, `AutoSize` 단추의 폭과 체크 상자의 높이.
- 알려진 차이 427칸: `tools/parity/matrix/known.txt`.
- N-번호의 한계: `PLAN_GTK4_PARITY_FIXES.md` §5(마지막 N-299).

## 고치지 않기로 한 것

- 편집란·스핀·편집형 콤보의 글자 키에는 `OnKeyDown` 이 오지 않는다(2026-09-02 사용자 결정). 입력기가 누름을 먼저 갖기 때문이다. `OnKeyPress`·`OnUTF8KeyPress` 는 온다. 그 밖의 컨트롤에는 2026-12 부터 `OnKeyDown` 이 온다.
- `LM_MOUSEENTER`·`LM_MOUSELEAVE`(E-IN-07, 2026-12-25), 체크 목록의 이동 키(2026-12-29), N-297(2026-12-28), IDE 의 "no pascal code found" 로그(2026-12-29).

---

# 이 저장소 밖의 항목

## B9. [LCL Qt5 업스트림] 포커스 없는 편집 콤보에서 `SelStart`/`SelLength` 설정이 유지되지 않는다

- 상태: **미수정(업스트림)**. GTK4 위젯셋과 무관. QT5 하네스 기준선(`baseline_qt5.txt`)에 2건 등록.
- 발견: 2026-09-02, GTK4 콤보 선택 트랜잭션(Phase 7 ②) 검증의 QT5 대조군에서.
- 환경: Lazarus 4.4 (`lcl-utils 4.4+dfsg-2`, `/usr/lib/lazarus/4.4`), Qt 5.15.3, X11(xcb).

### 증상
`TComboBox`(csDropDown, 편집 가능)가 **포커스를 갖지 않은 상태**에서:

| 조작 | 기대(GTK2/Win32/GTK4) | Qt5 실측 |
|---|---|---|
| `SelStart := 1; SelLength := 3` | `SelText = '력 텍'`(1..3) | `SelText = '입력 '`(0..2) |
| `SelStart := 5` (단독) | `SelStart = 5` | 200ms 뒤 `SelStart = 0` |

포커스된 콤보와 `TEdit`(포커스 유무 모두)은 정상.

### 재현
KControls 저장소 `tests/kmemo_cliptest/run_cliptest.sh qt5` → `TestComboSelection`의
`combo unfocused SelStart := 1; SelLength := 3: SelText`, `combo unfocused SelStart := 5 alone: SelStart after 200ms`
(텍스트 `입력 텍스트 선택`, 두 번째 콤보 `C2`에 포커스를 주지 않고 설정).

### 원인(소스 확인, `/usr/lib/lazarus/4.4/lcl/interfaces/qt5/`)
1. `qtwsstdctrls.pp` `TQtWSCustomComboBox.SetSelStart`(1558-1574): `QtEdit.setSelection(NewStart, 0)`.
2. `qtwidgets.pas` `TQtComboBox.setSelection`(11568) → `TQtLineEdit.setSelection`: `ALength > 0`이면
   `QLineEdit_setSelection`, 아니면 **`setCursorPosition(AStart)`** — 커서만 옮기고
   `CachedSelectionStart`는 갱신하지 않는다.
3. `qtwidgets.pas` `TQtLineEdit.getSelectionStart`: 선택이 없고 **포커스가 없으면**
   `CachedSelectionStart <> -1`일 때 그 캐시를 돌려준다(커서 위치가 아니라).
   → 비포커스 상태에서 `SelStart := 5` 뒤 `SelStart`를 읽으면 stale 캐시(0).
4. `TQtWSCustomComboBox.SetSelLength`(1576-1590): `AStart := GetSelStart(...)` = stale 0 →
   `setSelection(0, 3)` → 0..2 선택.

포커스가 있으면 3의 분기가 커서 위치를 돌려주므로 정상이다. `TEdit`(`TQtWSCustomEdit`)은 다른 경로라
증상이 없다.

### 수정 방향(업스트림 제안용)
- `TQtLineEdit.setSelection`/`setCursorPosition`에서 비포커스일 때 `CachedSelectionStart`(및 길이 캐시)를
  함께 갱신하거나, `getSelectionStart`가 비포커스에서도 실제 `cursorPosition`을 우선하도록 변경.
- 회귀 확인: 위 하네스 2건 + 포커스된 콤보/`TEdit` 시나리오(`TestNativeSelection`, `TestComboSelection`).

---

## B7 / B8. [LCL Qt5 업스트림] 클립보드 관련 (참고)

- **B7**: 외부 소유자가 `text/rtf`만 제공하면 LCL Qt5 클립보드가 이를 인지하지 못한다. 하네스는 GTK4 헬퍼로
  `text + text/rtf`를 함께 제공해 우회.
- **B8**: `TMemo.SelectAll`+`CopyToClipboard`에서 마지막 문자(`é`)가 누락 — Qt5 `SelectAll`이 UTF-16 코드
  유닛이 아니라 코드포인트 수로 길이를 잡는 문제. 기준선 2건.
- 상세: KControls `CLIPBOARD_MULTIBYTE_REPORT.md` §B7/B8.

---

## E1. [환경] GTK4 앱의 PRIMARY 선택을 gnome-terminal 3.44(VTE)에 가운데 클릭으로 붙여넣기 실패

- 순수 GTK4 `GtkEntry`에서도 동일, GTK3는 정상 → 이 포트와 무관(GTK 4.6.9 X11 소유자 ↔ VTE 0.68 요청 방식).
- 소유자 쪽 검증: PRIMARY 타깃(`UTF8_STRING`, `TEXT`, `STRING`, `text/plain;charset=utf-8`, `text/plain`)과
  GTK3 클립보드 API 읽기는 정상. 배포판 GTK4가 `G_ENABLE_DEBUG` 없이 빌드되어 `GDK_DEBUG=clipboard` 불가 →
  귀책 확정에는 X 프로토콜 추적 필요.

