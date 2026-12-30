# PLAN: GTK4 마우스 이벤트가 네이티브 chrome(스크롤바 등)에서도 LCL 컨트롤로 배달되는 문제 — 계획서

작성: 2026-09-11 밤 (세션 Claude Fable 5.1). 요청: `REQUEST_2026-09-11_SCROLLBAR_DRAG_SELECTS.md`.
대상 트리: `lazarus/` @ `5c4c8b3`(7289a76 강제 할당, 670a720 가시 영역 노드 포함), GTK 4.6.9(`gtk-4.6.9/` 소스로 대조).
상태: **구현 완료(2026-09-12)** — Phase 1 `ba78585`, Phase 2 `ba98e2e`, Phase 3 `24d1d09`. 아래 본문은 작성할 때의 계획이다. 교차검토: codex CLI `gpt-6-astra` → 회신은 전건 소스/로그 대조 후 판정(§9).

---

## 0. 요약과 범위 결정

- **요청의 결함(R1)**: KMemo 의 세로 스크롤바 썸을 드래그하면 KMemo 가 `MouseDown/MouseMove/MouseUp` 을 받아 본문을 선택한다.
  원인은 요청서 §3 대로 — 유일한 마우스 컨트롤러(`GtkEventControllerLegacy`, CAPTURE)가 `FWidget`(= GtkScrolledWindow)에 붙어
  있어 **자손인 GtkScrollbar 위의 이벤트도** 그 위젯의 LCL 마우스 메시지가 된다. GTK 는 자손을 대상으로 한 이벤트를 조상들의
  CAPTURE 컨트롤러에 먼저 돌린다(§1.1).
- **실측(3 위젯셋 마우스 행렬, §3)**: qt5·gtk2 는 스크롤바 위 press/motion/release 를 컨트롤에 **전혀** 주지 않는다(D=M=U=0, 스크롤만
  일어남). gtk4 는 `TCustomControl`(KMemo/TTreeView/TSynEdit), `TScrollBox`, `TMemo`, `TListBox`, `TListView` **모두**에서 준다(선택까지
  생김: memo sellen 2200, synedit 23170). 같은 구조의 결함이 5개 클래스·모든 스크롤바 영역에 있다.
- **함께 드러난 같은 원인의 결함**(§4): (C) motion 좌표만 스크롤 오프셋을 포함(press 는 뷰포트 기준) — 요청서 §2 의 y=2070 현상;
  (D) press 는 클라이언트 inset 을 빼지 않아 **TGroupBox 안에서 press 가 24px 아래**(motion 과 불일치, qt5 와 불일치);
  (E) 스크롤한 뒤 `ClientToScreen` 이 스크롤량만큼 어긋남(팝업/힌트/드래그 위치); (F) 자식 컨트롤 위의 motion 이 조상 컨트롤에도 배달
  (TScrollBox/TPageControl 이 자식 위 이동을 받음, qt5/gtk2 는 아님); (B) TListView 헤더 press 배달(qt5 는 아님);
  (H) TTreeView 의 툴팁 힌트 창이 그 아래 노드로 가는 press 를 삼킴(qt5 는 아님).
- **범위 제안**: 필수 = **A(스크롤바 chrome 제외 + implicit grab 래치, 5 클래스 전부) + C·D·E(같은 좌표 변환 경로의 일관화)**.
  B·F·H 는 근거와 수정 방향을 적어 두고 **사용자가 범위를 정한다**(§10). 요청서의 원칙(GTK 가 스크롤바를 정상 처리하도록 `False`
  반환, press 가 chrome 에서 시작했으면 release 까지 무시)을 따른다.

## 1. 확정 사실 — GTK 4.6.9 소스 (직접 대조)

1. **전파**: 포인터 이벤트는 대상(target) 위젯을 정한 뒤 root→target 순서로 각 조상의 CAPTURE 컨트롤러를 먼저 돌린다
   (`gtk/gtkmain.c:1858-1899` `gtk_propagate_event_internal` → `_gtk_widget_captured_event`; `gtk/gtkwidget.c:4726`
   `gtk_widget_run_controllers(..., GTK_PHASE_CAPTURE)`). 조상 컨트롤러가 `False` 를 돌려주면 대상까지 계속 내려간다.
2. **대상 결정**: motion/enter 는 **implicit grab 대상이 있으면 그것**, 없으면 `gtk_widget_pick` (`gtk/gtkmain.c:1405-1408`).
   버튼 press 가 만든 implicit grab 은 release 까지 유지되므로 스크롤바 썸을 누른 채 포인터가 클라이언트로 들어와도 대상은 여전히
   스크롤바(의 자손)이며, 이벤트는 그 조상 사슬(SW → 우리 컨트롤러)을 계속 지난다. 컨트롤러 API 에는 **대상을 알려 주는 함수가 없다**
   (`gtk/gtkeventcontroller.h:73-79`: current_event / time / device / state 뿐).
3. **pick**: `gtk_widget_pick(widget, x, y, flags)` 는 widget 좌표계의 점에 있는 가장 깊은 위젯을 돌려준다(바인딩
   `gtk4bindings/lazgtk4_compat.pas:405-407`, `GTK_PICK_DEFAULT`). 스크롤바는 `GtkScrollbar`(`gtk/gtkscrollbar.c:111`) 아래에 트로프/
   슬라이더 gizmo 가 있는 구조이므로 대상에서 위로 올라가며 `gtk_scrollbar_get_type` 검사가 필요(위젯셋 헬퍼 `Gtk4IsVScrollbar`
   `gtk4procs.pas:517-527`, 현재 미사용). GtkColumnView 헤더 셀은 `GtkColumnViewTitle`(`gtk/gtkcolumnviewtitle.c:55`, css name `button`).
4. GtkScrolledWindow 가 자동으로 넣은 GtkViewport: `set_child` 는 자식이 scrollable 이 아니면 GtkViewport 를 만들어 `priv->child` 로
   삼고(`gtk/gtkscrolledwindow.c:4270-4282`), `get_child` 는 그 `priv->child` 를 돌려준다(`:4333`) — 즉 **뷰포트를 돌려준다**(codex 1차
   지적으로 정정). 위젯셋에서는 오버레이의 부모로 얻어도 같다.
5. `gtk_widget_pick` (`gtk/gtkwidget.c:10020-10132`): 맵 안 된/`can_target=False`/insensitive 위젯은 (플래그 없이는) 건너뛰고 자식으로
   내려가지 않으며, 점이 padding box 밖이면 **NULL** 을 돌려줄 수 있다. GTK 자신의 대상 결정도 `GTK_PICK_DEFAULT` 로 한다
   (`gtkmain.c:1407`) — 우리 검사도 같은 플래그를 써야 GTK 의 대상과 일치한다(위젯셋의 `WindowFromPoint`/`Gtk4_PickItemPosition` 은
   INSENSITIVE|NON_TARGETABLE 을 켜서 쓰므로 그것과는 목적이 다르다). 스크롤바 계층: `GtkScrollbar → GtkRange → trough/slider gizmo`
   (`gtk/gtkscrollbar.c:242`, `gtk/gtkrange.c:543`).
6. release 의 대상은 grab 을 지우기 **전에** 저장되므로 release 도 press 대상의 조상 사슬을 지난다(`gtkmain.c:1448-1460`). 단 unmap/
   sensitivity 변화/modal grab 은 implicit grab 을 지우고 다시 pick 하므로 **press 없이 release, 또는 release 없는 press** 가 컨트롤러에
   올 수 있다(`gtkwidget.c:2899`, `:5908`, `gtkwindow.c:6489`, `gtkmain.c:1602`; codex 1차, 소스 확인) — 래치는 이 경우를 견뎌야 한다.

## 2. 확정 사실 — 위젯셋 (`gtk4widgets.pas`; 탐색 에이전트 보고를 직접 대조)

- **마우스 컨트롤러는 단 하나**: `InitializeWidget :4903-4908` 이 legacy 컨트롤러(CAPTURE)를 `FWidget` 에 붙이고 `Gtk4LegacyEventCB`
  (`:1538-1766`)가 press/release(`:1566-1696`, 지연 큐), motion(`:1697-1728`), enter(`:1729-1759`), leave 를 처리. 어떤 클래스도
  마우스 콜백을 override 하지 않으며 GtkGestureClick/Drag 는 바인딩만 있고 미사용. 대상/pick/할당 사각형 필터는 **없다**.
- **chrome 을 가진 FWidget**(컨트롤러가 chrome 위 이벤트도 봄): GtkScrolledWindow 기반 5 클래스(`TGtk4CustomControl :13776`,
  `TGtk4ScrollingWinControl :13968`, `TGtk4Memo :9355`, `TGtk4ListBox/CheckListBox :9919`, `TGtk4ListView :10852` — 스크롤바, 그리고
  ListView 의 GtkColumnView 헤더), `TGtk4Window`(GtkWindow: 메뉴바·폼 스크롤바·CSD 전부), GtkSpinButton 버튼, GtkComboBox 버튼,
  GtkNotebook 탭, GtkFrame 라벨, GtkScale 슬라이더, GtkPaned 핸들.
- **좌표 경로의 비대칭**(§4-C/D):
  - press/release: native→`FWidget` 로 변환(`:1643-1666`), 지연 큐 → `GtkEventMouse :4178` 는 `OffsetMousePos` 를 **부르지 않음**
    → **FWidget(SW) 기준 = 뷰포트 좌표**.
  - motion: 같은 변환 뒤 `GtkEventMouseMove :3551` 이 `OffsetMousePos :3580` 을 불러 `getClientOffset`(= translate(GetContainerWidget→
    Widget) `:5008-5044`)을 뺀다 → 스크롤 컨테이너에서는 GtkFixed 가 뷰포트 안에서 `(-hvalue,-vvalue)` 에 있으므로 **콘텐츠 좌표
    (뷰포트 + 스크롤량)**. 그룹박스에서는 프레임 inset(약 24px)을 빼 클라이언트 좌표가 됨(press 는 안 뺌).
  - 휠 `Gtk4ScrollCB :2572-2646` 은 `GetContainerWidget` 기준(콘텐츠 좌표).
  - `ClientToScreen :5072-5130` 은 `GetClientAreaOffset`(= `getClientOffset`, `:5055-5071`)을 더하므로 스크롤한 컨테이너에서
    `(-hvalue,-vvalue)` 만큼 어긋남(§3 `c2sdrift`); `ScreenToClient :5133-5178` 은 그 역.
  - 버튼 이벤트는 지연 큐에서 **가장 깊은 위젯 한 번만** 배달(`Gtk4DeferredQueueHasSameButtonEvent :1415-1431`, `:1481-1485`); motion 은
    콜백마다 새 레코드라 **조상 전부에 배달**(`:1700`, `:3604` 의 NO_PROPAGATION 표시는 무효).
