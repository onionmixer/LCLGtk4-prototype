# 끝난 TODO 항목의 기록

`TODO.md` 에서 2026-12-30 에 옮겼다. **적힌 그날의 기록이다.** G 와 J 의 작업은 모두 끝났고 커밋됐다: G1–G7 은 `39c35ac`, J 는 `39c35ac`·`8f1ae3c`·`b0ecb14`·`602b9b8`·`ebfc2ca`·`b118153`·`6adf60e`·`7d6c8a7`·`92896c6`.
절 이름은 옮기기 전 그대로라 다른 문서의 "`TODO.md` G2", "I-P" 같은 말은 여기서 찾으면 된다. 열린 항목은 `TODO.md` 에 있다.

먼저 알아 둘 정정: J 의 N-283 줄에 적힌 "Return·Escape 가 기본·취소 단추를 누른다"는 qt5 와 달라서 그 뒤에 없앴다(동작 표 H1, `602b9b8`).

---

## 이 포트에서 결정된 비작업 항목

- 일반 문자 키에 대한 `OnKeyDown` 미전달(키 컨트롤러의 IM 컨텍스트가 press를 소비 → `key-pressed` 미발생,
  문자는 IM commit으로만 전달): 사용자 결정으로 **작업하지 않음**(2026-09-02). `OnKeyPress`/`OnUTF8KeyPress`는 정상.


---

---

## G. [GTK4] 키 전달 2차 범위 (2026-09-11, 계획서 `PLAN_GTK4_KEY_PREDISPATCH.md` §3-B/§3-C/§4 D3–D4, §10)

TEdit Return 수정(§15) 과정에서 실측된 같은 계열 결함. **2026-12-26 사용자 지시로 G1–G7 을 고쳤다**(미커밋; `PLAN_GTK4_PARITY_FIXES.md` §5
"결정 대기 항목", 남은 것은 그 절의 N-222–N-234). 아래는 고치기 전의 기록이다.
- **G1** 리스트류(TListBox/TCheckListBox/TListView) space, 드롭다운 콤보 Return/space: 행 위젯·토글버튼이 먼저 소비 → 컨테이너에
  CAPTURE pre-dispatch(§6.1).
- **G2** 비텍스트 위젯의 IM 컨텍스트가 문자/space press 를 삼킴 → 모든 비텍스트 위젯 문자 OnKeyDown 부재, **TCheckBox/
  TRadioButton space 토글 불능**, 버튼 space 클릭 불능(§6.3; TCustomControl 한글 회귀 검증 필수).
- **G3** `IsArrowKey`/Tab 정책: TTrackBar 화살표 불능, 버튼류 화살표 내비게이션 부재, Tab OnKeyDown 부재(§6.4).
- **G4** TMemo.OnChange 가 키 입력에 발화하지 않음(D3). **G5** 콤보 Up/Down 항목 이동 불능, 드롭다운 space 후 키 갇힘(D4).
- **G6** Ctrl+문자 KeyPress 가 #1..#26 이 아니라 문자(#97)(C4; gtk2/qt5 는 제어문자).
- **G7** TSpinEdit: PageUp/PageDown·포커스 아웃 시 GTK 가 텍스트를 다시 쓰면 insert-text 훅이 타이핑으로 오인해 OnKeyPress 발생
  (§12.4 ②); Phase 3 에서 스핀 pre-dispatch 와 함께 처리.

## H. [GTK4] 강제 FCentralWidget 할당 — 범위 밖 잔여 (2026-09-11, 계획서 `PLAN_GTK4_SCROLLFIXED_ALLOCATION.md` §5-C, §10)

