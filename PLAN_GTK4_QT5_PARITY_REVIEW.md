# PLAN: GTK4 위젯셋의 Qt5 대비 구현 부족 전수 검토

**상태: 검토 완료(2026-12-23).** 결과는 `REVIEW_GTK4_VS_QT5_PARITY.md`, 수정은 `PLAN_GTK4_PARITY_FIXES.md`.

작성 2026-12-23. 기준 커밋 `13958a5`(main, 워킹 트리 깨끗). **검토 전용 계획이며 위젯셋 코드는 바꾸지 않는다.**
수정은 검토 결과를 보고 사용자가 항목을 고른 뒤 별도 계획서로 진행한다.

## 1. 목적과 범위

- 목적: `lazarus/lcl/interfaces/qt5` 가 하는 일 가운데 `lazarus/lcl/interfaces/gtk4` 가 하지 않거나 다르게 하는 것을
  전부 찾아 근거와 함께 한 문서에 등록한다. 사용자 지정 중점: **클립보드, 이벤트 전달**.
- 범위 안: WS 클래스, WinAPI/LCLIntf, 객체 계층(DC·폰트·리전·비트맵·커서), 클립보드, 드래그 앤 드롭, 이벤트/메시지 전달,
  캐럿, 테마, 타이머·소켓/파이프 핸들러, 트레이, 힌트, 화면/모니터, 디자이너 지원.
- 범위 밖: 코드 수정, `ide/`, Wayland, Qt5 자체 결함(발견하면 `TODO.md` 후보로만 기록), gtk4 에만 있는 기능,
  바인딩 유닛 전체 감사(검토 중 호출 경로에 걸린 래퍼만 본문 확인).

## 2. 출발점 (2026-12-23 실측)

| 항목 | gtk4 | qt5 |
| --- | --- | --- |
| 위젯셋 소스(바인딩 제외) | 44,504 줄 | 68,284 줄 (`qt56.pas` 바인딩 15,871 포함) |
| 위젯 구현 유닛 | `gtk4widgets.pas` 16,270 | `qtwidgets.pas` 21,250 |
| 객체 계층 | `gtk4objects.pas` 3,053 | `qtobjects.pas` 5,273 |
| WinAPI 구현 | `gtk4winapi.inc` 5,956 (192 함수) | `qtwinapi.inc` 7,258 (173 함수) |
| 테마 | `gtk4themes.pas` 475 | `qtthemes.pas` 1,439 |
| 등록 WS 클래스 | 79 | 97 |

자동 이름 대조에서 나온 **단서**(판정이 아니다. 전부 본문 대조로 확인해야 한다).
**정정(2026-12-23 단계 A)**: 아래 중 "19개 클래스"·"메서드 31개"·메시지 상수 항목은 단계 A 의 등록·상속 해석과 대소문자 무시 재검색으로
바뀌었다. 정본은 `REVIEW_GTK4_VS_QT5_PARITY.md` §A.2–A.4.

- qt5 에만 등록된 WS 기반 클래스 19개: `TWSCustomControl`, `TWSScrollBox`, `TWSHintWindow`, `TWSCheckBox`, `TWSRadioButton`,
  `TWSToggleBox`, `TWSGroupBox`, `TWSStaticText`, `TWSEdit`, `TWSMemo`, `TWSListBox`, `TWSComboBox`, `TWSForm`, `TWSFrame`,
  `TWSCustomFrame`, `TWSGraphicControl`, `TWSImageList`, `TWSScreen`, `TWSApplicationProperties`
  (gtk4 는 상위 클래스 등록으로 대신할 수 있다 — 클래스별 확인 대상).
- 같은 WS 클래스에서 qt5 에만 선언된 메서드 31개. 예: `TWSCustomListView` 의 `ItemSetPosition`, `TWSProgressBar.SetRangeStyle`
  (이름 차이일 수 있음), `TWSStatusBar` 패널 재생성, `TWSCustomFloatSpinEdit` 의 값 설정 계열, 대화상자 `ShowModal`
  (gtk4 는 다른 경로일 수 있음), `TWSCustomTrayIcon.GetCanvas`.