- `WindowFromPoint`(`gtk4winapi.inc:5928-5941`)와 `Gtk4_PickItemPosition`(`gtk4wscomctrls.pp:263-283`)이 이미 `gtk4_widget_pick` + 조상
  걷기를 쓴다 — 같은 기법.
- 설계 모드: `Gtk4LegacyEventCB` 는 디자인 중 마우스를 소비하지 않고 가장 깊은 컨트롤의 LCL `WndProc`→`IsDesignMsg` 로 간다
  (`HANDOFF_NEXT_SESSION.md:361-370`). 힌트 창 `TGtk4HintWindow` 는 별도 GtkWindow(`:15389`).

## 3. 실측 — 3 위젯셋 마우스 행렬 (`lazarus/example_gtk4_mousematrix_validation/`, `out/`)

방법: 하네스가 **스스로 xdotool 을 실행**해(마커와 이벤트가 같은 로그에 정확히 정렬) 컨트롤별로 영역 — `client`(중앙), `vthumb`(세로
썸), `vtrough`(썸 아래 트로프), `hthumb`(가로 썸), 컨트롤별 chrome(`spinup`, `combobutton`, `tab2`, `caption`, `header`, `slider`) — 에서
press → +60/+120px 드래그 → 클라이언트 중앙으로 이동 → release 를 하고, 컨트롤(및 폼·자식)의 `OnMouseDown/Move/Up/Click` 좌표와
스크롤 위치·선택 상태·`ClientToScreen` 드리프트(`c2sdrift` = 컨트롤 자신의 답 − 폼의 답)를 기록한다. `custom` 은 KMemo 방식의
`TCustomControl`(자체 범위·`LM_VSCROLL` 소프트 스크롤·드래그 선택). 15 컨트롤 × gtk4/qt5/gtk2(gtk2 는 SynEdit 유닛 없음).

### 3.1 스크롤바 영역 (핵심)

| 컨트롤 | 영역 | gtk4 | qt5 | gtk2 |
|---|---|---|---|---|
| custom | vthumb | **D M×5 U C**, Move y 최대 1088, vpos 0→889, **선택 생김**, c2sdrift (0,-888) | 없음, vpos 0→910 | 없음, 0→909 |
| custom | vtrough / hthumb | D M U C (Move y 2095 / x 949), c2sdrift (-649,-846) | 없음, 스크롤만 | 없음 |
| scrollbox | vthumb/vtrough/hthumb | D M U C, c2sdrift (0,-888)… | 없음 | 없음 |
| memo | vthumb / vtrough / hthumb | D M U C, **sellen 2200**, vpos 불변(**N**: overlay 스크롤바 — GTK 의 대상이 텍스트뷰였을 가능성, 드래그가 텍스트 선택으로 감) | 없음 | 없음 |
| listbox | vthumb / vtrough | D M U C, itemindex 변함, vpos 불변(**N**) | 없음 | 없음 |
| listview | vthumb / vtrough / hthumb | D M U C | 없음 | 없음 |
| treeview(툴팁 off) | vthumb / vtrough / hthumb | D M U C, c2sdrift (0,-880) | 없음 | (gtk2 2차 실행) |
| synedit | vthumb / vtrough / hthumb | D M U C, **sellen 23170**, c2sdrift (-717,-1) | 없음 | — |

qt5·gtk2 의 의미론: **스크롤바 위 포인터 이벤트는 컨트롤의 클라이언트 마우스 이벤트가 아니다**(hover motion 도 없음). LCL 에는 win32 의
`LM_NC*` 개념이 있으나 이 위젯셋에는 없고 qt5 도 NC 메시지를 만들지 않는다 — 단순히 배달하지 않는 것이 기준.

### 3.2 그 밖의 영역

| 컨트롤 | 영역 | gtk4 | qt5 | gtk2 | 판정 |
|---|---|---|---|---|---|
| listview | header | D M U C | 없음 | M×3 | (B) qt5 기준이면 제외 대상 |
| groupbox | client | D(298,**186**) M 162..282 | D(294,164) | D(296,173) | (D) gtk4 press 가 motion 보다 24px 아래(inset 미적용) |
| groupbox | caption | D(29,**5**) M -19.. | D(27,**-17**) | 없음 | (D) 같은 원인 |
| scrollbox | client(자식 패널 위) | **M×4** | 없음 | 없음 | (F) 자식 대상 motion 이 조상에 배달 |
| pagecontrol | client(페이지 위) | **M×4** | 없음 | 없음 | (F) |
| 폼(TMain) | 자식의 vthumb 드래그 중 | **M×5**(D 없음) | 없음 | 없음 | (F) 조상(폼)까지 motion; D 는 지연 큐 dedup 으로 없음 |
| scrollbox 자식 패널 | client | D=1 | D=1 | D=1 | 가장 깊은 컨트롤은 세 위젯셋 모두 받음(버튼 dedup 정상) |
| treeview(툴팁 on) | client | **D=0** (Move 1회 뒤 아무것도 없음) | D M U, 선택 | D M U, 선택 | (H) 힌트 창이 press 를 삼킴; `ToolTips=False` 면 정상 |
| combo | combobutton | U만 | D M U C | M만 | 위젯셋마다 다름, 범위 밖 |
| spin | spinup | D M U, value 0→6 | D M U, 0→2 | D M U, 0→26 | 일치(값 증가량은 반복 타이밍) |
| pagecontrol | tab2 | D M U, page 0→1 | 동일 | 동일 | 일치 |
| trackbar/panel/edit/spin client | | 일치 | | | |

### 3.3 추가 시퀀스 (하네스 v2, 2차 실행 `out/`; qt5 는 `multibtn` 의 버튼 3 press 뒤 프로세스가 멈추므로 그 앞 영역까지 유효)

| 시퀀스 | gtk4 | qt5 | gtk2 | 판정 |
|---|---|---|---|---|
| `multibtn`(스크롤바 썸에서 버튼1 press → 클라이언트로 이동 → 버튼3 press/release → 이동 → 버튼1 release) custom/scrollbox/memo/listbox/listview/treeview/synedit | **D=2 M×4~5 U=2 C1**(두 버튼 모두 배달, memo sellen 2208, synedit 24022) | D=M=U=0 | D=M=U=0 | 래치는 마지막 버튼까지 유지해야(§6.1 v2) |
| `contentdrag`(클라이언트 press → 스크롤바 위 → 컨트롤 밖 → release) custom/listbox/listview/treeview/synedit | D=1, Move(콘텐츠 좌표 1149..1556), **U=1(660,·)** | D=1 M×2~3 U=1(659,·) | D=1 U=1 | 개수 일치(클라이언트 시작 드래그는 계속 배달); gtk4 좌표만 C |
| `contentdrag` memo | D=1 M=1 **U=0** | D=1 M=3 U=1, sellen 72 | D=1 M=2 U=1 | (I) 네이티브 GtkTextView 드래그 중 release 유실(gtk4) — 별건 기록 |
| `contentdrag` scrollbox(자식 패널 위에서 시작) | 폼 M×3, 자식 D1M3U1, **scrollbox M×3** | 자식만 D1M3U1 | 자식만 | (F) |
| `formmenu`(**실제 서브메뉴가 있는** 메뉴바 폼, 대상 = 폼) client | 영역점 (320,**208**)(클라이언트 높이 416) → press **(320,232)**(= 창 좌표, +24), motion **(320,208)** = 영역점, `wsoff=0,24` | 영역점 (320,220) → press = motion = (320,220) | 동일 | **(D 의 폼 사례)** press 만 메뉴 높이만큼 어긋남; motion·ClientToScreen 은 맞음. (빈 메뉴로 잰 첫 측정은 GTK 가 leaf 항목을 거부해 메뉴가 없었음 — codex 3차; "12px overhead" 는 qt5 의 다른 클라이언트 높이와 비교한 오독 — codex 4차) |
| `wsoff`(= `getClientOffset`, motion 이 빼는 값; gtk4 만) | 폼 0,0 · 노트북 0,0 · 그룹박스 **0,24** · memo/listbox **1,1** · listview 0,0 · custom/scrollbox/treeview **0,0 → 스크롤 뒤 0,-888/-880** | — | — | C/D/E 의 정량 근거 |
| `formscroll`(AutoScroll 폼) | 폼 스크롤바 **없음**(`nobar`: GetScrollInfo 범위 없음, 썸 위치 press 가 자식 패널로 감) | 폼 스크롤바 있음, vpos 0→953, 폼 이벤트 0 | 자식 패널로 감 | gtk4 폼 AutoScroll 은 미구현(별건, `TGtk4Window` pin) — A 의 폼 경로는 코드상 동일하게 적용되나 실측 불가 |

## 4. 원인 분류 (모두 §2 의 같은 컨트롤러·좌표 경로)

- **A. chrome 위 이벤트가 클라이언트 이벤트로 배달** — CAPTURE 컨트롤러가 FWidget 의 모든 자손 이벤트를 봄 + 대상 검사 없음.
  대상: GtkScrolledWindow 기반 5 클래스의 스크롤바(요청 R1 + 같은 구조 4 클래스).