수정(7289a76)은 `wtScrollingWin` 위젯만 다룬다. 하네스로 드러났지만 스크롤과 무관해 남긴 것(사용자 결정):
- **H1** 비스크롤 클래스의 강제 할당 불일치: `TGtk4StaticText`(GtkLabel 이 프레임 border 만큼 2px 과대), `TGtk4ProgressBar`
  (`InitializeWidget` 의 `set_size_request` 가 남아 줄일 때 GTK 정답과 어긋남), `TGtk4StatusBar`(GTK 정답 높이 0 — 강제 할당이
  오히려 표시를 유지하는 듯, 건드리지 말 것), `TGtk4SplitterSide`(위젯셋 SetBounds 직접 호출 시만).
- **H2 — 해결(670a720, 2026-09-11 밤, 계획서 §14–15)** `LCLGtkFixedSnapshot` 의 cairo 노드를 뷰포트 가시 영역으로 한정 + adjustment 변경 시 재snapshot.
  (아래는 착수 전 기록) 실측(2026-09-11 저녁,
  하네스 `perf`/`perfstale` 모드, `out_perf/`): GL 렌더러(GTK 4.6 기본)에서 1400×12000 콘텐츠는 스크롤 1단계당 CPU 14→132ms,
  wall 17→119ms, RSS +130MB(cairo 렌더러는 5→8ms). **콘텐츠 높이가 cairo 이미지 표면 한계 32767px 를 넘으면(1400×60000)
  GL 렌더러가 `gsk_gl_driver_cache_texture` 단언으로 프로세스를 abort** — 수정 전(첫 표시 상태)에도 같음, 수정과 무관한 기존 설계
  결함. 긴 노트(약 2000줄 이상)의 tomboy-ng-gtk4 가 GL 렌더러에서 죽을 수 있다. 계획서 §13 참조.
- **H3** 폼 표시 후 생성된 스크롤 컨트롤의 첫 `SetScrollInfo` 가 미할당 SW 기준으로 콘텐츠 크기를 변환해 범위가 어긋남
  (`late` 시나리오 upper 11601 vs 12000; `gtk4winapi.inc:5197-5222`).
- **H4** `FPaintArea` 강제 할당은 스크롤 컨테이너에서 오버레이 크기와 어긋나지만 `draw_func=nil`·`can_target=False` 라 무증상.

## I. [GTK4] 마우스 배달 — 범위 밖 잔여 (2026-09-12, 계획서 `PLAN_GTK4_SCROLLBAR_DRAG_SELECTS.md` §4, §10-2, §13.5, §14.1-4)

수정(ba78585/ba98e2e/24d1d09)은 chrome·좌표·소유 판정을 다룬다. 하네스로 드러났지만 범위 밖으로 남긴 것:

- **H** `TGtk4HintWindow`(override-redirect GtkWindow)가 포인터 아래에 떠서 press 를 가로챔 — TTreeView 노드 툴팁이 켜져 있으면 스크롤바 클릭이 먹힌다(qt5 툴팁은 입력 투명).
  후보: `gtk_widget_set_can_target(False)` 또는 press 시 숨김. 하네스 `treeviewnohint` 로 우회.
- **B'/B''** TListView 의 client 원점이 헤더를 포함(gtk4 y=200 vs qt5 170), 노트북 탭 press 가 notebook-local(y=9 vs qt5 -28).
- **I** `TMemo`(GtkTextView) 클라이언트 드래그의 release 가 컨트롤 밖에서 놓이면 `OnMouseUp` 없음(qt5/gtk2 는 있음).
- **J** gtk4 폼 `AutoScroll` 스크롤바가 만들어지지 않음(`TGtk4Window` adjustment pin; 부모 있는 폼만 정책 토글 허용).
- **L** `TListBox` 가로 정책 NEVER 인데 `GetScrollBarVisible(SB_HORZ)` 가 True. **M** `TMemo`/`TListBox` 의 `GetScrollPos` 가 스크롤을 반영하지 않음.
- **N** overlay 스크롤바(TMemo/TListBox/TCheckListBox): indicator 가 드러나지 않은 상태의 press 는 GTK 대상이 텍스트/리스트뷰라 chrome 으로 걸러지지 않음(실기 확인 항목).
- **O** TButton 의 motion 좌표가 qt5/gtk2 보다 (17,5) 작음 — `getClientOffset` 이 버튼 내부 라벨(중앙 위젯)을 원점으로 삼음(하네스 `button`).
- **P** (2026-12-25 고침 — J 절) 런타임 TButtonControl 은 LM_LBUTTONDOWN/UP 을 받지 않음(`gtk4widgets.pas` TButtonControl exit, 'clicked' 로 OnClick); qt5/gtk2 는 받음. 24d1d09 로 조상 누출은 사라짐.
- **Q** 자식 MouseDown 에서 `SetCaptureControl(부모)` 한 부모는 motion 은 받지만(캡처 우회) release 는 못 받음(dedup 이 자식 항목을 택함; win32 는 캡처 컨트롤이 받음).
- 스크롤 계열(`TGtk4CustomControl` 파생)의 `SetBorderStyle` CSS border 가 GtkFixed 에 붙어 paint 원점(overlay)과 자식 원점(fixed content)이 1px 어긋남(기존; FWidget 에 붙여야 함).
  `getClientRect` 도 CSS border·왼쪽/위 스크롤바 placement 를 반영하지 않음.
