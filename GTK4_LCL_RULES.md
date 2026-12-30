# GTK4 위젯셋 구현 규칙

`lazarus/lcl/interfaces/gtk4` 를 고칠 때 지켜야 할 것과 그 이유를 주제별로 모았다. 2026-12-30 에 `LCL_GTK4_DEV.md` §12 와 `HANDOFF_NEXT_SESSION.md` §2·§4 에서 옮겼다(여기 적힌 이름은 `92896c6` 의 소스에 있는 것을 확인했다).

- 괄호 안의 N-번호와 C-DD-번호는 `PLAN_GTK4_PARITY_FIXES.md` §5, H-번호는 `PLAN_GTK4_TEST_MATRIX.md` §6·§7 의 것이다. "계획서" 는 앞의 문서다. 설계와 측정은 그쪽에 있다.
- gtk2 와 qt5 가 다르면 qt5 를 따른다(2026-12-26 사용자 결정).
- 새로 알게 된 규칙은 해당 주제에 더하고, 고친 과정은 적지 않는다.

## 1. 키 전달

- `GtkEventKey`: Tab 도 `CN_KEYDOWN` → `LM_KEYDOWN` 을 탄다(포커스 이동은 LCL 의 `DoTabKey`). 화살표는 컨트롤 종류별 가상 함수
  `ArrowKeysNative`(LCL 이 안 쓰면 GTK 로)·`ArrowKeysToLCL`(LCL 의 `DoArrowKey` 로)로 가른다.
- CAPTURE 단계 키 컨트롤러(`HasKeyCapture`/`WantsKeyAtCapture`): GTK 의 안쪽 위젯(목록의 행, 드롭다운의 토글 단추)이나 입력기가
  먼저 가져가는 키를 LCL 에 먼저 보낸다. **포커스 위젯의 소유 컨트롤이 자기일 때만**(`Gtk4KeyCaptureIsOwner`) — CAPTURE 는 부모가
  자식보다 먼저 보기 때문이다. TRUE 로 답한 누름의 뗌은 GTK 가 그 컨트롤러에서 끝내므로 `KeyUp` 도 거기서 보낸다(거울 `FCapturePressed`
  는 GTK 의 `pressed_keys` 와 같아야 하므로 포커스 이동에 지우지 않는다).
- `TCustomControl` 파생(`KeyDownBeforeIM`): 글자 키의 누름 부분만 입력기 앞에서 보내고, 문자는 전처럼 입력기 커밋(또는 입력기가
  받지 않은 같은 이벤트의 BUBBLE)으로 온다. 입력기 자체·편집란의 delegate 경로는 건드리지 않았다.
- 부모 컨트롤로의 키 중복 전달(N-229)을 2026-12-26 고쳤다: BUBBLE 키 콜백이 전달한 `GdkEvent` 와 받은 컨트롤을 기억하고
  (`Gtk4KeyNoteDelivered`), 같은 이벤트를 보는 조상 컨트롤러는 다시 전달하지 않는다(`Gtk4KeyDeliveredToOther`). 조상은 컨텍스트 메뉴
  키의 `LM_CONTEXTMENU` 제안과 화살표에 대한 TRUE 답(`Gtk4KeyParentKeepsArrow` — GtkWindow 의 포커스 이동 바인딩을 막는다)만 유지한다.
  **새 키 전달 지점을 만들면 전달 전에 `Gtk4KeyNoteDelivered` 를 불러야** 조상이 중복 전달하지 않는다.
- N-239: 폼의 **GtkWindow 쪽** 키 컨트롤러가, 자식이 받은 화살표에 TRUE 로 답한다(패널과 같은 답). 컨테이너 쪽 컨트롤러는 답하지
  않는다 — 그 위에 폼의 GtkScrolledWindow 의 Ctrl+화살표 스크롤 바인딩이 있다.
- N-224: 스핀은 편집란의 delegate 선전달을 쓴다(`KeyPreDispatchEnabled`); Up/Down 은 GTK 에 넘기고(`ArrowKeysNative`), LCL 이 쓰지 않은
  Return 뒤에 `gtk_spin_button_update` 를 직접 부른다(`KeyReturnKept`). 편집형 콤보는 일반 CAPTURE 컨트롤러를 쓴다
  (`TGtk4ComboBox.WantsKeyAtCapture` — 조합 중·목록 열림·글자 키·Tab·Escape·Up·Down 제외, `AutoDropDown` 이면 글자·숫자·Space 도 제외).
  CAPTURE 컨트롤러는 LCL 이 쓰지 않은 화살표를 소비하지 않는다(위젯이 아직 키를 보지 못한 단계다).
- 단추 종류에서 Space 가 클릭·토글하고 글자 키의 `OnKeyDown` 이 온다(`HISTORY_TODO.md` G2 의 일부, 2026-12-25~26 사용자 결정): 그 키 컨트롤러에 입력기 컨텍스트를 붙이지 않고, LCL 이 쓰지 않은 글자 키는 단추에서 끝낸다(계획서 §5 "G2(일부)"). `LM_MOUSEENTER`/`LM_MOUSELEAVE`(E-IN-07)는 고치지 않기로 결정.
- 키 메시지의 문자(N-293): Ctrl 이 눌렸으면 Alt 가 같이 있어도 제어 문자다(`Gtk4BuildKeyEvent`). 글자를 그대로 보내면 시스템 문자로
  `DialogChar` 에 가서 Alt+Ctrl+글자가 단추·체크 상자를 누른다.
- 쓰이지 않은 키로 부모 스크롤(N-251, 2026-12-26, qt5 의 규칙): `Gtk4KeyScrollsParent` 가 화살표·Page 키로 가장 가까운 `TScrollingWinControl` 에
  `LM_VSCROLL`/`LM_HSCROLL` 을 보낸다. 부르는 곳은 (1) `Gtk4KeyPressedCB` 에서 자식이 이미 받은 키의 사본이 부모 컨트롤러에 온 두 자리
  (`Gtk4KeyCopyScrollsParent` — 사본이 왔다 = 그 컨트롤의 GTK 위젯이 키를 쓰지 않았다), (2) 한 줄 편집란의 delegate 가 쓰이지 않는 Up/Down 을
  먹는 자리. **키를 LCL 에 전달하는 곳은 결과를 `Gtk4KeyNoteHandled` 로 적어야 한다**(메모처럼 LCL 이 쓴 키도 GTK 로 넘기는 컨트롤이 있다 —
  적지 않으면 처리기가 지운 키로 스크롤한다). 사건마다 한 번만 스크롤한다(`Gtk4KeyDelivered.Scrolled`). 스핀·슬라이더·콤보는 제외 목록.
  달력 `HitTest`: 머리글의 pick 은 달 이름 레이블 대신 그것을 담은 GtkStack 을 줄 수 있다 — 스택이면 `cpTitleMonth`.