- **B.** 같은 원인, GtkColumnView 헤더(TListView). qt5 는 배달 안 함(OnColumnClick 은 sorter 시그널로 별도 처리 중, `:10961`).
- **C.** motion 좌표가 콘텐츠 기준(스크롤 컨테이너) — `OffsetMousePos` 가 GtkFixed 의 물리 스크롤 위치를 뺌.
- **D.** press 좌표가 클라이언트 inset 을 무시 — `GtkEventMouse` 가 `OffsetMousePos` 를 부르지 않음(그룹박스 24px).
- **E.** `ClientToScreen/ScreenToClient` 가 스크롤 컨테이너에서 스크롤량만큼 어긋남 — `GetClientAreaOffset` 이 같은 값을 씀.
- **F.** 자식 컨트롤 대상 motion 이 조상 컨트롤에도 배달 — 버튼은 지연 큐 dedup, motion 은 없음.
- **G.** (기록만) 휠 좌표도 콘텐츠 기준(`Gtk4ScrollCB`); LCL 휠 핸들러는 좌표를 거의 안 쓰지만 C 와 같이 맞추는 것이 일관적.
- **H.** (별건) `TGtk4HintWindow` 가 override-redirect GtkWindow 로 포인터 아래에 떠서 press 를 가로챔 — qt5 의 툴팁은 입력 투명.
- **I.** (별건, 기록) `TMemo`(GtkTextView) 클라이언트에서 시작한 드래그의 release 가 컨트롤 밖에서 놓이면 gtk4 는 `OnMouseUp` 이 없다(qt5/gtk2 는 있음).
- **J.** (별건, 기록) gtk4 폼 `AutoScroll` 스크롤바가 만들어지지 않는다(`formscroll` 행렬, `TGtk4Window` 의 adjustment pin).
- **K.** (D 에 포함) 메뉴바가 있는 폼의 press 만 창 좌표(메뉴 높이 24 미차감), motion·ClientToScreen 은 맞음 → D 가 폼도 고친다.
- **L.** (기록) gtk4 `TListBox` 는 가로 정책 NEVER(`:9970`)인데 `GetScrollBarVisible(SB_HORZ)` 가 True 를 돌려준다(하네스 `hbar=True`, 실제 막대 없음).
- **N.** (판정 보류) `TMemo`/`TListBox`(GtkTextView/GtkListView, **overlay 스크롤바**): 하네스가 스크롤바 위치에서 누르면 gtk4 는 스크롤이 아니라
  텍스트 선택/항목 선택이 일어난다(vpos 불변, sellen 2200) — GTK 의 pick 대상이 overlay indicator 가 아니라 텍스트뷰였을 가능성. 그 경우
  A 의 대상 검사로는 걸러지지 않고(대상이 chrome 이 아님), 클라이언트 이벤트로 보는 것이 GTK 관점에서는 맞다. 게이트에서는 memo/listbox
  chrome 행을 자동 판정에서 빼고(`GATE_SKIP` N) 실기에서 indicator 가 드러난 상태의 드래그로 확인한다. `GetScrollPos` 도 이 클래스에서는
  스크롤을 반영하지 않는다(M).

## 5. 기준 의미론 (무엇이 "정상"인가) — qt5 를 기준(이 프로젝트의 관례), gtk2 로 재확인

1. 컨트롤의 마우스 메시지(`LM_*BUTTON*`, `LM_MOUSEMOVE`)의 좌표는 **클라이언트 좌표**(스크롤 컨테이너 = 뷰포트 기준, 스크롤량
   무관; 그룹박스 = 프레임 inset 안쪽 기준; 탭 컨트롤 = 탭 아래). **스크롤바(와 ListView 헤더)** 위의 이벤트는 배달하지 않는다.
   그룹박스 캡션 등 나머지 chrome 은 qt5 도 배달한다(캡션 press y=-17, 즉 클라이언트 밖 음수 좌표) — 제외 대상이 아니다.
2. chrome 에서 시작한 드래그는 release 까지 컨트롤에 오지 않는다(qt5: 썸 드래그 중 포인터가 본문 위를 지나도 D=M=U=0).
3. 마우스 메시지는 포인터 아래 **가장 깊은 LCL 컨트롤** 하나에만 간다(win32/qt5/gtk2 동일; gtk4 는 버튼만 그렇다).
4. `ClientToScreen(0,0)` 은 스크롤과 무관하게 클라이언트 원점의 화면 위치다(폼 기준 계산과 일치, `c2sdrift = 0`).

## 6. 설계

### 6.1 A — 대상 기반 chrome 제외 + implicit-grab 래치 (`Gtk4LegacyEventCB`) — v2

```
공통(콜백 초입, 좌표 계산을 TButtonControl 검사·grab_focus·클릭 카운트보다 앞으로 끌어올림):
  PX,PY := AWidget 좌표계의 이벤트 위치   { translate 성공 → WidgetX/Y; NativeW = AWidget → (x-SurfOffX, y-SurfOffY); 실패 → 배달 안 함 }
  Buttons := gdk4_event_get_modifier_state(event) and (BUTTON1..5_MASK)   { 이 이벤트 시점의 눌린 버튼 집합 }

press:
  if Buttons(이 press 를 제외한 나머지) = [] then                { 새 grab 시퀀스의 첫 press: 여기서만 분류 }
    ACtl.FChromeSeq := Gtk4IsChromeTarget(gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT), AWidget)
  { 이미 버튼이 눌린 채 오는 press 는 GTK 가 같은 grab 대상으로 보내므로 앞의 분류를 유지 }
  if ACtl.FChromeSeq then exit(False);                         { 지연 큐에 넣지 않음, grab_focus/클릭 카운트도 하지 않음 }
release:
  Latched := ACtl.FChromeSeq;
  if Buttons(이 release 뒤에 남는 버튼) = [] then ACtl.FChromeSeq := False;   { 마지막 버튼 release 에서 해제 }
  if Latched then exit(False);
motion:
  if ACtl.FChromeSeq then exit(False);                          { grab 중 }
  if (Buttons = []) and Gtk4IsChromeTarget(pick(...)) then exit(False);   { hover over chrome: qt5 도 없음 }
  { Buttons <> [] 이고 FChromeSeq=False: 클라이언트에서 시작한 드래그 — 배달 }
enter/leave: 변경 없음.
```