- LCL `ControlAtPos` 재귀(`wincontrol.inc` "ClientOrigin contains the scroll offset")는 중첩 스크롤 자식에서 qt5/gtk2 와 같은 가정 불일치(LCL 수준).

## J. [GTK4] qt5 대비 전수 검토와 수정 (2026-12-23 ~ 25, 등록부 `REVIEW_GTK4_VS_QT5_PARITY.md`, 계획서 `PLAN_GTK4_PARITY_FIXES.md`)

검토에서 나온 항목을 P1–P10, P12-a–k 묶음으로 고쳤다(묶음마다 측정·교차 검토·관문, 계획서 §5·§6). 커밋하지 않은 작업 트리 상태다.
남긴 한계는 계획서의 N-번호(마지막 N-263)에, 사용자 실기 확인 항목은 계획서 §7 에 있다. 위 절들과의 관계:

- **I 절의 O**(TButton 이동 좌표 (17,5))는 P12-j 에서 고쳤다(잎 컨트롤의 클라이언트 원점).
- **I 절의 P**(런타임 TButtonControl 이 누름/뗌을 받지 않음, 등록부 C-DD-08)는 **2026-12-25 사용자 결정으로 고쳤다**:
  `scratch/patches/p12k_button_mouse_optional.diff` 를 소스에 적용(계획서 §5 P12-k "단추 종류의 마우스 누름·뗌", 한계 N-209·N-212, 실기 확인은 §7).
- **G2** 는 2026-12-25~26 사용자 결정으로 **단추 종류(단추·체크 상자·라디오·토글)만** 고쳤다: Space 가 클릭·토글하고 글자 키의
  `OnKeyDown`/`OnKeyPress` 가 온다(계획서 §5 "G2(일부)", 패치 `scratch/patches/g2_button_no_im.diff`). 다른 비텍스트 컨트롤의 글자 키
  `OnKeyDown` 은 그대로 없다(계획서 N-216). 새 동작: 단추에 포커스가 있으면 글자 키가 Alt 없이 `&` 단축 문자를 실행한다(N-219, qt5·gtk2 와 같음).
- **E-IN-07**(`LM_MOUSEENTER`/`LM_MOUSELEAVE`)은 2026-12-25 사용자 결정으로 **고치지 않는다**(사유는 계획서 P5a).
- **G1, G2 의 나머지, G3–G7, A-WIN-12** 는 2026-12-26 사용자 지시로 고쳤다(계획서 §5 "결정 대기 항목", 패치 `scratch/patches/dp5_w.diff`·
  `dp5_p.diff`·`dp5_winapi.diff`). 동작이 크게 바뀐 곳: Tab·화살표가 LCL 의 포커스 규칙으로 간다, `TMemo.OnChange` 가 온다(전에는 한 번도
  오지 않았다), 그리드·트리뷰·SynEdit 에 글자 키의 `OnKeyDown` 이 입력기보다 먼저 온다, Ctrl+글자의 문자가 제어 문자다,
  `GetScrollbarVisible` 이 실제 상태를 답한다. 실기 확인 항목은 계획서 §7 의 "결정 대기" 줄.