- Ctrl+Tab(N-240, 2026-12-27): GTK 에서 Ctrl+Tab 으로 포커스를 옮기는 것은 GtkWindow(move-focus), **GtkScrolledWindow·GtkNotebook(move-focus-out)**,
  GtkTextView 의 바인딩이다 — 폼·스크롤 상자·사용자 그리기 컨트롤(자신이 스크롤 창)·메모가 모두 해당한다. LCL 이 남긴 Ctrl+Tab 은 받은 컨트롤과
  그 부모들의 컨트롤러가 삼킨다(`Gtk4KeyIsCtrlTab`; qt5 는 옮기지 않는다). 위젯셋이 Tab 에 `SelectNext` 를 부르는 것은 Alt+Tab 뿐이다.
- 단추 종류의 단축 문자(N-295, `Gtk4ButtonMnemonicCB` — 'mnemonic-activate', GTK 의 기본 처리기보다 먼저): GTK 는 단축 문자를 창에서
  어떤 키 컨트롤러보다 먼저 처리하고 Alt+Shift 도 받는다. ① Alt+Shift+글자(N-296 부터 모든 문자 — 한 바이트가 아니면 LCL 이 맞추지 못해 누르지 않는다, qt5 와 같다)는 True 를 돌려 GTK 가 누르지 않게 하고 그 키를
  포커스 컨트롤의 키로 LCL 에 보낸다(창의 컨트롤러 중 지금 키 내림을 처리 중인 것에서 이벤트를 얻는다 — `Gtk4WindowCurrentKeyPress`);
  누르는 것은 LCL 의 `DialogChar` 다. ② 체크 상자·라디오 단추는 포커스를 먼저 준다(GTK 는 토글 단추만 스스로 한다) — `OnExit` 뒤에는
  래퍼·위젯이 그대로인지, 창에 있는지 다시 보고 아니면 True(누르지 않음); 숨기거나 비활성화한 것은 누른다(qt5·gtk2). 같은 문자가 둘(`group_cycling`)이면
  LCL 컨트롤 순서로 첫 단추부터 포커스를 돌린다(N-296, `Gtk4NextOfMnemonicGroup` — GTK 는 마지막에 쓴 것의 다음부터라 둘째가 먼저다).
- 레이블의 단축 문자(N-296, `Gtk4CaptionMnemonicCB`): `gtk_label_mnemonic_activate` 는 포커스 받을 부모(폼)까지 올라가 키를 먹는다. 정적 글은 언제나,
  그룹 상자는 Alt+Shift 일 때만 방출을 멈춘다 — 멈추면 결과가 False 라 키가 LCL 로 가고 `DialogChar` 가 처리한다(False 만 돌려주면 GTK 처리기가 돈다).

## 2. 편집란 — 선택, 캐럿, 실행 취소

- 선택 위에 친 글자(N-256, 2026-12-27): GtkText 는 `insert-text` 를 내기 **전에** 선택을 지운다. 위임의 `delete-text` 에서 "글자 키 누름 뒤 첫 변경 =
  그 선택의 삭제"를 멈춰 두고(`TGtk4SelHold`, `Gtk4SelHold*`), `insert-text` 훅이 LCL 의 답을 본 뒤 지우거나(받음) 그대로 둔다(거부 — GtkText 가 방출 뒤
  선택을 접으므로 높은 우선순위 유휴에서 다시 선택). X11 에서는 다시 선택한 직후 PRIMARY 소유권 경합으로 GTK 가 한 번 더 접을 수 있어 0.5초·3회 한도로
  되돌린다. 편집란(스핀 포함)과 콤보가 같은 루틴을 쓴다. 입력기 조합의 커밋은 미루지 않는다(조합 시작 때 GTK 가 지운다).
- 캐럿과 처리기(N-268, 2026-12-27): GtkText 는 `insert-text` 방출 뒤 캐럿을 **제가 넘긴 위치로 다시 놓는다**(`gtk_text_enter_text`) — 처리기가 그 안에서
  옮긴 캐럿은 버려진다. `insert-text` 훅은 처리기들이 글·캐럿·선택을 바꿨는지 보고(변경 횟수 + 양 끝 위치, 미뤄 둔 `SelStart` 먼저 적용) 받은 글자를
  처리기가 둔 자리에 넣고, 거부된 경우는 유휴에서 처리기가 둔 캐럿·선택을 되돌린다(`Gtk4SelHoldLeave`). `setText` 는 캐럿을 글 뒤에 두고(qt5; 스핀 제외)
  그 **뒤에** `OnChange` 를 알린다. 코드가 `SelStart`·`SelLength` 를 정하면 PRIMARY 경합 보정을 끝낸다. 메모의 `SetTextStr` 는 커서를 처음에 둔다.
- 포커스와 선택(N-272·N-273·N-275, 2026-12-27): 편집란(스핀 제외)의 `SetFocus` 는 `gtk_entry_grab_focus_without_selecting` 이다 — `gtk_widget_grab_focus` 는
  `gtk-entry-select-on-focus` 로 전체를 선택하고, **조상의 `can-focus` 가 꺼져 있으면 거절한다**(묶음 편집란의 `SetFocus` 가 무동작이던 원인). 스핀·콤보는
  qt5 도 전체 선택이라 그대로다. 스핀의 `output` 가운데 LCL 쓰기(`FCodeWrite`)·글 읽기 뒤(`FFromText`)·매핑 전이 아닌 것이 "단계" 이고 그 뒤 유휴에서
  전체 선택한다; `SetValue` 는 캐럿을 되돌리되 `OnChange` 가 정한 것(`FSelCodeSeq`)은 두고, 포커스가 없으면 선택은 되돌리지 않는다. 친 글자의 `changed` 는
  LCL 에 알리기 전에 캐럿을 글자 뒤로 옮긴다(`Gtk4TypedCaret`; GtkText 는 `changed` 뒤에 옮긴다).
  **X11 PRIMARY 경합**: 선택을 내놓고 곧 다시 잡으면 늦게 온 "잃음" 통지가 새 선택을 접는다(`gtk_text_content_detach` — 시작 쪽으로). LCL 이 포커스 있는 칸에
  선택을 정하면 0.2초 동안 접힌 선택을 되돌린다(`Gtk4SelHoldGuard`). 키·마우스 누름, 코드의 캐럿 지정, 포커스 이동, **다른 칸에 코드로 정한 선택**
  (`Gtk4SelClaimSeq`)이 끝낸다. 선택을 정하는 새 코드는 `select_region` **앞에** `Gtk4SelClaimed` 를 불러야 한다(GTK 가 옛 주인을 그 호출 안에서 접는다).
  GTK 가 스스로 한 선택(포커스의 전체 선택)도 LCL 이 캐럿을 정한 지 0.1초 안이면 같은 보호를 받는다(`CodeAt`, N-280 ④).
