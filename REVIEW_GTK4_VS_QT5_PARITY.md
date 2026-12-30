# REVIEW: GTK4 위젯셋의 Qt5 대비 구현 부족 검토 — 발견 등록부

계획서: `PLAN_GTK4_QT5_PARITY_REVIEW.md`. 기준 커밋 `13958a5`. 검토 전용(위젯셋 코드 무변경).
판정 값: `MISSING` · `PARTIAL` · `DIFFERS` · `BACKEND_LIMIT` · `EQUIVALENT` · `KNOWN`. "단서"는 아직 판정 전인 항목이다.

진행: **단계 A–E 완료(2026-12-23)**. 요약은 §B, 발견 표는 §C–§J, 실측 방법은 §K, 사용자 실기 확인 목록은 §L, 교차 검토 결과는 §N.
발견 표는 **`13958a5` 때의 상태**다. 그 뒤 고친 것은 `PLAN_GTK4_PARITY_FIXES.md`(§3 처분, §5 결과)에서 찾는다.

---

## A. 단계 A — 기준선과 표면 대조

### A.1 기준 확인

- 저장소 `lazarus/lcl/interfaces/qt5` 는 설치본 `/usr/lib/lazarus/4.4/lcl/interfaces/qt5`(`lcl-qt5 4.4+dfsg-8`)와 소스가 같다
  (`diff -rq`: `Makefile` 과 `cbindings/COPYING.TXT` 만 다름). 실측에는 설치본 qt5 를 그대로 쓸 수 있다.
- 저장소에 gtk2·qt5·gtk4·nogui 빌드 유닛이 있다(`lazarus/lcl/units/x86_64-linux/{gtk2,qt5,gtk4,nogui}`). gtk2 소스도 저장소(미추적 벤더 트리)에 있어 세 번째 기준으로 쓴다.
- 도구: `tools/parity/`(`pascommon.py`, `ws_surface.py`, `api_surface.py`, `msg_surface.py`). 읽기 전용이며 출력은 재생성할 수 있어 저장하지 않는다.
  실행: `cd tools/parity && python3 ws_surface.py` / `api_surface.py --bodies` / `msg_surface.py [--sites 이름]`.
- 도구의 한계(판정에 쓰지 않는 이유):
  - 본문 분류(`EMPTY`/`CONST`/`INHERITED`/`SHORT`/`IMPL`)는 주석과 컴파일러 지시문을 지운 뒤 문장 줄 수로 나눈 **선별용**이다.
    `{$IFDEF}` 양쪽 가지가 모두 보이고, 여러 `begin` 가지가 있으면 마지막 것을 센다. 실제 오분류 2종을 확인했다:
    `TGtk4WidgetSet.SetCursorPos`(X11 `XWarpPointer` 구현인데 `CONST`), qt5 의 `PeekMessage`/`EnableScrollBar`/`CallNextHookEx`
    (지시문 안 `WriteLn` 때문에 `SHORT` 지만 실제는 미구현).
  - 메시지 표는 상수 **언급 횟수**다. 배열·계산·`LCLMessageGlue` 로 보내는 경우는 잡히지 않는다.

### A.2 WS 클래스 표면

방법: 세 위젯셋의 `RegisterWSComponent` 호출(주석 제외)로 LCL 클래스 → WS 클래스 대응을 뽑고, `wslclclasses.pp` 의 동작대로
(위젯셋 WS 클래스의 파스칼 상속 사슬 → 없으면 LCL 부모 클래스에 등록된 WS 클래스) `TWS*` 가상 메서드별 실제 구현 위치를 해석했다.

- 게이트: 등록 수 gtk2 42 · qt5 47 · gtk4 51 — 별도 `grep` 재집계와 일치. 해석 행 수 551(LCL 클래스 × 가상 메서드).
- **계획서 §2 단서의 정정**: "qt5 에만 등록된 WS 기반 클래스 19개"는 **선언**을 센 것이었다. 등록 기준으로는 gtk4 가 오히려 많고,
  qt5 에만 등록된 LCL 클래스는 2개뿐이다. "같은 클래스에서 qt5 에만 선언된 메서드 31개"도 대부분 Qt 전용 보조 메서드였고,
  LCL 이 호출하는 가상 메서드 기준으로는 아래 1건이다.

| # | 항목 | qt5 | gtk4 | 상태 |
| --- | --- | --- | --- | --- |
| A2-1 | `TSelectDirectoryDialog` 등록 | `TQtWSSelectDirectoryDialog` | 미등록(의도). `gtk4wsfactory.pas:273-281` 주석: VClass 슬롯 문제로 `TOpenDialog` 의 WS 클래스에 맡기고 `TGtk4FileDialog.Create` 가 LCL 타입으로 폴더 선택을 정함. gtk2 도 미등록 | `EQUIVALENT`(본문 대조만) |
| A2-2 | `TCustomRubberBand` 등록 | `TQtWSCustomRubberBand`(네이티브) | `RegisterCustomRubberBand` 가 `False`(`gtk4wsfactory.pas:591-594`). gtk2 도 미등록 | 단서 → WP5 |
| A2-3 | `TWSCustomTrayIcon.GetCanvas` | `qtwsextctrls.pp:368` | 재정의 없음(기본 구현). gtk2 도 없음 | 단서 → WP5 |
| A2-4 | MDI 7 메서드(`ActiveMDIChild`, `Cascade`, `GetClientHandle`, `Next`, `Previous`, `Tile`, `MDIChildCount`) | `qtwsforms.pp:726-913` 실제 본문 | 상수 반환(`gtk4wsforms.pp:704-741`) | `KNOWN`(`LCL_GTK4_DEV.md` §5.3 B). 단, 그 문서의 "GTK2/Qt5도 동일"은 Qt5 에 대해 **맞지 않는다** — WP1 에서 Qt5 MDI 동작 범위 확인 |
| A2-5 | `TDragImageListResolution.EndDrag` 등 드래그 이미지 | `qtwscontrols.pp:832` → `DragImageList_*`(`qtobject.inc:1757-1820`) | 빈 본문/상수(`gtk4wscontrols.pp:874-`) | `KNOWN`(`LCL_GTK4_DEV.md` §5.3 C "드래그 이미지 시각화") → WP3 에서 드래그 전체와 함께 재확인 |
| A2-6 | `TCustomPage.UpdateProperties` | 41줄(`qtpagecontrol.inc:96`) | 2줄(`gtk4wscomctrls.pp:2133`) | 단서 → WP1 |
| A2-7 | `TMenuItem.CreateHandle` / `TPopupMenu.CreateHandle` | 23줄 / 30줄 | 2줄 / 1줄(다른 구조일 수 있음) | 단서 → WP1 |

그 밖의 결과: gtk4 가 `TWS` 기본으로 떨어지는데 gtk2 만 구현한 가상 메서드는 없다. 양쪽 모두 구현이 있는 358쌍과 gtk4 가 짧은
106쌍은 2026-07 감사가 본문을 대조했으므로 WP1 에서는 감사 이후 바뀐 것과 위 단서만 본다.

### A.3 TWidgetSet 표면 (WinAPI · LCLIntf · interfacebase)

기준 목록 344개(`winapih.inc` + `lclintfh.inc` + `TWidgetSet` 가상 메서드). 재정의 수 gtk2 329(보조 멤버 포함) · qt5 279 · gtk4 272.

| # | 항목 | qt5 | gtk4 | 상태 |
| --- | --- | --- | --- | --- |
| A3-1 | `SetMenu` | `qtwinapi.inc:6056`(메뉴바 교체·기하 갱신) | 재정의 없음(기본 `False`). gtk2 도 없음 | 단서 → WP2(호출처 확인) |
| A3-2 | `CreateEmptyRegion` | `qtlclintf.inc:216` | 기본 구현 `CreateRectRGN(0,0,0,0)`(`intfbaselcl.inc:100`) | 단서 → WP2(빈 리전 의미가 같은지) |
| A3-3 | `ReleaseDesignerDC` | 상수 1 | 기본 구현 `ReleaseDC` | 단서 → WP5(디자이너 DC 쌍) |
| A3-4 | `SetWindowRgn` | `qtwinapi.inc:6335`(`setMask`) | 0 반환(`gtk4winapi.inc:5536`) | `KNOWN`(`LCL_GTK4_DEV.md` §5.3 C 플랫폼 한계) |
| A3-5 | `PeekMessage`, `EnableScrollBar`, `CallNextHookEx` | 미구현 | 미구현 | `EQUIVALENT` |
| A3-6 | gtk4 본문이 3줄 이하이고 qt5 가 긴 것: `CreateFontIndirectEx`, `DrawFrameControl`, `DrawFocusRect`, `SetParent`, `GetDesignerDC`, `AppRun`, `AppTerminate`, `DCSetPixel`, `DCSetAntialiasing`, `LineTo`, `MoveToEx`, `Arc`, `PtInRegion`, `GetBkColor`, `GetTextColor`, `GetROP2` | — | 대부분 DC 객체 메서드로 위임하는 구조로 보임 | 단서 → WP2(위임 대상 본문 확인) |
| A3-7 | gtk2 만 재정의: `EnumFontFamilies`, `GetTextExtentExPoint`, `AllocateHWnd`/`DeallocateHWnd`, `CreateRegionCopy`, `DCClipRegionValid`, `GetAppHandle`, `PassCmdLineOptions` | 없음 | 없음 | 범위 밖(Qt5 대비 아님) — 참고로만 기록 |

qt5 `TQtWidgetSet` 에만 있는 응용 수준 기능(단계 B/D 의 조사 대상으로 넘김):

- 전역 단축키 액션(`AddGlobalAction`/`ShortcutInGlobalActions`/`TriggerGlobalAction`, `qtobject.inc:1634-1720`) → WP4.
- 응용 이벤트 필터와 포커스 변경(`EventFilter` 163줄, `FocusChanged` 101줄, `qtobject.inc:660-1060`) → WP4.
- 세션 종료 요청(`SlotCommitDataRequest`/`SlotSaveDataRequest`, `qtobject.inc:1245-1285`; `OnQueryEndSession`/`OnEndSession`) → WP4.
- 모달 중 stay-on-top 해제/복원(`QtRemoveStayOnTop`/`QtRestoreStayOnTop`), 힌트 창 일괄 숨김/복원(`HideAllHints`/`RestoreAllHints`) → WP5.
- 소켓 노티파이어 콜백 3종은 qt5 의 `AddEventHandler` 구현 수단이다. gtk4 는 `AddEventHandler`/`AddPipeEventHandler` 본문이 있으므로 WP4 에서 동작을 비교한다.

### A.4 메시지 표면 (단서 목록)

LCL 메시지·통지 상수의 위젯셋별 언급 수(주석 제외, 대소문자 무시). **계획서 §2 의 메시지 단서는 대소문자를 구분한 검색이라 틀린
항목이 있었다**(`LM_CHANGE`, `LM_EXIT` 는 qt5 전용이 아님). 정정한 목록:

- qt5 와 gtk2 가 쓰고 gtk4 가 쓰지 않는 것: `LM_DRAWITEM`, `LM_ENTER`, `CBN_CLOSEUP`/`CBN_DROPDOWN`(gtk4 는 `LCLSendDropDownMsg`/`LCLSendCloseUpMsg` 사용 — 동등 가능),
  `MK_DOUBLECLICK`/`MK_TRIPLECLICK`/`MK_QUADCLICK`(마우스 메시지의 클릭 횟수 플래그), `SB_LEFT`/`SB_RIGHT`, `SB_POLICY_DISCONTINUOUS`,
  `SIZE_MINIMIZED`(`LM_SIZE` 의 최소화 상태), `SWP_NOZORDER`, `SW_SHOW`.
- qt5 만 쓰는 것: `LM_NCHITTEST`, `LVN_ITEMCHANGING`, `NM_CLICK`, `SB_POLICY_CONTINUOUS`, `SWP_NOACTIVATE`/`SWP_NOREDRAW`, `SW_SCROLLCHILDREN`.
- 언급 수 차이가 큰 것(qt5/gtk4): `LM_CHANGED` 12/7, `LM_HSCROLL` 10/3, `LM_VSCROLL` 4/3, `LM_ACTIVATE` 5/1(+ gtk4 `LCLSendActivateMsg` 2),
  `LM_SETFOCUS` 4/1, `LM_KILLFOCUS` 3/1, `LM_CLICKED` 4/1, `DeliverMessage` 호출 84/30.
- gtk2 만 쓰는 것(Qt5 대비 아님, 참고): `LM_DROPFILES`, `LM_WINDOWPOSCHANGED`, `LM_ERASEBKGND`, `LM_CONFIGUREEVENT`, `LVN_INSERTITEM`/`LVN_DELETEITEM` 등.
  qt5 가 다른 경로(예: `TCustomForm.IntfDropFiles`)로 같은 일을 하는지는 WP3/WP4 에서 확인한다.

이 목록은 WP4 의 (메시지 × 컨트롤 × 발생 조건) 표를 만들 때 빠뜨리지 않기 위한 점검표로만 쓴다.

### A.5 `KNOWN` 기준선

발견을 등록할 때마다 아래 문서를 검색해 이미 있는 항목이면 `KNOWN` 으로 연결한다(목록을 미리 복제하지 않는다 — 문서가 정본).