- **N-34**(뒤로/앞으로 버튼 뒤 첫 클릭)는 그대로 둔다: GTK 4.12·4.16 의 같은 코드도 고쳐지지 않았음을 확인했다(계획서 같은 절).
- **C-DD-07**(드래그 이미지 목록)은 2026-12-26 구현했다(계획서 §5 "수정 후보", 패치 `scratch/patches/cdd07_drag_image.diff`): X11 에서
  입력 영역을 비운 override-redirect 창이 포인터를 따라온다. 끌기 이벤트는 수정 전과 같다(측정). Wayland 는 전처럼 이미지 없음, 한계 N-248.
- **N-229**(쓰이지 않은 키·모든 키의 뗌이 부모 컨트롤마다 한 번씩 더 전달)는 2026-12-26 사용자 결정으로 고쳤다(계획서 §5 "N-229",
  패치 `scratch/patches/n229_key_once.diff`). 부모 컨트롤은 자식의 키를 받지 않는다(qt5·gtk2 와 같음); 컨텍스트 메뉴 키의 부모 제안과
  화살표에 대한 GTK 쪽 답은 그대로 두었다. I 절 N-218 도 같이 해소.
- **수정 후보 N-239·N-224** 는 2026-12-26 사용자 지시로 고쳤다(계획서 §5 "수정 후보", 패치 `scratch/patches/n239_form_arrow.diff`·
  `n224_spin_combo_keys.diff`). N-239: 폼 바로 위 컨트롤의 Ctrl+화살표가 포커스를 옮기지 않는다(Ctrl+Tab 은 gtk2 도 옮기므로 그대로, N-240).
  N-224: 스핀·편집형 콤보의 Return·Left·Right·Home·End·BackSpace·Delete·Insert 에 `OnKeyDown` 이 오고 Return 이 기본 단추로 간다.
  달라진 동작: 스핀·콤보의 Menu 키가 `PopupMenu` 로 간다(N-242), 스핀의 Ctrl+A 가 전체 선택을 하지 않는다(N-243, qt5·gtk2 와 같음).
- **수정 후보 N-241·N-244** 는 2026-12-26 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-241·N-244", 패치 `scratch/patches/n241_form_scrollbars.diff`·
  `n244_combo_chars_spin_change.diff`). N-241: `AutoScroll` 폼에 스크롤 막대가 생기고 휠·끌기·`Position` 으로 스크롤된다(디자인 중인 폼은 전과 같다;
  막대가 보이면 클라이언트가 그 두께만큼 준다). N-244: 편집형 콤보의 글자 키에 `OnUTF8KeyPress`·`OnKeyPress` 가 온다, 스핀의 `OnChange` 가
  단계마다 한 번 온다, 비운 스핀은 Return·Tab 에 전 값으로 돌아간다.
- **수정 후보 N-252·N-253** 은 2026-12-26 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-251·N-252·N-253", 패치
  `scratch/patches/n252_form_size_state.diff`·`n253_first_focus.diff`). N-252: 보이는 폼이 코드로 좁아진다(실현된 창의 폭 유지 블록 제거),
  최대화·전체 화면·타일 상태의 폼 크기·클라이언트가 실제 크기다(전에는 정상 상태 값 — N-85·N-193 도 해소). N-253: 폼을 보일 때 첫 포커스가
  `ActiveControl`(없으면 탭 순서의 첫 컨트롤)이다 — 전에는 GTK 가 고른 첫 위젯. 그 관문에서 나온 달력 머리글 판정(달 이름을 담은 GtkStack)도 고쳤다(`n253_calendar_hittest.diff`).