- PRIMARY 의 늦은 통지(N-296 ④): 프로그램 안의 **어느** 편집란이든 선택을 내놓은 직후 새로 만든 선택은 그 통지로 지워질 수 있다(`Gtk4SelAnyLostAt`).
  되찾기 전에 `Gtk4PrimaryTakenFrom` 으로 프로그램의 다른 곳(메모, 직접 넣은 PRIMARY)이 이미 갖고 있지 않은지 본다 — 늦은 통지라면 비어 있다.
- 코드가 글을 쓸 때의 실행 취소 기록(N-298): 편집란과 콤보 모두 `Gtk4UndoWriteBegin`/`Gtk4UndoWriteEnd` 로 감싼다. `gtk4_editable_set_enable_undo(…, False)` 는 기록을 **해제한다** —
  Ctrl+Z 는 기록의 항목을 쥔 채 글을 바꾸므로, GtkText 가 신호를 내는 중(`g_signal_get_invocation_hint`)이면 부르지 않고 신호가 끝난 뒤로 미룬다.
- `TMemo.OnChange`: 버퍼의 `changed`. 한 동작이 한 번이 되도록 사용자 동작·`undo`/`redo`·코드의 쓰기 동안 잠근다(`LockChange`).

## 3. 입력기(조합)

- 조합 중에 온 키(H5·H14, `ComposeKeyHold`/`ComposeKeyGo`): fcitx 모듈은 자기가 쓰지 않는 키를 커밋보다 **먼저** 돌려준다. 그 누름(과 그 사이에 온 뗌)을 쥐었다가 커밋 뒤에
  `gdk_display_put_event` 로 다시 넣는다 — 커밋이 포커스를 옮길 수 있어(그리드의 편집기) 직접 배달하지 않는다. 커밋이 없으면 150ms 뒤에 보낸다. 한 번 쥔 이벤트는 다시 쥐지 않는다
  (`FComposeKeyPast` — 키 둘이 서로를 끝없이 되돌리지 않게). 동기 방식(이 기계의 기본)에서는 키가 한 번만 보이고 글자는 모듈이 직접 커밋한다: `Gtk4IMCommitCB` 가 "지금 처리 중인 키 자신의 글자"인지 본다.
  편집란·콤보는 GtkText 의 입력기 컨트롤러 뒤, 바인딩 앞에서 도는 BUBBLE 컨트롤러(`Gtk4ComposeDeclinedCB`)가 Return 만 쥔다.
- 포커스가 떠날 때 `gtk_im_context_reset` 을 부르지 않는다(`Gtk4FocusLeaveCB`): 조합하던 글자가 버려진다. 키 컨트롤러가 입력기에 focus_out 을 알리고 입력기가 커밋한다.

## 4. 스핀

- N-244 스핀: `output` 신호에 표시(`FOutputWriting`)를 세워, GTK 가 값의 글을 다시 쓸 때(지움 + 넣음) 나오는 빈 글의 `changed` 를 LCL 에
  보내지 않는다. **스핀의 값·자릿수·범위를 바꾸는 호출을 더하면 뒤에 `Gtk4SpinOutputDone` 을 불러야** 표시가 남지 않는다. `input` 신호는
  빈 글에 지금 값을 돌려준다.
- 스핀의 빈 글(N-269): `input` 신호에는 GTK 조정값이 아니라 LCL 값(`TCustomFloatSpinEdit.Value`)을 돌려준다 — 조정값은 타이핑을 따라가지 않는다.
  값을 다시 쓰는 `changed` 는 알리지 않되, 쓴 글이 LCL 값과 다른 수(반올림)면 알린다. `OnUTF8KeyPress` 가 바꾼 글자는 `CN_CHAR` 를 보내지 않는다(qt5).
  메모: 2글자 이상 선택 위의 글자·Return·Tab 은 GtkTextView 가 사용자 동작 둘로 낸다 — 버퍼의 `delete-range` 에서 첫 보고를 붙잡아 `OnChange` 한 번.
- 스핀의 값 쓰기(N-281): `set_value` 의 글 쓰기는 GtkSpinButton 의 `output` 이 한다 — `setText` 의 표시(`FSuppressInsertFeedback`)를 거치지 않으므로
  삽입 훅은 `FCodeInsert`(LCL 쓰기 중의 `output` 이 세우는 한 번짜리)로 가려낸다.

## 5. 콤보

- N-244 콤보: 편집형 콤보의 문자 이벤트는 delegate `insert-text`(`Gtk4ComboDelegateInsertTextCB`)에서 나간다 — 편집란과 같은 훅, 같은 순서
  (`IntfUTF8KeyPress` → `CN_CHAR` → `LM_CHAR`). 타이핑 판정은 "수식 키 없는 누름 중 + (그 키에 글자가 있음 또는 조합 중이거나 누를 때 조합 중이었음)".
  코드의 쓰기(`BeginEntryWrite`)와 바꿔 넣는 삽입(`FImReplacing`)은 보고하지 않고, 미뤄 둔 글의 삽입(`FImFlushDeferred`)은 보고한다.