| 문서 | 내용 | 비고 |
| --- | --- | --- |
| `TODO.md` G1–G7 | 키 전달 2차 범위(리스트/콤보 space·Return, 비텍스트 위젯 IM 소비, 화살표/Tab, `TMemo.OnChange`, 콤보 Up/Down, Ctrl+문자, 스핀) | 착수는 사용자 결정 대기 |
| `TODO.md` H1, H3, H4 | 강제 할당 잔여 | H2 는 해결 |
| `TODO.md` I(H, B'/B'', I, J, L, M, N, O, P, Q, CSS border) | 마우스 배달 잔여 | |
| `TODO.md` 비작업 결정 | 일반 문자 키 `OnKeyDown` 미전달 | 사용자 결정(2026-09-02) |
| `HANDOFF_NEXT_SESSION.md` §3-2, §3-3 | 디자인 모드 클릭 시각 잔상, Wayland 팝업 | 보류 |
| `LCL_GTK4_DEV.md` §5.3 B/C | MDI, 콤보 `DropDownCount`/`ItemHeight`, `SetWindowRgn`, 드래그 이미지, `MenuItemSetRightJustify`, Wayland `SetCursorPos` | 일부 서술은 재확인 필요(A2-4) |
| `lazarus/LCL_WIDGETSET_IMPLEMENTATION_AUDIT.md` | WS 메서드별 판정(태그 수: `usable_with_limits` 164, `partial` 51, `stub_or_noop` 14, `missing` 31, `backend_limited` 25, `needs_runtime_test` 10) | 2026-07-09 기준. 이후 수정은 `PLAN_GTK4_IMPLEMENTATION_CANDIDATE_RECHECK.md` 상단 disposition 이 정본 |
| `lazarus/PLAN_GTK4_IMPLEMENTATION_CANDIDATE_RECHECK.md` | 백로그 재감사 결과: 미해결 0, backend 한계 = `fdApplyButton`, `TEdit.CanUndo` 근사 | |

### A.6 단계 B 로 넘기는 것

- WP3(클립보드·DnD): `TQtClipboard`(`qtobjects.pas:3829-4300`) 동작 목록 ↔ `gtk4winapi.inc:113-560`. 드래그 이미지(A2-5), `LM_DROPFILES` 경로.
- WP4(이벤트): §A.4 점검표, §A.3 의 응용 수준 기능 3종, `DeliverMessage` 송신 지점 전수(qt5 84 ↔ gtk4 30).

---

## B. 요약

검토 범위는 계획서의 WP1–WP5 전부다. 클립보드와 이벤트 전달은 세 위젯셋(gtk4·qt5·gtk2)으로 같은 프로그램을 빌드해 Xvfb 에서 실측했고,
나머지는 본문 대조 뒤 의심 항목만 실측했다.

표의 열:
- **확인** — `실측`: 하네스 로그로 세 위젯셋을 비교해 재현. `코드`: 인용한 gtk4 본문을 직접 읽어 서술과 일치함을 확인(동작은 미실측).
  `인용`: 인용 줄이 실제로 그 내용인지 기계 대조만 함(판단은 보조 조사 결과에 의존 — 착수 전에 다시 읽을 것).
- **심각도** — 상: 흔한 코드 경로가 틀리게 동작하거나 응용이 멈춤. 중: 특정 기능·속성이 동작하지 않음. 하: 드문 경로나 표시 차이.
- **규모** — 소: 한 함수 안. 중: 여러 지점 또는 설계 선택 필요. 대: 새 구현.

핵심 결론:

1. **클립보드 기본 경로는 동등하다.** 텍스트·HTML·그림·사용자 형식의 복사와 붙여넣기는 세 위젯셋이 같은 결과를 냈다.
   차이는 세 가지다: 응답 없는 소유자에서의 무한 대기(C-CL-03, 상), 빈 문자열로 비우기 실패(C-CL-01), 복사할 때마다 제공자 참조가 새는 것(C-CL-08, 코드 확인).
2. **이벤트 전달에는 실측으로 확인된 누락이 여럿 있다.** 심각도 상: 확장 마우스 버튼 미전달과 그 뒤 클릭 오배달(E-IN-02, E-IN-14),
   문장 부호 키의 가상 키 코드 오류(E-IN-03), 드롭다운 목록 콤보의 `OnSelect` 미발생(E-NT-03), ListView `OnItemChecked` 미발생(E-NT-14).
3. **GDI 계층에 실측으로 확인된 오동작이 있다.** 빈 결과의 클립 영역(A-GDI-07), 도형 뒤 `LineTo`(A-GDI-14), `SetBkColor` 의 브러시 변조(A-GDI-12),
   `Screen.Fonts` 비어 있음(A-GDI-21). 직접 그리는 컨트롤과 서드파티 컴포넌트에 영향이 크다.
4. **컨트롤 동작**: `Sorted` 목록이 정렬되지 않음(W-20), 리스트 상자 자동 선택(W-19), 체크박스 통지 차이(E-NT-09, E-NT-10).
5. **창 관리**: 폼 위치 미적용(E-WA-01), 최소화 미보고(E-WA-03), 항상 위·아이콘·작업 표시줄 숨김이 빈 바인딩(E-WA-06~08).
   뒤의 셋은 GTK 4.6 API 에는 없지만 X11 속성으로 구현할 수 있다.
6. 파일 드롭의 동작 마스크 오류(C-DD-01)는 코드로만 확인했다. 실기에서 가장 먼저 확인할 항목이다.

건수(§C–§J, 중복 참조 행 포함): 심각도 상 14건 · 중 81건 · 하 99건. 확인 수준: 실측 59건 · 코드 118건 · 인용 23건.

이 문서는 검토 결과다. 수정은 하지 않았고, 착수 순서는 §M 의 제안을 보고 사용자가 정한다.

## C. 클립보드 (WP3, 실측)

하네스 `lazarus/example_gtk4_clipmatrix_validation`(§K.1). 시나리오 S1–S15 를 세 위젯셋에서 2회씩 실행했고 로그가 회차 간 동일했다.

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| C-CL-01 | `DIFFERS` | `Clipboard.AsText := ''` 가 클립보드를 바꾸지 못한다. 크기 0 인 형식은 제공자를 만들지 않아 소유권 획득이 실패하고 이전 내용이 남는다. 실측 S3: `first` 설정 뒤 빈 문자열 설정 → 외부에서 읽으면 gtk4 는 여전히 `first`, gtk2 는 빈 값, qt5 는 NUL 1바이트 | `qtobjects.pas:3829-4300` | `gtk4winapi.inc:432-514` | 실측 | 중 | 소 |
| C-CL-03 | `DIFFERS` | `ClipboardGetData` 가 시한 없는 중첩 메인 루프로 기다린다. 실측 S13(소유자 프로세스를 SIGSTOP): gtk4 는 `run.sh` 의 45초 한도에서 강제 종료되고, 따로 150초를 준 수동 실행에서도 돌아오지 않음, qt5 는 20초 안, gtk2 는 2초 안에 빈 값으로 복귀. 붙여넣기 한 번에 응용이 멈춘다. 중첩 루프 중 타이머·입력이 처리되는 재진입은 코드상 가능하나 gtk4 실측에서는 관찰되지 않았다(gtk2 는 관찰됨) | `qtobjects.pas:3829-4300` | `gtk4winapi.inc:198-315` | 실측 | 상 | 소 |
| C-CL-04 | `EQUIVALENT` | `OnRequest` 방식 소유(지연 제공)는 gtk4·qt5 모두 복사 시점에 데이터를 받아 굳힌다(gtk2 만 외부가 읽을 때 호출). 실측 S7 에서 qt5 가 한 번 더 호출한 것은 지연 제공이 아니라 자체 변경 감지(`IsClipboardChanged` 가 `Clipboard.AsText` 를 읽음)로 보인다 — 교차 검토 지적으로 정정 | `qtobjects.pas:3886-3892`, `qtobjects.pas:3974-4002` | `gtk4winapi.inc:432-514` | 실측 | — | — |
| C-CL-05 | `DIFFERS` | 형식 목록·바이트 세부 차이(실측): gtk4 는 `MULTIPLE` 대상이 없고(GDK4), `image/bmp` 가 566바이트(qt5·gtk2 438), 사용자 형식의 끝 NUL 은 gtk4·gtk2 가 보존(qt5 는 1바이트 잘라냄), 빈 클립보드에서 `ClipboardGetFormats` 가 `False` | — | `gtk4winapi.inc:317-392` | 실측 | 하 | — |
| C-CL-08 | `DIFFERS` | 복사할 때마다 합성 제공자의 참조 하나가 해제되지 않는다. `gdk_clipboard_set_content` 는 제공자를 빌려 쓰는데(transfer none) 코드는 "클립보드가 소유권을 가져간다"고 보고 unref 하지 않는다 → 복사한 데이터(그림 포함)가 프로세스 종료까지 남는다(교차 검토 지적, GDK 문서 주석으로 확인. 누수량은 미실측) | — | `gtk4winapi.inc:500-506` | 코드 | 중 | 소 |
| C-CL-02 | `EQUIVALENT` | 종료 시 클립보드 내용 보존: 세 위젯셋 모두 종료 뒤 내용이 사라지고 클립보드 관리자에 `SAVE_TARGETS` 를 요청하지 않는다(실측 S14, 관리자 대역 `cmgr` 가 요청을 기록하는지는 파이썬 GtkApplication 으로 검증). 본문 대조 단계의 "qt5 는 보존" 추정은 실측으로 기각 | — | `gtk4winapi.inc:432-514` | 실측 | — | — |
| C-CL-06 | `EQUIVALENT` | 텍스트(한글 포함)·HTML·PNG·사용자 형식의 쓰기와 읽기, PRIMARY 분리, 자기 내용 되읽기는 세 위젯셋이 같은 결과(S1·S2·S4·S6·S8·S10·S11·S12). SECONDARY 는 gtk4·qt5 모두 PRIMARY 로 대응(gtk2 만 실제 SECONDARY) | — | — | 실측 | — | — |
| C-CL-07 | `BACKEND_LIMIT` | `text/html` 만 제공하는 소유자(xclip)에서 `AsText` 가 gtk4 만 HTML 원문을 돌려준다(S9). 파이썬 GTK4 의 `read_text_async` 로 같은 결과 → GDK 와 xclip 의 조합 동작이며 위젯셋 결함이 아니다 | — | — | 실측 | — | — |

## D. 드래그 앤 드롭과 편집 컨트롤의 클립보드 동작 (WP3)

실제 드래그는 Xvfb 에서 재현하지 않았다(원본 응용과 창 관리자가 필요). 전부 본문 대조다.

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| C-DD-01 | `DIFFERS` | 파일 드롭 대상의 동작 마스크가 `[GDK_ACTION_COPY, GDK_ACTION_MOVE]` 집합으로 전달되는데 바인딩의 서수가 1·2라 비트값 6(MOVE+LINK)이 된다. COPY 만 제안하는 원본의 드롭은 거부되고(`gtkdroptarget.c:352-372` 의 교집합 검사), MOVE 를 제안하면 MOVE, LINK 만 제안하면 LINK 로 협상된다 | `qtwidgets.pas:3091-3092` | `gtk4wsforms.pp:522-523, lazgdk4.pas:2905-2915` | 코드 | 상 | 소 |
| C-DD-02 | `DIFFERS` | 드롭 대상이 폼 위젯 하나뿐이라, 자체 텍스트 드롭 대상을 가진 TEdit/TMemo 위에 떨어진 드롭은 원본이 텍스트 형식도 함께 제안할 때 자식이 먼저 받을 수 있다(형식·동작이 맞을 때만 경쟁; qt5 는 자식의 이벤트 필터에서 폼으로 넘김) | `qtwidgets.pas:2745-2752` | `gtk4wsforms.pp:526` | 코드 | 중 | 중 |
| C-DD-03 | `DIFFERS` | `GdkFileList` 만 파일로 인정하고 로컬 경로가 없는 항목은 건너뛴다 | `qtwidgets.pas:3054` | `gtk4wsforms.pp:479-485` | 코드 | 하 | 소 |
| C-DD-04 | `PARTIAL` | `WidgetSet.SetCursor`(드래그 커서, `Screen.Cursor` 임시 커서)가 최상위 창에만 커서를 지정한다. 자체 커서를 가진 자식 위에서는 드래그 커서가 보이지 않는다(qt5 는 응용 override 커서) | `qtwinapi.inc:5965-5976` | `gtk4winapi.inc:4839-4847, gtk4procs.pas:1284-1298` | 코드 | 중 | 중 |
| C-DD-05 | `DIFFERS` | `WindowFromPoint` 가 창 목록 순서로 첫 일치를 반환한다(쌓임 순서 아님). 겹친 창에서 드래그·도킹 대상과 힌트 대상이 틀릴 수 있다 | `qtwinapi.inc:7187` | `gtk4winapi.inc:5886-5951` | 코드 | 중 | 중 |
| C-DD-06 | `PARTIAL` | 도킹 미리보기 창을 만들기만 하고 위치를 지정하지 않는다 | `qtlclintf.inc:276-286` | `gtk4lclintf.inc:47-74, gtk4widgets.pas:15483` | 코드 | 중 | 중 |
| C-DD-07 | `KNOWN` | 드래그 이미지 목록은 `True` 만 반환하는 자리표시자(`LCL_GTK4_DEV.md` §5.3 C) | `qtobject.inc:1757-1823` | `gtk4wscontrols.pp:862-888` | 코드 | 하 | 대 |
| C-DD-08 | `KNOWN` | `TButtonControl` 은 `LM_LBUTTONDOWN` 을 받지 않아 `dmAutomatic` 드래그가 시작되지 않는다(`TODO.md` I-P) | — | `gtk4widgets.pas:1742-1755` | 코드 | 중 | 중 |
| C-DD-09 | `DIFFERS` | 포인터가 자기 창 밖에 있으면 `GetCursorPos` 가 화면 좌표로 보정되지 않는다 | `qtwinapi.inc:2770-2780` | `gtk4winapi.inc:2698-2715` | 코드 | 하 | 소 |
| C-DD-10 | `DIFFERS` | TEdit/TMemo 의 `CutToClipboard`/`CopyToClipboard`/`PasteFromClipboard` 가 네이티브 동작이 아니라 LCL 텍스트 재기록이다. 붙여넣기 뒤 실행 취소 단위·캐럿·`OnChange` 횟수가 qt5 와 다를 수 있다 | `qtwsstdctrls.pp:1068-1096` | `gtk4wsstdctrls.pp:1318-1334, gtk4widgets.pas:6937-6955` | 코드 | 중 | 중 |
| C-DD-14 | `DIFFERS` | `PasteFromClipboard`/`CutToClipboard` 에 `ReadOnly` 검사가 없다. gtk4 의 WS `Paste` 는 `SelText := Clipboard.AsText`(LCL 텍스트 재기록)라 읽기 전용 편집 컨트롤도 코드 호출로 바뀔 수 있다(qt5 는 네이티브 위젯이 거부; 교차 검토 지적, 미실측) | `qtwidgets.pas:10155-10168` | `gtk4wsstdctrls.pp:1318-1334` | 코드 | 중 | 소 |
| C-DD-11 | `DIFFERS` | `PopupMenu` 가 있어도 GtkText/GtkTextView 의 기본 컨텍스트 메뉴를 막는 코드가 없다(두 메뉴가 함께 뜰 가능성 — 실기 확인 필요) | `qtwidgets.pas:4574-4581` | `gtk4widgets.pas:4518-4540` | 코드 | 중 | 소 |
| C-DD-12 | `DIFFERS` | 편집 가능한 콤보에는 `LM_CUT`/`LM_COPY`/`LM_PASTE` 전달이 없다(TEdit/TMemo 에는 있고 qt5 보다 많이 보냄) | — | `gtk4widgets.pas:6441-6467` | 코드 | 하 | 소 |
| C-DD-13 | `DIFFERS` | 편집 컨트롤의 네이티브 텍스트 드래그 앤 드롭이 켜진 채다(qt5 는 끔) | `qtwidgets.pas:10229` | `gtk-4.6.9/gtk/gtktext.c:1893`(GTK 자체 드롭 대상; 위젯셋에 끄는 코드 없음) | 코드 | 하 | 소 |

## E. 입력 이벤트 (WP4)

하네스 `lazarus/example_gtk4_msgmatrix_validation` 의 `input` 모드(§K.2).
일반 문자 키의 `OnKeyDown` 미전달은 실측에서도 보였으나 기존 비작업 결정이다(`TODO.md` 72행, G2) — 새 항목으로 세지 않는다.

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| E-IN-01 | `MISSING` | 빠른 3번째 이후 클릭은 누름 메시지가 없고 놓임만 온다. `LM_*TRIPLECLK`/`QUADCLK` 없음, `csDoubleClicks`/`csTripleClicks` 미반영, 400ms·5px 고정. `ANAYLIZE_gtk4_need_implementation.md:2507` 의 "Triple Click 완전"과 어긋난다 | `qtwidgets.pas:3772-3778` | `gtk4widgets.pas:1807-1812, gtk4widgets.pas:4396-4493` | 실측 | 중 | 중 |
| E-IN-02 | `MISSING` | 확장 버튼(뒤로/앞으로)을 GDK 버튼 4·5 로 대응시켰는데 X11 에서는 8·9 로 온다. `LM_XBUTTONDOWN/UP` 이 전혀 오지 않는다 | `qtwidgets.pas:3763` | `gtk4procs.pas:179-180, gtk4widgets.pas:4417-4427` | 실측 | 상 | 소 |
| E-IN-03 | `DIFFERS` | `GdkKeyToLCLKey` 가 0xFF 이하 keyval 을 그대로 VK 로 반환한다. 실측: Ctrl+`.` → 46(VK_DELETE), Ctrl+`-` → 45(VK_INSERT), Ctrl+작은따옴표 → 39(VK_RIGHT), Ctrl+`]` → 93(VK_APPS), Ctrl+Shift+1 → 33(VK_PRIOR, 놓임은 49). qt5·gtk2 는 190/189/222/221/49 | `qtwidgets.pas:5480-5517` | `gtk4procs.pas:668-669, gtk4widgets.pas:4086-4089` | 실측 | 상 | 중 |
| E-IN-04 | `MISSING` | 0xFF 초과 keyval 가운데 표에 없는 것(키릴·그리스 문자 등)은 `VK_UNKNOWN` 이라 키 메시지 블록을 건너뛴다 → 해당 자판에서 단축키·`OnKeyDown` 없음(문자 입력 전달은 별도 경로로 유지) | `qtwidgets.pas:3511-3523` | `gtk4procs.pas:670-703, gtk4widgets.pas:4182` | 코드 | 중 | 중 |
| E-IN-05 | `MISSING` | Alt, Pause, CapsLock, Super 가 `OnKeyDown`/`OnKeyUp` 으로 오지 않는다(실측 4종; ScrollLock·Print·AltGr·Help 는 코드상 같은 누락) | `qtwidgets.pas:5417-5418` | `gtk4procs.pas:671-703, gtk4widgets.pas:4097-4098` | 실측 | 중 | 소 |
| E-IN-06 | `DIFFERS` | `GetKeyState(VK_LBUTTON/RBUTTON/MBUTTON)` 이 누른 중에도 거짓(qt5 는 참, gtk2 도 거짓). 코드상 RBUTTON↔MBUTTON 마스크가 뒤바뀌어 있고 `VK_LWIN` 은 META 를 본다 | `qtwinapi.inc:2990-3004` | `gtk4winapi.inc:3098, gtk4procs.pas:762-766` | 실측 | 하 | 소 |
| E-IN-07 | `MISSING` | `LM_MOUSEENTER`/`LM_MOUSELEAVE` 가 실측에서 오지 않았다(TPanel; qt5 는 옴, gtk2 도 안 옴). 보내는 코드(`GtkEventMouseEnterLeave`, `gtk4widgets.pas:3701-3724`)는 있으므로 교차 이벤트가 그 분기에 도달하지 않는 것이다. `OnMouseEnter`/`OnMouseLeave` 는 LCL 쪽 추적으로 정상 발생 | `qtwidgets.pas:2738-2739` | `gtk4widgets.pas:1911-1947, gtk4widgets.pas:5088-5110` | 실측 | 하 | 소 |
| E-IN-08 | `DIFFERS` | `LM_CONTEXTMENU` 가 눌린 컨트롤에만 가고 부모로 올라가지 않는다. 실측: 자식 패널 우클릭 시 qt5·gtk2 는 부모와 폼의 `OnContextPopup` 발생, gtk4 는 없음. 전송 시점도 놓임 뒤(의도: win32 순서) | `qtwidgets.pas:4574-4587` | `gtk4widgets.pas:4518-4541` | 실측 | 중 | 소 |
| E-IN-09 | `DIFFERS` | 버튼 놓임 메시지의 Keys 에 놓은 버튼이 남는다. 실측: `OnMouseUp` 의 Shift 가 gtk4 `[Left]`, qt5·gtk2 `[]`; 더블클릭 뒤 놓임에서 qt5·gtk2 의 `[Double]` 도 없음 | `qtwidgets.pas:3766-3771` | `gtk4widgets.pas:4389` | 실측 | 중 | 소 |
| E-IN-10 | `KNOWN` | 마우스·휠 메시지의 Alt 를 `GDK_META_MASK` 에서 읽는다(`ANAYLIZE_gtk4_need_implementation.md:2549` 에 기록) | `qtwidgets.pas:3957-3963` | `gtk4procs.pas:780-781, gtk4widgets.pas:2796-2797` | 코드 | 하 | 소 |
| E-IN-11 | `PARTIAL` | 마우스 캡처는 기록되고, 캡처한 조상의 이동 메시지만 소유 판정을 건너뛴다(`gtk4widgets.pas:1715-1724`). 그 밖의 재배달은 없고(`TODO.md` I-Q 의 확장), 숨김·파괴 때 해제하지 않는다 | `qtwinapi.inc:5917-5925` | `gtk4widgets.pas:4029-4047, gtk4winapi.inc:4532-4533` | 코드 | 중 | 중 |
| E-IN-12 | `DIFFERS` | `SetFocus` 가 비활성 최상위 창을 활성화하지 않는다(의도, 코드 주석에 사유) | `qtwinapi.inc:6013-6017` | `gtk4winapi.inc:4926-4933, gtk4widgets.pas:5872-5885` | 코드 | 하 | — |
| E-IN-13 | `MISSING` | 터치 이벤트를 마우스 메시지로 바꾸는 분기가 없다. qt5 쪽은 Qt 내부의 터치→마우스 합성에 기대는 것으로, 위젯셋 코드 근거는 없다(미확정) | `qtwidgets.pas:2770-2773` | `gtk4widgets.pas:1735-1948, gtk4widgets.pas:2056-2060` | 코드 | 하 | 중 |
| E-IN-14 | `DIFFERS` | 확장 버튼(8·9) 클릭 직후의 다음 버튼 누름·놓임이 직전에 눌렸던 컨트롤로 배달된다. 실측: 패널 `pn` 에서 8·9 클릭 → 다른 패널 `pchild` 좌클릭이 `pn` 의 `LM_LBUTTONDOWN`/`OnMouseDown` 으로 감. 8·9 단계를 빼면 `pchild` 로 정상 배달. 원인(교차 검토 지적, GTK 소스로 확인): GTK 4.6.9 는 버튼 누름마다 암묵 그랩을 걸고 놓임 때 버튼 1–5 비트가 정확히 하나일 때만 푼다(`gtk-4.6.9/gtk/gtkmain.c:1457-1479`). X11 XI2 변환은 버튼 1–3 만 비트로 옮기므로(`gdk/x11/gdkdevice-xi2.c:652-654`) 8·9 의 놓임에서는 그랩이 풀리지 않는다 → GTK 쪽 동작이며 위젯셋에서 우회가 필요하다 | — | `gtk4widgets.pas:4417-4427` | 실측 | 상 | 중 |
| E-IN-15 | `DIFFERS` | 더블클릭 판정 이력에 컨트롤 정보가 없다(버튼·시각·좌표만). 맞닿은 두 컨트롤을 5px 안에서 연달아 누르면 더블클릭으로 분류될 수 있다(LCL 공통 판정은 같은 컨트롤을 요구) | `qtwidgets.pas:3772-3773` | `gtk4widgets.pas:1792-1800` | 코드 | 하 | 소 |
| E-IN-16 | `DIFFERS` | 버튼 누름·놓임은 큐에 넣어 메인 루프 반복 뒤에 배달하고(`gtk4widgets.pas:1855-1878`) 이동은 즉시 배달한다. 누름과 이동이 한 반복에 들어오면 `LM_MOUSEMOVE` 가 `LM_LBUTTONDOWN` 보다 먼저 갈 수 있다(미실측) | `qtwidgets.pas:2770-2773` | `gtk4widgets.pas:1855-1878`, `gtk4widgets.pas:1908-1909` | 코드 | 하 | 중 |
| E-IN-17 | `DIFFERS` | 휠 델타가 항상 ±120 이다(크기 정보 버림). qt5 는 이벤트의 델타를 그대로 넘긴다. 고해상도 휠·터치패드에서 스크롤 양이 달라진다 | `qtwidgets.pas:4119` | `gtk4widgets.pas:2774-2788` | 코드 | 하 | 소 |

## F. 컨트롤 통지 (WP4)

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| E-NT-01 | `DIFFERS` | 스크롤되는 컨트롤이 `SB_THUMBTRACK` 만 보낸다. 실측: TScrollBox 를 휠·막대로 스크롤해도 `VertScrollBar.Position` 이 0 으로 남는다(`GetScrollPos` 는 43·800). LCL 은 `Tracking=False`(기본)일 때 THUMBTRACK 을 무시한다. qt5·gtk2 는 `SB_LINEDOWN`/`SB_PAGEDOWN`/`SB_THUMBPOSITION` 을 보내 30/128·42/128 로 갱신. 그리기 쪽 영향은 `LCL_GTK4_DEV.md` §9 에 이미 기록 | `qtwidgets.pas:9471-9540` | `gtk4widgets.pas:9388, gtk4widgets.pas:9448` | 실측 | 중 | 중 |
| E-NT-02 | `DIFFERS` | TScrollBar 의 `OnScroll` 이 `scPosition` 만 온다(문서화된 한계). 실측에서 한 번 클릭에 같은 값으로 2회 발생, 홈 클릭은 qt5·gtk2 의 페이지 이동(10)과 달리 클릭 위치로 이동(80) | `qtwidgets.pas:9471-9540` | `gtk4widgets.pas:7626-7628` | 실측 | 하 | 중 |
| E-NT-03 | `MISSING` | `csDropDownList` 콤보가 선택 시 `LM_CHANGED` 만 보낸다. 실측: 목록에서 항목 클릭 → gtk4 `OnChange` 1·`OnSelect` 0, gtk2 는 1·1(qt5 는 키보드 선택에서 1·1) | `qtwidgets.pas:12180-12191` | `gtk4wsstdctrls.pp:868-870, gtk4widgets.pas:13252-13264` | 실측 | 상 | 소 |
| E-NT-04 | `MISSING` | `csDropDownList` 콤보에 `OnDropDown`/`OnCloseUp` 이 없다(실측: gtk4 0회, qt5·gtk2 발생). 편집 가능 콤보는 `db38c86` 에서 처리됨 | `qtwidgets.pas:12194-12212` | `gtk4widgets.pas:12632, gtk4widgets.pas:13366-13536` | 실측 | 중 | 소 |
| E-NT-05 | `MISSING` | 소유자 그리기 편집 콤보에 그리기·측정 통지가 없다(팩토리가 GtkLabel 만 만든다) | `qtwsstdctrls.pp:1453` | `gtk4widgets.pas:12694, gtk4widgets.pas:12484-12509` | 코드 | 중 | 중 |
| E-NT-06 | `DIFFERS` | 편집 콤보에서 이미 선택된 항목을 다시 고르면 `LM_CHANGED` 가 간다 | `qtwidgets.pas:12156-12191` | `gtk4widgets.pas:12846-12851` | 코드 | 하 | 소 |
| E-NT-07 | `MISSING` | TListBox/TCheckListBox 소유자 그리기(`LM_DRAWLISTITEM`/`LM_MEASUREITEM`)가 없다 | `qtwsstdctrls.pp:469` | `gtk4widgets.pas:10146-10169, gtk4widgets.pas:9976-10001` | 코드 | 중 | 대 |
| E-NT-08 | `DIFFERS` | TCheckListBox 가 bind 때마다 `toggled` 처리기를 다시 연결한다(주석은 "GTK 가 중복 제거"라 하나 GLib 은 하지 않음 — 행 재사용 뒤 중복 통지 가능, 실측 안 함) | `qtwidgets.pas:14540-14549` | `gtk4widgets.pas:10112-10114, gtk4widgets.pas:10386-10389` | 코드 | 중 | 소 |
| E-NT-09 | `DIFFERS` | 체크박스 상태를 코드로 바꾸면 `OnChange` 가 2회 발생한다(실측 `Checked := True` → gtk4 2, qt5·gtk2 1) | `qtwsstdctrls.pp:1230-1240` | `gtk4wsstdctrls.pp:1712-1717, gtk4widgets.pas:13835-13851` | 실측 | 중 | 소 |
| E-NT-10 | `MISSING` | `AllowGrayed` 순환이 없다. 실측 3회 클릭: gtk4 1→0→1, qt5·gtk2 2→1→0 | `qtwsstdctrls.pp:1233` | `gtk4widgets.pas:13787-13802, gtk4widgets.pas:13827` | 실측 | 중 | 소 |
| E-NT-11 | `MISSING` | 탭 닫기 버튼이 없는데 `nbcShowCloseButtons` 를 지원한다고 보고한다(감사 문서 655행에도 의문으로 기록) | `qtpagecontrol.inc:181` | `gtk4wscomctrls.pp:1888, gtk4wscomctrls.pp:2110-2123` | 코드 | 중 | 중 |
| E-NT-12 | `DIFFERS` | `switch-page` 처리기는 `InUpdate` 를 확인하지만(`gtk4widgets.pas:8372`), 페이지 추가·제거·이동이 스스로 갱신 구간에 들어가지 않아 그 동안의 전환이 LCL 로 갈 수 있다(qt5 는 구간으로 감쌈) | `qtpagecontrol.inc:272-276` | `gtk4wscomctrls.pp:1772-1788, gtk4widgets.pas:8601` | 코드 | 중 | 소 |
| E-NT-13 | `DIFFERS` | ListView 선택 해제 통지가 `uOldState=0` 으로 가서 LCL 이 무시한다. 실측: 행 0 → 행 1 클릭 시 qt5·gtk2 는 `OnSelectItem(0, False)` 발생, gtk4 는 없음 | `qtwidgets.pas:16308-16312` | `gtk4widgets.pas:10738-10741, gtk4widgets.pas:11123` | 실측 | 중 | 소 |
| E-NT-14 | `MISSING` | ListView 체크 상자를 눌러도 `OnItemChecked` 가 발생하지 않는다(실측: `Checked` 는 바뀌나 이벤트 0회; qt5·gtk2 1회). 처리기가 `ListItem.Checked` 를 직접 써서 LCL 의 변경 비교가 항상 같음으로 나온다 | `qtwidgets.pas:14981-14997` | `gtk4widgets.pas:10448-10450, gtk4wscomctrls.pp:870` | 실측 | 상 | 소 |
| E-NT-15 | `BACKEND_LIMIT` | ListView 의 `LVIS_FOCUSED` 통지가 없다(GTK 4.6 에 항목 포커스 질의 없음) | `qtwidgets.pas:13713-13718` | `gtk4widgets.pas:12254-12259` | 코드 | 하 | 중 |
| E-NT-16 | `PARTIAL` | 소유자 그리기 상태가 `odBackgroundPainted` 와 `odSelected` 뿐이다(`odFocused`/`odDisabled`/`odHotLight` 없음) | `qtwidgets.pas:11921-11935` | `gtk4widgets.pas:13283-13285, gtk4widgets.pas:10774-10775` | 코드 | 하 | 소 |
| E-NT-17 | `MISSING` | TStatusBar `psOwnerDraw` 패널에 `LM_DRAWITEM` 이 없다 | `qtwscomctrls.pp:588` | `gtk4widgets.pas:6080-6108` | 코드 | 중 | 중 |
| E-NT-18 | `MISSING` | TMainMenu 에서 하위 메뉴를 가진 항목은 열릴 때 `LM_ACTIVATE`(`OnClick`)가 없다 → 열릴 때 하위 항목을 채우는 코드가 동작하지 않음 | `qtwidgets.pas:16693-16703` | `gtk4wsmenus.pp:326-335, gtk4widgets.pas:9017-9031` | 코드 | 중 | 중 |
| E-NT-19 | `DIFFERS` | TCalendar `SetDateTime` 이 가드 없이 변경 통지를 낸다 | `qtwscalendar.pp:91-93` | `gtk4wscalendar.pp:198-206, gtk4widgets.pas:7809` | 코드 | 하 | 소 |
| N-01 | `DIFFERS` | 콤보(`csDropDownList`)가 핸들 생성 시 `OnChange` 를 1회 발생시킨다(실측: 시작 직후 `Change idx=0`; qt5·gtk2 없음) | — | `gtk4widgets.pas:13252-13264` | 실측 | 중 | 소 |
| N-02 | `MISSING` | ListView 항목을 코드로 선택하면(`Items[i].Selected := True`) `OnSelectItem` 이 발생하지 않는다(실측: qt5·gtk2 는 2회) | — | `gtk4widgets.pas:10730-10741` | 실측 | 중 | 소 |
| N-03 | `DIFFERS` | ListView 항목의 `Checked := True` 가 화면에 표시되지 않았다(화면 캡처 1회, 값은 `True` 로 읽힘). W-35 와 같은 재바인딩 문제로 추정 | — | `gtk4widgets.pas:12343-12345` | 실측 | 중 | 소 |
| N-04 | `DIFFERS` | TListBox `ItemRect`/`ItemAtPos` 가 내용이 뷰포트보다 짧을 때 틀린다(행 높이 = adjustment upper ÷ 항목 수). 실측: 3항목·높이 110 에서 행 높이 36 으로 계산, 그 좌표를 클릭하면 실제로는 2번 항목이 선택됨. 감사 문서 3103행에 "추정"으로 기록 | — | `gtk4wsstdctrls.pp:625-668` | 실측 | 중 | 소 |

## G. 창과 응용 수준 (WP4)

창 관리자가 없는 Xvfb 에서는 활성화·최소화·쌓임 순서를 실측할 수 없다. 대부분 본문 대조이며 §L 의 실기 확인 대상이다.

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| E-WA-01 | `MISSING` | 장식 있는 최상위 폼을 위젯셋이 배치하지 않는다(`XMoveWindow` 는 장식 없는 창에만). 실측(창 관리자 없음): `SetBounds(50,50,…)` 폼이 qt5·gtk2 는 (50,50), gtk4 는 (0,0). `Left`/`Top`/`Position` 이 창 관리자 배치에 맡겨진다 — 실기 확인 필요 | `qtwidgets.pas:5076` | `gtk4widgets.pas:15112-15119, lazgtk4.pas:18437-18441` | 실측 | 상 | 중 |
| E-WA-02 | `PARTIAL` | `LM_MOVE` 가 이동 이벤트가 아니라 조사로 간다(크기 변경 때, 그리고 최대 크기 제약이 있는 창은 프레임마다 — `gtk4widgets.pas:14625-14634`) | `qtwidgets.pas:4181-4255` | `gtk4widgets.pas:14613` | 코드 | 하 | 중 |
| E-WA-03 | `MISSING` | 최소화가 보고되지 않는다(`SIZE_MINIMIZED`, `IntfAppMinimize` 없음; 메인 폼의 `SIZE_RESTORED` 에서 `IntfAppRestore` 는 부른다) → `OnWindowStateChange`, "최소화 시 트레이로" 류 코드 불능 | `qtwidgets.pas:8291-8292` | `gtk4widgets.pas:14313-14315` | 코드 | 중 | 중 |
| E-WA-04 | `DIFFERS` | `WindowState := wsNormal/wsMaximized` 가 전체 화면을 해제하지 않는다 | `qtwinapi.inc:6689` | `gtk4widgets.pas:14680-14686` | 코드 | 하 | 소 |
| E-WA-05 | `PARTIAL` | 핸들 생성 때 `BorderStyle` 은 장식 유무만 반영되고(`gtk4widgets.pas:14739`) `set_resizable(True)` 가 무조건이며 `BorderIcons` 는 적용되지 않는다(나중에 속성을 바꿀 때만 반영) | `qtwsforms.pp:207-217` | `gtk4wsforms.pp:213, gtk4widgets.pas:14848` | 코드 | 중 | 소 |
| E-WA-06 | `BACKEND_LIMIT` | `fsStayOnTop` 이 장식 있는 폼에서 효과가 없다(GTK 4.6 에 keep-above 없음, 바인딩은 빈 본문). `LCL_GTK4_DEV.md:171` 의 "StayOnTop" 서술과 어긋난다. X11 `_NET_WM_STATE_ABOVE` 로는 가능 | `qtwsforms.pp:986-992` | `gtk4wsforms.pp:578-585, gtk4object.inc:665-739` | 코드 | 중 | 중 |
| E-WA-07 | `BACKEND_LIMIT` | 폼·응용 아이콘이 적용되지 않는다(`set_icon` 바인딩이 빈 본문). 그런데 `lcFormIcon` 은 지원으로 보고. X11 `_NET_WM_ICON` 으로는 가능 | `qtwsforms.pp:374-383` | `gtk4widgets.pas:14241-14247, lazgtk4.pas:18558-18562` | 코드 | 중 | 중 |
| E-WA-08 | `MISSING` | `ShowInTaskBar` 가 빈 바인딩으로 끝난다. 감사 문서 2044행("skip-taskbar 힌트 사용")과 어긋난다. GDK 4.6.9 의 X11 쪽에는 `gdk_x11_surface_set_skip_taskbar_hint`(`gdk/x11/gdksurface-x11.c:2364`)가 있어 연결만 빠진 상태다 | `qtwsforms.pp:405-425` | `gtk4wsforms.pp:597-619, gtk4widgets.pas:14257-14261` | 코드 | 하 | 소 |
| E-WA-09 | `MISSING` | `GetRealPopupParent` 결과가 생성 시 적용되지 않는다(`PopupMode`/`PopupParent` 를 핸들 생성 전에 지정한 경우 transient-for 없음) | `qtwsforms.pp:233-235` | `gtk4wsforms.pp:352-372` | 코드 | 중 | 소 |
| E-WA-10 | `DIFFERS` | `GetWindowRect` 가 화면 좌표가 아니라 위젯 할당 사각형을 반환한다. 실측(자식 버튼): `ClientToScreen` 과의 차이 gtk4 (−17,−5)·크기 96×24, qt5·gtk2 (0,0)·100×28 | `qtwinapi.inc:4381-4385` | `gtk4winapi.inc:3865-3866, gtk4widgets.pas:5664-5670` | 실측 | 중 | 소 |
| E-WA-11 | `DIFFERS` | `Application.Title` 설정이 메인 폼 캡션을 덮어쓴다 | `qtobject.inc:515-518` | `gtk4object.inc:657-663` | 코드 | 하 | 소 |
| E-WA-12 | `MISSING` | 세션 종료 통지(`OnQueryEndSession`/`OnEndSession`)가 없다 | `qtobject.inc:234-237` | `gtk4object.inc:138` | 코드 | 하 | 중 |
| E-WA-13 | `MISSING` | 테마·글꼴 변경 통지가 없다(시스템 색 캐시 갱신 없음) | `qtobject.inc:833-845` | `gtk4procs.pas:108, gtk4object.inc:379` | 코드 | 하 | 중 |
| E-WA-14 | `PARTIAL` | `GetSysColor` 가 일부 색만 테마에서 읽고 나머지는 고정 표 | `qtwinapi.inc:3651` | `gtk4winapi.inc:3481-3506, gtk4procs.pas:980-981` | 코드 | 하 | 소 |
| E-WA-15 | `DIFFERS` | DPI 를 96×정수 배율로 계산한다(Xft DPI 무시) | `qtwinapi.inc:2899-2902` | `gtk4winapi.inc:2831-2849` | 코드 | 하 | 소 |
| E-WA-16 | `PARTIAL` | 가상 화면·작업 영역·주 모니터 판정이 근사다. 실측(단일 모니터)에서는 qt5 와 같은 값 — 다중 모니터는 미실측 | `qtwinapi.inc:3054-3059` | `gtk4winapi.inc:3205-3213`, `gtk4winapi.inc:3635-3650` | 코드 | 하 | 중 |
| E-WA-17 | `MISSING` | 다른 폼에서 메인 메뉴의 Alt+니모닉을 처리하는 전역 동작이 없다 | `qtwidgets.pas:17261-17283` | — | 코드 | 하 | 중 |
| E-WA-18 | `DIFFERS` | `GetLCLCapability` 실측: gtk4 는 `lcTextHint` 외 기본값(gtk2 와 동일). qt5 와 다른 값 — `lcCanDrawOutsideOnPaint` 1/0, `lcReceivesLMClearCutCopyPasteReliably` 1/0, `lcEmulatedMDI` 1/0, `lcAllowChildControlsInNativeControls` 0/1, `lcRadialGradientBrush` 0/1, `lcTransparentWindow` 0/1 | `qtobject.inc:1295-1315` | `gtk4int.pas:277-284, gtk4winapi.inc:2718-2730` | 실측 | 하 | 소 |
| E-WA-19 | `PARTIAL` | 최소화·모달 전환 때 힌트 창 정리(`HideAllHints`)가 없다 | `qtobject.inc:1580-1630` | `gtk4wsforms.pp:655-661` | 코드 | 하 | 소 |
| E-WA-20 | `EQUIVALENT` | `AddProcessEventHandler` 가 등록만 되고 호출되지 않는다. qt5 도 `// todo` 로 `nil` 을 반환한다(`qtlclintf.inc:143-148`) — 부족분 아님(교차 검토 지적으로 정정) | `qtlclintf.inc:143-148` | `gtk4lclintf.inc:1412-1421` | 코드 | — | — |
| E-WA-21 | `DIFFERS` | `SetWindowPos` 의 z 순서 인자를 무시하고, `RedrawWindow(RDW_UPDATENOW)` 가 메인 루프를 돌린다(재진입) | `qtwinapi.inc:6306-6317` | `gtk4winapi.inc:5530-5531`, `gtk4winapi.inc:4491-4496` | 코드 | 하 | 중 |
| E-WA-22 | `DIFFERS` | 응용 활성·비활성을 위젯 포커스 전환 + 50ms 타이머로 추정한다(동작 차이는 미확정) | `qtobject.inc:847-865` | `gtk4widgets.pas:2343-2352` | 코드 | 하 | — |

## H. WinAPI 와 GDI (WP2)

### H.1 창·스크롤·시스템 정보

다른 절과 같은 원인인 행은 괄호에 그 ID 를 적었다.

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-WIN-04 | `DIFFERS` | `EnableWindow` 반환값이 반대다. 실측: 활성 버튼 비활성화 → gtk4 `True`, qt5·gtk2 `False`(WinAPI: 이전에 비활성이었으면 참) | `qtwinapi.inc:1510` | `gtk4winapi.inc:1630` | 실측 | 하 | 소 |
| A-WIN-02 | `PARTIAL` | `SetWindowPos` 가 `HWND_TOP`/`HWND_BOTTOM`, `SWP_NOACTIVATE` 를 무시한다(E-WA-21 과 같은 지점) | `qtwinapi.inc:6306-6317` | `gtk4winapi.inc:5530-5531` | 코드 | 하 | 중 |
| A-WIN-03 | `PARTIAL` | 장식 있는 최상위 창 이동이 무동작이다(E-WA-01 과 같은 원인) | `qtwinapi.inc:6294-6295` | `gtk4winapi.inc:5522, gtk4widgets.pas:15118-15119` | 코드 | 상 | 중 |
| A-WIN-05 | `DIFFERS` | `ShowWindow` 상태 전환이 전체 화면을 해제하지 않는다(E-WA-04) | `qtwinapi.inc:6688-6694` | `gtk4widgets.pas:14680-14689` | 코드 | 하 | 소 |
| A-WIN-06 | `DIFFERS` | `WindowFromPoint` 쌓임 순서 무시(C-DD-05) | `qtwinapi.inc:7187` | `gtk4winapi.inc:5886-5951` | 코드 | 중 | 중 |
| A-WIN-07 | `DIFFERS` | `GetActiveWindow` 가 `Screen.Forms` 만 훑는다(TCustomForm 이지만 TForm 이 아닌 창, 힌트 창 제외) | `qtwinapi.inc:2450-2455` | `gtk4winapi.inc:2469-2475` | 코드 | 하 | 소 |
| A-WIN-08 | `DIFFERS` | `GetCursorPos` 창 밖 보정 없음(C-DD-09) | `qtwinapi.inc:2774` | `gtk4winapi.inc:2698-2714, lazgtk4_compat.pas:529-531` | 인용 | 하 | 소 |
| A-WIN-09 | `PARTIAL` | `ScrollWindowEx` 가 픽셀을 옮기지 않고 무효화만 하며 `SW_SCROLLCHILDREN` 을 무시한다 | `qtwinapi.inc:5647-5655` | `gtk4winapi.inc:4676-4679` | 코드 | 중 | 중 |
| A-WIN-10 | `DIFFERS` | `SetScrollInfo`→`GetScrollInfo` 가 범위·페이지를 그대로 돌려주지 않는다 | `qtwinapi.inc:6432-6441` | `gtk4winapi.inc:5210-5223` | 코드 | 중 | 중 |
| A-WIN-11 | `DIFFERS` | `GetScrollBarSize` 가 숨은 막대에 0 을 주고 `SM_CXVSCROLL` 을 가로 막대로 대응시킨다 | `qtwinapi.inc:3439` | `gtk4winapi.inc:3301-3311` | 코드 | 하 | 소 |
| A-WIN-12 | `KNOWN` | `GetScrollbarVisible` 이 항상 참(`TODO.md` I-L 의 일반화) | `qtwinapi.inc:3501-3502` | `gtk4winapi.inc:3344-3350, gtk4widgets.pas:14097` | 코드 | 하 | 소 |
| A-WIN-13 | `DIFFERS` | `GetKeyState` 의 마우스 버튼(E-IN-06) | `qtwinapi.inc:2993-2998` | `gtk4winapi.inc:3103-3108` | 실측 | 하 | 소 |
| A-WIN-14 | `DIFFERS` | 에뮬레이션 캐럿이 항상 불투명 검정이고 `CreateCaret` 의 비트맵 인자를 무시한다 | `qtcaret.pas:365-366` | `gtk4object.inc:78-81, gtk4winapi.inc:734-750` | 코드 | 하 | 소 |
| A-WIN-15 | `PARTIAL` | `SetCursor` 가 override 커서가 아니다(C-DD-04) | `qtwinapi.inc:5972-5975` | `gtk4winapi.inc:4843-4846, gtk4procs.pas:1289-1294` | 인용 | 중 | 중 |
| A-WIN-16 | `PARTIAL` | `GetSystemMetrics` 가상 화면 값(E-WA-16) | `qtwinapi.inc:4029-4044` | `gtk4winapi.inc:3635-3650` | 인용 | 하 | 소 |
| A-WIN-17 | `MISSING` | 작업 영역이 보고되지 않는다(모니터 전체를 반환) | `qtwinapi.inc:7096-7100` | `gtk4winapi.inc:5813-5822, lazgdk4.pas:4858-4861` | 코드 | 하 | 소 |
| A-WIN-18 | `DIFFERS` | 모니터 0 을 주 모니터로 가정한다 | `qtwinapi.inc:3056` | `gtk4winapi.inc:3210` | 인용 | 하 | 소 |
| A-WIN-19 | `DIFFERS` | `GetDeviceCaps(LOGPIXELS*)`(E-WA-15) | `qtwinapi.inc:2899-2902` | `gtk4winapi.inc:2834-2844` | 인용 | 하 | 소 |
| A-WIN-20 | `DIFFERS` | 테마 치수가 상수다(실측 `SM_CYMENU` gtk4 24 고정, qt5 22·gtk2 27 은 스타일에서 읽음) | `qtwinapi.inc:4045-4055` | `gtk4winapi.inc:3568-3585` | 실측 | 하 | 소 |
| A-WIN-21 | `DIFFERS` | `GetLCLCapability`(E-WA-18) | `qtobject.inc:1298-1311` | `gtk4int.pas:279-282, gtk4winapi.inc:2725-2727` | 실측 | 하 | 소 |
| A-WIN-22 | `BACKEND_LIMIT` | `AppRemoveStayOnTopFlags`/`AppRestoreStayOnTopFlags` 가 목록만 관리한다(E-WA-06) | `qtobject.inc:520-530` | `gtk4object.inc:693-697, gtk4wsforms.pp:581` | 코드 | 중 | 중 |
| A-WIN-23 | `DIFFERS` | `SetMenu` 미재정의: 메뉴의 `Owner` 가 폼이 아니면 메인 메뉴가 붙지 않는다(W-07) | `qtwinapi.inc:6063-6077` | `gtk4wsmenus.pp:950-960, gtk4winapi.inc:4790` | 코드 | 하 | 소 |
| A-WIN-01 | `DIFFERS` | `GetWindowRect`(E-WA-10) | `qtwinapi.inc:4381-4385` | `gtk4winapi.inc:3865-3866, gtk4winapi.inc:5906` | 실측 | 중 | 소 |

### H.2 그리기

`msgmatrix` 의 `c-<이름>` 모드로 항목마다 새 프로세스·새 비트맵에서 실측했다(앞 항목의 오류 상태가 뒤 항목에 번지지 않게).
처음에 한 프로세스에서 이어 실행했을 때는 gtk4 만 종료 시 브러시 캐시 해제(`DeleteObject`)에서 접근 위반으로 끝났다(1회 관찰, 원인 미분리 — A-GDI-12 와 관련 추정).

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A-GDI-07 | `DIFFERS` | `CombineRgn` 이 결과가 빈 영역이면 대상을 바꾸지 않고, `RGN_COPY` 가 Src2 를 복사한다. 실측: 겹치지 않는 `IntersectClipRect` 뒤에도 이전 클립 안이 그려지고, 전체 `ExcludeClipRect` 뒤에도 전부 그려진다(qt5·gtk2 는 아무것도 안 그림). `RGN_COPY` 결과 상자 gtk4 (20,20,30,30) / qt5·gtk2 (0,0,10,10) | `qtwinapi.inc:232-248` | `gtk4winapi.inc:574-575, gtk4winapi.inc:1946-1972` | 실측 | 상 | 소 |
| A-GDI-14 | `DIFFERS` | 펜 위치가 cairo 현재점이라 도형을 그리면 사라진다. 실측: `MoveTo; Rectangle; LineTo` 의 선이 gtk4 에서 그려지지 않음(qt5·gtk2 는 그려짐). `PenPos` 읽기 값은 맞다 | `qtobjects.pas:3077-3092` | `gtk4objects.pas:2698` | 실측 | 상 | 중 |
| A-GDI-12 | `DIFFERS` | `SetBkColor` 가 선택된 브러시(공유·스톡일 수 있음)의 색을 바꾼다. 실측: 빨강 브러시 + `SetBkColor(파랑)` 뒤 `FillRect` 가 파랑(qt5·gtk2 빨강) | `qtobjects.pas:3282-3292` | `gtk4winapi.inc:4750-4751` | 실측 | 상 | 소 |
| A-GDI-21 | `MISSING` | `Screen.Fonts` 가 비어 있다(실측 gtk4 0개, qt5·gtk2 있음). 글꼴 맵 없는 `pango_context_new` 로 열거 | `qtwinapi.inc:1736` | `gtk4winapi.inc:1725-1726, gtk4objects.pas:790` | 실측 | 상 | 소 |
| A-GDI-01 | `KNOWN` | `SetROP2`/`TPen.Mode` 가 적용되지 않는다. 실측: `pmXor` 두 번 그려도 원색 복귀 안 됨, `pmNot` 도 펜 색 그대로(`ANAYLIZE_gtk4_need_implementation.md:1930` 에 기록). 비트 연산은 cairo 한계, XOR·NOT 계열은 근사 가능 | `qtobjects.pas:2769-2777` | `gtk4winapi.inc:5044-5050, gtk4objects.pas:1563-1583` | 실측 | 중 | 중 |
| A-GDI-10 | `MISSING` | `TBrush.Bitmap`(패턴 브러시)이 적용되지 않는다(실측: 채움 없음). 방사형 그라디언트 브러시도 코드상 같음 | `qtwinapi.inc:645-665` | `gtk4winapi.inc:694-701, gtk4objects.pas:1526-1530` | 실측 | 중 | 중 |
| A-GDI-08 | `DIFFERS` | `FillRgn` 이 브러시 인자를 무시하고 현재 브러시로 경계 상자를 채운다. 실측(타원 영역·라임 브러시): 중심이 라임이 아니고 타원 밖 모서리가 칠해짐 | `qtwinapi.inc:2334-2351` | `gtk4winapi.inc:2354-2355` | 실측 | 중 | 소 |
| A-GDI-05 | `DIFFERS` | `CreateEllipticRgn` 이 원점이 0 이 아니면 틀린다. 실측 (10,10,50,40) → 상자 gtk4 (11,11,40,30), gtk2 (10,11,50,40). qt5 도 (10,10,60,50) 으로 틀림(너비·높이를 좌표로 넘김) | `qtobjects.pas:2109-2115` | `gtk4objects.pas:576-600` | 실측 | 중 | 소 |
| A-GDI-06 | `DIFFERS` | `CreateRoundRectRgn` 같은 원점 문제(실측 상자 (10,10,40,30))·`nH` 무시 | — | `gtk4objects.pas:525-562` | 실측 | 중 | 소 |
| A-GDI-15 | `DIFFERS` | `SetWindowOrgEx` 를 두 번 부르면 누적된다. 실측: (−5,−5) 뒤 (−10,−10) → `GetWindowOrgEx` gtk4 (−20,−20)(qt5·gtk2 (−10,−10)), 그림 위치도 다름 | `qtwinapi.inc:6252-6258` | `gtk4winapi.inc:5478-5482` | 실측 | 중 | 소 |
| A-GDI-23 | `PARTIAL` | `ExtTextOut` 에 `ETO_OPAQUE` + `nil` 사각형을 주면 접근 위반(실측: gtk4 `EAccessViolation`, qt5·gtk2 정상). `Count<0`·`ETO_RTLREADING` 은 코드상 미처리 | `qtwinapi.inc:2216-2227` | `gtk4winapi.inc:2160-2166` | 실측 | 중 | 소 |
| A-GDI-25 | `DIFFERS` | 폭 1px 타원을 그리면 cairo 오류 상태가 남아 이후 그리기가 모두 무시된다(실측: 그 뒤 `FillRect` 가 그려지지 않음) | `qtwinapi.inc:1481-1483` | `gtk4winapi.inc:1612-1614, gtk4objects.pas:1922` | 실측 | 중 | 소 |
| A-GDI-30 | `DIFFERS` | 비트맵 DC 의 `GetDeviceCaps(HORZRES/VERTRES)` 가 0(실측; qt5·gtk2 는 비트맵 크기) | `qtobjects.pas:3323-3330` | `gtk4objects.pas:2617-2631, gtk4lclintf.inc:1139-1148` | 실측 | 하 | 소 |
| A-GDI-09 | `PARTIAL` | `RectVisible` 이 항상 참(실측) | `qtwinapi.inc:5430-5431` | `gtk4winapi.inc:4460-4466` | 실측 | 하 | 소 |
| A-GDI-18 | `DIFFERS` | `GetObject(글꼴)` 이 밑줄·취소선을 잃는다(실측 0/0, qt5·gtk2 255/255). 확장 펜·비트맵 분기는 코드만 확인 | `qtwinapi.inc:3167-3168` | `gtk4objects.pas:684-690` | 실측 | 하 | 소 |
| A-GDI-20 | `PARTIAL` | `GetTextMetrics` 의 `tmUnderlined`/`tmStruckOut`/`tmPitchAndFamily` 가 0(실측; gtk2 도 0, qt5 만 채움) | `qtwinapi.inc:4220` | `gtk4winapi.inc:3719-3754` | 실측 | 하 | 소 |
| A-GDI-02 | `PARTIAL` | 블릿 ROP 는 `BLACKNESS`/`WHITENESS`/근사 `SRCINVERT` 만, 나머지는 `SRCCOPY`. 마스크가 있으면 ROP 무시(`ANAYLIZE…:1922` 에 기록) | `qtwinapi.inc:7006-7069` | `gtk4winapi.inc:5754-5777` | 코드 | 중 | 중 |
| A-GDI-03 | `PARTIAL` | 음수 크기의 뒤집기 `StretchBlt` 가 비트맵 간에는 아무것도 그리지 않는다 | `qtwinapi.inc:6976-6995` | `gtk4objects.pas:2127, gtk4winapi.inc:5779-5781` | 코드 | 하 | 소 |
| A-GDI-04 | `DIFFERS` | 위젯 DC 를 블릿·`Pixels` 원본으로 쓰면 창 내용이 아니다 | `qtwinapi.inc:6942-6968` | `gtk4winapi.inc:5782-5784, gtk4winapi.inc:2718-2730` | 인용 | 하 | 대 |
| A-GDI-11 | `DIFFERS` | 해치 브러시의 빈 칸이 항상 불투명 흰색 | `qtwinapi.inc:395-406` | `gtk4objects.pas:1425-1428` | 코드 | 하 | 소 |
| A-GDI-13 | `DIFFERS` | 브러시를 준 `FillRect` 가 DC 를 `BkMode=OPAQUE` 로 남긴다 | `qtobjects.pas:2992-2998` | `gtk4objects.pas:2329-2333, gtk4objects.pas:1879` | 코드 | 중 | 소 |
| A-GDI-16 | `MISSING` | 맵 모드·창/뷰포트 범위는 저장만 되고 배율에 쓰이지 않는다 | `qtwinapi.inc:6132-6141` | `gtk4winapi.inc:4956-4987` | 코드 | 하 | 중 |
| A-GDI-17 | `DIFFERS` | `SaveDC`/`RestoreDC` 가 cairo 상태만 복원한다(펜·브러시·글꼴·BkMode 는 아님) | `qtobjects.pas:2585` | `gtk4winapi.inc:4621, gtk4objects.pas:201-211` | 코드 | 중 | 중 |
| A-GDI-19 | `DIFFERS` | `lfWeight = FW_DONTCARE(0)` 을 Pango 굵기 0 으로 적용한다(gtk2 는 가드) | `qtwinapi.inc:564-574` | `gtk4objects.pas:840` | 코드 | 중 | 소 |
| A-GDI-22 | `PARTIAL` | `DrawText` 에 `DT_END_ELLIPSIS`/`DT_MODIFYSTRING` 없음, 탭은 공백 8칸 치환 | `qtwinapi.inc:1454-1463` | `gtk4winapi.inc:1209-1606` | 코드 | 하 | 소 |
| A-GDI-24 | `DIFFERS` | `ExtCreatePen` 이 `ColorToRGB` 를 건너뛴다(시스템 색 펜), 대시 길이가 폭과 무관 | `qtwinapi.inc:2061` | `gtk4winapi.inc:2015, gtk4objects.pas:1589-1592` | 코드 | 하 | 소 |
| A-GDI-26 | `DIFFERS` | `RoundRect` 정규화·반지름 제한 없음 | `qtwinapi.inc:5566` | `gtk4objects.pas:2393-2419` | 코드 | 하 | 소 |
| A-GDI-27 | `PARTIAL` | `DrawEdge` 가 `BF_DIAGONAL`/`BF_FLAT`/`BF_MONO` 를 무시 | `qtwinapi.inc:1030-1073` | `gtk4winapi.inc:1089-1207` | 코드 | 하 | 소 |
| A-GDI-28 | `PARTIAL` | `GradientFill` 삼각형 메시 미구현(gtk2 도 같음), 알파 무시 | `qtwinapi.inc:4510-4583` | `gtk4winapi.inc:2246-2250` | 코드 | 하 | 중 |
| A-GDI-29 | `DIFFERS` | `CreateIconIndirect` 가 `hbmMask` 를 무시 | `qtwinapi.inc:619-627` | `gtk4winapi.inc:826-841` | 인용 | 하 | 소 |
| A-GDI-31 | `DIFFERS` | `GetDeviceCaps` 의 DPI·물리 크기 식 | `qtwinapi.inc:2887-2902` | `gtk4winapi.inc:2834-2848` | 코드 | 하 | 소 |
| A-GDI-32 | `EQUIVALENT` | `DCSetPixel` 이 대각선 획이라는 지적: 실측에서 해당 픽셀만 칠해지고 이웃은 그대로 → 차이 없음 | `qtobject.inc:1387-1388` | `gtk4objects.pas:1807-1810` | 실측 | — | — |
| A-GDI-33 | `DIFFERS` | 32비트가 아닌 비트맵의 설명·형식이 저장된 pixbuf 와 맞지 않을 수 있다(미확정) | `qtobjects.pas:1294-1310` | `gtk4objects.pas:1052-1073, gtk4lclintf.inc:570` | 코드 | 하 | 중 |
| A-GDI-34 | `DIFFERS` | 위젯 DC 의 `DrawFocusRect` 가 테마 외곽선에 의존, `Frame3d(bvNone)` 가 사각형을 줄이지 않음(미확정) | `qtwinapi.inc:1164` | `gtk4objects.pas:2581-2586, gtk4winapi.inc:2379-2380` | 인용 | 하 | 소 |

## I. WS 메서드 본문 (WP1)

2026-07 감사 문서(`lazarus/LCL_WIDGETSET_IMPLEMENTATION_AUDIT.md`)에 없거나 그 서술과 어긋나는 것만 실었다.
§A.2 의 단서 가운데 `TCustomTrayIcon.GetCanvas`·`TCustomListView.SetColor`·`TCustomPage.ShowHide`·`TCommonDialog.CreateHandle` 은 차이가 없다고 보았다(본문 대조).

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| W-20 | `MISSING` | `Sorted := True` 인 TListBox/TComboBox 에 `Items.Add` 하면 끝에 붙는다. 실측: b,c,a 추가 → gtk4 `b,c,a`, qt5·gtk2 `a,b,c` | `qtprivate.pp:488` | `gtk4private.pas:757-761` | 실측 | 상 | 소 |
| W-19 | `DIFFERS` | 단일 선택 TListBox 가 처음부터 0번을 선택하고 `ItemIndex := -1` 로 해제되지 않는다. 실측: 초기 `ItemIndex` gtk4 0 / qt5·gtk2 −1; 1 → −1 설정 뒤 gtk4 1 로 남음. 같은 값으로 `OnSelectionChange` 2회 | `qtwsstdctrls.pp:650-651` | `gtk4widgets.pas:10143` | 실측 | 중 | 소 |
| W-12 | `MISSING` | `AllowGrayed` 미사용(E-NT-10 과 같은 항목) | `qtwsstdctrls.pp:1233` | `gtk4widgets.pas:13799` | 실측 | 중 | 소 |
| W-37 | `PARTIAL` | ListView `DisplayRect` 가 `drIcon`/`drLabel` 구분 없이 같은 사각형을 준다(실측; qt5 는 구분) | `qtwscomctrls.pp:1758-1759` | `gtk4wscomctrls.pp:780-789, gtk4widgets.pas:10618` | 실측 | 하 | 소 |
| W-13 | `MISSING` | TScrollBox/TCustomControl 의 `BorderStyle` 테두리가 생성 때 적용되지 않는다(화면 캡처: qt5 는 테두리 있음, gtk4 없음) | `qtwscontrols.pp:157` | `gtk4wscontrols.pp:849, gtk4wsforms.pp:160` | 실측 | 하 | 소 |
| W-01 | `MISSING` | 폼 생성 때 `BorderStyle` → 크기 조절 가능 여부 미적용(E-WA-05) | `qtwsforms.pp:216` | `gtk4wsforms.pp:213, gtk4wsforms.pp:575` | 코드 | 중 | 소 |
| W-02 | `MISSING` | 폼 생성 때 `BorderIcons` 미적용(E-WA-05) | `qtwsforms.pp:216-217` | `gtk4wsforms.pp:548, gtk4widgets.pas:14637` | 인용 | 중 | 소 |
| W-03 | `MISSING` | 핸들 생성 전에 지정한 `PopupParent` 가 transient-for 가 되지 않는다(E-WA-09) | `qtwsforms.pp:233-235` | `gtk4wsforms.pp:684` | 코드 | 중 | 소 |
| W-04 | `BACKEND_LIMIT` | `SetShowInTaskbar` 빈 바인딩(E-WA-08) | `qtwsforms.pp:422` | `gtk4wsforms.pp:618, gtk4widgets.pas:14260` | 코드 | 하 | 소 |
| W-05 | `MISSING` | 체크 항목이 아닌 상태로 만들어진 메뉴 항목에 나중에 `Checked` 를 주면 상태 없는 액션이라 반영되지 않는다(GLib 동작은 미실측) | `qtwidgets.pas:16869-16872` | `gtk4widgets.pas:8936, gtk4wsmenus.pp:859` | 코드 | 중 | 소 |
| W-06 | `MISSING` | 하위 메뉴를 가진 항목의 `Enabled`·아이콘·열림 시 `OnClick` 이 반영되지 않는다(E-NT-18) | `qtwsmenus.pp:116` | `gtk4wsmenus.pp:332, gtk4widgets.pas:9029` | 코드 | 중 | 중 |
| W-07 | `MISSING` | `Owner` 가 폼이 아닌 TMainMenu 는 표시되지 않는다(A-WIN-23) | `qtwsmenus.pp:435-437` | `gtk4wsmenus.pp:950` | 코드 | 하 | 소 |
| W-08 | `PARTIAL` | `ShortCutKey2` 를 무시한다 | `qtwidgets.pas:16940` | `gtk4wsmenus.pp:814` | 코드 | 하 | 소 |
| W-09 | `DIFFERS` | TColorDialog 결과의 최상위 바이트에 알파가 들어갈 수 있다(GTK 동작은 미실측) | `qtwsdialogs.pp:924-925` | `gtk4widgets.pas:16245` | 코드 | 중 | 소 |
| W-10 | `BACKEND_LIMIT` | 파일 대화상자 `OnSelectionChange`/`OnFolderChange` 없음(I-12) | `qtwidgets.pas:20115` | `gtk4wsdialogs.pp:1100` | 코드 | 하 | — |
| W-11 | `PARTIAL` | 트레이 메뉴가 한 번 만든 사본이고 캡션의 `&` 가 그대로 보인다(I-07) | `qtwsextctrls.pp:288` | `gtk4wstrayicon.pas:593-594` | 인용 | 중 | 중 |
| W-14 | `PARTIAL` | TStaticText `BorderStyle` 이 생성 때 적용되지 않는다(감사 문서 3411행과 어긋남) | `qtwsstdctrls.pp:1126` | `gtk4widgets.pas:7940, gtk4wsstdctrls.pp:1601-1608` | 코드 | 하 | 소 |
| W-15 | `MISSING` | TStaticText `ShowAccelChar` 무시 | `qtwidgets.pas:8470` | `gtk4widgets.pas:7931` | 코드 | 하 | 소 |
| W-16 | `DIFFERS` | 그룹 상자 캡션의 `_` 가 그대로(또는 `__` 로) 보인다 | `qtwidgets.pas:8901` | `gtk4widgets.pas:6246, gtk4objects.pas:2788-2789` | 코드 | 하 | 소 |
| W-17 | `PARTIAL` | 네이티브 위젯 글꼴의 `fsUnderline`/`fsStrikeOut` 무시 | `qtwscontrols.pp:728` | `gtk4widgets.pas:5549-5581` | 코드 | 중 | 소 |
| W-18 | `PARTIAL` | 기본 글꼴 이름일 때 굵게 해제가 반영되지 않을 수 있다(미확정) | `qtwscontrols.pp:728` | `gtk4widgets.pas:5558` | 인용 | 하 | 소 |
| W-21 | `MISSING` | 콤보 `SetStyle` 빈 본문(주석: LCL 이 `RecreateWnd` 함 — 영향은 미확정) | `qtwsstdctrls.pp:1654-1655` | `gtk4wsstdctrls.pp:1039-1045` | 코드 | 하 | — |
| W-22 | `DIFFERS` | TMemo `SelStart` 가 선택 시작이 아니라 캐럿(insert 표시) 위치다. 코드로 지정한 선택의 실측에서는 qt5 와 같은 값이었다. 사용자가 앞에서 뒤로 끌어 선택하면 캐럿이 끝에 있으므로, `SelStart` 를 쓰는 붙여넣기(C-DD-10)가 선택 끝에서부터 바꿀 수 있다(교차 검토 지적, 미실측) | `qtwidgets.pas:10291` | `gtk4wsstdctrls.pp:1485-1487` | 코드 | 하 | 소 |
| W-23 | `PARTIAL` | 편집 콤보에 타이핑한 뒤 `ItemIndex` 가 예전 값으로 남는다 | `qtwsstdctrls.pp:1489-1491` | `gtk4widgets.pas:12420-12424` | 코드 | 하 | 소 |
| W-24 | `PARTIAL` | `ExtendedSelect` 무시(gtk2 도 같음) | `qtwsstdctrls.pp:686-689` | `gtk4wsstdctrls.pp:813-823` | 인용 | 하 | — |
| W-25 | `MISSING` | TMemo `TextHint`·실행 중 `BorderStyle` 변경 무동작 | `qtwidgets.pas:10502` | `gtk4wsstdctrls.pp:1315, gtk4widgets.pas:7188` | 코드 | 하 | 소 |
| W-26 | `PARTIAL` | 리스트 상자·편집 콤보 소유자 그리기 없음(E-NT-05/07) | `qtwsstdctrls.pp:712-713` | `gtk4widgets.pas:9981` | 인용 | 중 | 대 |
| W-27 | `DIFFERS` | `SetPageIndex` 가 LCL 인덱스를 그대로 노트북에 넘긴다(숨은 탭이 있으면 어긋남). 실측은 판별 불가(`IsWindowVisible` 이 gtk2 와 같은 값) | `qtpagecontrol.inc:451` | `gtk4wscomctrls.pp:2051, gtk4widgets.pas:8720` | 코드 | 중 | 소 |
| W-28 | `DIFFERS` | `RemovePage` 가 보이는 인덱스를 LCL 인덱스로 취급 | `qtpagecontrol.inc:315` | `gtk4wscomctrls.pp:1846, gtk4widgets.pas:8664` | 코드 | 중 | 소 |
| W-29 | `MISSING` | `nbcTabsSizeable` 미보고 → `TabWidth`/`TabHeight` 무시 | `qtpagecontrol.inc:362` | `gtk4wscomctrls.pp:1888` | 코드 | 하 | 소 |
| W-30 | `DIFFERS` | 페이지 캡션을 Pango 마크업으로 넣는다(`<`, `&` 가 든 캡션이 깨질 수 있음) | `qtpagecontrol.inc:464` | `gtk4widgets.pas:8211-8212` | 코드 | 중 | 소 |
| W-31 | `PARTIAL` | 탭 이미지가 `ImagesWidth`/PPI 를 무시 | `qtpagecontrol.inc:112` | `gtk4wscomctrls.pp:2137, gtk4widgets.pas:8300` | 인용 | 하 | 소 |
| W-32 | `DIFFERS` | ListView `SetSort` 가 items-changed 만 내는데 코드 주석은 그것으로 재바인딩되지 않는다고 적는다 | `qtwscomctrls.pp:2259-2260` | `gtk4wscomctrls.pp:1534, gtk4widgets.pas:12058` | 코드 | 중 | 소 |
| W-33 | `PARTIAL` | `ItemSetImage` 가 다시 그리기만 요청(감사 문서 838행과 어긋남) | `qtwscomctrls.pp:1362` | `gtk4widgets.pas:12142-12145` | 코드 | 중 | 소 |
| W-34 | `MISSING` | `SubItemImages` 를 그리지 않는다 | `qtwscomctrls.pp:1364` | `gtk4widgets.pas:10589-10592` | 코드 | 하 | 중 |
| W-35 | `PARTIAL` | 실행 중 `Checkboxes` 전환이 재바인딩되지 않는다. 아이콘 보기에는 체크 상자 없음(N-03 참조) | `qtwscomctrls.pp:2430-2431` | `gtk4widgets.pas:12343-12345, gtk4wscomctrls.pp:523` | 코드 | 중 | 소 |
| W-36 | `MISSING` | `lvpAutoArrange`/`lvpWrapText` 무동작 | `qtwscomctrls.pp:2424` | `gtk4wscomctrls.pp:519` | 인용 | 하 | 소 |
| W-38 | `DIFFERS` | `vsList` 가 열과 머리글을 가진다 | `qtwscomctrls.pp:707` | `gtk4widgets.pas:11481-11517, gtk4wscomctrls.pp:605-606` | 코드 | 하 | 중 |

## J. 기반 구조 (WP5)

접근성·장치 API·디자이너 지원에서는 새 차이를 찾지 못했다(`TCustomRubberBand` 는 IDE 디자이너가 쓰지 않는다 — A2-2 종결).

| ID | 판정 | 내용 | qt5 근거 | gtk4 근거 | 확인 | 심각도 | 규모 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| I-01 | `PARTIAL` | 테마 요소 중 콤보·편집·스핀·진행 막대·스크롤 막대·트랙 막대·상태 표시줄·리바·리스트뷰·탭·창 틀·그룹 상자는 기본 구현으로 넘어가 아무것도 그리지 않는다(이 요소를 `ThemeServices` 로 직접 그리는 사용자 그리기 컨트롤이 대상) | `qtthemes.pas:1144-1168` | `gtk4themes.pas:403-404` | 코드 | 중 | 대 |
| I-02 | `PARTIAL` | TSplitter/TCoolBar 손잡이 무늬가 그려지지 않는다 | `qtthemes.pas:1222-1231` | `gtk4wsfactory.pas:403` | 코드 | 중 | 소 |
| I-03 | `DIFFERS` | 창 캡션 버튼 요소는 `DrawFrameControl` 로 위임(그려지는지 미확정) | `qtthemes.pas:1253-1293` | `gtk4themes.pas:360-369, gtk4winapi.inc:1074-1080` | 인용 | 하 | — |
| I-04 | `MISSING` | `ThemeServices.DrawText` 미재정의(DC 판은 빈 본문, 캔버스 판은 시스템 색) | `qtthemes.pas:647-820` | — | 인용 | 하 | 중 |
| I-05 | `DIFFERS` | 테마 요소 크기가 상수 | `qtthemes.pas:978-994` | `gtk4themes.pas:412-435` | 인용 | 하 | 소 |
| I-06 | `PARTIAL` | `GetStockImage` 없음(대화상자·버튼의 네이티브 아이콘 대신 LCL 내장 그림) | `qtthemes.pas:1026-1115` | — | 코드 | 중 | 중 |
| I-07 | `PARTIAL` | 트레이 팝업 메뉴가 한 번 만든 DBusMenu 사본이다: 항목 변경 미반영, `OnPopup` 없음, 항목마다 TMenuItem 포인터를 그대로 보관(항목 해제 뒤 클릭 시 위험) | `qtwsextctrls.pp:286-288` | `gtk4wstrayicon.pas:560-571` | 코드 | 중 | 중 |
| I-08 | `BACKEND_LIMIT` | 트레이 아이콘 `GetCanvas`/`OnPaint` 미지원(SNI 방식 한계; A2-3) | `qtwsextctrls.pp:368-374` | — | 인용 | 하 | — |
| I-09 | `DIFFERS` | 애니메이션 트레이 아이콘의 원본 핸들이 다르다 | `qtwsextctrls.pp:313-314` | `gtk4wstrayicon.pas:291-312, gtk4wstrayicon.pas:702-715` | 인용 | 하 | — |
| I-10 | `DIFFERS` | 힌트 창의 소유 창이 항상 메인 폼(모달 창 위 힌트의 쌓임 순서 문제 가능) | `qtwidgets.pas:18952-18958` | `gtk4widgets.pas:15711-15738, gtk4wsforms.pp:784-790` | 코드 | 하 | 소 |
| I-11 | `MISSING` | 파일·폴더 대화상자의 `OnShow` 가 발생하지 않는다(위젯셋이 `DoShow` 를 부른다고 보고하지만 연결된 처리기 없음) | `qtwsdialogs.pp:688` | `gtk4wsdialogs.pp:1397, gtk4widgets.pas:15789` | 코드 | 중 | 소 |
| I-12 | `BACKEND_LIMIT` | `OnSelectionChange`/`OnFolderChange` 없음(네이티브 대화상자가 신호를 내지 않음, 코드 주석에 기록) | `qtwidgets.pas:20110-20116` | `gtk4wsdialogs.pp:1100-1101` | 코드 | 하 | — |
| I-13 | `BACKEND_LIMIT` | `ofOverwritePrompt` 를 끌 수 없다(네이티브 확인) | `qtwsdialogs.pp:342` | `gtk4wsdialogs.pp:663, gtk4widgets.pas:15955-16008` | 코드 | 하 | — |
| I-14 | `DIFFERS` | `InitialDir` 가 비었을 때의 대체 경로 없음, 저장 대화상자 `FileName` 의 경로 부분 무시(gtk2 도 같음) | `qtwsdialogs.pp:315-337` | `gtk4widgets.pas:15995-16000, gtk4wsdialogs.pp:1112-1126` | 인용 | 하 | 소 |
| I-15 | `DIFFERS` | 파일 대화상자 버튼 문구가 영어 고정(`Open`/`Save` 등) | — | `gtk4widgets.pas:15972-15990` | 코드 | 중 | 소 |
| I-16 | `PARTIAL` | `ofReadOnly`/`ofEnableSizing`/`ofViewDetail` 무시 | `qtwsdialogs.pp:343` | — | 인용 | 하 | 소 |
| I-17 | `DIFFERS` | 글꼴 대화상자가 `Font.Pitch` 를 돌려주지 않는다(밑줄·취소선은 감사 문서에 backend 한계로 기록) | `qtwsdialogs.pp:1006-1009` | `gtk4widgets.pas:16109-16145, gtk4wsdialogs.pp:449-493` | 코드 | 하 | 소 |
| I-18 | `PARTIAL` | StayOnTop 해제·복원이 목록만 관리(E-WA-06) | `qtobject.inc:593-603` | `gtk4object.inc:665-700, gtk4wsforms.pp:259-266` | 코드 | 중 | 중 |
| I-19 | `DIFFERS` | 마스크·비 32비트 비트맵의 RawImage 설명이 실제 픽셀 형식과 맞지 않을 수 있다(미확정, 실측 필요) | `qtlclintf.inc:522` | `gtk4lclintf.inc:525-526, gtk4objects.pas:1109-1111` | 코드 | 중 | 중 |
| I-20 | `DIFFERS` | `SM_CYMENU` 고정값(A-WIN-20) | `qtobject.inc:1977-2003` | `gtk4winapi.inc:3584-3585, gtk4wsimglist.pp:66-115` | 실측 | 하 | 소 |
| I-21 | `PARTIAL` | `CreateIconIndirect` 마스크 무시(A-GDI-29) | `qtwinapi.inc:619-627` | `gtk4winapi.inc:826-841, gtk4lclintf.inc:1025-1110` | 인용 | 하 | 소 |

## K. 실측 방법

공통: Xvfb(창 관리자·클립보드 관리자 없음), 저장소의 빌드된 유닛(gtk4·gtk2)과 설치본(qt5)에 링크. 포커스·활성화·IME 는 이 환경에서 제한된다.
gtk4 표준 오류에 나오는 `g_regex_match_full` 경고는 시스템의 fcitx5 입력기 모듈에서 나온다(gdb 역추적으로 확인) — 위젯셋과 무관.

### K.1 `lazarus/example_gtk4_clipmatrix_validation`

- `./build.sh <gtk4|qt5|gtk2>`, `./run.sh <위젯셋> [디스플레이 번호]` → `out/<위젯셋>.log`.
- 상대편은 xclip(외부 소유자·독자), `cmgr`(`CLIPBOARD_MANAGER` 선택을 소유하고 요청을 기록하는 Xlib 프로그램), SIGSTOP 으로 멈춘 xclip(응답 없는 소유자).
- 하네스 결함 1건을 고친 뒤의 결과만 사용했다(배경 실행된 xclip 이 표준 입력을 받지 못해 외부 소유자 데이터가 비던 문제).

### K.2 `lazarus/example_gtk4_msgmatrix_validation`

- `./build.sh <위젯셋>`, `./run.sh <위젯셋> <모드> [디스플레이 번호] [nox]` → `out/<위젯셋>_<모드>.log`.
- 모드: `probe`(입력 없는 API 점검), `c-rgn|base|rop|penpos|pattern|fillrgn|ellipse|clip|clipx|org|bkcolor|font`(GDI, 항목당 한 프로세스),
  `eto`(`ExtTextOut` nil 사각형), `input`(xdotool 을 스스로 구동; `nox` 는 확장 버튼 단계 생략), `shot`(화면 캡처).
- 실측하지 못한 것: 창 관리자가 필요한 항목, 실제 드래그 앤 드롭, 다중 모니터, 비 라틴 자판, 터치.
- 판별 불가로 버린 측정: 숨은 탭이 있을 때의 `ActivePageIndex`(W-27), 일부만 보이는 행의 체크 상자 클릭.

## L. 사용자 실기 확인 목록

창 관리자와 실제 입력 장치가 있어야 확인되는 것만 모았다. 괄호는 해당 ID.

1. 파일 관리자에서 폼으로 파일 끌어 놓기: 커서 표시(복사/이동), 원본 파일 유지 여부, 브라우저처럼 복사만 제안하는 원본(C-DD-01). TEdit/TMemo 위에 놓기(C-DD-02).
2. 뒤로/앞으로 버튼이 있는 마우스: 버튼을 누른 직후 다른 컨트롤 클릭이 제대로 가는지(E-IN-02, E-IN-14).
3. 폼의 `Left`/`Top`/`Position`(화면 가운데 등)이 지켜지는지, 창을 옮긴 뒤 `Left`/`Top` 값(E-WA-01, E-WA-02).
4. 최소화·복원 시 `OnWindowStateChange`, 전체 화면에서 `wsNormal` 복귀(E-WA-03, E-WA-04).
5. `fsStayOnTop`, 폼 아이콘, `ShowInTaskBar := stNever`, `BorderStyle := bsDialog`(크기 조절 불가) 폼(E-WA-05~08).
6. `PopupMenu` 가 있는 TEdit/TMemo 우클릭 시 메뉴가 하나만 뜨는지(C-DD-11).
7. 다른 응용이 응답하지 않을 때의 붙여넣기(C-CL-03) — 재현이 어렵다면 실측 결과로 갈음.
8. 다중 모니터에서 `Screen.MonitorCount`·작업 영역·주 모니터(E-WA-16, A-WIN-17, A-WIN-18).
9. 한글 자판 상태에서의 단축키(Ctrl+S 등)와 비 라틴 자판(E-IN-04).
10. 트레이 아이콘 메뉴를 실행 중에 바꾼 뒤 표시(I-07), 파일 대화상자 버튼 문구(I-15).

## M. 수정 후보 묶음(제안)

착수 여부와 순서는 사용자 결정이다. 묶음은 같은 코드 지점·같은 검증 수단끼리 모았다.

| 묶음 | 항목 | 근거 | 규모 |
| --- | --- | --- | --- |
| M1 입력 배달 | E-IN-02, E-IN-14, E-IN-01, E-IN-09, E-IN-08 | 모두 `GtkEventMouse` 주변, `msgmatrix input` 으로 회귀 확인 가능. 기존 mousematrix 기준선과 함께 볼 것 | 중 |
| M2 키 코드 | E-IN-03, E-IN-05, E-IN-04 | `GdkKeyToLCLKey` 한 곳. 키 입력 구조 문서의 "하지 말 것"과 충돌하지 않는지 먼저 확인 | 중 |
| M3 통지 누락 | E-NT-03, E-NT-04, E-NT-14, E-NT-13, N-02, E-NT-09, E-NT-10, N-01 | 각각 한 처리기 안의 수정, 실측 재현 있음 | 소 |
| M4 목록 컨트롤 | W-20, W-19, N-04 | 리스트 상자·콤보 문자열 목록 | 소 |
| M5 클립보드 | C-CL-03, C-CL-01, C-CL-08 | `gtk4winapi.inc` 클립보드 구간, `clipmatrix` 로 회귀 확인 | 소~중 |
| M6 GDI 정확성 | A-GDI-07, A-GDI-14, A-GDI-12, A-GDI-21, A-GDI-25, A-GDI-23, A-GDI-15, A-GDI-08, A-GDI-05/06, A-GDI-10 | `msgmatrix c-*` 로 항목별 회귀 확인. 그리기 전반에 닿으므로 SynEdit·그리드 회귀 범위가 넓다 | 중~대 |
| M7 창 관리(X11) | E-WA-01, E-WA-05, E-WA-06, E-WA-07, E-WA-08, E-WA-09, E-WA-03 | X11 속성 직접 설정이 필요. 과거 "WM 과 싸워 표류" 이력(`gtk4widgets.pas:15112-15119` 주석)이 있어 실기 검증이 필수 | 중~대 |
| M8 파일 드롭 | C-DD-01, C-DD-02 | C-DD-01 은 한 줄 수정이지만 실기 확인이 먼저 | 소 |
| M9 문서 정정 | `ANAYLIZE…:2507`(Triple Click), `LCL_GTK4_DEV.md:171`(StayOnTop), 감사 문서 2044·838·3411행 | 코드와 어긋나는 서술 | 소 |

## N. 교차 검토(codex gpt-6.2-sol · medium, 읽기 전용) 결과

§B–§M 초안을 넘겨 심각도 상 전부, §D–§G 의 `코드` 행, C-CL-01/03/04 를 코드와 대조하게 했다. 회신 71건을 전부 원문을 열어 다시 확인했다.
"내 확인"은 이 검토에서 직접 연 줄이다.

| 대상 | codex 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| C-CL-03 | `run.sh` 의 한도는 45초인데 문서는 150초라고 적음 | `run.sh` S13 줄(`TMO=45`), 150초는 별도 수동 실행의 출력(`rc=143 after 150 s`) | 부분 채택 — 두 측정을 구분해 적음 |
| C-CL-04 | qt5 도 소유 시점에 굳힘. 두 번째 호출은 qt5 자체의 변경 감지 | `qtobjects.pas:3886-3892`, `3974-4002`(`IsClipboardChanged` 가 `Clipboard.AsText` 호출) | 채택 — `EQUIVALENT` 로 정정(내 해석이 틀렸음) |
| C-DD-01 | 값은 6(MOVE+LINK)이 맞고 LINK 만 제안해도 협상됨 | `gtk-4.6.9/gtk/gtkdroptarget.c:352-372` | 채택 — 문장 보완 |
| C-DD-02 | 자식 대상은 형식·동작이 맞을 때만 경쟁 | 같은 파일의 `gtk_drop_target_accept` | 채택 — 문장 완화 |
| C-DD-13 | 인용 줄이 텍스트 드래그와 무관 | `gtk4widgets.pas:6990-6998` 는 `changed` 연결, 실제 근거는 `gtk/gtktext.c:1893` | 채택 — 근거 교체 |
| E-IN-04 | "Latin-1 밖 전부"가 아니라 표에 없는 keyval | `gtk4procs.pas:668-703` | 채택 — 문장 정정 |
| E-IN-07 | 보내는 코드가 있다 | `gtk4widgets.pas:3701-3724` 에 코드 있음. 그러나 실측 로그에는 메시지가 없음 | 부분 채택 — "코드는 있으나 도달하지 않음"으로 정정, 판정 유지 |
| E-IN-11 | 캡처한 조상의 이동은 소유 판정을 건너뜀 | `gtk4widgets.pas:1715-1724` | 채택 — 문장 보완 |
| E-IN-13 | qt5 인용이 터치 합성을 보여 주지 않음 | `qtwidgets.pas:2770-2773` 은 일반 마우스 이벤트 분기 | 채택 — 미확정으로 낮춤 |
| E-IN-14 | 원인은 GTK 의 암묵 그랩 해제 조건 | `gtk/gtkmain.c:1457-1479`, `gdk/x11/gdkdevice-xi2.c:652-654` | 채택 — 원인 기재, 규모 소→중 |
| E-NT-12 | 처리기에 `InUpdate` 가드가 있다 | `gtk4widgets.pas:8372` | 채택 — 문장 정정 |
| E-NT-16 | `odBackgroundPainted` 도 포함 | `gtk4widgets.pas:10774`, `13283` | 채택 |
| E-WA-02 | 최대 크기 제약 창은 프레임마다 조사 | `gtk4widgets.pas:14625-14634` | 채택 |
| E-WA-03 | `IntfAppRestore` 는 부른다 | `gtk4widgets.pas:14316-14320` | 채택 |
| E-WA-05 | 장식 유무는 생성 때 적용 | `gtk4widgets.pas:14739` | 채택 |
| E-WA-08 | GDK X11 에 setter 가 있다 | `gdk/x11/gdksurface-x11.c:2364` | 채택 — `BACKEND_LIMIT` → `MISSING` |
| E-WA-16 | 인용이 호환 스텁, 실제 경로는 다른 줄 | `gtk4winapi.inc:3205-3213`, `3635-3650` | 채택 — 근거 교체 |
| E-WA-20 | qt5 도 미구현 | `qtlclintf.inc:143-148` | 채택 — `EQUIVALENT` 로 정정 |
| E-WA-21, E-WA-22 | 두 번째 인용이 무관한 코드 | `gtk4wsforms.pp:635-636`(z 위치 setter), `gtk4widgets.pas:15296-15305`(`Gtk4CloseQuery`) | 채택 — 근거 교체·삭제 |
| 누락 1 | 읽기 전용 편집 컨트롤이 코드 호출 붙여넣기로 바뀜 | `gtk4wsstdctrls.pp:1318-1334`, `include/customedit.inc:264-281`, `widgetset/wsstdctrls.pp:605-618` | 채택 — C-DD-14(미실측) |
| 누락 2 | 메모 붙여넣기가 선택 끝에서 시작 | `gtk4wsstdctrls.pp:1475-1500` | 부분 채택 — W-22 에 가능성으로 추가(미실측) |
| 누락 3 | 복사마다 제공자 참조 누수 | `gtk4winapi.inc:500-506`, `gdk/gdkclipboard.c:1195-1197`(transfer none) | 채택 — C-CL-08 |
| 누락 4 | 더블클릭 이력에 컨트롤 정보 없음 | `gtk4widgets.pas:1792-1800` | 채택 — E-IN-15 |
| 누락 5 | 이동이 누름보다 먼저 배달될 수 있음 | `gtk4widgets.pas:1855-1878`(큐), `1908-1909`(즉시) | 채택 — E-IN-16(미실측) |
| 누락 6 | 휠 델타 ±120 고정 | `gtk4widgets.pas:2774-2788`, `qtwidgets.pas:4119` | 채택 — E-IN-17 |
| 나머지 46건 | 문서 서술과 일치한다는 확인(a) | 문서 내용을 바꾸지 않으므로 codex 가 든 줄 번호는 문서에 옮기지 않았다 | 변경 없음 |

기각한 지적은 없다. E-IN-07 만 판정을 유지했다(코드 존재는 사실이나 실측에서 메시지가 오지 않음).