- **수정 후보 N-251** 은 2026-12-26 사용자 결정("gtk2 와 qt5 가 다르면 qt5 를 따른다")으로 qt5 방식으로 구현했다(패치 `scratch/patches/n251_key_scroll.diff`,
  관문 k12). 포커스 컨트롤과 LCL 이 쓰지 않은 화살표·Page 키가 가장 가까운 스크롤 영역(`AutoScroll` 폼·`TScrollBox`)을 한 단계/한 쪽 움직인다:
  한 줄 편집란의 Down/Up·Page·Alt/Shift+Down/Up, 단추류의 Page, 메모의 Alt+Down/Up. 스핀·슬라이더·콤보는 제외, 처리기가 지운 키는 제외.
  qt5 와 남은 차이는 N-264(라디오·탭·목록의 화살표 조합 등), 재지 못한 것은 N-265.
- **수정 후보 N-256·N-259·N-260** 은 2026-12-27 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-256·N-259·N-260 + N-253 재수정", 패치
  `scratch/patches/n256_n259_n260_gtk4widgets.diff`·`n260_getwindowsize_place_only.diff`·`n253b_first_focus_at_map.diff`, 관문 k14).
  N-256: 편집란·스핀·편집 가능한 콤보에서 선택 위에 친 글자를 처리기가 거부하면 선택이 남는다(전에는 지워졌다), 바꾸기의 `OnChange` 는 한 번,
  편집란의 Shift+Insert 는 타이핑으로 보고하지 않는다. N-259: 최대화한 폼을 숨겨도 크기가 1x1 이 되지 않는다. N-260: 최대화 중 `Left/Top` 이
  창이 있는 자리다(qt5 와 같음), 정상으로 돌아오면 `RestoredLeft/Top`.
  **N-253 재수정**: N-253(첫 포커스)이 폼의 첫 편집란에서 입력기(fcitx)를 끊던 회귀를 찾아 고쳤다 — 첫 포커스는 창의 `map` 뒤에 준다.
- **수정 후보 N-264·N-268·N-269** 는 2026-12-27 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-264·N-268·N-269", 패치
  `scratch/patches/n264_n268_n269_gtk4widgets.diff`·`n268_memo_caret_gtk4private.diff`, 관문 k15).
  N-268: 편집란·편집형 콤보의 `Text:=` 뒤 캐럿이 글 끝이다(긴 글은 끝이 보인다 — qt5 와 같음), 메모는 처음; 처리기가 옮긴 캐럿·고친 글이
  타이핑에 반영된다(**`TMaskEdit` 입력이 된다** — 전에는 캐럿이 묶였다). N-269: 빈 스핀이 값으로 돌아올 때 `OnChange` 없음, 치다 지운 스핀은
  마지막 값, `OnUTF8KeyPress` 가 바꾼 글자는 `OnKeyPress` 없음, 메모의 선택 바꾸기는 `OnChange` 한 번. N-264: 스크롤 상자의 Ctrl+Page 가로
  스크롤 제거, 포커스를 가진 스크롤 상자의 Page 키 무동작. 목록·탭·메모·라디오의 화살표 조합은 따르지 않았다(GTK 위젯이 쓰는 키).
- **수정 후보 N-272·N-273·N-275** 는 2026-12-27 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-272·N-273·N-275", 패치
  `scratch/patches/n272_n273_n275_gtk4widgets.diff`, 관문 k16).
  N-272: `AutoSelect=False` 편집란이 포커스를 받아도 캐럿·선택이 그대로다(전에는 전체 선택); **묶음 편집란(`TDateEdit` 류)에 코드로
  `SetFocus` 가 된다**(전에는 무동작). N-273: 스핀은 화살표 키·단추·휠 단계 뒤 전체 선택, `Value:=`/`Text:=` 뒤 캐럿 유지, 친 글자의
  `OnChange` 안에서 캐럿이 글자 뒤. N-275: `TMaskEdit` 의 한 칸 선택이 사라지지 않는다(X11 PRIMARY 선택의 늦은 통지가 원인).