- WinAPI: qt5 에만 `SetMenu`. LCLIntf: qt5 에만 `CreateEmptyRegion`, `CreateStandardCursor`, 소켓 노티파이어 콜백 3종.
- 메시지 상수: qt5 소스에만 등장하는 것 — `LM_CHANGE`, `LM_DRAWITEM`, `LM_DRAWLISTITEM`, `LM_ENTER`, `LM_EXIT`, `LM_NCHITTEST`,
  `CN_COMMAND`, `LVN_ITEMCHANGING`, `NM_CLICK`, `SB_LEFT`/`SB_RIGHT`.
- gtk4 에 대응 유닛이 없는 qt5 유닛: `qtcaret.pas`(576), `qtwsdesigner.pp`(89), `qtx11.inc`(738).
- 이름 대조의 한계: gtk4 는 메서드가 **있어도** 본문이 상수 반환/빈 구현일 수 있다(2026-07 감사의 "Binding Stub Hazard
  Registry" 선례). 그래서 단계 2 는 이름이 아니라 본문을 본다.

이미 있는 자료(재사용하고, 같은 결론을 다시 보고하지 않는다):

- `lazarus/LCL_WIDGETSET_IMPLEMENTATION_AUDIT.md`(2026-07, `lcl/widgetset` 23개 기준 파일의 gtk2/qt5/gtk4 수동 감사)와
  `lazarus/PLAN_GTK4_IMPLEMENTATION_CANDIDATE_RECHECK.md` 상단 disposition.
- `TODO.md` G(키 전달), H(강제 할당), I(마우스 배달), 비작업 결정 항목. `HANDOFF_NEXT_SESSION.md` §3.
- 하네스: `example_gtk4_keymatrix_validation`, `example_gtk4_mousematrix_validation`, `example_gtk4_allocmatrix_validation`
  (3 위젯셋 동일 소스), 항목별 `example_gtk4_*_validation` 37개, KControls `tests/kmemo_cliptest`.
- 7월 감사가 **다루지 않은** 곳이 이번 검토의 주 대상이다: WinAPI/LCLIntf 본문, 객체 계층, 클립보드, 메시지 전달 경로.

## 3. 판정 방법

항목마다 세 단계를 거친다. 앞 단계에서 끝나는 항목은 뒤 단계를 하지 않는다.

1. **표면 대조(자동)**: 스크립트로 양쪽 선언·등록·메시지 송신 지점을 표로 만든다(python, 결과는 검토 문서 부록).
2. **본문 대조(수동)**: qt5 구현을 읽고 그 동작 목록을 만든 뒤 gtk4 본문에서 각 동작의 대응 코드를 `파일:행` 으로 찾는다.
   호출 경로에 있는 `lazgtk4.pas` 래퍼는 본문까지 확인한다.
3. **런타임 실측**: 본문만으로 판정이 갈리지 않거나 중점 영역(클립보드·이벤트)인 항목은 같은 테스트 소스를 gtk4/qt5(필요하면
   gtk2)로 빌드해 Xvfb 에서 로그를 비교한다. Xvfb 로 재현되지 않는 것(WM 포커스·grab, IME, HiDPI)은 사용자 실기 항목으로 넘긴다.

판정 값: `MISSING`(없음) · `PARTIAL`(일부만) · `DIFFERS`(동작이 다름) · `BACKEND_LIMIT`(GTK4 로 불가) · `EQUIVALENT` ·
`KNOWN`(기존 문서에 이미 있음, 번호 연결). 각 발견에는 qt5 근거, gtk4 근거, 사용자에게 보이는 영향, 심각도(상/중/하),
수정 규모 추정(소/중/대)을 붙인다. 실측하지 않은 판정은 "본문 대조만" 이라고 표시한다.

## 4. 작업 패키지

| WP | 대상 | 주요 확인 내용 | 깊이 |
| --- | --- | --- | --- |
| 0 | 기준선 | 7월 감사·RECHECK·TODO·HANDOFF 의 미결/한계 항목을 `KNOWN` 목록으로 정리 | 문서 |
| 1 | WS 표면 | 미등록 19 클래스가 상위 등록으로 실제 대체되는지, 메서드 31개의 실체, gtk4 WS 메서드 중 빈 본문/상수 반환 | 본문 |
| 2 | WinAPI·LCLIntf | 192 함수 본문 분류(구현/부분/상수 반환), qt5 본문과 인자·반환 의미 대조. GDI(리전, DC 상태, 비트맵/마스크, 텍스트, ROP), 창 관리, 시스템 메트릭/색, 모니터 | 본문 + 의심 항목 실측 |
| 3 | **클립보드·DnD** | 아래 §5 | 본문 + 실측 |
| 4 | **이벤트 전달** | 아래 §6 | 본문 + 실측 |
| 5 | 객체·기반 | 캐럿(`qtcaret` 대응), 테마 요소 범위, 커서, 폰트/텍스트 측정, 타이머, 소켓/파이프 핸들러, 트레이, 힌트 창, 디자이너 지원(`qtwsdesigner` 대응), 접근성 | 본문 |
| 6 | 종합 | 발견 등록부 정리, 우선순위, codex 교차검토와 전건 재검증, 사용자 실기 목록 | 문서 |

## 5. WP3 — 클립보드·드래그 앤 드롭 확인 목록

qt5 기준은 `TQtClipboard`(`qtobjects.pas:3829-4300`), gtk4 는 `gtk4winapi.inc:113-560` 과 `gtk4widgets.pas` 의 네이티브 에디트 경로.

- 형식: 텍스트(UTF-8/레거시 별칭), `text/html`, `text/rtf`, 비트맵/픽스맵(`CF_Bitmap`·`image/*` 변환), 사용자 등록 형식, 형식 목록 순서.
- 소유권: `ClipboardGetOwnerShip` 의 지연 제공(`OnRequestProc`), 소유 해제, 외부 소유자에게 뺏겼을 때 통지, 같은 프로세스 안 읽기.
- 선택 종류: `ctClipboard`, `ctPrimarySelection`, `ctSecondarySelection` 각각. qt5 의 X11 선택 잠금·`selectionTimer` 에 해당하는 보호가 필요한지.
- 읽기 경로: GTK4 비동기 읽기를 동기로 감싸는 중첩 루프의 타임아웃·재진입·대용량 데이터, 소유자가 응답하지 않을 때.
- 수명: 앱 종료 뒤 내용 유지(클립보드 매니저에 저장), 종료 중 요청.
- 네이티브 컨트롤: TEdit/TMemo/콤보/스핀의 Ctrl+C/X/V·컨텍스트 메뉴·가운데 클릭이 `LM_CUT/COPY/PASTE` 와 `OnChange` 로 이어지는지, ReadOnly·PasswordChar 처리.
- 드래그 앤 드롭: 파일 드롭(`OnDropFiles`, `DragAcceptFiles`), LCL 드래그 매니저(컨트롤 간 드래그, 도킹), 드래그 이미지, 외부 앱과의 텍스트 드래그.
- 실측: KControls `kmemo_cliptest` 를 기준선으로 쓰고, 빠진 경우(이미지·HTML·지연 제공·종료 뒤 유지)는 작은 3 위젯셋 하네스를 추가한다.

## 6. WP4 — 이벤트 전달 확인 목록

qt5 기준은 `TQtWidget.EventFilter` 와 `Slot*` 메서드, 컨트롤별 시그널 훅. qt5 가 보내는 메시지 전부를 표로 뽑고
(메시지 × 컨트롤 클래스 × 발생 조건) gtk4 의 송신 지점을 대응시킨다. 키·마우스는 기존 행렬 하네스 결과를 그대로 쓰고 빈 칸만 채운다.

- 마우스: enter/leave, 휠(가로·고해상도), X 버튼, 더블/트리플 클릭, 캡처, `LM_CONTEXTMENU`, `LM_NCHITTEST`, 비활성 컨트롤 위 클릭.
- 키: KeyDown/KeyUp/KeyPress/UTF8KeyPress, 단축키·액셀러레이터·Alt 니모닉, 데드 키, `LM_IM_COMPOSITION`, Tab/화살표 내비게이션(`TODO.md` G 와 연결).
- 포커스·활성화: `LM_SETFOCUS`/`LM_KILLFOCUS` 순서, `LM_ACTIVATE`, `CM_ENTER`/`CM_EXIT`, 앱 활성/비활성, 모달 창 전환.
- 창·배치: `LM_SIZE`, `LM_MOVE`, `LM_WINDOWPOSCHANGED`, `LM_SHOWWINDOW`, 창 상태(최소·최대·전체화면), `LM_CLOSEQUERY`, `LM_PAINT`/`LM_ERASEBKGND`.
- 변경 통지: `LM_CHANGED`/`CM_TEXTCHANGED`, `CBN_*`, `LBN_*`, `BN_CLICKED`, `TCN_SELCHANGING`(거부 가능 여부), `LVN_*`(특히 `LVN_ITEMCHANGING`), `NM_CLICK`, 트리/리스트 선택.
- 스크롤: `LM_HSCROLL`/`LM_VSCROLL` 의 코드 종류(`SB_LEFT`/`SB_RIGHT`, THUMBTRACK/THUMBPOSITION/ENDSCROLL) 와 발생 순서.
- 소유자 그리기: `LM_DRAWITEM`, `LM_DRAWLISTITEM`, `LM_MEASUREITEM`(리스트박스·콤보·리스트뷰·메뉴·상태바).
- 응용 수준: `Application.OnIdle`, `QueueAsyncCall`, 타이머 정밀도, `AddEventHandler`/`AddPipeEventHandler`/`AddProcessEventHandler`, 힌트 표시 타이밍.
- 실측: 메시지 기록 하네스(폼에 대표 컨트롤을 놓고 `WndProc` 로그, xdotool 구동)를 3 위젯셋으로 돌려 메시지 열을 비교한다.

## 7. 진행 순서와 게이트

1. **단계 A (WP0, 자동 표면 대조)**: `KNOWN` 목록과 표면 대조 표 완성. 게이트: 표의 qt5 쪽 항목 수가 소스에서 다시 센 값과 일치.
2. **단계 B (WP3, WP4 본문 대조)**: 중점 영역 먼저. 게이트: qt5 동작 목록의 모든 줄에 gtk4 근거 또는 "없음" 이 붙음.
3. **단계 C (WP3, WP4 실측)**: 하네스 작성·실행. 게이트: 같은 실행을 두 번 돌려 로그가 같음(타이밍 잡음 배제, 행렬은 단독 실행).
4. **단계 D (WP1, WP2, WP5 본문 대조)**: 의심 항목만 실측.
5. **단계 E (WP6)**: 등록부 정리 → codex(`gpt-6.2-sol`·medium, read-only) 교차검토 → 회신 전건을 코드로 재검증해 채택/기각 표 → 사용자 보고.

각 단계 끝에 사용자에게 중간 결과를 보고한다. 본문 대조는 영역별로 읽기 전용 보조 에이전트에 나눠 맡길 수 있으나,
그 결과도 codex 회신과 같이 `파일:행` 을 직접 열어 확인한 것만 등록부에 올린다.

## 8. 산출물

- `REVIEW_GTK4_VS_QT5_PARITY.md`(저장소 루트): 발견 등록부(영역별 표), `KNOWN` 연결, 실측 로그 요약, 교차검토 판정표, 사용자 실기 목록.
- 새 하네스(필요한 경우만): `lazarus/example_gtk4_clipmatrix_validation/`, `lazarus/example_gtk4_msgmatrix_validation/`.
- 자동 대조 스크립트는 `tools/parity/` 에 둔다(단계 A 에서 하네스보다 먼저 필요해 위치를 바꿈). 빌드 산출물과 `*.log` 는 커밋하지 않는다.
- 커밋은 사용자가 요청할 때만, 파일을 명시해 add 한다.

## 9. 위험과 제약

- 줄 수·이름 차이는 부족의 증거가 아니다(Qt 는 바인딩과 X11 보조 코드가 크고, GTK4 는 구조가 다르다). 모든 발견은 본문 근거가 있어야 한다.
- Xvfb 에는 창 관리자가 없어 포커스·활성화·grab 계열은 실측이 제한된다 → 실기 목록으로 분리.
- Qt5 가 기준이지만 Qt5 가 틀린 경우가 있다(`TODO.md` B7–B9). gtk2 와 LCL 계약 주석을 함께 보고, Qt5 만 다른 경우는 발견에서 뺀다.
- 설치된 `lcl-qt5` 는 `4.4+dfsg-8` 이고 저장소 qt5 소스와 같은 판인지 단계 A 에서 확인한다(다르면 저장소 소스로 qt5 를 빌드).

## 10. 사용자 결정이 필요한 것

1. 실측 범위: 클립보드·이벤트는 실측까지, 나머지는 본문 대조 + 의심 항목만 실측(이 계획의 기본값).
2. 새 하네스 2개를 저장소에 추가하는 것.
3. 본문 대조를 읽기 전용 보조 에이전트로 병렬 진행하는 것.