- 팝오버 안의 키(N-283, 2026-12-27): GtkPopover 는 따로 된 네이티브이고 키 컨트롤러는 자기 네이티브의 키만 본다 — 콤보 목록이 열린 동안의 키는
  콤보 위젯·폼 창의 컨트롤러에 오지 않는다. 팝오버에 CAPTURE 컨트롤러를 달아 콤보의 키로 LCL 에 준다(`PopupKeyAttach`). **Return·Escape 는
  목록이 먼저**: LCL(`TCustomComboBox.KeyDown`)은 둘을 받으면 곧바로 `DroppedDown := False` 를 하므로 먼저 주면 Return 의 고름이 취소된다 —
  `G_PRIORITY_HIGH` 소스로 미뤄 그 이벤트 직후, 뗌보다 먼저 준다. `GtkEventKey` 의 반환값은 컨트롤 자신의 컨트롤러를 위한 규칙이라(화살표를
  삼킨다) 여기서는 쓰지 않고 `AHandled` 만 본다.
  **목록을 닫은 키의 뗌은 LCL 에 주지 않는다**(`FPopKeyDropUp`, H1): 주면 `TApplication.ControlKeyUp` 이 폼의 기본·취소 단추를 누른다. qt5 도 버린다.
- 콤보 목록의 출발 줄(N-286, 2026-12-27): GtkPopover 는 map 될 때 첫 줄에 포커스를 준다 — 목록의 선택과 포커스 줄은 따로다.
  `Gtk4ListFocusRow` 가 현재 항목의 줄에 포커스를 준다: 보이는 범위 밖의 줄은 위젯이 없으므로 먼저 같은 위치에 `list.select-item` 을 보내
  만들게 하고, 스크롤(`list.scroll-to-item`)은 목록과 그 부모가 크기를 얻은 뒤의 틱 콜백에서 한다(방금 map 된 목록은 크기가 없다;
  GtkDropDown 은 목록에는 있고 스크롤 창에는 없다). **틱 콜백은 map 되지 않은 목록이면 끝내야 한다** — 닫힌 목록의 콜백은 프레임마다
  계속 불린다(측정). **`OnDropDown` 뒤에는 파스칼 객체를 쓰지 않는다**: 처리기가 핸들을 다시 만들면(`Style` 변경) 같은 주소에 새 객체가
  놓여 `Gtk4IsLiveWidgetPointer` 가 참이 된다(측정: 멈춤) — 보내기 전에 `g_object_ref` 로 잡아 둔 GTK 객체만 쓴다.
- 콤보의 글자 찾기(N-290, 2026-12-28): `TGtk4Widget.TypeAheadFind` 가 규칙(400 ms 안의 글자는 이어 붙임, 앞부분 일치·대소문자 무시,
  새 낱말은 현재 항목 다음부터·돌아감)이고 `TypeAheadKey` 가 콤보별 동작이다. 부르는 자리는 둘: 컨트롤의 키 컨트롤러(`KeyLeftByLCL` 옆)와
  열린 목록의 `Gtk4PopupKeyPressedCB`. **`GtkEventKey` 의 결과가 True(문자를 `OnKeyPress`/`OnUTF8KeyPress` 가 지움)면 찾지 않는다** —
  `Handled` 만 보면 안 된다(그것은 KeyDown 쪽만 말한다). 열린 목록에서는 `Gtk4ListFocusRow` 로 줄만 옮긴다(목록의 선택은 미리보기).
- `gtk_toggle_button_set_active` 는 'toggled' 를 낸 뒤 그 단추에 통지를 한 번 더 보낸다: 처리기(`OnDropDown`)가 핸들을 다시 만들 수 있으면
  호출 동안 단추의 참조를 쥔다(`TGtk4DropDown.SetDroppedDown`, N-290 ④).
- 콤보 글의 선택 보호(N-294): 코드가 선택을 잡는 길은 `TGtk4Entry`(`SelSetDone`)와 콤보(`SetEntrySelLength`) 둘이고 둘 다
  `Gtk4SelHoldGuard` 를 불러야 한다 — 글자를 친 직후의 선택(자동완성)은 PRIMARY 의 늦은 통지에 지워진다. 마우스 누름은 두 쪽 모두
  보호를 끝낸다.
- 닫힌 콤보의 키(N-292): 조합 키 규칙은 QComboBox 의 것 — Up 은 Ctrl 없이, Down 은 Ctrl·Alt 없이, PageUp/PageDown·Home/End(목록형)는
  어떤 조합이든. 키로 고르면 캐럿은 글 끝(`CommitSelection`, 목록이 닫혀 있을 때만).
- 콤보의 F4(N-287 ①, `Gtk4ComboF4`): `KeyLeftByLCL` 에서만 연다/닫는다 — LCL 이 키를 쓰지 않았을 때다. 열린 목록의 키는 `Gtk4PopupKeyPressedCB` 가 같은 함수로 보낸다.
  `SetDroppedDown` 뒤에는 `Self` 를 건드리지 않는다(`OnDropDown`/`OnCloseUp`).

## 6. 목록 상자와 목록 뷰

- 목록 상자의 출발 줄(N-222, `TGtk4ListBox.KeyboardRow`): GTK 의 키는 목록의 선택이 아니라 포커스 줄에서 출발한다. 코드가 줄을 바꾸면 `FKeyRowValid` 를 끄고(`ItemIndex`, 단일
  선택의 `Selected[]`, `Items.Clear`), LCL 이 쓰지 않은 다음 키에서 한 번 포커스 줄을 맞춘다. 매번 맞추면 안 된다 — Ctrl+Down 은 선택을 두고 포커스 줄만 옮긴다.
  Space 는 CAPTURE 에서 이미 옛 줄로 가는 중이라 그 줄의 바인딩이 할 일을 직접 한다. 줄을 만들면 `OnMeasureItem` 이 돌 수 있다 — 뒤에는 쥐고 있는 GTK 목록만 쓰고,
  래퍼가 없어졌으면 True 를 돌려 호출한 쪽이 멈추게 한다.
- 목록 뷰의 키(H7): 안쪽 GtkListView 가 포커스를 갖고 CAPTURE 컨트롤러로 LCL 에 먼저 준다. 출발 줄 맞추기는 목록 상자와 같은 `Gtk4ListKeyFromRow` 다. 선택·스크롤 동작(`list.select-item`, `list.scroll-to-item`)은
  사용자 코드를 부를 수 있다 — 목록의 참조를 쥐고 부르고, 뒤에는 `Self` 를 다시 확인한다.
- 목록 뷰의 캡션 편집기(H8): GtkColumnView 는 자식을 받지 않으므로 바깥 GtkFixed 에 넣고 좌표를 옮긴다(`TGtk4ListView.MoveChild`).