- **수정 후보 N-240·N-280 ④·N-281** 은 2026-12-27 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-240·N-280 ④·N-281", 패치
  `scratch/patches/n240_n280_n281_gtk4widgets.diff`, 관문 k17).
  N-240: **Ctrl+Tab·Ctrl+Shift+Tab 이 포커스를 옮기지 않는다**(qt5 와 같음; 전에는 다음 컨트롤로 — 메모 포함). N-280 ④: 열 때 첫 포커스인
  스핀의 전체 선택이 사라지지 않는다. N-281: 스핀의 키 처리기가 쓴 값의 숫자가 `OnKeyPress` 로 오지 않는다.
- **수정 후보 N-283·N-284** 도 2026-12-27 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-283·N-284", 패치
  `scratch/patches/n283_n284_gtk4widgets.diff`, 관문 k18).
  N-283: **콤보 목록이 열린 동안의 키가 콤보·폼에 온다**(두 종류 콤보 모두) — 그 결과 Return 은 고른 뒤 기본 단추를, Escape 는
  닫은 뒤 취소 단추를 누르고(**2026-12-29 정정: qt5 는 단추를 누르지 않는다** — `PLAN_GTK4_TEST_MATRIX.md` §6 의 H1, 고칠 것으로 제안), Tab 은 목록을 닫고 나간다. N-284: 탭 줄에 포커스가 있을 때 Left/Right 가 쪽을 넘긴다.
- **수정 후보 N-286·N-288** 도 2026-12-27 사용자 지시로 고쳤다(계획서 §5 "수정 후보 — N-286·N-288", 패치
  `scratch/patches/n286_n288_gtk4widgets.diff`, 관문 k19).
  N-286: **콤보 목록을 열면 현재 항목이 보이고 키보드가 거기서 출발한다**(두 종류 콤보 모두; qt5 와 같음 — 전에는 맨 위, 첫 줄).
  N-288: 탭 줄에 포커스가 있을 때 Space·글자 키의 `OnKeyDown`·`KeyPreview` 가 온다(노트북의 키 컨트롤러에 입력기 컨텍스트를 붙이지 않는다).
- **N-290·N-291** 도 2026-12-28 사용자 지시로 진행했다(계획서 §5 "수정 후보 — N-290·N-291", 패치
  `scratch/patches/n290_n291_gtk4widgets.diff`·`n290_gtk4wsstdctrls.diff`, 관문 k20).
  N-290: **콤보에서 글자 키로 항목을 찾는다**(닫힌 목록형은 바로 고르고, 열린 목록은 그 줄로 간다; qt5 의 규칙), 닫힌 콤보의
  PageUp/PageDown(한 항목씩)·목록형의 Home/End, 글을 고친 뒤 연 동안의 `ItemIndex`(−1), `OnDropDown` 안에서 `Style` 을 바꿀 때의
  GLib 경고 해소. 따르지 않은 것: 열린 목록의 PageDown 폭(qt5 는 팝업이 전부를 보여 줘서 끝으로 간다), `OnDropDown` 안의 닫기.
  N-291: **Alt+글자로 탭을 고른다**; 쪽이 바뀔 때 포커스가 새 쪽의 첫 컨트롤로 간다(전에는 둘째 — Ctrl+PageDown 도);
  쪽 바꿈 도중에 처리기가 대상 쪽을 없애면 멈추던 것을 막았다(전부터 있던 것).