- `FChromeSeq: Boolean`(TGtk4Widget 필드) = "현재 버튼 시퀀스가 chrome 에서 시작했다". **버튼 마스크로 시퀀스의 시작/끝을 판정**하므로
  버튼 1 을 스크롤바에서 누른 채 버튼 3 을 클라이언트에서 눌러도 유지되고, 마지막 버튼이 놓일 때만 풀린다(codex 1차 #4). 장치별
  분리는 하지 않는다(단일 포인터 가정; 기록).
- **마스크 의미(codex 2차, 소스 확인)**: GDK 의 버튼 마스크는 **이벤트 직전 상태**다 — press 이벤트의 마스크에는 지금 누르는 버튼이
  **없고**, release 의 마스크에는 놓는 버튼이 **있다**(X11: XI2 pre-event state `gdk/x11/gdkdevice-xi2.c:636-660`, `gdkdevicemanager-xi2.c:1690`;
  GTK 는 컨트롤러 호출 전에 grab 을 만든다 `gtkmain.c:1476`). 따라서 "새 시퀀스" = press 의 마스크에 버튼이 하나도 없음, "마지막 release" =
  release 마스크에서 놓는 버튼을 뺀 뒤 비어 있음. 바인딩의 `GDK_BUTTON1_MASK` 는 정수가 아니라 **집합 원소**(`TGdkModifierType = set of`,
  `lazgdk4.pas:2510`)이므로 기존 코드처럼 집합 연산으로 검사한다.
- **한계와 방어**: X11 은 버튼 1–3 만 마스크 비트로 만든다(`gdkdevice-xi2.c:653`) → 사이드 버튼(8/9)로 시작한 시퀀스는 분류가 어긋날 수
  있고, 터치 시퀀스는 버튼 비트가 없다(콜백이 터치 타입을 다루지 않음). 그래서 마스크와 별도로 **콜백이 본 press/release 로 자기
  `FHeldButtons`(버튼 번호 집합)를 유지**해 "우리가 아는 눌린 버튼이 없음" 도 새 시퀀스 조건에 넣는다(둘 중 하나라도 비면 재분류).
- **고아 release / 잃어버린 release**(§1.6): release 는 마스크(놓는 버튼 제외)가 비면 무조건 해제; press 가 새 시퀀스로 오면 다시 분류.
  숨김/unmap 으로 release 를 못 받은 뒤의 구간: **래치는 "버튼이 눌린 이벤트"에만 작용**한다 — motion 은 `FChromeSeq and (마스크 ≠ [])`
  일 때만 버리고, 마스크가 빈 motion 은 hover 로 정상 배달(래치는 지우지 않음). GTK 가 포인터 상태를 질의해 합성한 motion 이 pending
  release 보다 먼저 올 수 있으므로(`gdksurface.c:2470`, `gdkdevice-xi2.c:235`; codex 4차) 빈 마스크 motion 으로 래치를 **지우면** 그 뒤의
  chrome release 가 새어 나간다 — 지우지 않고 hover 만 허용하면 그 release 는 마스크에 버튼이 있어 여전히 억제되고 마지막 release 에서
  해제된다. 잃어버린 release 는 다음 press(빈 마스크 = 새 시퀀스)에서 재분류로 복구. (v3 의 LEAVE 안은 철회 — GTK 는 crossing 이벤트를 일반 전파에서 제외하고(`gtkmain.c:1676-1678`) legacy 컨트롤러는 `handle_event` 만 구현
  (`gtkeventcontrollerlegacy.c:76`, 기본 `handle_crossing` 은 빈 함수 `gtkeventcontroller.c:107/191`) → 콜백의 ENTER/LEAVE 분기
  `:1729-1765` 는 **실행되지 않는 코드**다(codex 3차, 소스 확인; 하네스 로그에도 enter/leave 흔적 없음). 사이드 버튼으로만 시작한
  시퀀스는 이 복구도 못 받는다 — 한계로 기록.)
- **모든 조상이 각자 거른다**: 폼·중간 컨테이너·해당 컨트롤의 컨트롤러가 각각 자기 AWidget 좌표로 pick 하면 같은 슬라이더 자손이 나와
  각자 래치한다(§1.1 순서). 지연 큐에는 아무도 넣지 않으므로 dedup 이 "남은 조상"에게 배달하는 일이 없다(codex #5 우려 해소; 행렬에서
  폼·자식 로그로 확인, §7). `DoFocus`·grab_focus·클릭 카운트 갱신도 chrome press 에서는 건너뛴다(codex #3).
- `Gtk4IsChromeTarget(W, Stop)`: `W=nil` 이면 False; `W` 에서 `gtk_widget_get_parent` 로 `Stop` 까지 올라가며 `gtk_scrollbar_get_type`
  검사(`Gtk4IsVScrollbar` 재사용). B 채택 시 `g_type_name(...) = 'GtkColumnViewTitle'` 추가. **중간의 다른 LCL 소유 위젯에서 멈추지
  않는다**(자식 컨트롤의 스크롤바도 조상 컨트롤러가 걸러야 함).
- 반환값은 종전대로 `False`. HiDPI: GDK X11 이 이벤트 좌표를 이미 scale 로 나눠 주므로 추가 변환 없음(`gdkdevicemanager-xi2.c:1496`;
  전체 화면 좌표 경로의 HiDPI 는 미검증 — 기록).
- 디자이너: chrome press 는 `IsDesignMsg` 에도 가지 않게 된다(스크롤바 클릭으로 컨트롤을 선택하던 동작이 있었다면 사라짐) — qt5 와 같음,
  실기 확인 항목.

### 6.2 C·D·E — 좌표 경로 일관화 — v3

원칙: **입력(OffsetMousePos)과 출력(ClientToScreen/ScreenToClient)이 같은 offset 을 쓴다.** 실측(§3.3 `wsoff`): 폼은 이미 press = motion =
ClientToScreen 역변환(offset 0), 그룹박스 (0,24), memo/listbox (1,1), 스크롤 컨테이너는 **스크롤량이 섞임** — 문제는 스크롤 컨테이너의
offset 원점뿐이므로 v2 의 "GetClientAreaOffset(가상) 로 전환" 은 **철회**한다(codex 2차: 폼의 override 는 높이 overhead 계산이라
위치 inset 이 아님; 폼의 motion·ClientToScreen 은 이미 맞고 press 만 D 로 고쳐진다).

1. `GetClientOriginWidget: PGtkWidget` 가상 추가(기본 `GetContainerWidget`), `TGtk4CustomControl`(→ `TGtk4ScrollingWinControl` 상속)이
   태그된 GtkFixed 의 오버레이의 부모 **GtkViewport** 를 돌려줌; `getClientOffset :5008` 이 이것으로 translate. 뷰포트는 스크롤·RTL·
   왼쪽/위 스크롤바·CSS border 를 GTK 가 실제 배치한 위치라 별도 보정이 없다(`gtkscrolledwindow.c:3115`; qt5 도 viewport 가 컨테이너
   `qtwidgets.pas:17851`, 마우스는 `ViewPortEventFilter :18249`). 생성 직후 translate 가 (0,0) 을 주는 구간은 캐시하지 않으므로 무해
   (`gtkwidget.c:10198`, codex 2차). → C(motion)·E(`ClientToScreen/ScreenToClient` 가 `GetClientAreaOffset` = `getClientOffset` 기본 구현을
   씀)·`GetClientAreaOffset` 이 한 번에 뷰포트 기준이 된다. 폼(`TGtk4Window`)·노트북은 자체 override 라 **이 항목으로는 불변**.
2. D: `GtkEventMouse :4199-4208` 에 `OffsetMousePos` 추가(motion 과 같은 변환). 영향(실측 `wsoff`): 그룹박스 24px(press 가 motion·qt5 와
   일치; 그룹박스 안 `TGraphicControl` 클릭 판정이 맞게 됨), memo/listbox 1px, 스크롤 컨테이너 0(1 항 이후), **메뉴바 폼 24px**(press
   232→208 = motion = ClientToScreen 역변환, K), 노트북·listview·메뉴 없는 폼 0. 노트북 탭 press 가 notebook-local(y=9; qt5 는 -28)인 차이와 listview 의 헤더 원점
   차이(qt5 y=170 vs 200)는 **B''/B'** 로 기록(범위 밖).
3. G: 휠 `Gtk4ScrollCB :2616-2632` 는 현재 `GetContainerWidget` 기준(콘텐츠 좌표) → press/motion 과 같은 경로(`FWidget` 기준 변환 뒤
   `OffsetMousePos`)로 맞춘다.
4. 자식 배치(`Gtk4ParentScrollOffset :5495`, `Move :5518`)는 그대로 `GetContainerWidget` 기준 — 변경 없음.
5. 영향받는 소비자: `OnContextPopup` 의 클라이언트 점(`control.inc:2479`), DragManager(`control.inc:4554`), TreeView 힌트 위치
   (`treeview.inc:4631`) — 스크롤 컨테이너에서만 값이 바뀌며(스크롤과 무관해짐) 나머지는 불변.

### 6.3 F — motion 도 가장 깊은 LCL 컨트롤에만 (선택, §10) — v2

- 소유 판정은 기존 `Gtk4WidgetFromGtkWidget`(`gtk4winapi.inc:4995`: 조상을 올라가며 `'lclwidget'` prop + 생존 레지스트리 검사) 재사용
  (`InitializeWidget :4801` 이 `SetProp('lclwidget')` 로 이미 태깅). 새 태그 불필요(codex 1차 #9).
- **grab 시퀀스 기준으로 분류**: 첫 press 에서 pick 대상의 소유자를 정해 `FSeqOwnerIsSelf` 에 저장, 버튼이 눌린 동안 motion 은 그 분류를
  따른다(부모 클라이언트에서 누른 채 자식 위로 드래그하면 GTK 도 부모(grab 대상)에 보내므로 부모가 계속 받는다 — codex #9 의 "fresh pick
  이 자식을 찾아 버린다" 결함 회피). 버튼이 없는 hover 만 fresh pick. pick 이 NULL 이면 배달(보수적).
- 캡처(`SetCaptureControl`)·디자이너 러버밴드·스플리터: 위젯셋은 캡처를 이벤트 라우팅에 쓰지 않고 소유 콜백의 `WindowProc` 로 직접
  배달한다(`:5180`); 위 규칙은 press 시점 분류라 드래그 중 라우팅을 바꾸지 않는다. 실기 게이트 필수.

### 6.4 기각/보류

- 요청서 B안(뷰포트 할당 사각형 밖 press 무시): overlay 스크롤바·헤더·프레임 라벨을 못 가르고 좌표 계산이 이중. 기각.
- 컨트롤러를 `GetContainerWidget` 로 옮기기: 스크롤바는 빠지지만 enter/leave·포커스·디자이너 경로가 함께 바뀌고 헤더(B)·F 는 남는다. 기각.
- H(힌트 창): `TGtk4HintWindow` 에 입력 투명(`gtk_widget_set_can_target(False)`/`set_sensitive`)을 주거나 press 시 숨김 — 별건 계획.

## 7. 게이트 — v2 (codex 1차 #10 반영)

1. **마우스 행렬**(`runall.sh` → `analyze.py`; 폼·자식 컨트롤 행 포함, D/M/U **개수와 좌표**, 상태 변화 비교):
   - 스크롤바 영역(custom/scrollbox/memo/listbox/listview/treeviewnohint/synedit/formscroll × vthumb/vtrough/hthumb): gtk4 = qt5 (D=M=U=0,
     폼도 0, 스크롤 위치는 변함). **스크롤바가 실제로 있는 영역만** 비교(하네스가 `GetScrollInfo` 범위를 `STATE` 에 기록; qt5 listbox 는
     가로 스크롤바가 없어 hthumb 이 클라이언트 press 였음).
   - 새 시퀀스: `multibtn`(스크롤바에서 버튼1 press → 클라이언트로 이동 → 버튼3 press/release → 이동 → 버튼1 release: gtk4 = qt5 = 아무것도
     없음), `contentdrag`(클라이언트에서 press → 스크롤바 위를 지나 컨트롤 밖으로 → release: D 1회 + Move 계속 + U 1회, qt5 와 같은 개수),
     `formscroll`(AutoScroll 폼의 스크롤바).
   - 좌표: 그룹박스·메뉴바 폼 client press y = 같은 위젯의 motion 첫 y(±1); custom/scrollbox/synedit 의 Move x/y 가 클라이언트 범위 안
     (+여유); 노트북 탭 좌표는 판정하지 않음(B'').
   - `c2sdrift` 는 **스크롤 전후 불변**(delta 0)으로 판정, 절대값은 클래스별 inset(그룹박스 (1,25)·노트북 (1,38) 등)으로 기록.
   - 하네스 v3: `MU` 가 `Selecting` 을 해제하고 `SelEver`(영역 안에서 드래그 선택이 한 번이라도 생김)를 `STATE` 로 보고; `wsoff`
     (gtk4 의 `getClientOffset`) 기록; `formmenu` 컨트롤. `analyze.py --gate` 가 exit 코드로 판정(chrome 행 배달 0·폼 0, 미완료 로그,
     client press 좌표 qt5 ±12px, 비-chrome 행 Move y ≤ 클라이언트 높이+40; 예외: `formscroll`(J), `listview/client`(B'')).
     v4 게이트(양성 배달 검사·폼/자식·selection·드리프트 불변·press=motion·전 위젯셋 완료 검사; 예외 formscroll(J)/listview client(B'')/
     listbox hthumb(L)/memo contentdrag U(I)): 현재 기준선 **76건 실패**(chrome 배달·폼 motion(F)·드리프트·selection·좌표 — 전부 §4 의 결함), 커밋별 기준은 §7.1.
   - qt5 는 `multibtn` 의 버튼3 press 뒤 프로세스가 멈춘다(우클릭 팝업 추정) — 그래서 `multibtn` 을 마지막 영역으로 두었고 qt5 의
     그 행은 "D=M=U=0 까지 기록됨" 으로만 쓴다. gtk2 memo `contentdrag` 는 U=1(초안의 U0 정정).
2. 키 행렬 순차 300/300, 할당 행렬 strict 0(회귀).
3. tomboy-ng 격리 빌드: `run_scrollbar_drag.sh`(선택 없음, 가로 스크롤 불변; qt5 결과 = 기준), `run_scrollbar_drag_trace.sh`(`KMemo.MouseDown`
   없음), 이전 스크립트 digest 불변.
4. 사용자 실기: KMemo 본문 클릭/드래그 선택(스크롤 전후)·더블클릭·휠·스크롤바 클릭 후 포커스; IDE 편집기·OI·TreeView 스크롤바 드래그;
   디자이너 클릭 선택·드래그 이동·러버밴드; 그룹박스 안 TSpeedButton/TLabel 클릭; 스크롤한 KMemo 의 팝업 메뉴 위치; 스크롤된 폼(메뉴바 있는
   폼)의 클릭 좌표; 노트북 탭 클릭; HiDPI 환경이 있으면 클릭 좌표.

   - **입력 계약**(codex 4차): 게이트는 `CONTROLS` 17종 × gtk4/qt5/gtk2(gtk2 는 synedit 제외) 로그가 모두 있고 `DONE`+`PROCEXIT 0`
     이어야 통과(qt5 는 `multibtn` 에서 멈춘 경우만 허용); 진단 로그(`*_gdb.log`)는 무시; 예외는 `GATE_SKIP` = treeview(H)·formscroll(J),
     memo/listbox/checklist chrome 행(N, L), memo contentdrag release(I), listview client 좌표(B''). chrome 행은 **스크롤이 실제로 일어났는지**(vpos/hpos
     변화)도 요구하므로 chrome 이벤트를 GTK 보다 먼저 삼키는 잘못된 구현은 통과하지 못한다. client/contentdrag 행은 press 1회·
     motion ≥1·release 1회(가장 깊은 컨트롤), 폼/조상 이벤트 0(F), press = 첫 motion(±1 x·y), Move x/y 범위, 드리프트 불변.

### 7.1 커밋별 합격 기준 (codex 3차 #8)
- Phase 1(A) 뒤: `--gate` 실패가 **좌표 계열만** 남아야 한다(chrome 배달·selection·폼/자식 관련 0; 남는 항목 = 스크롤 컨테이너 Move 범위·
  드리프트·그룹박스/폼 press-motion 불일치·F).
- Phase 2(C·D·E·G) 뒤: `--gate` 에서 F 항목(`ancestor got child events` / `form got events of a child`)만 남음(F 미채택 시 예외로 등록).
  노트북 탭 좌표는 판정하지 않음.
- Phase 3(F) 뒤: 0.

## 8. 단계 (각 단계 = rollback 커밋, 행렬 게이트)

- Phase 0: 하네스 보강(§7-1)·기준선 커밋(`out/` 3 위젯셋, README).
- Phase 1: A(+래치, 폼 포함) → 게이트 1·3.
- Phase 2: C·D·E(·G) 를 **한 커밋으로**(뷰포트 원점 + GtkEventMouse 의 OffsetMousePos + 휠 경로는 서로 맞물림) → 게이트 1(좌표 행), 2, 실기 4.
- Phase 3(선택): F, B. H 는 별건.
- 문서·deb `-8`.

## 9. codex 교차검토 판정표 (gpt-6-astra)

1차(`codex_mouse/review1.md`, 계획 v1 대상):

| # | 주장 | 대조 | 처리 |
|---|---|---|---|
| 1 | §1.4 틀림: `get_child` 는 자동 뷰포트를 돌려줌 | `gtkscrolledwindow.c:4270-4282/:4333` 일치 | **채택**: §1.4 정정 |
| 2 | `gtk_widget_pick(DEFAULT)` 는 NULL 가능, non-targetable/insensitive 는 건너뜀; GTK 대상 결정도 DEFAULT | `gtkwidget.c:10020-10132`, `gtkmain.c:1407` 일치 | **채택**: §1.5, nil 처리 |
| 3 | 스크롤바 계층 GtkScrollbar→GtkRange→gizmo, 헬퍼는 방향 구분 없음 | 일치 | 참고 |
| 4 | release 없는 press / press 없는 release 가능(unmap, sensitivity, modal grab) | 소스 위치 확인 | **채택**: 버튼 마스크 래치, 새 시퀀스에서 재분류 |
| 5 | WidgetX/Y 는 toplevel/no-native 분기에서 미초기화; 거르기는 grab_focus·클릭 카운트보다 앞이어야; toplevel 은 (x-SurfOff) | `:1572-1666` 일치 | **채택**: §6.1 공통부 |
| 6 | Boolean 래치의 다중 버튼 결함 | 논리 확인 | **채택**: 버튼 마스크 |
| 7 | 모든 조상이 각자 거르는지·dedup 이 "남은 조상"에게 주는지 | 지연 큐 로직 확인(`:1415-1485`) | **채택**: 조상 각자 pick, 아무도 큐에 넣지 않음을 명시 + 폼/자식 로그 게이트 |
| 8 | 뷰포트 원점이 맞음(RTL/왼쪽 스크롤바/CSS border 는 GTK 배치가 반영); qt5 도 viewport | `gtkscrolledwindow.c:3115`, `qtwidgets.pas:17851/18249` 일치 | 참고(설계 지지) |
| 9 | D 는 Memo/ListBox(1,1)·노트북·폼에도 영향; 폼은 CustomControl 을 상속하지 않아 override 누락 → 스크롤된 폼 회귀; 입력은 비가상 getClientOffset, 출력은 가상 GetClientAreaOffset | `:5046`, `:5055`, `:8296`, `:14796`, 로그 일치 | **채택**: OffsetMousePos → GetClientAreaOffset(가상) |
| 10 | ListView central 에 헤더 포함 → "헤더 아래 (0,0)" 은 안 됨 | qt5 y=170 vs gtk4 200 로그 일치 | **채택**: B' 로 기록(범위 밖) |
| 11 | ContextPopup/DragManager/힌트 위치는 ClientToScreen 소비자라 함께 바뀜 | `control.inc:2479/4554`, `treeview.inc:4631` | **채택**: §6.2-6 |
| 12 | F: fresh pick 은 부모에서 시작한 드래그의 motion 을 버림; 소유 판정은 `Gtk4WidgetFromGtkWidget` 재사용 | `gtk4winapi.inc:4995`, `:4801` 일치 | **채택**: §6.3 v2(시퀀스 분류) |
| 13 | 게이트: c2sdrift=0 은 보편 오라클 아님(그룹박스 (3,23), 노트북 (2,29)); qt5 listbox hthumb 은 스크롤바 없음; qt5 는 캡션 이벤트를 배달; 분석기가 폼/자식·개수·좌표를 안 봄; 버튼1·단일 순서만 | 로그 확인 | **채택**: §5, §7 v2, 하네스/분석기 보강 |
| 14 | HiDPI: 이벤트 좌표는 GDK 가 이미 scale 로 나눔 | `gdkdevicemanager-xi2.c:1496` | 참고, 실기 항목 |

## 10. 사용자 결정 필요

1. 범위: **A+C+D+E+G(권장)** / A 만 / 추가로 F(자식 위 motion 이 조상에도 배달) / B(ListView 헤더 press 제외).
2. 별건으로 올릴지: H(힌트 창이 클릭을 삼킴 — TTreeView 툴팁), B'/B''(ListView 헤더·노트북 탭 아래를 원점으로), I(TMemo 밖 release 유실),
   J(폼 AutoScroll 미구현), L(ListBox GetScrollBarVisible), M(TMemo/TListBox 의 GetScrollPos 가 스크롤을 반영하지 않음),
   N(overlay 스크롤바 위 press 의 GTK 대상 — 실기 확인 항목).
3. deb `-8` 시점.

## 11. 부록 — 도구

- `lazarus/example_gtk4_mousematrix_validation/`: `mousematrix.lpr`(xdotool 자체 구동), `build.sh gtk4|qt5|gtk2|gtk4sys`, `run.sh <ws> <control>`,
  `runall.sh`, `analyze.py [control...]`(`!!` gtk4≠qt5, `~` qt5≠gtk2). 기준선 `out_run1/`(1차), `out/`(최종 하네스 2차).
- 사용자 키트: `test_entry_return/run_scrollbar_drag.sh`, `run_scrollbar_drag_trace.sh`, `scrollbar_drag.gdb`.

2차(`codex_mouse/review2.md`, 계획 v2 대상): 1차 판정표 14행 중 4·6·9·13 을 반박, 나머지 확인.

| # | 주장 | 대조 | 처리 |
|---|---|---|---|
| 15 | 마스크 의미: press 는 누르는 버튼 제외, release 는 놓는 버튼 포함; GTK 는 컨트롤러 전에 grab; X11 은 버튼 1–3 만 비트; 터치/합성 이벤트는 마스크 없음 | `gdkdevice-xi2.c:636-660`, `gdkdevicemanager-xi2.c:1690`, `gtkmain.c:1476` 확인 | **채택**: §6.1 v3(마스크 규칙 명시, `FHeldButtons` 병행, 사이드 버튼·터치 한계 기록) |
| 16 | 숨김/unmap 뒤 release 유실 → 다음 press 까지 hover 억제 | 논리 인정 | **채택**: 버튼 없는 LEAVE 에서 해제 |
| 17 | `GDK_BUTTON1_MASK = 8` 은 집합 원소 | `lazgdk4.pas:2510` | **채택**: 집합 연산 |
| 18 | 폼: `GetClientAreaOffset` 는 높이 overhead(위+아래)라 위치 inset 이 아님; `:1643` 은 CSD 제목 높이가 아니라 surface transform | `:14720-14732`, `gtkwindow.c:4600-4606` 확인; 실측 폼 wsoff=0, press=motion | **채택**: v2 의 GetClientAreaOffset 전환 철회, 폼 불변 |
| 19 | 노트북: 탭 press y=9, 탭 높이 37 → -28(−20 아님); 페이지 영역은 TGtk4Page 가 받아 영향 없음; 왼쪽 탭은 미처리 | 로그·`:8305-8315` 확인 | **채택**: 노트북은 손대지 않고 B'' 로 기록 |
| 20 | 뷰포트 부재/미할당은 문제 없음(동기 생성, translate 는 할당 무관) | `:13787`, `:13979`, `gtkscrolledwindow.c:4277` | 참고 |
| 21 | 휠을 `GetClientOriginWidget` 로만 바꾸면 노트북/폼과 불일치 | 맞음 | **채택**: 휠도 press 와 같은 경로 |
| 22 | 게이트: qt5 미완료 로그가 성공처럼 보임; 좌표·조상 미비교; formscroll 은 자기참조; `sel` 이 release 뒤 항상 False; contentdrag 의 D1/U1 요구가 I/F 와 충돌; gtk2 memo U 는 1; runall 이 실패를 안 전함 | 로그 확인(`qt5_custom.log:27-28`, `gtk2_memo.log:24`) | **채택**: `analyze.py --gate`(완료·chrome·좌표·범위 검사, 예외 명시), `SelEver`, 문구 정정 |

3차(`codex_mouse/review3.md`, 계획 v3 대상): 17·19·20·21 확인, 15 부분, 16·18·22 반박.

| # | 주장 | 대조 | 처리 |
|---|---|---|---|
| 23 | LEAVE 는 legacy 컨트롤러에 오지 않음(crossing 은 일반 전파 제외, `handle_crossing` 미구현) → v3 의 복구 안 무효 | `gtkmain.c:1676-1678`, `gtkeventcontrollerlegacy.c:76`, `gtkeventcontroller.c:107/191` 확인 | **채택**: 버튼 없는 motion 으로 복구; 콜백의 ENTER/LEAVE 분기가 죽은 코드임을 기록 |
| 24 | `formmenu` 의 메뉴가 leaf 라 GTK 가 거부(경고), offset 0 은 그 결과; 폼 offset 은 코드로 보장되지 않음 | 로그의 Gtk-WARNING, `gtkpopovermenubar.c:424-430`; 서브메뉴로 재측정 → press 232/motion 208/wsoff 24 | **채택**: §3.3/§4-K, §6.2-2 |
| 25 | `nobar`: 메타데이터 없음을 "막대 없음"으로 취급; listbox 는 정책 NEVER 인데 범위 양수 | `:9970` 확인 | **채택**: 가시성 필드(`GetScrollBarVisible`) 우선, 없으면 판정; listbox hthumb 예외(L) |
| 26 | 게이트가 배달이 전부 사라져도 통과함(양성 검사 없음) | 맞음 | **채택**: client/contentdrag 의 press·release 양성 검사(가장 깊은 컨트롤) |
| 27 | 폼 motion·자식·클릭·드리프트·selection 미검사; x 범위 미검사 | 맞음 | **채택**: 전부 게이트에 추가 |
| 28 | ±12px 는 그룹박스의 불완전 수정도 통과 | 맞음 | **채택**: 같은 위젯의 press y = 첫 motion y(±1) 검사 추가 |
| 29 | 완료 검사가 gtk4 만·formscroll 전면 예외·존재하지 않는 dir 통과 | 맞음 | **채택**: 세 위젯셋 완료 검사(qt5 는 multibtn 뒤 중단만 허용), dir 없으면 실패, formscroll 은 J 만 예외 |
| 30 | Phase 1 뒤 게이트 1 은 좌표 결함으로 실패; §6.2 에 철회한 문구 잔존; 노트북 음수 좌표 요구 모순; runall 에 폼 없음·실패 미전파 | 맞음 | **채택**: §7.1 커밋별 기준, 문구 정정, runall 수정 |

4차(`codex_mouse/review4.md`, 계획 v4 대상):

| # | 주장 | 대조 | 처리 |
|---|---|---|---|
| 31 | 빈 마스크 motion 이 grab 종료의 증거가 아님(GTK 가 포인터 상태를 질의해 합성한 motion 이 pending release 보다 먼저 올 수 있음) → 래치를 지우면 release 누출 | `gdksurface.c:2470`, `gdkdevice-xi2.c:235` 확인 | **채택**: 래치는 버튼 있는 이벤트에만 작용, 빈 마스크 motion 은 hover 배달만(래치 유지) |
| 32 | K 의 12px 는 오독: gtk4 영역점이 (320,208) 이었고 press 232 = +24, motion/ClientToScreen 은 일치 | 로그 확인 | **채택**: K 를 "D 의 폼 사례" 로 정정, §10 에서 제거 |
| 33 | selection 게이트가 이전 영역의 선택을 오판 | 맞음 | **채택**: 영역 전후 delta 로 판정 |
| 34 | chrome 이벤트를 GTK 보다 먼저 삼켜도 통과 | 맞음 | **채택**: chrome 행에 스크롤 진행(vpos/hpos 변화) 요구 |
| 35 | 양성 검사가 개수·motion·폼을 안 봄 | 맞음 | **채택**: press 1·motion ≥1·release 1, 폼 이벤트 0 |
| 36 | ±1 검사가 x 일치 조건부·60px 이상 무시 | 맞음 | **채택**: x·y 모두 ±1, motion 없으면 실패 |
| 37 | 완료 검사: 기대 집합 없음, PROCEXIT 무시, 진단 로그 포함, formscroll 전면 예외 | 맞음 | **채택**: 17 컨트롤 × 위젯셋 기대 집합, PROCEXIT 0, 정규 로그만, GATE_SKIP 명시 |
| 38 | treeview(H) 행이 Phase 2 기준을 항상 깨뜨림; 잔존 문구 | 맞음 | **채택**: treeview 는 GATE_SKIP(H), treeviewnohint 로 판정; 문구 정정 |

## 12. Phase 1 상세 설계 — A: chrome 제외 + 버튼 시퀀스 래치 (2026-09-12, 코딩 전; codex 검토 대상)

사용자 지시(2026-09-12): "계획의 모든 작업을 연속으로" → Phase 0(5636fbf) → 1(A) → 2(C·D·E·G) → 3(F, B) → 문서/deb -8. H 는 별건.

### 12.1 변경 (모두 `gtk4widgets.pas`)

1. `TGtk4Widget` private 필드 2개(`FLastMotionValid :112` 옆):
```pascal
    FChromeSeq: Boolean;                  { current button sequence began on native chrome (scrollbar): not for the LCL }
    FHeldButtons: set of 0..31;           { buttons this controller has seen pressed and not yet released }
```
2. 단위 헬퍼(`Gtk4LegacyEventCB` 앞):
```pascal
const
  GTK4_BUTTON_MASKS: TGdkModifierType = [GDK_BUTTON1_MASK, GDK_BUTTON2_MASK, GDK_BUTTON3_MASK, GDK_BUTTON4_MASK, GDK_BUTTON5_MASK];

{ modifier-state element of a button number (0 = none: X11 only maps buttons 1..5) }
function Gtk4ButtonMaskOf(AButton: guint): TGdkModifierType;
begin
  case AButton of
    1: Result := [GDK_BUTTON1_MASK]; 2: Result := [GDK_BUTTON2_MASK]; 3: Result := [GDK_BUTTON3_MASK];
    4: Result := [GDK_BUTTON4_MASK]; 5: Result := [GDK_BUTTON5_MASK];
  else Result := [];
  end;
end;

{ True when the GTK event target W (a gtk_widget_pick result) lies inside a GtkScrollbar
  that is a descendant of AStop (the widget carrying our controller) — i.e. native chrome
  the LCL control must not see as client mouse input. Walks W -> parents up to AStop. }
function Gtk4IsChromeTarget(W, AStop: PGtkWidget): Boolean;
begin
  Result := False;
  while W <> nil do
  begin
    if Gtk4IsVScrollbar(PGObject(W)) then Exit(True);   { GtkScrollbar (any orientation) }
    if W = AStop then Exit;
    W := gtk_widget_get_parent(W);
  end;
end;
```
3. `Gtk4LegacyEventCB`: `AWidget := ...` (`:1563`) 바로 뒤, `case evTypeNative` **앞**에 chrome 검사 블록(모든 부작용 — TButtonControl 검사,
   grab_focus, 클릭 카운트, 지연 큐 — 보다 먼저):
```pascal
  { ---- native chrome (scrollbars) is not client input: decide before any side effect ---- }
  if evTypeNative in [GDK4_BUTTON_PRESS, GDK4_BUTTON_RELEASE, GDK4_MOTION_NOTIFY] then
  begin
    { pointer position in AWidget coordinates: translate succeeded, or AWidget is the native }
    HavePos := False;
    gdk4_event_get_position(event, x, y);
    NativeW := gtk4_widget_get_native(AWidget);
    if NativeW <> nil then
    begin
      gtk4_native_get_surface_transform(NativeW, @SurfOffX, @SurfOffY);
      if NativeW = AWidget then
      begin
        PX := x - SurfOffX; PY := y - SurfOffY; HavePos := True;
      end
      else
        HavePos := gtk4_widget_translate_coordinates(NativeW, AWidget, x - SurfOffX, y - SurfOffY, @PX, @PY);
    end;
    { GDK button masks are the state BEFORE the event: a press does not include the pressed
      button, a release still includes the released one (X11 XI2 pre-event state). }
    BtnState := gdk4_event_get_modifier_state(event) * GTK4_BUTTON_MASKS;
    case evTypeNative of
      GDK4_BUTTON_PRESS:
      begin
        Btn := gdk4_button_event_get_button(event);
        if (BtnState = []) or (ACtl.FHeldButtons = []) then
        begin
          { first press of a button sequence: classify it once; GTK keeps the implicit grab
            (and hence the event target) for the whole sequence, so later presses of other
            buttons keep this classification }
          ACtl.FHeldButtons := [];
          ACtl.FChromeSeq := HavePos and
            Gtk4IsChromeTarget(gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT), AWidget);
        end;
        if Btn <= 31 then Include(ACtl.FHeldButtons, Btn);
        if ACtl.FChromeSeq then
        begin
          { GTK handles the scrollbar; nothing queued, no focus. Invalidate the double-click
            history so the next client press starts a fresh count (a rejected press must not
            leave an older client press as the "previous click" — codex Phase-1 review #1). }
          Gtk4LastClickTime := 0;
          Gtk4ClickCount := 0;
          exit;
        end;
      end;
      GDK4_BUTTON_RELEASE:
      begin
        Btn := gdk4_button_event_get_button(event);
        Latched := ACtl.FChromeSeq;
        if Btn <= 31 then Exclude(ACtl.FHeldButtons, Btn);
        if BtnState - Gtk4ButtonMaskOf(Btn) = [] then
        begin
          ACtl.FChromeSeq := False;      { last button of the sequence released }
          ACtl.FHeldButtons := [];
        end;
        if Latched then exit;
      end;
      GDK4_MOTION_NOTIFY:
      begin
        { a chrome sequence with buttons held: still the scrollbar's implicit grab. A motion
          without buttons is delivered as hover even while latched (GTK may synthesize such a
          motion before a pending release; clearing the latch here would leak that release). }
        if ACtl.FChromeSeq and (BtnState <> []) then exit;
        if (BtnState = []) and HavePos and
           Gtk4IsChromeTarget(gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT), AWidget) then exit;
      end;
    end;
  end;
```
   변수 추가: `PX, PY: double; HavePos, Latched: Boolean; BtnState: TGdkModifierType; Btn: guint;`.
   기존 분기의 좌표 계산(`:1636-1666`, `:1704-1722`)은 **그대로** 둔다(중복 translate 1회는 무해; 동작 불변 원칙).
4. 나머지(ENTER/LEAVE 분기, 지연 큐, dedup)는 변경 없음.

### 12.2 성질과 근거

- 모든 조상 컨트롤러(폼·컨테이너·컨트롤)가 각자 자기 `AWidget` 좌표로 pick → 같은 슬라이더 자손 → 각자 래치. 아무도 큐에 넣지 않으므로
  dedup 이 조상에게 배달할 일이 없다(§9-7).
- 폼(`TGtk4Window`): `NativeW = AWidget` 분기로 `(x-SurfOffX, y-SurfOffY)` 를 pick 에 준다(§9-5) — 자식의 스크롤바뿐 아니라 (있다면) 폼
  스크롤바도 제외.
- `gtk4_widget_pick` 이 NULL 이면 `Gtk4IsChromeTarget` 은 False → 종전대로 배달(보수적).
- 마스크 규칙·다중 버튼·잃어버린 release·합성 motion: §6.1 v3/v5 그대로(§9-15, 31). 사이드 버튼(8/9)·터치: 한계 기록.
- 디자인 모드: chrome press 는 디자이너에게도 가지 않음(qt5 와 같음, 실기 확인).
- **한계(codex Phase-1 #2)**: 드래그 중 눌린 컨트롤이 unmap 되어 GTK 가 grab 을 지우고 다시 pick 한 뒤, 버튼을 쥔 채 다른 컨트롤의
  스크롤바에서 두 번째 버튼을 누르면 폼(held 집합이 남음)은 클라이언트 시퀀스로 보고 큐에 넣고 자식은 거부 → dedup 이 폼에 배달할 수
  있다. GTK 대상을 알 수 없어 완전한 해결은 없고, 발생 조건(드래그 중 unmap + 두 번째 버튼)이 드물어 기록으로 남긴다.
- `Gtk4IsVScrollbar` 는 `gtk4procs.pas:523-527`(`gtk_scrollbar_get_type` 검사, 방향 무관) 재사용.

### 12.3 게이트 (§7.1 Phase 1)
- `./cbuild inc` 에러 0 → 세 하네스(마우스·키·할당) gtk4 재링크 → `runall.sh gtk4` → `analyze.py --gate`: chrome 행 실패 0(`chrome events
  delivered`, `selection changed`, `did not scroll` 없음); 남는 실패는 좌표 계열(Phase 2)과 F 뿐.
- 키 행렬 순차 300/300, 할당 행렬 strict 0.
- tomboy-ng 격리 빌드: `run_scrollbar_drag.sh`(2/3-after-drag 선택 없음, 가로 스크롤 불변) — qt5 바이너리 결과와 대조; `run_scrollbar_drag_trace.sh`
  (`KMemo.MouseDown` 없음); 이전 스크립트(`run_scroll_blank.sh`, 검색) digest 불변.

### 12.4 codex Phase-1 판정 (`codex_mouse/review5.md`)

| # | 주장 | 대조 | 처리 |
|---|---|---|---|
| 39 | 거부된 chrome press 가 더블클릭 전역(`Gtk4LastClickTime/ClickCount`)을 갱신하지 않아 다음 클라이언트 클릭이 더블클릭이 될 수 있음 | `:1600-1620` 로직 확인 | **채택**: 거부 시 전역을 0 으로 무효화 |
| 40 | grab 취소(unmap) 뒤 두 번째 버튼 press 에서 폼/자식 래치 불일치 → 폼이 배달받음 | `gtkwindow.c:6489`, `gtkmain.c:1405`, dedup `:1484` | **한계로 기록**(§12.2) |

| 41 | (하네스 판정, codex 아님) Phase-1 뒤 chrome 행에 `target D0M1U0` 이 남음 — release 뒤 GTK 가 합성한 **버튼 없는** motion 1회가 (그때 포인터가 있는) 클라이언트 위치로 배달됨 | `out_p1/gtk4_custom.log` vthumb: release 뒤 `Move x=300 y=1088 btn=False` 1회, press/release 0, 선택 없음; qt5 는 0회 | **게이트 v6 로 수용**: chrome 행은 press/release/click 0 + 버튼 든 motion 0 + 수신자별 버튼 없는 motion ≤1(§7 입력 계약의 hover 배달과 일치; §6.1 v5 가 의도한 동작). 좌표가 콘텐츠 좌표(1088)인 것은 C, 폼에도 가는 것은 F — Phase 2/3 |

### 12.5 Phase 1 결과 (2026-09-12)

코드는 §12.1 그대로(`./cbuild inc` 에러 0). 게이트:

| 게이트 | 결과 |
|---|---|
| 마우스 행렬 gtk4 `runall.sh` → `analyze.py --gate` (v6, `out_p1/`) | P0 68 → P1 48 실패. 사라진 것: `chrome events delivered` 20, `selection changed by chrome drag` 7. 남은 것: F 24(폼 21 + 조상 3), E 14(drift), C 7(Move 범위), D 2(press/motion 24px), gtk4-vs-qt5 press 1 — 전부 §7.1 Phase 1 이 허용한 좌표 계열·F |
| chrome 행 스크롤 진행 | custom/scrollbox/listview/synedit/treeviewnohint 의 vthumb·vtrough·hthumb 모두 위치 변화(`did not scroll` 0), `multibtn` D0M0U0 |
| 게이트 v6 자체 검증 | P0 로그(`out_p0/`)에 v6 적용 → chrome 20·selection 7 실패가 그대로 남음(게이트가 공허하지 않음) |
| 키 행렬 gtk4 (`example_gtk4_keymatrix_validation`, 순차) | 300/300 unchanged, 0 changed(병렬 실행 중 1차 비교의 12행 변화는 부하 잡음 — 단독 재실행에서 0) |
| 할당 행렬 `rungate.sh _P1` | strict exit 0, `compare.py out_fixed_H2 out_fixed_P1` 차이 0 |
| tomboy-ng 격리 빌드 `run_scrollbar_drag.sh` (gtk4 Phase-1 vs qt5) | `2-after-drag`/`3-after-drag2`: 선택 강조 없음, 가로 스크롤바 위치 불변, 세로 위치 이동 — qt5 와 같은 상태 |
| `run_scrollbar_drag_trace.sh` (gdb dprintf KMemo.MouseDown/Move/Up) | 670a720 바이너리(양성 대조): MouseMove 7·MouseDown 1·MouseUp 1 (y 최대 12370 = 콘텐츠 좌표). Phase-1 바이너리: 프로브 3개 설치(`Dprintf 1..3`), 발화 0 |
| `run_scroll_blank.sh` 10 digest | H2 기준선과 10/10 동일 |
| `run.sh` 검색(`SEARCH_TERM=ubi`, `synth_long_only.note`) | 핸들러 호출 목록 동일, digest 5 중 4 동일; `2-typed` 만 다르고 차이는 x=37 의 1×19px 세로선(캐럿 깜박임) |

## 13. Phase 2 (C·D·E·G) — 본문 없음

이 절의 원문은 저장소에 커밋된 적이 없다. `ba98e2e` 가 이 문서를 §14 만 남기고 바꾸어 §0–§12 도 함께 사라졌고, 2026-12-30 에 §0–§12 를 `ba78585` 에서 되살렸다.
Phase 2 에서 한 일은 `ba98e2e` 의 커밋 메시지와 `HISTORY_LCL_GTK4_DEV.md` §11 에 있다. 요지:

- 클라이언트 좌표의 원점을 중앙 위젯에서 가장 가까운 GtkViewport 로 바꿨다(`GetClientOriginWidget`). 스크롤한 만큼 어긋나지 않는다.
- `GtkEventMouse` 도 이동과 같이 `OffsetMousePos` 를 적용한다.
- 휠(`Gtk4ScrollCB`)의 좌표를 `FWidget` 기준으로 바꾼 뒤 같은 변환을 한다.

## 14. Phase 3 상세 설계 — F: 입력 소유 판정, B: ListView 헤더 (2026-09-12, 코딩 전; codex 7차 반영 v2)

Phase 2 = ba98e2e. 둘 다 `Gtk4LegacyEventCB` 의 Phase-1 블록(§12.1-3) 안에서 끝난다.

### 14.1 F — 자손 컨트롤의 입력은 그 컨트롤만 받는다 (v2)

현상(`out_p2`): 자식 위 press/drag 의 motion 이 폼(21행)·스크롤박스/페이지컨트롤(3행)에도 배달된다. 추가 실측(하네스 `button`, 2026-09-12): 런타임
TButton 클릭에서 gtk4 는 **폼이 D1/U1** 을 받고 버튼은 0(`:1691` 의 TButtonControl exit → 조상만 큐잉 → dedup 이 조상에 배달), qt5/gtk2 는 버튼 D1/U1·폼 0.
즉 버튼 이벤트도 "가장 깊은 **큐잉된**" 컨트롤이지 소유자가 아니다(codex 7차 #3).

1. 소유 판정 = 시퀀스 단위, press·release·motion **모두**에 적용(v1 의 "motion 만" 철회 — 버튼/motion 스트림의 수신자가 어긋나면 안 됨):
   `TGtk4Widget` private 필드 `FSeqOtherOwner: Boolean;`(기본 False = 배달, 보수적). 헬퍼:
```pascal
{ True when the GTK target W belongs to an LCL control other than ACtl (a descendant
  control's widget tree): Gtk4WidgetFromGtkWidget (gtk4int.pas:233) = direct 'lclwidget'
  tag or the nearest tagged ancestor, validated against the live registry. nil target or
  no owner -> False (deliver). Note: an untagged subtree parented under a form (popup
  menu popover, gtk4wsmenus.pp:1083) resolves to the form - transient GTK popups are
  not distinguished (same as today). }
function Gtk4TargetOwnedByOther(ACtl: TGtk4Widget; W: PGtkWidget): Boolean;
var
  Owner: TGtk4Widget;
begin
  Result := False;
  if W = nil then Exit;
  Owner := Gtk4WidgetFromGtkWidget(W);
  Result := (Owner <> nil) and (Owner <> ACtl);
end;
```
2. Phase-1 블록 변경(pick 은 `PickW` 에 한 번):
   - PRESS 첫 press 분류: `ACtl.FChromeSeq := ...; ACtl.FSeqOtherOwner := HavePos and Gtk4TargetOwnedByOther(ACtl, PickW);`
     그리고 `if ACtl.FChromeSeq or ACtl.FSeqOtherOwner then exit`(더블클릭 전역 무효화는 chrome 일 때만 — 소유자가 다른 press 는 소유자 컨트롤러가 정상 처리하므로 전역은 그대로).
     → 조상은 큐잉하지 않는다. dedup(`ProcessGtk4DeferredMouseEvents`)은 안전망으로 그대로. `DoFocus` 도 소유자 항목만 남는다(종전: TButton 클릭이
     조상의 DoFocus 항목으로 LCL 포커스를 조상에 옮길 수 있었음).
   - RELEASE: `Latched := ACtl.FChromeSeq or ACtl.FSeqOtherOwner`; 마지막 버튼에서 둘 다 False; `if Latched then exit`.
   - MOTION:
```pascal
        Captured := (Gtk4CapturedWidget <> nil) and (Gtk4CapturedWidget = ACtl.GetContainerWidget);
        if BtnState <> [] then
        begin
          if ACtl.FChromeSeq then exit;
          if ACtl.FSeqOtherOwner and not Captured then exit;
        end
        else if HavePos then
        begin
          PickW := gtk4_widget_pick(AWidget, PX, PY, GTK_PICK_DEFAULT);
          if Gtk4IsChromeTarget(PickW, AWidget) then exit;
          if not Captured and Gtk4TargetOwnedByOther(ACtl, PickW) then exit;
        end;
```
     **캡처 우회**(codex 7차 #1): LCL `SetCaptureControl(부모)`(예: 디자이너 `designer.pp:2275` 의 `SetCaptureControl(ParentForm)`, 자식 MouseDown 에서 부모를
     캡처하는 사용자 코드)는 위젯셋이 `Gtk4CapturedWidget := GetContainerWidget`(`:3968`)로만 기록하고 라우팅하지 않으므로, 캡처 컨트롤의 컨트롤러는
     소유와 무관하게 motion 을 배달한다(오늘의 "누출"이 캡처를 구현하고 있던 부분을 보존). 자식(소유자)도 종전대로 받는다(win32 는 캡처 컨트롤만 받지만
     현재 상태 유지 — 축소 없음). press/release 는 캡처와 무관(시퀀스 시작·종료; 캡처 컨트롤이 release 를 못 받는 것은 종전과 같은 한계, 아래).
3. **디자인 모드**(codex 7차 #2): `csDesigning in ACtl.LCLObject.ComponentState` 이면 chrome 판정(스크롤바·헤더)을 하지 않는다 — 디자이너는 헤더/스크롤바 클릭으로
   컨트롤을 선택·이동해야 하고(`:1691` 의 TButtonControl 예외와 같은 이유), Phase 1 이 디자이너에서 스크롤바 클릭 선택을 막고 있던 것도 함께 복원.
   F 는 디자인 모드에도 적용(자식의 자기 메시지가 `Designer.IsDesignMsg` 로 가고, 폼은 캡처 우회로 motion 을 받는다).
4. 성질/한계
   - TGraphicControl·합성 위젯 내부·드래그가 컨트롤 밖으로 나가는 경우·부모에서 시작한 드래그: v1 과 같음(§6.3).
   - 런타임 TButtonControl: 버튼은 종전대로 press 를 받지 않고(`:1691`, OnClick 은 'clicked'), 조상도 이제 받지 않는다(qt5/gtk2 의 "폼 0" 과 일치;
     "버튼 D1" 은 gtk4 의 기존 한계로 기록 — 후보 P).
   - 캡처 컨트롤(부모)이 자식 press 의 release 를 받지 못하는 것은 종전과 같다(dedup 이 자식 항목을 택함; win32 는 캡처 컨트롤이 받음) — 후보 Q.
   - `button` 실측의 부수 발견: TButton 의 motion 좌표가 (283,195) 로 qt5/gtk2 (300,200) 와 (17,5) 어긋남 — `getClientOffset` 이 버튼 내부 라벨(중앙 위젯)을
     원점으로 삼기 때문. 이 요청 범위 밖(스크롤·chrome 무관), 후보 O 로 기록.

### 14.2 B — ListView 헤더(GtkColumnView header) 를 chrome 으로

현상(`out_p2` listview/header): gtk4 는 헤더 press 를 D1(100,8)·M5·U1·C1 로 배달, qt5 는 배달 없음(정렬은 sorter 시그널 → `CN_NOTIFY/LVN_COLUMNCLICK :10894`), gtk2 는 motion 만.
GTK 4.6.9 `gtkcolumnview.c:1279-1282`: 헤더 = `gtk_list_item_widget_new(NULL, "header", ROW)`, `gtk_widget_set_parent(self->header, self)` 가 listview(`:1317`)보다
먼저 → GtkColumnView 의 **첫 자식**(DnD 는 헤더 안에서 제목을 재배치, `:1139`, 첫 자식 불변). `Gtk4IsChromeTarget` 확장(바인딩 추가 없음, `g_type_name_from_instance` 는 `:2423` 과 같은 용법):
```pascal
    P := gtk_widget_get_parent(W);
    if (P <> nil) and (g_type_name_from_instance(PGTypeInstance(P)) = 'GtkColumnView') and
       (W = gtk4_widget_get_first_child(P)) then Exit(True);   { column header row }
```
   런타임에만(§14.1-3): 헤더 press/release/버튼 든 motion/hover 미배달; 정렬 클릭·열 폭 조절·헤더 DnD 는 GTK 가 처리(종전과 같음). B''(client 원점이 헤더 포함)는 범위 밖.

### 14.3 게이트 (§7.1 Phase 3)
- `analyze.py --gate` v7(+`button`): 기존 규칙 + `listview/header` chrome 규칙 + `button/client`: 폼 D0M0U0(대상 D 는 요구하지 않음, 후보 P) → **실패 0**.
- 키 행렬 300/300, 할당 행렬 strict 0 + P2 와 차이 0, tomboy-ng 4 시나리오 digest 불변.
- 실기(§7-4, 디자인 모드는 하네스가 못 봄): 디자이너에서 TScrollBox 스크롤바·TListView 헤더 클릭으로 선택, 컨트롤 드래그 이동·러버밴드·그래버 리사이즈, 스플리터 드래그,
  자식 MouseDown 에서 `SetCaptureControl(Parent)` 하는 코드(있다면), 그룹박스 안 TLabel 힌트, 런타임 ListView 열 정렬 클릭·열 폭 조절, TButton 클릭 뒤 포커스.

### 14.4 codex Phase-3 판정 (`codex_mouse/review7.md` v1 대상, `review8.md` v2 대상; gpt-6-astra, 모두 소스 대조)

| # | 주장 | 대조 | 처리 |
|---|---|---|---|
| 50 | (7차, must-fix) 자식 MouseDown 에서 `SetCaptureControl(부모)` 한 부모의 motion 을 F 가 끊는다; 디자이너도 `SetCaptureControl(ParentForm)`(`designer.pp:2275`); 위젯셋 캡처는 기록만(`:3968`), qt5 는 `grabMouse` | `controls.pp:3515-3555`, `designer.pp:2275`, `:3952-3990`(seat grab 은 surface 라우팅만; `gtkmain.c:1405` 대상은 implicit grab/pick) 확인 | **채택**: 캡처 컨트롤의 컨트롤러는 소유와 무관하게 motion 배달(§14.1-2) |
| 51 | (7차, must-fix) 헤더 chrome 이 디자인 모드에서 TListView 선택/드래그 시작을 막음(`:1649` 의 exit 가 `IsDesignMsg` 보다 앞) | `control.inc:2248` 확인; Phase 1 의 스크롤바 규칙도 같은 문제 | **채택**: 디자인 모드는 chrome 판정 제외(스크롤바 포함, §14.1-3) |
| 52 | (7차, should-fix) 런타임 TButtonControl 은 자기 press 를 큐잉하지 않아(`:1691`) 조상이 dedup 으로 press/release 를 받는데 F(v1)는 motion 만 끊어 스트림이 어긋남 | 하네스 `button` 실측: gtk4 폼 D1/U1, qt5/gtk2 폼 0 | **채택**: 소유 판정을 press/release 에도 적용(v2) |
| 53 | (7차, note) 태그 없는 팝오버(팝업 메뉴, `gtk4wsmenus.pp:1083`)는 조상 walk 로 폼이 소유자 | `gtk4int.pas:261` 확인 | 문구 정정(헬퍼 주석) |
| 54 | (8차, must-fix) v2 에서 조상이 큐잉하지 않으면 런타임 버튼 press 가 더블클릭 이력을 갱신하지 않음(버튼 자신은 `:1691` 에서 카운팅 전에 exit) → A 클릭·버튼 클릭·A 클릭(400ms 내)이 더블클릭 | `:1691` 이 `:1725` 카운팅보다 앞 확인 | **채택**: TButtonControl exit 에서 press 면 이력 무효화 |
| — | (자체 검증) 소유 오라클: `SetProp('lclwidget')`(`gtk4winapi.inc:5005-5013`)이 FWidget 과 컨테이너 **둘 다** 태깅 → 스크롤바/프레임 라벨 같은 비중앙 영역도 자기 wrapper 로 해석됨 | 확인 | v2 그대로 |

| 55 | (하네스 판정, codex 아님) Phase-3 뒤 `synedit/contentdrag` 에서 폼이 release 직전 **버튼 없는** motion 1회를 받음(`out_p3` 9372: `TMain Move x=680 y=220 btn=False`, 포인터는 이미 컨트롤 밖 폼 위) | 행 31/41 과 같은 GTK 합성 motion; 버튼 마스크가 비어 hover 경로 → fresh pick = 폼 자신 = 정당한 hover | **게이트 v7 로 수용**: client/contentdrag 행의 폼·조상은 버튼 0·버튼 든 motion 0·버튼 없는 motion ≤1 |

### 14.5 Phase 3 결과 (2026-09-12)

코드는 §14.1 v2 + §14.2 + 행 54(`./cbuild inc` 에러 0).

| 게이트 | 결과 |
|---|---|
| 마우스 행렬 gtk4(`button` 포함 18 컨트롤) → `analyze.py --gate` v7(`out_p3/`) | **0 실패**. 같은 v7 규칙으로 P0 80 → P1 52 → P2 28 → P3 0(P0–P2 는 `button` 로그가 없어 4건씩 포함) |
| 확인 행 | `button/client`: 폼 D0M0U0(P2: 폼 D1M4U1), 대상 D0(P); `listview/header`: D0·버튼 든 M0·U0(P2: D1M5U1); scrollbox/pagecontrol client 의 조상 이벤트 0; 21개 폼 motion 행 0 |
| 키 행렬 gtk4 순차(단독) | 300/300 unchanged vs Phase 2 |
| 할당 행렬 `rungate.sh _P3` | strict exit 0, `compare.py out_fixed_P2 out_fixed_P3` 0 differing rows |
| tomboy-ng 격리 빌드(Phase 3) | drag 2/3-after-drag 5b49f5d9/f2f39683(불변), trace 프로브 3·발화 0, scroll_blank 10/10, 검색 5/5 + 핸들러 동일 |
| 실기 대기 | §14.3 의 디자인 모드 항목(하네스 범위 밖) |