## 7. 노트북(탭)

- 노트북의 화살표(N-284): GtkNotebook 의 Left/Right 쪽 넘김은 바인딩이 아니라 포커스 처리기에 있고 GtkWindow 의 move-focus 가 부른다 —
  화살표를 GTK 에 넘기지 않는 위젯셋에서는 직접 해야 한다(`TGtk4NoteBook.KeyLeftByLCL`, 노트북이 포커스 위젯일 때만).
- 노트북의 글자 키(N-288): 노트북의 키 컨트롤러에는 입력기 컨텍스트를 붙이지 않는다(`KeyControllerUsesIM` False — 단추·리스트와 같다).
  붙이면 탭 줄에서 친 글자 키의 `OnKeyDown`·`KeyPreview` 가 오지 않는다. 쪽 안의 편집란은 자기 입력기를 쓴다.
- 탭의 단축 문자(N-291): 탭 레이블의 'mnemonic-activate' 는 GTK 4 에서 노트북까지 가지 않는다(레이블의 부모가 상자이고 탭 위젯의 부모는
  노트북이 아니다) — `Gtk4PageMnemonicCB` 가 직접 쪽을 바꾼다. GTK 는 Alt+Shift·Alt+Ctrl 도 단축 문자로 보므로 수식 키를 직접 본다.
- 'switch-page'(`GtkNotebookSwitchPage`, GTK 의 처리기보다 먼저): ① 포커스가 떠나는 쪽 안에 있으면 먼저 탭 줄로 옮긴다 — 안 그러면 GTK 가
  두 번 옮겨 새 쪽의 둘째 컨트롤에 간다. ② `OnChanging`·`OnExit` 뒤에는 대상 쪽이 아직 노트북에 있는지 본다(`page_num`); 없으면 방출을
  멈춘다 — GTK 의 처리기는 없어진 쪽을 찾다가 멈춘다(측정).
- 코드가 쪽을 바꿀 때(`TGtk4NoteBook.SetPageIndex`, N-293): 'switch-page' 처리기는 `InUpdate` 라 돌지 않으므로 ① 을 여기서 따로 한다.
  포커스 옮김은 `OnExit`(사용자 코드)를 부른다 — 뒤에는 노트북이 살아 있는지, 대상 쪽의 색인이 그대로인지(`page_num`) 다시 본다.
- 탭 누름 뒤의 포커스(N-293): GTK 는 'switch-page' 뒤에 포커스를 탭 줄로 가져간다(`gtk_notebook_gesture_pressed`). 클릭 포커스 단계
  (`ProcessGtk4DeferredMouseEvents`)가 큐의 **마지막 누름**의 대상이 노트북이고 누를 때와 쪽이 달라졌으면(`TDeferredMouseEvent.NbPage`)
  새 쪽의 첫 컨트롤에 포커스를 준다(`FocusFirstOfPage` — LCL 의 `MaybeSelectFirstControlOnPage` 와 같은 조건). **큐 항목에 필드를 더하면
  넣는 자리 둘(단추, 이동)을 모두 채운다** — `New` 는 0 으로 채우지 않는다. `Gtk4DeferredQueueHasSameButtonEvent` 는 큐에서 이미 꺼낸
  항목을 위한 것이다(큐에 있는 항목은 자기 자신과 일치한다).
- 탭 누름 뒤의 포커스 보류(N-295 ③): 쪽을 바꾼 탭 누름이 큐에서 기다리는 동안 노트북 안에서 GTK 가 스스로 옮긴 포커스는 LCL 에 전하지
  않는다(`Gtk4TabPressHoldsFocus`; LCL 이 준 포커스(`Gtk4LCLFocusIntent`)와 마우스 처리 단계 도중의 것은 전한다). 보류한 창은 참조를 쥐고
  (`Gtk4TabFocusHeldWin`), 마우스 처리 단계가 끝에 **반드시** 맞춘다(`Gtk4TabFocusResync`): 새 쪽의 첫 컨트롤이 폼의 활성 컨트롤이 됐으면
  GTK 의 포커스를 그리로 옮기고, LCL 이 아직 모르는 포커스면 알린다. 큐 항목 포인터는 사용자 코드를 부른 뒤에 쓰지 않는다.
- 탭 줄이 없는 노트북의 쪽 바꿈(N-295 ④, `TGtk4NoteBook.SetPageIndex`): 노트북이 포커스를 받지 못하고 LCL 은 이미 활성 컨트롤을 비웠다 —
  GTK 의 포커스를 LCL 에 알리지 않고 비운 뒤(`Gtk4FocusNotifyHoldWin` — 그 창의, 빈 포커스 통지만; 앞의 값을 되돌린다) 쪽을 바꾸고
  `FocusFirstOfPage`. 고를 컨트롤이 없으면(`HasFirstOfPage`) 전의 길이다.
- 'switch-page' 와 핸들 다시 만들기(N-295 ⑦): `OnChanging`·`OnExit` 가 노트북을 창에서 떼면 방출을 멈춘다 — **처리기에 들어올 때 창에
  있었던 경우만**(창에 붙기 전의 노트북도 첫 쪽이 들어갈 때 'switch-page' 를 낸다). WS 의 `SetPageIndex` 는 래퍼가 그대로일 때만 `EndUpdate`.
- 'switch-page' 도중의 사용자 코드(N-296): `gtk_notebook_gesture_pressed` 는 방출이 끝난 뒤에도 쪽 기록(`GtkNotebookPage`)을 쓰고, GTK 의 기본 처리기는
  쪽이 없으면 멈춘다. 그래서 두 처리기가 그 기록의 참조를 쥐고(`Gtk4ReleaseNoteBookPage` — 쪽이 없어졌으면 누름보다 깊은 루프가 아닐 때 놓는다),
  `OnChange` 뒤에도 쪽이 없거나, 노트북이 창을 떠났거나, `OnChange` 가 다른 쪽으로 갔으면(`Gtk4NoteBookWentOn` — LCL 의 현재 쪽이 이미 보인다)
  방출을 멈춘다. 쪽은 번호가 아니라 위젯으로 비교한다(처리기가 앞쪽 쪽을 없애면 번호가 밀린다).

## 8. 마우스와 끌기