- **N-292·N-293·N-294** 도 2026-12-28 사용자 지시로 진행했다(계획서 §5 "수정 후보 — N-292·N-293·N-294", 패치
  `scratch/patches/n292_n293_n294_gtk4widgets.diff`, 관문 k21).
  N-294: **자동완성 콤보에 이어 친 글자가 끼어들던 것**("allpha")을 고쳤다(선택 보호 누락이 원인).
  N-292: 닫힌 편집형 콤보에서 키로 고른 뒤 캐럿이 글 끝; 닫힌 콤보의 키가 qt5 와 같은 조합 키를 받는다(Shift+Down, Alt+Up,
  Ctrl+PageDown 등 — 탭이 든 쪽 안의 콤보에서 Ctrl+PageDown 은 이제 콤보의 항목을 옮긴다). 따르지 않은 것: 글을 고친 뒤의
  `ItemIndex`(qt5 는 글이 항목의 앞부분이면 색인을 남긴다).
  N-293: **탭을 마우스로 눌러 쪽을 바꾸면 포커스가 새 쪽의 첫 컨트롤로 간다**; Alt+Ctrl+글자가 단추·체크 상자를 누르지 않는다;
  코드로 쪽을 바꿀 때 둘째 컨트롤의 Enter/Exit 가 지나가지 않는다. 따르지 않은 것: 코드로 바꿀 때 qt5 는 포커스가 탭 컨트롤
  밖으로 나간다, `OnChanging` 과 OnExit 의 순서.
- **N-295** 도 2026-12-28 사용자 지시로 진행했다(계획서 §5 "수정 후보 — N-295", 패치
  `scratch/patches/n295_gtk4widgets.diff`·`n295_gtk4wscomctrls.diff`, 관문 k22).
  ① **Alt+글자로 체크 상자·라디오 단추를 누르면 포커스도 그리로 간다**. ② **Alt+Shift+글자는 LCL 이 처리한다** — 그 글자의
  `OnKeyDown`·`KeyPreview` 가 오고, 같은 조합의 메뉴 단축키가 단추보다 먼저다(전에는 단추가 가로챘다). ③ 탭을 눌러 쪽을 바꿀 때
  새 쪽 첫 컨트롤의 여분의 OnExit/OnEnter 가 없다. ④ `ShowTabs = False` 에서 코드로 쪽을 바꿀 때 둘째 컨트롤을 거치지 않는다.
  ⑦ 쪽 바꿈 도중 처리기가 탭 컨트롤의 핸들을 다시 만들 때의 GTK 경고·없어진 래퍼 호출을 막았다.
  따르지 않은 것: ⑤ 탭 넘김 화살표(GTK 는 쪽을 바꾼다), ⑥ 편집형 콤보의 Ctrl+Home/End(qt5 는 아무 일도 하지 않는다).
- **N-296** 도 2026-12-28 사용자 지시로 진행했다(계획서 §5 "수정 후보 — N-296", 패치 `scratch/patches/n296_gtk4widgets.diff`, 관문 k23).
  ① 같은 단축 문자를 가진 단추 둘은 첫 단추부터 돈다, Alt+Shift 는 LCL 이 처리한다. ② **탭을 누르는 도중 처리기가 그 쪽을 없애면 프로그램이
  멈추던 것을 고쳤다**; `OnChange` 가 다른 쪽으로 가면 `PageIndex` 와 보이는 쪽이 다르던 것도. ③ 참조 없는 idle 을 없앴다.
  ④ **`AutoSelect` 의 전체 선택이 가끔 빠지던 것**. ⑤ `OnExit` 가 비활성화·숨긴 체크 상자를 qt5·gtk2 처럼 누른다. ⑦ 한 바이트가 아닌 단축 문자.
  ⑧ **`TStaticText` 의 `FocusControl` 이 동작한다**. ⑨ `OnChanging` 에서 띄운 대화상자가 포커스를 뺏기지 않고, 처리기 안의
  `ProcessMessages` 가 여분의 OnExit/OnEnter 를 만들지 않는다. 따르지 않은 것: ⑥ `OnExit` 가 핸들을 다시 만들 때의 Tab.