- 단추·체크 상자·라디오·토글의 마우스 누름·뗌 전달(C-DD-08, `HISTORY_TODO.md` I-P)은 2026-12-25 사용자 결정으로 넣었다(계획서 §5 P12-k).
- 처리기 안의 메시지 루프와 마우스 큐(N-296): 쪽을 바꾸는 탭 누름은 그 노트북의 처리기가 끝날 때까지 큐에서 기다린다(`Gtk4DeferredEventWaits`,
  스택에 이어진 `Gtk4PageSwitches` — 처리기가 연 폼에서 또 바뀔 수 있다). 큐 항목은 위젯의 참조와 LCL 컨트롤을 쥔다. 루프는 항목마다 다음 것을
  **새로** 찾는다 — 처리기가 같은 큐를 비울 수 있다.
- 누름과 포커스(H6·H15, `Gtk4PressFocusEditable`): 편집란·스핀·콤보의 글은 누르는 순간 선택 없이 포커스를 주고 선택을 접는다. 포커스 통지(`OnEnter`, `AutoSelect`)는 그 안에서 바로 돈다 — 나중에 되돌리는 방식은 듣지 않는다.
  누름으로 포커스를 주지 않는 컨트롤은 `TDeferredMouseEvent.NoClickFocus`(H13).
- C-DD-07: 드래그 이미지는 입력 영역을 비운 override-redirect GtkWindow(`Gtk4DragImageBegin`/`Move`/`SetVisible`/`End`, X11 전용).
  **이 창은 LCL 핸들이 없는 toplevel 이다** — toplevel 목록을 도는 코드는 `lclwidget` 이 없는 창을 건너뛰어야 한다(지금은 그렇다).
- 스크롤바와 GtkColumnView 헤더("chrome")에서 시작한 누름은 뗄 때까지 LCL 에 주지 않는다(`Gtk4IsChromeTarget`, `FChromeSeq`). 조상은 자손 LCL 컨트롤의 버튼·이동을 받지 않는다(`Gtk4TargetOwnedByOther`);
  LCL 이 마우스를 잡은 컨트롤(`Gtk4CapturedWidget`)은 이동을 받는다. 디자인 중에는 chrome 판정을 하지 않는다. 근거: `PLAN_GTK4_SCROLLBAR_DRAG_SELECTS.md`.

## 9. 폼, 창, 포커스

- N-252: 폼의 크기는 창의 **기본 크기**가 기준인데, GTK 는 최대화·전체 화면·타일 상태에서 기본 크기를 갱신하지 않는다. 그 상태에서는
  `TGtk4Window.StateSize` 가 주는 할당 크기를 쓴다(`getClientRect`·`getClientBounds`·`SetBounds`·`Gtk4WindowNotifyDefaultSizeCB`).
  **그 상태에서는 `set_default_size` 를 부르지 않는다**(기본 크기 = 돌아갈 크기). 실제 크기와 폼의 크기가 다르면 GdkSurface `layout` 신호가
  예약한 유휴 검사(`CheckStateSize`, `FSizeIdle`)가 `LM_SIZE` 를 보낸다 — 폼과 GTK 의 상태가 다를 때는 보내지 않는다(상태 통지의 몫).
  `SetBounds` 의 "실현된 창은 폭을 줄이지 않는다" 블록은 뺐다(IDE 메인 바는 창 관리자 아래에서 다시 쟀다).
- N-253: 포커스 위젯이 없는 창을 보이면 GTK 가 첫 위젯을 고르고 그 통지가 폼의 `ActiveControl` 을 덮어쓴다. `TGtk4WSCustomForm.ShowHide` 가
  창의 `map` 신호 뒤(after) 처리기(`Gtk4FormFirstFocusMapCB`)에서 폼이 정한 컨트롤(`ActiveControl`, 없으면 탭 순서의 첫 컨트롤)에 포커스를 준다 —
  창에 포커스 위젯이 없을 때만. **창을 보이기 전에 주면 안 된다**(2026-12-27 재수정): 자식 위젯이 실현되기 전이라 GtkText 의 입력기 컨텍스트에
  창이 없고, 그 상태로 포커스를 받은 fcitx5 는 그 편집란에서 켜지지 않는다. GTK 자신도 매핑 뒤에 첫 포커스를 고른다(`gtk_window_show`).
- 최대화한 폼(N-259·N-260, 2026-12-27): 숨은 창의 상태 통지는 폼에 알리지 않는다(GTK 는 숨은 창을 "최대화 아님", 할당 없음으로 답한다).
  최대화 중에는 `CheckSendLMMove` 가 창이 있는 자리를 `LM_MOVE` 로 알린다(폼도 `wsMaximized` 일 때만) — 그 전달 동안 `GetWindowSize` 는 한 번
  폼의 LCL 크기를 답한다(`TWinControl.WMMove` 가 기본 크기 = 돌아갈 크기를 폼에 넣지 않게). 돌아갈 자리는 `RestoredLeft/Top`.
- 포커스 전역은 `gtk4widgets.pas` 의 "The state of the keyboard focus" 블록에 모여 있다. LCL 이 뜻한 포커스 이동은 `Gtk4GrabFocusForLCL` 로 한다(`grab_focus` 를 직접 부르면 GTK 가 스스로 옮긴 것으로 읽힌다).
- 화면에 나오기 전의 포커스(`Gtk4FocusUntoldKey`): LCL 에는 `LM_SETFOCUS` 가 곧 폼 활성화다. 창이 map 되기 전에 바뀐 포커스는 알리지 않고 창에 표시만 해 두었다가 `Gtk4WindowIsActiveCB`, 또는
  창을 보이는 일이 끝난 자리(`Gtk4TellUntoldFocus` — `ShowHide`·`ShowState`)에서 알린다. 버리기만 하면 안 된다: GTK 는 활성인 채 숨긴 창의 `is-active` 를 True 로 두고(X11·Wayland 에서 확인), 다시 보일 때 통지를 보내지 않는다.
  숨은 창이 키보드를 잃고 다시 보인 뒤 얻는 것은 `Gtk4HiddenFocusEvent` 가 GDK 이벤트에서 직접 처리한다(`PLAN_GTK4_TEST_MATRIX.md` §10). `gtk_window_is_active` 를 그대로 믿으면 숨은 창이 활성으로 나온다.

## 10. 스크롤

- N-241: 폼(`TGtk4Window`)의 GtkScrolledWindow 가 스크롤 상자처럼 막대를 켜고 끈다. `gtk4winapi.inc` 의 폼 제외는 **디자인 중인 폼만**
  (`Gtk4FormBarsOff`) 남겼다. 폼의 클라이언트 크기는 정책이 ALWAYS 이고 보이는 막대를 뺀다(`Gtk4WindowSubtractScrollBars` — 정책을 보지 않으면
  첫 할당 전의 1픽셀 막대를 빼게 된다). 수평 막대가 ALWAYS 면 `GetNonClientOverhead` 는 뷰포트가 아니라 스크롤 창을 잰다. GtkScrolledWindow 의
  `scroll-child` 키 바인딩은 폼에서 막았다(`Gtk4WindowScrollChildCB`) — 켜 두면 막대가 보이는 폼에서 Ctrl+화살표·Page 키가 LCL 에 오지 않는다.
- 스크롤 상자의 `scroll-child`(N-264): 폼처럼 막는다(GtkScrolledWindow 의 Ctrl+Page 등 바인딩). 포커스를 가진 스크롤 컨트롤 자신의 키는 LCL 쪽 키
  스크롤도 하지 않는다(qt5). 목록·탭·GtkTextView 가 쓰는 화살표 조합은 따르지 않는다.
- 스크롤 막대: `ScrollBars` 속성의 "막대 없음"은 `GTK_POLICY_EXTERNAL` 이다(`Gtk4TranslateScrollStyle` — NEVER 는 휠이 멈추고 내용의 최소 크기가 걸린다). `SetScrollInfo`·`ShowScrollBar` 는 NEVER 로 숨긴다(gtk2 와 같은 방식. 숨길 때 GtkFixed 의 크기 요청도 되돌린다). 메모·목록의 고정 막대는 `GetDefaultClientRect` 가 미리 셈해 답한다. 자동 막대가 생기고 없어지는 것은 LCL 에 알리지 않는다 —
  끝없는 크기 변경이 된다(`PLAN_GTK4_TEST_MATRIX.md` §11).
- `TGtk4Widget.SetBounds` 는 `wtScrollingWin` 위젯의 `FCentralWidget` 을 강제로 할당하지 않는다. 스크롤 창 안의 크기는 뷰포트가 정하고, 덮어쓰면 크기를 바꾼 뒤 스크롤했을 때 빈 화면이 된다(`PLAN_GTK4_SCROLLFIXED_ALLOCATION.md`).
- 스크롤하는 GtkFixed 의 cairo 노드는 보이는 영역만큼만 만든다(`LCLGtkFixedSnapshot`). 스크롤 값이 바뀌면 다시 그려야 한다(`Gtk4ScrollFixedRedrawCB`). 내용 전체로 만들면 GL 렌더러에서 느리고, 32767픽셀을 넘으면 프로그램이 죽는다.
- 클라이언트 좌표의 원점은 스크롤된 GtkFixed 가 아니라 뷰포트다(`GetClientOriginWidget`).

## 11. 글꼴, CSS, 그리기

- 밑줄·취소선은 CSS 로 안쪽 라벨에 이어지지 않는다. 위젯에 `lcl-underline`·`lcl-strikeout`·`lcl-underline-strikeout` 클래스를 달고(`SetLclFont`) 공용 CSS 의 규칙(`Gtk4DecorationCss`)이 라벨에 닿게 한다.
- `ApplyWidgetCss` 는 다른 LCL 컨트롤의 위젯에서 멈춘다. 넘어가면 컨테이너의 글꼴·색·테두리가 안에 든 컨트롤에 샌다.
- 캔버스에 그리는 글자(`TGtk4DeviceContext.drawText`): 글꼴이 정한 밑줄 자리가 줄 밖이거나, 선이 1픽셀보다 가늘어 안티에일리어싱 없이 사라지는 경우만 직접 그린다(`Gtk4FindOwnTextLines`).
  지정한 글꼴이 아니라 실제로 그리는 글꼴의 값으로 판정한다. 음수에 `PANGO_PIXELS` 를 쓰지 않는다(`shr` 라 큰 양수가 된다).
- 크기 0 인 글꼴은 기본 글꼴의 크기를 쓴다(`Gtk4SetDefaultFontSize`).
- GTK 는 새 CSS 글꼴을 다음 프레임에 라벨에 준다. `SetFont` 바로 뒤에 크기를 재면 옛 글꼴의 크기가 나온다(`TGtk4StaticText.preferredSize` 는 차이를 더한다).
- 부모가 보이기 전에 `Visible:=False` 가 된 자식에는 LCL 이 `ShowHide` 를 부르지 않는다. 부모를 보이기 직전에 `Gtk4HideInvisibleChildren` 로 숨긴다.

근거: `PLAN_GTK4_TEST_MATRIX.md` §11–§13.

## 12. 좌표, 팝업 창, 디자인 모드

### 12.1 좌표계 (S74, `fa64186`)
`ClientToScreen`/`ScreenToClient`/`GetCursorPos`가 **X11에서 화면 절대좌표**를
반환한다. `Gtk4X11GetWindowOrigin`(XTranslateCoordinates) + CSD 오프셋
(`gtk4_native_get_surface_transform`)을 더함. Wayland에선 이 함수가 False →
toplevel-content-relative로 폴백. **마우스 EVENT 좌표(`Gtk4LegacyEventCB`의
x_root)는 여전히 content-relative** — 혼동 주의.

### 12.2 X11 override-redirect 팝업 (S75, `bc63c63`)
GTK4는 `gtk_window_move`와 `GTK_WINDOW_POPUP`을 모두 제거 → 토플레벨 배치를
WM이 좌우. 코드 완성 팝업이 엉뚱한 위치에 떴다 사라지던 문제를 GTK2의
`GTK_WINDOW_POPUP` / Qt5의 `QtBypassWindowManagerHint`와 동일한 X11
`override_redirect=True`로 해결.
- `TGtk4Window.PreparePopupShow` (gtk4widgets.pas): realize → override_redirect
  설정(**반드시 map 전** — X가 map 시점에 평가) → `XMoveWindow`로 배치.
- `TGtk4Window.RaiseX11Popup`: map 후 `XRaiseWindow`(OR 창은 WM 스태킹 대상 아님).
- 바인딩: `XChangeWindowAttributes`/`XRaiseWindow` + `TX11SetWindowAttributes`
  구조체 + `X11_CWOverrideRedirect`, 기존 `InitX11SizeHints` 동적 로더에 추가.