- **콤보의 F4(N-287 ①) · 실행 취소(N-298) · 목록 상자의 출발 줄(N-222)** 도 2026-12-29 사용자 지시로 진행했다(계획서 §5 "콤보의 F4 · 실행 취소 · N-222",
  패치 `scratch/patches/s45_f4_undo_n222.patch`, 관문 k24). ① **F4 가 콤보 목록을 열고 닫는다**(qt5; 단, `OnKeyDown`·메뉴 단축키가 먼저다).
  ② **콤보에서 Ctrl+Z 가 프로그램이 넣은 글까지 지우던 것**, 그리고 Ctrl+Z 도중 `OnChange` 에서 글을 쓸 때 편집란이 해제된 메모리를 읽던 것.
  ③ **코드로 고른 줄에서 화살표가 출발한다**(`TListBox`·`TCheckListBox`). 보고 적기만 한 것은 N-299(목록 뷰의 같은 증상, 콤보의 `ItemIndex :=` 뒤 캐럿 등).
- **동작 표의 H1–H16** 을 2026-12-29 사용자 승인으로 모두 고쳤다(`PLAN_GTK4_TEST_MATRIX.md` §7, 관문 h1). 실패 216칸 → 76칸, 멈춤·비정상 종료 0.
  남은 76칸(H 에 가려 있던 차이와 결과가 바뀐 알려진 차이)은 같은 날 사용자가 정해 `known.txt` 에 올렸다 — 지금 실패 0칸. 실기로 볼 것: IDE·tomboy-ng 에서 한글 입력(조합 중 Return·Space·다른 곳 누르기),
  편집란·콤보 누르기와 끌어 선택하기, 목록 뷰의 화살표 키와 이름 바꾸기.
- **`OnShow` 에서 부른 `SetFocus` 와 `OnActivate` 의 순서**를 2026-12-29 사용자 지시로 고쳤다(`PLAN_GTK4_TEST_MATRIX.md` §9, 관문 t4). 숨겼다 다시 보인 폼에서 포커스 컨트롤이 그대로이면 `OnActivate` 가 오지 않던 것도
  같은 날 사용자 지시로 고쳤다(§10, 관문 t5).
- **`ScrollBars` 가 늘 자동 막대이던 것과, 부모가 보이기 전에 숨긴 컨트롤이 그려지던 것**(tomboy-ng 요청서 2건)을 2026-12-29 에 고쳤다(§11, 관문 t8). 그때 남긴 차이 셋과 `6adf60e` 가 만든 메모 크기 결함도 같은 날 고쳤다(§11 "이어서 고친 것", 관문 t10). 남은 차이는 §11 끝에 있다.
- **글꼴에 따라 밑줄이 줄 아래에 그려져 다음 줄에 지워지던 것**(tomboy-ng 요청서)을 2026-12-30 에 고쳤다(§12, 관문 t11). 이어서 단추·목록 등의 밑줄·취소선, 부모의 글꼴·색이 자식에 새던 것, 사라지던 취소선, 크기 0 글꼴, 잘리던 TStaticText 도 고쳤다(§13, 관문 t12). 보고 적기만 한 것은 §13 끝.
- 결정(2026-12-29 사용자): 체크 목록의 이동 키는 **그대로 둔다**(gtk4 는 선택이 움직이고 qt5 는 움직이지 않는다 — 알려진 차이), 동작 표(`PLAN_GTK4_TEST_MATRIX.md`)를 **만든다**. 남은 것은 계획서 N-223–N-299 — 수정 후보로 정해 둔 것은 없다. 새로 적은 차이: N-297(위 ⑥, 처리기가 누른 쪽을
  숨겼다 다시 보이는 경우, LCL 공통 — 처리기가 탭 컨트롤을 직접 `Free` 하는 경우 등). **N-297 은 처리하지 않고 기록으로 닫았다**(2026-12-28 사용자 승인).
  실기로 볼 것: 계획서 §7 의 N-239·N-224·C-DD-07·N-241·N-244·N-251·N-252·N-253·N-256·N-259/N-260·N-253(재수정)·N-268·N-269·N-264·N-272·N-273·N-275·N-240·N-280 ④/N-281·N-283·N-284·N-286·N-288·N-290·N-291·N-292·N-293·N-294·N-295·N-296·N-287 ①·N-298·N-222 줄,
  N-237(편집란 조합 중 Return).