- 판별 `Gtk4FormIsPopup` (gtk4wsforms.pp): `csNoFocus` 또는 `bsNone +
  fsStayOnTop/fsSystemStayOnTop`. **일반 THintWindow(bsNone+fsNormal)는 반드시
  제외** — OR + 항상위 툴팁이 커서 위에 뜨면 pointer enter/leave 루프 →
  컴포넌트 팔레트 hover 시 심한 깜박임. 완성 팝업과 long-line 힌트(FHint)는
  fsSystemStayOnTop을 명시하므로 stay-on-top 절로 커버됨.
- `TGtk4WSCustomForm.ShowHide`와 `TGtk4WSHintWindow.ShowHide` **두 경로 모두**에
  `Visible:=True` 직전 `PreparePopupShow` 호출, map 후 `RaiseX11Popup`.

### 12.3 디자인 모드 입력 라우팅 (S75, `bc63c63`)
- **키**: 네이티브 GtkEntry(GtkText)/GtkTextView가 GTK4 TARGET 단계에서 편집키
  (Delete 등)를 선점 → BUBBLE 단계 LCL 키 컨트롤러가 못 받아, 선택한 TEdit에서
  Delete가 컴포넌트 대신 텍스트를 지웠음. `Gtk4DesignKeyPressedCB`(CAPTURE 단계
  키 컨트롤러, `TGtk4Widget.InitializeWidget`에서 부착 — 폼은 GtkWindow 에(`4a9cadf`), 나머지는 GetContainerWidget 에)가
  csDesigning일 때 키를 디자이너로 전달(GtkEventKey → LM_KEYDOWN →
  Designer.IsDesignMsg)하고 소비. 런타임 no-op.
- **클릭**: `Gtk4LegacyEventCB`(마우스)는 디자인 모드에서 이벤트를 소비하지
  않으므로 네이티브 위젯이 클릭 시 상태를 바꿈. 확립된 패턴(이미
  `TGtk4Button.ButtonClicked`에 있던)대로 상태변경 콜백에 `csDesigning` 가드
  추가: `Gtk4Toggled`(체크/라디오), `Gtk4EntryChanged`(스핀),
  `Gtk4ECB_EntryChanged/ButtonClicked/SelectionChanged`(콤보),
  `Gtk4RangeChanged`(트랙바), `Gtk4Calendar{Day,Month,Year}*`(캘린더),
  `Gtk4LB_SelectionChanged`/`Gtk4CLB_CheckToggled`/`Gtk4CV_SelectionChanged`/
  `Gtk4CV_CheckToggled`(리스트류). **노트북 switch-page는 의도적으로 미가드**
  (디자인 모드 탭 전환은 정상 동작, GTK2/Qt5 동일).

## 13. 그 밖의 GTK4 함정

- **notify::width/height, size-allocate 시그널 없음** (GTK4 < 4.12). 창 리사이즈는
  `notify::default-width/height`로 감지한다(`Gtk4WindowNotifyDefaultSizeCB`). 최대화·전체 화면·타일 상태에서는 기본 크기가 바뀌지 않으므로 GdkSurface 의 `layout` 신호로 본다(§9 의 N-252).
- **CSS max-width/max-height 미지원**(GTK3 전용). 최대 크기는
  `notify::default-size` 스냅백으로만 지킨다(`Gtk4WindowNotifyDefaultSizeCB`). X11 WM_NORMAL_HINTS 에 최대 크기를 쓰면
  GTK 가 배치 때마다 다시 써서 창이 깜박인다(`306096f`).
- **창 파괴**: 토플레벨은 `gtk_window_destroy`, 그 외 `gtk_widget_unparent`.
  `TGtkWidget.destroy_`(unparent)는 토플레벨에서 hang.
- **이벤트 전파 단계**: 네이티브 위젯 내부 핸들러는 TARGET 단계 → LCL BUBBLE
  컨트롤러보다 먼저 실행. 선점 필요 시 CAPTURE 단계 컨트롤러 사용(§12.3 참고).
- **콜백 안전성**: Data→TGtk4Widget 캐스트 콜백은 반드시
  `Gtk4IsLiveWidgetPointer`/`CanSendLCLMessage`로 검증(파괴 중 freed 객체 접근 방지).
- **키 전파 순서**(2026-09-11 확정, GTK 4.6.9 소스): CAPTURE(root→target) → TARGET → BUBBLE(target→root). 같은 위젯·같은
  단계에선 **나중에 추가한 컨트롤러가 먼저**(`g_list_prepend`). 클래스 키 바인딩은 그 위젯의 BUBBLE. GtkText 의 키/IM 컨트롤러는
  TARGET. 포커스가 내부 자식(GtkText/행 위젯/토글버튼)에 있으면 부모의 BUBBLE 컨트롤러는 자식이 소비한 키를 못 받는다 →
  자식 위에 CAPTURE 컨트롤러로 선점(TEdit 는 delegate 기록기 재사용). **press 를 TRUE 로 소비하면 그 keyval 의 release 는
  같은 컨트롤러에서 GTK 가 자동으로 멈춘다**(`pressed_keys`) — KeyUp 을 직접 전달해야 함. `gdk_keyval_to_unicode` 는
  KP_Enter/ISO_Enter 에 0. `gtk_event_controller_get_current_event` 는 전달 뒤 재조회 금지(중첩 시 덮어씀).
- **자식 GObject 시그널**(selection model, adjustment, factory, IMContext 등)은
  base `DestroyWidget`의 `g_signal_handlers_disconnect_matched(FWidget)`가 못
  잡음 → 각 클래스가 `DetachEvents` override로 직접 해제.
- 타이머(`gtk4object.inc`): 메인 컨텍스트를 비우는 반복은 `Gtk4DrainMainContext` 로만 쓴다. `while g_main_context_pending` 을 직접 돌리면 처리가 간격보다 긴 타이머 하나가 그리기와 메시지를 모두 막는다.
- IDE 로그의 `no pascal code found (first token is )` in `unit1.pas` 는 Lazarus 원본의 동작이다(새 파일의 유닛 이름을 내용보다 먼저 정한다, `TUnitInfo.SetUnitName`). qt5 IDE 도 같고 해가 없다. 경로에 LCL 이 없다 — 고치지 않는다(2026-12-29 사용자 결정).
