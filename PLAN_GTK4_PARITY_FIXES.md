# PLAN: GTK4 위젯셋 Qt5 대비 부족분 수정

근거: `REVIEW_GTK4_VS_QT5_PARITY.md`(발견 등록부, 기준 커밋 `13958a5`). 이 문서는 그 등록부의 200행 전부에 처분을 정하고,
수정 순서·검증 수단·중단 조건을 정한다. 단계별 상세 설계는 그 단계에 착수할 때 코드를 다시 읽고 §5 에 덧붙인다.

**상태(2026-12-30): 구현 끝, 모두 커밋됨** — `39c35ac`·`12df181`·`cbc000d`, `8f1ae3c`·`c4d4e05`·`be8dcb3`, `b0ecb14`. 그 뒤의 작업은 `PLAN_GTK4_TEST_MATRIX.md`. 남은 것은 §7 의 사용자 실기 확인이다.
§3 의 표는 수정 전(`13958a5`)의 상태와 처분이고, 결과는 §5 에 있다.

## 1. 원칙 (회귀 방지)

1. **한 항목 = 한 최소 변경.** 항목마다 "원인 줄 → 바꿀 줄 → 영향 받는 호출처"를 코드에서 확인한 뒤에만 고친다. 주변 정리·이름 변경·서식 변경을 섞지 않는다.
2. **측정 먼저.** 수정 전에 그 항목을 판정하는 측정을 하네스에 넣고(없으면 추가) 수정 전 값·qt5 값·gtk2 값을 기록한다. 수정 후 같은 측정이 qt5(또는 문서화된 목표)와 같아져야 한다.
3. **처리기 안에서의 변경·행 재사용을 측정에 넣는다.** 통지를 새로 보내거나 순서를 바꾸는 항목은, 처리기가 항목을 지우거나 컨트롤을 다시 채우거나 컨트롤을 파괴하는 경우와, 스크롤·정렬 뒤 행이 재사용되는 경우를 측정에 포함한다(통지 뒤에는 객체를 다시 검증하고 그 뒤에 아무것도 만지지 않는다).
3a. **회귀 기준선.** 단계마다 수정 전후로 아래 하네스의 gtk4 로그를 통째로 비교한다. 의도한 줄 외에 달라진 줄이 있으면 원인을 밝히기 전에는 다음으로 가지 않는다.
   - `example_gtk4_msgmatrix_validation`(probe · input · c-* · eto), `example_gtk4_clipmatrix_validation`
   - `example_gtk4_keymatrix_validation`, `example_gtk4_mousematrix_validation`(기존 기준선·비교 스크립트 보유)
   - 단계가 건드리는 컨트롤의 기존 검증 예제(`example_gtk4_*_validation`)
4. **빌드 관문.** 단계마다 `make lcl LCL_PLATFORM=gtk4` 무오류 → 하네스 재빌드. 여러 단계가 쌓인 지점(§4 의 관문)에서 `make bigide LCL_PLATFORM=gtk4` 와 IDE 기동 스모크(Xvfb).
5. **수정 범위는 `lazarus/lcl/interfaces/gtk4`.** LCL 공통 코드는 건드리지 않는다. 공통 코드 결함으로 드러나면 그 항목을 멈추고 근거를 적어 사용자 결정으로 넘긴다(메모: 세 위젯셋 재현 → 최소 수정 조건). `ide/` 는 손대지 않는다.
6. **이미 확정된 금지 사항을 지킨다**(메모 `gtk4-key-input-architecture`, `gtk4-recurring-pitfalls`): 런타임 키 컨트롤러의 창 이관 금지, entry 에서 keyval 로 문자 이벤트 생성 금지, IM 무간섭, 콜백의 Data 는 `Gtk4IsLiveWidgetPointer` 검증, 자식 GObject 신호는 `DetachEvents` 에서 해제, 좌표 왕복 대칭 유지.
7. **되돌림 지점.** 커밋은 사용자 요청이 있을 때만 한다. 그래서 단계마다 시작 전 상태의 `git diff` 를 패치 파일로 남기고(단계 단위로 되돌릴 수 있게), 단계가 관문을 통과하지 못하면 그 단계의 변경만 되돌린다. `git diff` 는 미추적 파일을 담지 않으므로 새로 만든 하네스 파일은 §8 목록에 적는다.
8. **교차 검토.** 이 계획서와, 단계마다 설계+변경분(diff)을 codex(gpt-6.2-sol · medium, 읽기 전용)에 넘긴다. 회신은 전부 원문을 열어 재확인하고 판정표(§6)에 남긴다.
9. **실기 의존 항목.** Xvfb 로 판정할 수 없는 항목(창 관리자·실제 드래그·다중 모니터·비 라틴 자판)은 구현하더라도 "실기 확인 대기"로 표시하고 사용자 확인 목록(§7)에 올린다. 실기 없이는 옳고 그름을 알 수 없고 틀렸을 때 피해가 큰 항목(P10 의 창 위치)은 구현 전에 멈춘다.

## 2. 처분 요약

| 처분 | 단계 | 행 수 | 검증 |
| --- | --- | --- | --- |
| 수정 | P1 통지 누락 | 13 | msgmatrix probe·probe2·input |
| 수정 | P2 목록 컨트롤 | 4 | msgmatrix probe·probe2·input, listcombo 예제 |
| 수정 | P3 클립보드·편집 | 5 | clipmatrix, msgmatrix probe2, editmemo 예제 |
| 수정 | P4 키 코드 | 6 | msgmatrix input, keymatrix 기준선 |
| 수정 | P5a 마우스 배달 | 7 | msgmatrix input, mousematrix 기준선 |
| 수정 | P5b 확장 버튼 뒤 오배달(GTK 암묵 그랩) | 1 | 격리 재현 프로그램으로 우회책을 먼저 증명 |
| 수정 | P6 GDI 정확성 | 19 | msgmatrix c-*·eto, 한 프로세스 연속 실행, 화면 캡처 |
| 수정 | P7 WinAPI 소규모 | 6 | msgmatrix probe |
| 수정 | P8a WS 소규모 | 16 | msgmatrix probe2·shot, 해당 예제 |
| 수정 | P8b 탭 페이지 식별 | 3 | page_status 예제 + 숨은 탭 측정 추가 |
| 수정 | P9 파일 드롭 | 2 | 코드 + 실기 확인 대기 |
| 수정 | P10 창 관리(X11) | 14 | 격리한 창 관리자(mutter)에서 측정, 실기 확인 대기 |
| 개별 계획 뒤 수정 | P12 개별 계획 대상 | 88 | 항목별 |
| 수정하지 않음 | — 수정하지 않음 | 16 | — |

P11 은 문서 정정이다(등록부 §M 의 M9 + `TODO.md`/`LCL_GTK4_DEV.md` 갱신). 코드 단계가 끝난 뒤 한 번에 한다. **완료(2026-12-25)**: M9 의 다섯 곳(`ANAYLIZE_gtk4_need_implementation.md` 의 Triple Click 행, `LCL_GTK4_DEV.md` 세션 16 의 StayOnTop, 감사 문서의 `ItemSetImage`·ShowInTaskbar·StaticText 행)에 그때의 서술이 틀렸다는 것과 지금 상태를 적었고, `TODO.md` 에 J 절, `LCL_GTK4_DEV.md` 에 §12 를 더했다.

순서의 근거: 앞 단계일수록 변경 지점이 좁고 Xvfb 실측으로 결과를 확정할 수 있다. P4·P5 는 입력 경로(최근 3회 수정된 민감 구간)라 기준선 하네스가 있는 상태에서 P1–P3 뒤에 한다.
P6 은 그리기 전반에 닿으므로 항목별 격리 측정이 있는 것부터 한다. P9·P10 은 실기 확인이 필요해 뒤에 둔다.

## 3. 항목별 처분

### P1 — 통지 누락

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| E-NT-03 | MISSING | 실측 | 상 | `csDropDownList` 콤보가 선택 시 `LM_CHANGED` 만 보낸다 | `gtk4wsstdctrls.pp:868-870, gtk4widgets.pas:13252-13264` |
| E-NT-04 | MISSING | 실측 | 중 | `csDropDownList` 콤보에 `OnDropDown`/`OnCloseUp` 이 없다(실측: gtk4 0회, qt5·gtk2 발생) | `gtk4widgets.pas:12632, gtk4widgets.pas:13366-13536` |
| E-NT-14 | MISSING | 실측 | 상 | ListView 체크 상자를 눌러도 `OnItemChecked` 가 발생하지 않는다(실측: `Checked` 는 바뀌나 이벤트 0회; qt5·gtk2 1회) | `gtk4widgets.pas:10448-10450, gtk4wscomctrls.pp:870` |
| E-NT-13 | DIFFERS | 실측 | 중 | ListView 선택 해제 통지가 `uOldState=0` 으로 가서 LCL 이 무시한다 | `gtk4widgets.pas:10738-10741, gtk4widgets.pas:11123` |
| N-02 | MISSING | 실측 | 중 | ListView 항목을 코드로 선택하면(`Items[i] | `gtk4widgets.pas:10730-10741` |
| E-NT-09 | DIFFERS | 실측 | 중 | 체크박스 상태를 코드로 바꾸면 `OnChange` 가 2회 발생한다(실측 `Checked := True` → gtk4 2, qt5·gtk2 1) | `gtk4wsstdctrls.pp:1712-1717, gtk4widgets.pas:13835-13851` |
| E-NT-10 | MISSING | 실측 | 중 | `AllowGrayed` 순환이 없다 | `gtk4widgets.pas:13787-13802, gtk4widgets.pas:13827` |
| W-12 | MISSING | 실측 | 중 | `AllowGrayed` 미사용(E-NT-10 과 같은 항목) | `gtk4widgets.pas:13799` |
| N-01 | DIFFERS | 실측 | 중 | 콤보(`csDropDownList`)가 핸들 생성 시 `OnChange` 를 1회 발생시킨다(실측: 시작 직후 `Change idx=0`; qt5·gtk2 없음) | `gtk4widgets.pas:13252-13264` |
| N-03 | DIFFERS | 실측 | 중 | ListView 항목의 `Checked := True` 가 화면에 표시되지 않았다(화면 캡처 1회, 값은 `True` 로 읽힘) | `gtk4widgets.pas:12343-12345` |
| E-NT-06 | DIFFERS | 코드 | 하 | 편집 콤보에서 이미 선택된 항목을 다시 고르면 `LM_CHANGED` 가 간다 | `gtk4widgets.pas:12846-12851` |
| E-NT-19 | DIFFERS | 코드 | 하 | TCalendar `SetDateTime` 이 가드 없이 변경 통지를 낸다 | `gtk4wscalendar.pp:198-206, gtk4widgets.pas:7809` |
| E-NT-08 | DIFFERS | 코드 | 중 | TCheckListBox 가 bind 때마다 `toggled` 처리기를 다시 연결한다(주석은 "GTK 가 중복 제거"라 하나 GLib 은 하지 않음 | `gtk4widgets.pas:10112-10114, gtk4widgets.pas:10386-10389` |

### P2 — 목록 컨트롤

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| W-20 | MISSING | 실측 | 상 | `Sorted := True` 인 TListBox/TComboBox 에 `Items | `gtk4private.pas:757-761` |
| W-19 | DIFFERS | 실측 | 중 | 단일 선택 TListBox 가 처음부터 0번을 선택하고 `ItemIndex := -1` 로 해제되지 않는다 | `gtk4widgets.pas:10143` |
| N-04 | DIFFERS | 실측 | 중 | TListBox `ItemRect`/`ItemAtPos` 가 내용이 뷰포트보다 짧을 때 틀린다(행 높이 = adjustment upper ÷ 항목 수) | `gtk4wsstdctrls.pp:625-668` |
| W-23 | PARTIAL | 코드 | 하 | 편집 콤보에 타이핑한 뒤 `ItemIndex` 가 예전 값으로 남는다 | `gtk4widgets.pas:12420-12424` |

### P3 — 클립보드·편집

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| C-CL-03 | DIFFERS | 실측 | 상 | `ClipboardGetData` 가 시한 없는 중첩 메인 루프로 기다린다 | `gtk4winapi.inc:198-315` |
| C-CL-01 | DIFFERS | 실측 | 중 | `Clipboard | `gtk4winapi.inc:432-514` |
| C-CL-08 | DIFFERS | 코드 | 중 | 복사할 때마다 합성 제공자의 참조 하나가 해제되지 않는다 | `gtk4winapi.inc:500-506` |
| C-DD-14 | DIFFERS | 코드 | 중 | `PasteFromClipboard`/`CutToClipboard` 에 `ReadOnly` 검사가 없다 | `gtk4wsstdctrls.pp:1318-1334` |
| W-22 | DIFFERS | 코드 | 하 | TMemo `SelStart` 가 선택 시작이 아니라 캐럿(insert 표시) 위치다 | `gtk4wsstdctrls.pp:1485-1487` |

### P4 — 키 코드

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| E-IN-03 | DIFFERS | 실측 | 상 | `GdkKeyToLCLKey` 가 0xFF 이하 keyval 을 그대로 VK 로 반환한다 | `gtk4procs.pas:668-669, gtk4widgets.pas:4086-4089` |
| E-IN-05 | MISSING | 실측 | 중 | Alt, Pause, CapsLock, Super 가 `OnKeyDown`/`OnKeyUp` 으로 오지 않는다(실측 4종; ScrollLock·Print·AltGr·Help 는 코드상 같은 누락) | `gtk4procs.pas:671-703, gtk4widgets.pas:4097-4098` |
| E-IN-04 | MISSING | 코드 | 중 | 0xFF 초과 keyval 가운데 표에 없는 것(키릴·그리스 문자 등)은 `VK_UNKNOWN` 이라 키 메시지 블록을 건너뛴다 → 해당 자판에서 단축키·`OnKeyDown` 없음(문자 입력 전달은 | `gtk4procs.pas:670-703, gtk4widgets.pas:4182` |
| E-IN-06 | DIFFERS | 실측 | 하 | `GetKeyState(VK_LBUTTON/RBUTTON/MBUTTON)` 이 누른 중에도 거짓(qt5 는 참, gtk2 도 거짓) | `gtk4winapi.inc:3098, gtk4procs.pas:762-766` |
| A-WIN-13 | DIFFERS | 실측 | 하 | `GetKeyState` 의 마우스 버튼(E-IN-06) | `gtk4winapi.inc:3103-3108` |
| E-IN-10 | KNOWN | 코드 | 하 | 마우스·휠 메시지의 Alt 를 `GDK_META_MASK` 에서 읽는다(`ANAYLIZE_gtk4_need_implementation | `gtk4procs.pas:780-781, gtk4widgets.pas:2796-2797` |

### P5a — 마우스 배달

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| E-IN-02 | MISSING | 실측 | 상 | 확장 버튼(뒤로/앞으로)을 GDK 버튼 4·5 로 대응시켰는데 X11 에서는 8·9 로 온다 | `gtk4procs.pas:179-180, gtk4widgets.pas:4417-4427` |
| E-IN-01 | MISSING | 실측 | 중 | 빠른 3번째 이후 클릭은 누름 메시지가 없고 놓임만 온다 | `gtk4widgets.pas:1807-1812, gtk4widgets.pas:4396-4493` |
| E-IN-09 | DIFFERS | 실측 | 중 | 버튼 놓임 메시지의 Keys 에 놓은 버튼이 남는다 | `gtk4widgets.pas:4389` |
| E-IN-08 | DIFFERS | 실측 | 중 | `LM_CONTEXTMENU` 가 눌린 컨트롤에만 가고 부모로 올라가지 않는다 | `gtk4widgets.pas:4518-4541` |
| E-IN-15 | DIFFERS | 코드 | 하 | 더블클릭 판정 이력에 컨트롤 정보가 없다(버튼·시각·좌표만) | `gtk4widgets.pas:1792-1800` |
| E-IN-17 | DIFFERS | 코드 | 하 | 휠 델타가 항상 ±120 이다(크기 정보 버림) | `gtk4widgets.pas:2774-2788` |
| E-IN-07 | MISSING | 실측 | 하 | `LM_MOUSEENTER`/`LM_MOUSELEAVE` 가 실측에서 오지 않았다(TPanel; qt5 는 옴, gtk2 도 안 옴) | `gtk4widgets.pas:1911-1947, gtk4widgets.pas:5088-5110` |

### P5b — 확장 버튼 뒤 오배달(GTK 암묵 그랩)

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| E-IN-14 | DIFFERS | 실측 | 상 | 확장 버튼(8·9) 클릭 직후의 다음 버튼 누름·놓임이 직전에 눌렸던 컨트롤로 배달된다 | `gtk4widgets.pas:4417-4427` |

### P6 — GDI 정확성

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| A-GDI-07 | DIFFERS | 실측 | 상 | `CombineRgn` 이 결과가 빈 영역이면 대상을 바꾸지 않고, `RGN_COPY` 가 Src2 를 복사한다 | `gtk4winapi.inc:574-575, gtk4winapi.inc:1946-1972` |
| A-GDI-12 | DIFFERS | 실측 | 상 | `SetBkColor` 가 선택된 브러시(공유·스톡일 수 있음)의 색을 바꾼다 | `gtk4winapi.inc:4750-4751` |
| A-GDI-14 | DIFFERS | 실측 | 상 | 펜 위치가 cairo 현재점이라 도형을 그리면 사라진다 | `gtk4objects.pas:2698` |
| A-GDI-21 | MISSING | 실측 | 상 | `Screen | `gtk4winapi.inc:1725-1726, gtk4objects.pas:790` |
| A-GDI-25 | DIFFERS | 실측 | 중 | 폭 1px 타원을 그리면 cairo 오류 상태가 남아 이후 그리기가 모두 무시된다(실측: 그 뒤 `FillRect` 가 그려지지 않음) | `gtk4winapi.inc:1612-1614, gtk4objects.pas:1922` |
| A-GDI-23 | PARTIAL | 실측 | 중 | `ExtTextOut` 에 `ETO_OPAQUE` + `nil` 사각형을 주면 접근 위반(실측: gtk4 `EAccessViolation`, qt5·gtk2 정상) | `gtk4winapi.inc:2160-2166` |
| A-GDI-15 | DIFFERS | 실측 | 중 | `SetWindowOrgEx` 를 두 번 부르면 누적된다 | `gtk4winapi.inc:5478-5482` |
| A-GDI-08 | DIFFERS | 실측 | 중 | `FillRgn` 이 브러시 인자를 무시하고 현재 브러시로 경계 상자를 채운다 | `gtk4winapi.inc:2354-2355` |
| A-GDI-05 | DIFFERS | 실측 | 중 | `CreateEllipticRgn` 이 원점이 0 이 아니면 틀린다 | `gtk4objects.pas:576-600` |
| A-GDI-06 | DIFFERS | 실측 | 중 | `CreateRoundRectRgn` 같은 원점 문제(실측 상자 (10,10,40,30))·`nH` 무시 | `gtk4objects.pas:525-562` |
| A-GDI-30 | DIFFERS | 실측 | 하 | 비트맵 DC 의 `GetDeviceCaps(HORZRES/VERTRES)` 가 0(실측; qt5·gtk2 는 비트맵 크기) | `gtk4objects.pas:2617-2631, gtk4lclintf.inc:1139-1148` |
| A-GDI-09 | PARTIAL | 실측 | 하 | `RectVisible` 이 항상 참(실측) | `gtk4winapi.inc:4460-4466` |
| A-GDI-18 | DIFFERS | 실측 | 하 | `GetObject(글꼴)` 이 밑줄·취소선을 잃는다(실측 0/0, qt5·gtk2 255/255) | `gtk4objects.pas:684-690` |
| A-GDI-20 | PARTIAL | 실측 | 하 | `GetTextMetrics` 의 `tmUnderlined`/`tmStruckOut`/`tmPitchAndFamily` 가 0(실측; gtk2 도 0, qt5 만 채움) | `gtk4winapi.inc:3719-3754` |
| A-GDI-19 | DIFFERS | 코드 | 중 | `lfWeight = FW_DONTCARE(0)` 을 Pango 굵기 0 으로 적용한다(gtk2 는 가드) | `gtk4objects.pas:840` |
| A-GDI-13 | DIFFERS | 코드 | 중 | 브러시를 준 `FillRect` 가 DC 를 `BkMode=OPAQUE` 로 남긴다 | `gtk4objects.pas:2329-2333, gtk4objects.pas:1879` |
| A-GDI-24 | DIFFERS | 코드 | 하 | `ExtCreatePen` 이 `ColorToRGB` 를 건너뛴다(시스템 색 펜), 대시 길이가 폭과 무관 | `gtk4winapi.inc:2015, gtk4objects.pas:1589-1592` |
| A-GDI-26 | DIFFERS | 코드 | 하 | `RoundRect` 정규화·반지름 제한 없음 | `gtk4objects.pas:2393-2419` |
| A-GDI-10 | MISSING | 실측 | 중 | `TBrush | `gtk4winapi.inc:694-701, gtk4objects.pas:1526-1530` |

### P7 — WinAPI 소규모

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| A-WIN-04 | DIFFERS | 실측 | 하 | `EnableWindow` 반환값이 반대다 | `gtk4winapi.inc:1630` |
| A-WIN-11 | DIFFERS | 코드 | 하 | `GetScrollBarSize` 가 숨은 막대에 0 을 주고 `SM_CXVSCROLL` 을 가로 막대로 대응시킨다 | `gtk4winapi.inc:3301-3311` |
| A-WIN-07 | DIFFERS | 코드 | 하 | `GetActiveWindow` 가 `Screen | `gtk4winapi.inc:2469-2475` |
| E-WA-04 | DIFFERS | 코드 | 하 | `WindowState := wsNormal/wsMaximized` 가 전체 화면을 해제하지 않는다 | `gtk4widgets.pas:14680-14686` |
| A-WIN-05 | DIFFERS | 코드 | 하 | `ShowWindow` 상태 전환이 전체 화면을 해제하지 않는다(E-WA-04) | `gtk4widgets.pas:14680-14689` |
| E-WA-11 | DIFFERS | 코드 | 하 | `Application | `gtk4object.inc:657-663` |

### P8a — WS 소규모

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| W-13 | MISSING | 실측 | 하 | TScrollBox/TCustomControl 의 `BorderStyle` 테두리가 생성 때 적용되지 않는다(화면 캡처: qt5 는 테두리 있음, gtk4 없음) | `gtk4wscontrols.pp:849, gtk4wsforms.pp:160` |
| W-14 | PARTIAL | 코드 | 하 | TStaticText `BorderStyle` 이 생성 때 적용되지 않는다(감사 문서 3411행과 어긋남) | `gtk4widgets.pas:7940, gtk4wsstdctrls.pp:1601-1608` |
| W-15 | MISSING | 코드 | 하 | TStaticText `ShowAccelChar` 무시 | `gtk4widgets.pas:7931` |
| W-16 | DIFFERS | 코드 | 하 | 그룹 상자 캡션의 `_` 가 그대로(또는 `__` 로) 보인다 | `gtk4widgets.pas:6246, gtk4objects.pas:2788-2789` |
| W-30 | DIFFERS | 코드 | 중 | 페이지 캡션을 Pango 마크업으로 넣는다(`<`, `&` 가 든 캡션이 깨질 수 있음) | `gtk4widgets.pas:8211-8212` |
| W-09 | DIFFERS | 코드 | 중 | TColorDialog 결과의 최상위 바이트에 알파가 들어갈 수 있다(GTK 동작은 미실측) | `gtk4widgets.pas:16245` |
| W-17 | PARTIAL | 코드 | 중 | 네이티브 위젯 글꼴의 `fsUnderline`/`fsStrikeOut` 무시 | `gtk4widgets.pas:5549-5581` |
| W-25 | MISSING | 코드 | 하 | TMemo `TextHint`·실행 중 `BorderStyle` 변경 무동작 | `gtk4wsstdctrls.pp:1315, gtk4widgets.pas:7188` |
| I-15 | DIFFERS | 코드 | 중 | 파일 대화상자 버튼 문구가 영어 고정(`Open`/`Save` 등) | `gtk4widgets.pas:15972-15990` |
| W-32 | DIFFERS | 코드 | 중 | ListView `SetSort` 가 items-changed 만 내는데 코드 주석은 그것으로 재바인딩되지 않는다고 적는다 | `gtk4wscomctrls.pp:1534, gtk4widgets.pas:12058` |
| W-33 | PARTIAL | 코드 | 중 | `ItemSetImage` 가 다시 그리기만 요청(감사 문서 838행과 어긋남) | `gtk4widgets.pas:12142-12145` |
| W-35 | PARTIAL | 코드 | 중 | 실행 중 `Checkboxes` 전환이 재바인딩되지 않는다 | `gtk4widgets.pas:12343-12345, gtk4wscomctrls.pp:523` |
| W-37 | PARTIAL | 실측 | 하 | ListView `DisplayRect` 가 `drIcon`/`drLabel` 구분 없이 같은 사각형을 준다(실측; qt5 는 구분) | `gtk4wscomctrls.pp:780-789, gtk4widgets.pas:10618` |
| E-NT-16 | PARTIAL | 코드 | 하 | 소유자 그리기 상태가 `odBackgroundPainted` 와 `odSelected` 뿐이다(`odFocused`/`odDisabled`/`odHotLight` 없음) | `gtk4widgets.pas:13283-13285, gtk4widgets.pas:10774-10775` |
| W-11 | PARTIAL | 인용 | 중 | 트레이 메뉴가 한 번 만든 사본이고 캡션의 `&` 가 그대로 보인다(I-07) | `gtk4wstrayicon.pas:593-594` |
| E-NT-11 | MISSING | 코드 | 중 | 탭 닫기 버튼이 없는데 `nbcShowCloseButtons` 를 지원한다고 보고한다(감사 문서 655행에도 의문으로 기록) | `gtk4wscomctrls.pp:1888, gtk4wscomctrls.pp:2110-2123` |

### P8b — 탭 페이지 식별

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| W-27 | DIFFERS | 코드 | 중 | `SetPageIndex` 가 LCL 인덱스를 그대로 노트북에 넘긴다(숨은 탭이 있으면 어긋남) | `gtk4wscomctrls.pp:2051, gtk4widgets.pas:8720` |
| W-28 | DIFFERS | 코드 | 중 | `RemovePage` 가 보이는 인덱스를 LCL 인덱스로 취급 | `gtk4wscomctrls.pp:1846, gtk4widgets.pas:8664` |
| E-NT-12 | DIFFERS | 코드 | 중 | `switch-page` 처리기는 `InUpdate` 를 확인하지만(`gtk4widgets | `gtk4wscomctrls.pp:1772-1788, gtk4widgets.pas:8601` |

### P9 — 파일 드롭

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| C-DD-01 | DIFFERS | 코드 | 상 | 파일 드롭 대상의 동작 마스크가 `[GDK_ACTION_COPY, GDK_ACTION_MOVE]` 집합으로 전달되는데 바인딩의 서수가 1·2라 비트값 6(MOVE+LINK)이 된다 | `gtk4wsforms.pp:522-523, lazgdk4.pas:2905-2915` |
| C-DD-03 | DIFFERS | 코드 | 하 | `GdkFileList` 만 파일로 인정하고 로컬 경로가 없는 항목은 건너뛴다 | `gtk4wsforms.pp:479-485` |

### P10 — 창 관리(X11)

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| E-WA-05 | PARTIAL | 코드 | 중 | 핸들 생성 때 `BorderStyle` 은 장식 유무만 반영되고(`gtk4widgets | `gtk4wsforms.pp:213, gtk4widgets.pas:14848` |
| W-01 | MISSING | 코드 | 중 | 폼 생성 때 `BorderStyle` → 크기 조절 가능 여부 미적용(E-WA-05) | `gtk4wsforms.pp:213, gtk4wsforms.pp:575` |
| W-02 | MISSING | 인용 | 중 | 폼 생성 때 `BorderIcons` 미적용(E-WA-05) | `gtk4wsforms.pp:548, gtk4widgets.pas:14637` |
| E-WA-09 | MISSING | 코드 | 중 | `GetRealPopupParent` 결과가 생성 시 적용되지 않는다(`PopupMode`/`PopupParent` 를 핸들 생성 전에 지정한 경우 transient-for 없음) | `gtk4wsforms.pp:352-372` |
| W-03 | MISSING | 코드 | 중 | 핸들 생성 전에 지정한 `PopupParent` 가 transient-for 가 되지 않는다(E-WA-09) | `gtk4wsforms.pp:684` |
| E-WA-08 | MISSING | 코드 | 하 | `ShowInTaskBar` 가 빈 바인딩으로 끝난다 | `gtk4wsforms.pp:597-619, gtk4widgets.pas:14257-14261` |
| W-04 | BACKEND_LIMIT | 코드 | 하 | `SetShowInTaskbar` 빈 바인딩(E-WA-08) | `gtk4wsforms.pp:618, gtk4widgets.pas:14260` |
| E-WA-06 | BACKEND_LIMIT | 코드 | 중 | `fsStayOnTop` 이 장식 있는 폼에서 효과가 없다(GTK 4 | `gtk4wsforms.pp:578-585, gtk4object.inc:665-739` |
| A-WIN-22 | BACKEND_LIMIT | 코드 | 중 | `AppRemoveStayOnTopFlags`/`AppRestoreStayOnTopFlags` 가 목록만 관리한다(E-WA-06) | `gtk4object.inc:693-697, gtk4wsforms.pp:581` |
| I-18 | PARTIAL | 코드 | 중 | StayOnTop 해제·복원이 목록만 관리(E-WA-06) | `gtk4object.inc:665-700, gtk4wsforms.pp:259-266` |
| E-WA-07 | BACKEND_LIMIT | 코드 | 중 | 폼·응용 아이콘이 적용되지 않는다(`set_icon` 바인딩이 빈 본문) | `gtk4widgets.pas:14241-14247, lazgtk4.pas:18558-18562` |
| E-WA-03 | MISSING | 코드 | 중 | 최소화가 보고되지 않는다(`SIZE_MINIMIZED`, `IntfAppMinimize` 없음; 메인 폼의 `SIZE_RESTORED` 에서 `IntfAppRestore` 는 부른다) → `OnWi | `gtk4widgets.pas:14313-14315` |
| E-WA-01 | MISSING | 실측 | 상 | 장식 있는 최상위 폼을 위젯셋이 배치하지 않는다(`XMoveWindow` 는 장식 없는 창에만) | `gtk4widgets.pas:15112-15119, lazgtk4.pas:18437-18441` |
| A-WIN-03 | PARTIAL | 코드 | 상 | 장식 있는 최상위 창 이동이 무동작이다(E-WA-01 과 같은 원인) | `gtk4winapi.inc:5522, gtk4widgets.pas:15118-15119` |

### P12 — 개별 계획 대상

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| E-NT-01 | DIFFERS | 실측 | 중 | 스크롤되는 컨트롤이 `SB_THUMBTRACK` 만 보낸다 | `gtk4widgets.pas:9388, gtk4widgets.pas:9448` |
| E-NT-02 | DIFFERS | 실측 | 하 | TScrollBar 의 `OnScroll` 이 `scPosition` 만 온다(문서화된 한계) | `gtk4widgets.pas:7626-7628` |
| E-NT-05 | MISSING | 코드 | 중 | 소유자 그리기 편집 콤보에 그리기·측정 통지가 없다(팩토리가 GtkLabel 만 만든다) | `gtk4widgets.pas:12694, gtk4widgets.pas:12484-12509` |
| E-NT-07 | MISSING | 코드 | 중 | TListBox/TCheckListBox 소유자 그리기(`LM_DRAWLISTITEM`/`LM_MEASUREITEM`)가 없다 | `gtk4widgets.pas:10146-10169, gtk4widgets.pas:9976-10001` |
| W-26 | PARTIAL | 인용 | 중 | 리스트 상자·편집 콤보 소유자 그리기 없음(E-NT-05/07) | `gtk4widgets.pas:9981` |
| E-NT-17 | MISSING | 코드 | 중 | TStatusBar `psOwnerDraw` 패널에 `LM_DRAWITEM` 이 없다 | `gtk4widgets.pas:6080-6108` |
| E-NT-18 | MISSING | 코드 | 중 | TMainMenu 에서 하위 메뉴를 가진 항목은 열릴 때 `LM_ACTIVATE`(`OnClick`)가 없다 → 열릴 때 하위 항목을 채우는 코드가 동작하지 않음 | `gtk4wsmenus.pp:326-335, gtk4widgets.pas:9017-9031` |
| W-06 | MISSING | 코드 | 중 | 하위 메뉴를 가진 항목의 `Enabled`·아이콘·열림 시 `OnClick` 이 반영되지 않는다(E-NT-18) | `gtk4wsmenus.pp:332, gtk4widgets.pas:9029` |
| I-01 | PARTIAL | 코드 | 중 | 테마 요소 중 콤보·편집·스핀·진행 막대·스크롤 막대·트랙 막대·상태 표시줄·리바·리스트뷰·탭·창 틀·그룹 상자는 기본 구현으로 넘어가 아무것도 그리지 않는다(이 요소를 `ThemeServices` | `gtk4themes.pas:403-404` |
| I-02 | PARTIAL | 코드 | 중 | TSplitter/TCoolBar 손잡이 무늬가 그려지지 않는다 | `gtk4wsfactory.pas:403` |
| I-04 | MISSING | 인용 | 하 | `ThemeServices | — |
| I-06 | PARTIAL | 코드 | 중 | `GetStockImage` 없음(대화상자·버튼의 네이티브 아이콘 대신 LCL 내장 그림) | — |
| I-07 | PARTIAL | 코드 | 중 | 트레이 팝업 메뉴가 한 번 만든 DBusMenu 사본이다: 항목 변경 미반영, `OnPopup` 없음, 항목마다 TMenuItem 포인터를 그대로 보관(항목 해제 뒤 클릭 시 위험) | `gtk4wstrayicon.pas:560-571` |
| C-DD-02 | DIFFERS | 코드 | 중 | 드롭 대상이 폼 위젯 하나뿐이라, 자체 텍스트 드롭 대상을 가진 TEdit/TMemo 위에 떨어진 드롭은 원본이 텍스트 형식도 함께 제안할 때 자식이 먼저 받을 수 있다(형식·동작이 맞을 때만 경쟁 | `gtk4wsforms.pp:526` |
| C-DD-04 | PARTIAL | 코드 | 중 | `WidgetSet | `gtk4winapi.inc:4839-4847, gtk4procs.pas:1284-1298` |
| A-WIN-15 | PARTIAL | 인용 | 중 | `SetCursor` 가 override 커서가 아니다(C-DD-04) | `gtk4winapi.inc:4843-4846, gtk4procs.pas:1289-1294` |
| C-DD-05 | DIFFERS | 코드 | 중 | `WindowFromPoint` 가 창 목록 순서로 첫 일치를 반환한다(쌓임 순서 아님) | `gtk4winapi.inc:5886-5951` |
| A-WIN-06 | DIFFERS | 코드 | 중 | `WindowFromPoint` 쌓임 순서 무시(C-DD-05) | `gtk4winapi.inc:5886-5951` |
| C-DD-06 | PARTIAL | 코드 | 중 | 도킹 미리보기 창을 만들기만 하고 위치를 지정하지 않는다 | `gtk4lclintf.inc:47-74, gtk4widgets.pas:15483` |
| C-DD-10 | DIFFERS | 코드 | 중 | TEdit/TMemo 의 `CutToClipboard`/`CopyToClipboard`/`PasteFromClipboard` 가 네이티브 동작이 아니라 LCL 텍스트 재기록이다 | `gtk4wsstdctrls.pp:1318-1334, gtk4widgets.pas:6937-6955` |
| C-DD-11 | DIFFERS | 코드 | 중 | `PopupMenu` 가 있어도 GtkText/GtkTextView 의 기본 컨텍스트 메뉴를 막는 코드가 없다(두 메뉴가 함께 뜰 가능성 | `gtk4widgets.pas:4518-4540` |
| C-DD-12 | DIFFERS | 코드 | 하 | 편집 가능한 콤보에는 `LM_CUT`/`LM_COPY`/`LM_PASTE` 전달이 없다(TEdit/TMemo 에는 있고 qt5 보다 많이 보냄) | `gtk4widgets.pas:6441-6467` |
| C-DD-13 | DIFFERS | 코드 | 하 | 편집 컨트롤의 네이티브 텍스트 드래그 앤 드롭이 켜진 채다(qt5 는 끔) | `gtk-4.6.9/gtk/gtktext.c:1893`(GTK 자체 드롭 대상; 위젯셋에 끄는 코드 없음) |
| E-IN-11 | PARTIAL | 코드 | 중 | 마우스 캡처는 기록되고, 캡처한 조상의 이동 메시지만 소유 판정을 건너뛴다(`gtk4widgets | `gtk4widgets.pas:4029-4047, gtk4winapi.inc:4532-4533` |
| E-IN-13 | MISSING | 코드 | 하 | 터치 이벤트를 마우스 메시지로 바꾸는 분기가 없다 | `gtk4widgets.pas:1735-1948, gtk4widgets.pas:2056-2060` |
| E-IN-16 | DIFFERS | 코드 | 하 | 버튼 누름·놓임은 큐에 넣어 메인 루프 반복 뒤에 배달하고(`gtk4widgets | `gtk4widgets.pas:1855-1878`, `gtk4widgets.pas:1908-1909` |
| A-WIN-09 | PARTIAL | 코드 | 중 | `ScrollWindowEx` 가 픽셀을 옮기지 않고 무효화만 하며 `SW_SCROLLCHILDREN` 을 무시한다 | `gtk4winapi.inc:4676-4679` |
| A-WIN-10 | DIFFERS | 코드 | 중 | `SetScrollInfo`→`GetScrollInfo` 가 범위·페이지를 그대로 돌려주지 않는다 | `gtk4winapi.inc:5210-5223` |
| A-GDI-01 | KNOWN | 실측 | 중 | `SetROP2`/`TPen | `gtk4winapi.inc:5044-5050, gtk4objects.pas:1563-1583` |
| A-GDI-02 | PARTIAL | 코드 | 중 | 블릿 ROP 는 `BLACKNESS`/`WHITENESS`/근사 `SRCINVERT` 만, 나머지는 `SRCCOPY` | `gtk4winapi.inc:5754-5777` |
| A-GDI-03 | PARTIAL | 코드 | 하 | 음수 크기의 뒤집기 `StretchBlt` 가 비트맵 간에는 아무것도 그리지 않는다 | `gtk4objects.pas:2127, gtk4winapi.inc:5779-5781` |
| A-GDI-04 | DIFFERS | 인용 | 하 | 위젯 DC 를 블릿·`Pixels` 원본으로 쓰면 창 내용이 아니다 | `gtk4winapi.inc:5782-5784, gtk4winapi.inc:2718-2730` |
| A-GDI-11 | DIFFERS | 코드 | 하 | 해치 브러시의 빈 칸이 항상 불투명 흰색 | `gtk4objects.pas:1425-1428` |
| A-GDI-16 | MISSING | 코드 | 하 | 맵 모드·창/뷰포트 범위는 저장만 되고 배율에 쓰이지 않는다 | `gtk4winapi.inc:4956-4987` |
| A-GDI-22 | PARTIAL | 코드 | 하 | `DrawText` 에 `DT_END_ELLIPSIS`/`DT_MODIFYSTRING` 없음, 탭은 공백 8칸 치환 | `gtk4winapi.inc:1209-1606` |
| A-GDI-27 | PARTIAL | 코드 | 하 | `DrawEdge` 가 `BF_DIAGONAL`/`BF_FLAT`/`BF_MONO` 를 무시 | `gtk4winapi.inc:1089-1207` |
| A-GDI-28 | PARTIAL | 코드 | 하 | `GradientFill` 삼각형 메시 미구현(gtk2 도 같음), 알파 무시 | `gtk4winapi.inc:2246-2250` |
| A-GDI-29 | DIFFERS | 인용 | 하 | `CreateIconIndirect` 가 `hbmMask` 를 무시 | `gtk4winapi.inc:826-841` |
| I-21 | PARTIAL | 인용 | 하 | `CreateIconIndirect` 마스크 무시(A-GDI-29) | `gtk4winapi.inc:826-841, gtk4lclintf.inc:1025-1110` |
| A-GDI-31 | DIFFERS | 코드 | 하 | `GetDeviceCaps` 의 DPI·물리 크기 식 | `gtk4winapi.inc:2834-2848` |
| A-GDI-33 | DIFFERS | 코드 | 하 | 32비트가 아닌 비트맵의 설명·형식이 저장된 pixbuf 와 맞지 않을 수 있다(미확정) | `gtk4objects.pas:1052-1073, gtk4lclintf.inc:570` |
| A-GDI-34 | DIFFERS | 인용 | 하 | 위젯 DC 의 `DrawFocusRect` 가 테마 외곽선에 의존, `Frame3d(bvNone)` 가 사각형을 줄이지 않음(미확정) | `gtk4objects.pas:2581-2586, gtk4winapi.inc:2379-2380` |
| I-19 | DIFFERS | 코드 | 중 | 마스크·비 32비트 비트맵의 RawImage 설명이 실제 픽셀 형식과 맞지 않을 수 있다(미확정, 실측 필요) | `gtk4lclintf.inc:525-526, gtk4objects.pas:1109-1111` |
| W-34 | MISSING | 코드 | 하 | `SubItemImages` 를 그리지 않는다 | `gtk4widgets.pas:10589-10592` |
| W-36 | MISSING | 인용 | 하 | `lvpAutoArrange`/`lvpWrapText` 무동작 | `gtk4wscomctrls.pp:519` |
| W-38 | DIFFERS | 코드 | 하 | `vsList` 가 열과 머리글을 가진다 | `gtk4widgets.pas:11481-11517, gtk4wscomctrls.pp:605-606` |
| W-31 | PARTIAL | 인용 | 하 | 탭 이미지가 `ImagesWidth`/PPI 를 무시 | `gtk4wscomctrls.pp:2137, gtk4widgets.pas:8300` |
| W-18 | PARTIAL | 인용 | 하 | 기본 글꼴 이름일 때 굵게 해제가 반영되지 않을 수 있다(미확정) | `gtk4widgets.pas:5558` |
| W-21 | MISSING | 코드 | 하 | 콤보 `SetStyle` 빈 본문(주석: LCL 이 `RecreateWnd` 함 | `gtk4wsstdctrls.pp:1039-1045` |
| W-24 | PARTIAL | 인용 | 하 | `ExtendedSelect` 무시(gtk2 도 같음) | `gtk4wsstdctrls.pp:813-823` |
| W-29 | MISSING | 코드 | 하 | `nbcTabsSizeable` 미보고 → `TabWidth`/`TabHeight` 무시 | `gtk4wscomctrls.pp:1888` |
| E-WA-02 | PARTIAL | 코드 | 하 | `LM_MOVE` 가 이동 이벤트가 아니라 조사로 간다(크기 변경 때, 그리고 최대 크기 제약이 있는 창은 프레임마다 | `gtk4widgets.pas:14613` |
| E-WA-12 | MISSING | 코드 | 하 | 세션 종료 통지(`OnQueryEndSession`/`OnEndSession`)가 없다 | `gtk4object.inc:138` |
| E-WA-13 | MISSING | 코드 | 하 | 테마·글꼴 변경 통지가 없다(시스템 색 캐시 갱신 없음) | `gtk4procs.pas:108, gtk4object.inc:379` |
| E-WA-14 | PARTIAL | 코드 | 하 | `GetSysColor` 가 일부 색만 테마에서 읽고 나머지는 고정 표 | `gtk4winapi.inc:3481-3506, gtk4procs.pas:980-981` |
| E-WA-15 | DIFFERS | 코드 | 하 | DPI 를 96×정수 배율로 계산한다(Xft DPI 무시) | `gtk4winapi.inc:2831-2849` |
| A-WIN-19 | DIFFERS | 인용 | 하 | `GetDeviceCaps(LOGPIXELS*)`(E-WA-15) | `gtk4winapi.inc:2834-2844` |
| E-WA-16 | PARTIAL | 코드 | 하 | 가상 화면·작업 영역·주 모니터 판정이 근사다 | `gtk4winapi.inc:3205-3213`, `gtk4winapi.inc:3635-3650` |
| A-WIN-16 | PARTIAL | 인용 | 하 | `GetSystemMetrics` 가상 화면 값(E-WA-16) | `gtk4winapi.inc:3635-3650` |
| A-WIN-18 | DIFFERS | 인용 | 하 | 모니터 0 을 주 모니터로 가정한다 | `gtk4winapi.inc:3210` |
| E-WA-17 | MISSING | 코드 | 하 | 다른 폼에서 메인 메뉴의 Alt+니모닉을 처리하는 전역 동작이 없다 | — |
| E-WA-19 | PARTIAL | 코드 | 하 | 최소화·모달 전환 때 힌트 창 정리(`HideAllHints`)가 없다 | `gtk4wsforms.pp:655-661` |
| E-WA-21 | DIFFERS | 코드 | 하 | `SetWindowPos` 의 z 순서 인자를 무시하고, `RedrawWindow(RDW_UPDATENOW)` 가 메인 루프를 돌린다(재진입) | `gtk4winapi.inc:5530-5531`, `gtk4winapi.inc:4491-4496` |
| A-WIN-02 | PARTIAL | 코드 | 하 | `SetWindowPos` 가 `HWND_TOP`/`HWND_BOTTOM`, `SWP_NOACTIVATE` 를 무시한다(E-WA-21 과 같은 지점) | `gtk4winapi.inc:5530-5531` |
| E-WA-22 | DIFFERS | 코드 | 하 | 응용 활성·비활성을 위젯 포커스 전환 + 50ms 타이머로 추정한다(동작 차이는 미확정) | `gtk4widgets.pas:2343-2352` |
| A-WIN-14 | DIFFERS | 코드 | 하 | 에뮬레이션 캐럿이 항상 불투명 검정이고 `CreateCaret` 의 비트맵 인자를 무시한다 | `gtk4object.inc:78-81, gtk4winapi.inc:734-750` |
| A-WIN-23 | DIFFERS | 코드 | 하 | `SetMenu` 미재정의: 메뉴의 `Owner` 가 폼이 아니면 메인 메뉴가 붙지 않는다(W-07) | `gtk4wsmenus.pp:950-960, gtk4winapi.inc:4790` |
| W-07 | MISSING | 코드 | 하 | `Owner` 가 폼이 아닌 TMainMenu 는 표시되지 않는다(A-WIN-23) | `gtk4wsmenus.pp:950` |
| A-WIN-20 | DIFFERS | 실측 | 하 | 테마 치수가 상수다(실측 `SM_CYMENU` gtk4 24 고정, qt5 22·gtk2 27 은 스타일에서 읽음) | `gtk4winapi.inc:3568-3585` |
| I-20 | DIFFERS | 실측 | 하 | `SM_CYMENU` 고정값(A-WIN-20) | `gtk4winapi.inc:3584-3585, gtk4wsimglist.pp:66-115` |
| I-03 | DIFFERS | 인용 | 하 | 창 캡션 버튼 요소는 `DrawFrameControl` 로 위임(그려지는지 미확정) | `gtk4themes.pas:360-369, gtk4winapi.inc:1074-1080` |
| I-05 | DIFFERS | 인용 | 하 | 테마 요소 크기가 상수 | `gtk4themes.pas:412-435` |
| I-10 | DIFFERS | 코드 | 하 | 힌트 창의 소유 창이 항상 메인 폼(모달 창 위 힌트의 쌓임 순서 문제 가능) | `gtk4widgets.pas:15711-15738, gtk4wsforms.pp:784-790` |
| I-14 | DIFFERS | 인용 | 하 | `InitialDir` 가 비었을 때의 대체 경로 없음, 저장 대화상자 `FileName` 의 경로 부분 무시(gtk2 도 같음) | `gtk4widgets.pas:15995-16000, gtk4wsdialogs.pp:1112-1126` |
| I-16 | PARTIAL | 인용 | 하 | `ofReadOnly`/`ofEnableSizing`/`ofViewDetail` 무시 | — |
| I-17 | DIFFERS | 코드 | 하 | 글꼴 대화상자가 `Font | `gtk4widgets.pas:16109-16145, gtk4wsdialogs.pp:449-493` |
| I-09 | DIFFERS | 인용 | 하 | 애니메이션 트레이 아이콘의 원본 핸들이 다르다 | `gtk4wstrayicon.pas:291-312, gtk4wstrayicon.pas:702-715` |
| E-WA-18 | DIFFERS | 실측 | 하 | `GetLCLCapability` 실측: gtk4 는 `lcTextHint` 외 기본값(gtk2 와 동일) | `gtk4int.pas:277-284, gtk4winapi.inc:2718-2730` |
| A-WIN-21 | DIFFERS | 실측 | 하 | `GetLCLCapability`(E-WA-18) | `gtk4int.pas:279-282, gtk4winapi.inc:2725-2727` |
| A-GDI-17 | DIFFERS | 코드 | 중 | `SaveDC`/`RestoreDC` 가 cairo 상태만 복원한다(펜·브러시·글꼴·BkMode 는 아님) | `gtk4winapi.inc:4621, gtk4objects.pas:201-211` |
| E-WA-10 | DIFFERS | 실측 | 중 | `GetWindowRect` 가 화면 좌표가 아니라 위젯 할당 사각형을 반환한다 | `gtk4winapi.inc:3865-3866, gtk4widgets.pas:5664-5670` |
| A-WIN-01 | DIFFERS | 실측 | 중 | `GetWindowRect`(E-WA-10) | `gtk4winapi.inc:3865-3866, gtk4winapi.inc:5906` |
| C-DD-09 | DIFFERS | 코드 | 하 | 포인터가 자기 창 밖에 있으면 `GetCursorPos` 가 화면 좌표로 보정되지 않는다 | `gtk4winapi.inc:2698-2715` |
| A-WIN-08 | DIFFERS | 인용 | 하 | `GetCursorPos` 창 밖 보정 없음(C-DD-09) | `gtk4winapi.inc:2698-2714, lazgtk4_compat.pas:529-531` |
| A-WIN-17 | MISSING | 코드 | 하 | 작업 영역이 보고되지 않는다(모니터 전체를 반환) | `gtk4winapi.inc:5813-5822, lazgdk4.pas:4858-4861` |
| W-05 | MISSING | 코드 | 중 | 체크 항목이 아닌 상태로 만들어진 메뉴 항목에 나중에 `Checked` 를 주면 상태 없는 액션이라 반영되지 않는다(GLib 동작은 미실측) | `gtk4widgets.pas:8936, gtk4wsmenus.pp:859` |
| W-08 | PARTIAL | 코드 | 하 | `ShortCutKey2` 를 무시한다 | `gtk4wsmenus.pp:814` |
| I-11 | MISSING | 코드 | 중 | 파일·폴더 대화상자의 `OnShow` 가 발생하지 않는다(위젯셋이 `DoShow` 를 부른다고 보고하지만 연결된 처리기 없음) | `gtk4wsdialogs.pp:1397, gtk4widgets.pas:15789` |

### 비수정 — 수정하지 않음

| ID | 판정 | 확인 | 심각도 | 요지 | gtk4 지점 |
| --- | --- | --- | --- | --- | --- |
| C-CL-04 | EQUIVALENT | 실측 | — | `OnRequest` 방식 소유(지연 제공)는 gtk4·qt5 모두 복사 시점에 데이터를 받아 굳힌다(gtk2 만 외부가 읽을 때 호출) | `gtk4winapi.inc:432-514` |
| C-CL-02 | EQUIVALENT | 실측 | — | 종료 시 클립보드 내용 보존: 세 위젯셋 모두 종료 뒤 내용이 사라지고 클립보드 관리자에 `SAVE_TARGETS` 를 요청하지 않는다(실측 S14, 관리자 대역 `cmgr` 가 요청을 기록하는지는 | `gtk4winapi.inc:432-514` |
| C-CL-06 | EQUIVALENT | 실측 | — | 텍스트(한글 포함)·HTML·PNG·사용자 형식의 쓰기와 읽기, PRIMARY 분리, 자기 내용 되읽기는 세 위젯셋이 같은 결과(S1·S2·S4·S6·S8·S10·S11·S12) | — |
| C-CL-07 | BACKEND_LIMIT | 실측 | — | `text/html` 만 제공하는 소유자(xclip)에서 `AsText` 가 gtk4 만 HTML 원문을 돌려준다(S9) | — |
| C-CL-05 | DIFFERS | 실측 | 하 | 형식 목록·바이트 세부 차이(실측): gtk4 는 `MULTIPLE` 대상이 없고(GDK4), `image/bmp` 가 566바이트(qt5·gtk2 438), 사용자 형식의 끝 NUL 은 gtk4· | `gtk4winapi.inc:317-392` |
| E-WA-20 | EQUIVALENT | 코드 | — | `AddProcessEventHandler` 가 등록만 되고 호출되지 않는다 | `gtk4lclintf.inc:1412-1421` |
| A-GDI-32 | EQUIVALENT | 실측 | — | `DCSetPixel` 이 대각선 획이라는 지적: 실측에서 해당 픽셀만 칠해지고 이웃은 그대로 → 차이 없음 | `gtk4objects.pas:1807-1810` |
| E-NT-15 | BACKEND_LIMIT | 코드 | 하 | ListView 의 `LVIS_FOCUSED` 통지가 없다(GTK 4 | `gtk4widgets.pas:12254-12259` |
| I-08 | BACKEND_LIMIT | 인용 | 하 | 트레이 아이콘 `GetCanvas`/`OnPaint` 미지원(SNI 방식 한계; A2-3) | — |
| I-12 | BACKEND_LIMIT | 코드 | 하 | `OnSelectionChange`/`OnFolderChange` 없음(네이티브 대화상자가 신호를 내지 않음, 코드 주석에 기록) | `gtk4wsdialogs.pp:1100-1101` |
| I-13 | BACKEND_LIMIT | 코드 | 하 | `ofOverwritePrompt` 를 끌 수 없다(네이티브 확인) | `gtk4wsdialogs.pp:663, gtk4widgets.pas:15955-16008` |
| W-10 | BACKEND_LIMIT | 코드 | 하 | 파일 대화상자 `OnSelectionChange`/`OnFolderChange` 없음(I-12) | `gtk4wsdialogs.pp:1100` |
| E-IN-12 | DIFFERS | 코드 | 하 | `SetFocus` 가 비활성 최상위 창을 활성화하지 않는다(의도, 코드 주석에 사유) | `gtk4winapi.inc:4926-4933, gtk4widgets.pas:5872-5885` |
| C-DD-07 | KNOWN | 코드 | 하 | 드래그 이미지 목록은 `True` 만 반환하는 자리표시자(`LCL_GTK4_DEV | `gtk4wscontrols.pp:862-888` |
| C-DD-08 | KNOWN | 코드 | 중 | `TButtonControl` 은 `LM_LBUTTONDOWN` 을 받지 않아 `dmAutomatic` 드래그가 시작되지 않는다(`TODO | `gtk4widgets.pas:1742-1755` |
| A-WIN-12 | KNOWN | 코드 | 하 | `GetScrollbarVisible` 이 항상 참(`TODO | `gtk4winapi.inc:3344-3350, gtk4widgets.pas:14097` |

### 비수정 사유

(**2026-12-30**: 이 가운데 C-DD-07 은 `8f1ae3c`, C-DD-08 과 A-WIN-12 는 `39c35ac` 에서 고쳤다.)

- `EQUIVALENT`(C-CL-02/04/06, E-WA-20, A-GDI-32): 차이 없음.
- `BACKEND_LIMIT`(C-CL-07, E-NT-15, I-08, I-12, I-13, W-10): GTK 4.6/GDK/네이티브 대화상자에 수단이 없다.
- C-CL-05: 형식 목록·바이트 세부 차이로 동작 문제 재현이 없다. E-IN-12: 의도(코드 주석에 사유).
- C-DD-07(드래그 이미지, 대), C-DD-08(`TODO.md` I-P), A-WIN-12(`TODO.md` I-L): 이미 기록된 항목이며 사용자 결정 대기 목록에 있다. 이 계획에서 새로 착수하지 않는다. (C-DD-08 은 2026-12-25 사용자 결정으로 넣었다 — §5 P12-k "단추 종류의 마우스 누름·뗌".)

### P12 의 뜻

규모가 중·대이거나, 설계 선택이 필요하거나, 확인 수준이 `인용`/미확정이라 지금 고칠 근거가 부족한 것이다.
P1–P10 이 끝난 뒤 아래 묶음 순서로 **묶음마다 상세 설계 → 교차 검토 → 수정**을 반복한다. 착수 전에 등록부의 서술을 코드로 다시 확인하고, 재현 측정을 먼저 만든다.

| 묶음 | 항목 | 선행 조건 |
| --- | --- | --- |
| P12-a 스크롤 통지 (**완료** — §5) | E-NT-01, E-NT-02, A-WIN-10, A-WIN-09 | 스크롤 계열은 2026-09 에 세 차례 수정된 구간. `allocmatrix`·`mousematrix`·`scrollbar` 예제 기준선 필수 |
| P12-b 메뉴 (**완료** — §5) | E-NT-18, W-06, W-07, A-WIN-23, W-05, W-08, E-WA-17 | `example_gtk4_menu_validation` 기준선 |
| P12-c 소유자 그리기 (**완료** — §5) | E-NT-07, W-26, E-NT-05, E-NT-17, E-NT-16 | 새 구현(대). 리스트 팩토리 구조 설계 필요 |
| P12-d 편집 컨트롤 | C-DD-10, C-DD-11, C-DD-12, C-DD-13 | 키/IME 구조 문서의 금지 사항과 대조. C-DD-11 은 실기 재현 먼저 (**완료** — §5) |
| P12-e 드래그·커서·도킹 (**완료** — §5) | C-DD-02, C-DD-04, A-WIN-15, C-DD-05, A-WIN-06, C-DD-06, E-IN-11, E-IN-16 | 실기 드래그 필요 |
| P12-f GDI 2차 (**완료** — §5) | A-GDI-17, A-GDI-01, 02, 03, 04, 11, 16, 22, 27, 28, 29, 31, 33, 34, I-19, I-21 | 항목별 격리 측정 추가. A-GDI-17 은 파스칼 쪽 DC 상태 스택과 선택 객체 수명 규칙이 필요(계획 당시의 스택은 cairo 상태만: `gtk4winapi.inc:4576-4623`) |
| P12-g ListView·탭 (**완료** — §5) | W-34, W-36, W-38, W-31, W-29 | `listview`·`page_status` 예제 기준선. 측정 중에 머리글 누름 미전달과 탭 컨트롤 클라이언트 크기 결함을 찾아 같이 고침 |
| P12-h 테마·아이콘 (**완료** — §5) | I-01, I-02, I-03, I-04, I-05, I-06 | 요소 단위 측정(`p12h`)과 실제 컨트롤(`p12hc`). 측정으로 그리드 체크 열·객체 검사기 체크 상자·툴바 드롭다운 화살표가 보이지 않던 것을 찾아 고침. I-06 은 구현하지 않음(N-169) |
| P12-i 트레이·대화상자 (**완료** — §5) | I-07, I-11, I-09, I-10, I-14, I-16, I-17 | `p12i`·`p12it`·`p12iw` 모드로 측정. 고침: I-07, I-11, I-14(저장의 경로), 글꼴 대화상자의 처음 글꼴(측정 중 발견). 차이 없음: I-09, I-10, I-17. 구현하지 않음: I-16 |
| P12-j 응용·화면 정보 (**완료** — §5) | E-WA-10, A-WIN-01, C-DD-09, A-WIN-08, A-WIN-17, E-WA-02, 12, 13, 14, 15, 16, 19, 21, 22, A-WIN-02, 14, 16, 18, 19, 20, I-20, E-WA-18, A-WIN-21, E-IN-13 | 다중 모니터·세션 종료는 실기 필요. `GetWindowRect` 는 LCL `GetControlOrigin`(`include/wincontrol.inc:4176`)이 쓰므로 모든 컨트롤의 원점 계산에 닿는다 — 좌표 하네스(mousematrix·allocmatrix) 기준선과 함께 별도 관문. **결과**: `p12j`·`p12jc` 로 측정. 고침: E-WA-10/A-WIN-01, C-DD-09/A-WIN-08, A-WIN-17, E-WA-15/A-WIN-19, E-WA-16/A-WIN-16/A-WIN-18(X11 주 모니터·작업 영역), E-WA-22, A-WIN-14(색만), 그리고 N-101/N-113(메뉴 폼 높이). 차이 없음: E-WA-02, E-WA-18/A-WIN-21. 하지 않음: E-WA-12, 13, 14, 19, 21, A-WIN-02, 20, I-20, E-IN-13(N-203) |
| P12-k 남은 표준 컨트롤 (**완료** — §5) | W-18, W-21, W-24, N-28, N-167 | `p12k` 모드로 먼저 재현 여부를 쟀다. 고침: W-18, N-28, N-167 과, 측정 중에 찾은 **탭 페이지가 실제보다 2픽셀 크게 보고되던 것**. 차이 없음(gtk2 와 같음): W-21, W-24. 단추 종류의 마우스 누름 전달(C-DD-08)은 사용자 결정 대기 항목이라 처음에는 소스에서 빼고 패치로 남겼다가, **2026-12-25 사용자 결정으로 소스에 넣었다** |

## 4. 단계 절차와 관문

단계마다 같은 순서를 지킨다.

1. 등록부의 gtk4 지점을 열어 원인을 다시 확인한다(등록부 서술이 틀렸으면 등록부를 고치고 그 항목은 멈춘다).
2. 하네스에 판정 측정이 없으면 추가하고, 수정 전 gtk4·qt5·gtk2 값을 기록한다.
3. 상세 설계를 §5 에 적는다: 바꿀 줄, 바꾸지 않을 것, 영향 받는 호출처(전수 검색 결과), 예상되는 로그 변화.
4. 구현 → `make lcl LCL_PLATFORM=gtk4` → 하네스 재빌드 → 측정.
5. 기준선 비교(원칙 3). 의도하지 않은 차이가 0 이어야 한다.
6. 설계+diff 교차 검토 → 지적 재확인 → 필요한 수정 → 4–5 반복.
7. 단계 결과를 §5 에 기록하고 패치 파일을 남긴다.

관문: P3 뒤, P5a 뒤, P6 뒤, P8b 뒤, 마지막에 `make bigide LCL_PLATFORM=gtk4` 와 IDE 기동 스모크. 실패하면 그 사이 단계에서 원인을 찾는다.

중단 조건(해당 항목만 멈추고 사유를 §5 에 적는다):
- 원인이 LCL 공통 코드에 있다.
- 수정이 기준선의 다른 줄을 바꾸는데 그 변화가 옳은지 Xvfb 로 판정할 수 없다.
- 금지 사항(원칙 6)과 충돌한다.
- 고치려면 GTK 4.6 에 없는 수단이 필요하다(→ `BACKEND_LIMIT` 로 재분류).

## 5. 단계별 상세 설계와 결과

### P1 — 통지 누락 (구현·측정 완료, 2026-12-23)

패치: `scratch/patches/p1.patch` (7개 파일). 커밋하지 않았다.

#### 설계

| 묶음 | 항목 | 바꾼 것 | 위치 |
| --- | --- | --- | --- |
| 코드로 쓴 값은 통지하지 않는다 | E-NT-09 | `TGtk4WSCustomCheckBox.SetState`, `TGtk4WSToggleBox.SetState` 를 `BeginUpdate/EndUpdate` 로 감쌌다(LCL 이 `SetState` 뒤 직접 `DoClickOnChange` 를 부르므로 위젯셋 통지는 중복이었다) | `gtk4wsstdctrls.pp` |
| | E-NT-19 | `TGtk4WSCustomCalendar.SetDateTime` 을 같은 가드로 감쌌다 | `gtk4wscalendar.pp` |
| | N-01 | `TGtkStringListStrings.Add`(비정렬)에 자체 가드. `TStrings.Assign` 은 가상이 아닌 `TStrings.BeginUpdate` 를 불러 위젯 가드가 걸리지 않았다 | `gtk4private.pas` |
| 드롭다운 목록 콤보 | E-NT-03 | `notify::selected` 처리기가 `LM_CHANGED` 뒤 생존 재확인 후 `LM_SELCHANGE` 를 보낸다 | `Gtk4DropDownSelectedChanged` |
| | E-NT-04 | 내부 `GtkToggleButton` 의 `toggled` 를 받는다(소유 참조 `FToggleButton`, `DetachEvents` 에서 해제). 켜짐 → `IntfGetItems` → 재확인 → `LCLSendDropDownMsg`, 꺼짐 → `LCLSendCloseUpMsg`. 순서는 DropDown, CloseUp, Change, Select | `Gtk4DropDownButtonToggled` |
| | (보강) | `setText` 의 색인 쓰기를 가드. **지연 통지 차단**: 통지 처리기 안에서 코드가 색인을 쓰면 GObject 가 그 통지를 큐에 넣었다가 가드가 풀린 뒤 배달한다(실측: OnSelect 에서 `ItemIndex:=0` → Select 2회). `FKnownIndex`("LCL 이 아는 색인")를 두어 `EndUpdate` 가 0 이 될 때와 초기화 때 맞추고, 처리기는 색인이 그것과 다를 때만 통지한다 | `TGtk4DropDown.EndUpdate`, `TakeIndexChange` |
| 체크 상자 | E-NT-10 / W-12 | `TGtk4CheckBox.UserToggled`: `AllowGrayed` 이면(라디오 제외) 직전 상태 `FLastState` 에서 해제→회색→체크→해제 순환의 다음 상태를 가드 안에서 적용한 뒤 `LM_CHANGED` 1회 | `Gtk4Toggled`, `TGtk4CheckBox` |
| 체크 목록 | E-NT-08 | `toggled` 연결을 bind 에서 setup 으로 옮겼다(1회) | `Gtk4CLB_FactorySetup` |
| | **N-05 (신규)** | 핸들이 있는 동안 항목 상태를 아무도 저장하지 않았다. WS `SetState/SetItemEnabled` 는 다시 그리기만 했고 `GetState/GetItemEnabled` 는 핸들이 있으면 예외가 나는 LCL 캐시를 읽어 늘 기본값을 돌려주었다(실측: 코드로도 클릭으로도 체크가 바뀌지 않음. 기존 `checklistbox_validation` 로그도 전부 unchecked 였다). 상태를 모델 항목(`GtkStringObject`)의 데이터로 저장하고, 묶여 있는 행의 체크 버튼을 직접 맞춘다(`SyncRow`). 행 위치는 bind 때 적어 둔 숫자가 아니라 `GtkListItem` 의 현재 위치를 읽는다(위쪽 삽입·삭제 뒤 GTK 는 rebind 없이 번호만 바꾼다) | `TGtk4CheckListBox`, `gtk4wschecklst.pp` |
| ListView | E-NT-14 | 체크 상자 토글 때 `ListItem.Checked` 를 직접 쓰지 않고 `LVN_ITEMCHANGED` 를 보낸다. 통지 중에는 WS `ItemGetChecked` 가 그 행의 새 값을 돌려주어 LCL `DoItemChecked` 가 변화를 본다. 통지 뒤 행이 그대로면 버튼을 LCL 값에 맞춘다(처리기가 값을 되돌린 경우) | `Gtk4CV_CheckToggled`, `CheckNotifyIndex` |
| | N-03 | WS `ItemSetChecked` 가 ColumnView 에서 묶여 있는 행의 체크 버튼을 찾아 직접 맞춘다(모델 교체 없음 — bind 재진입 방지, 교차 검토 4번) | `TGtk4ListView.ItemSetChecked`, `Gtk4CV_FindCheckButton` |
| | E-NT-13 | `selection-changed` 는 "바뀌었을 수 있는 범위"만 준다. LCL 에 마지막으로 알린 선택을 비트셋 `FSelShadow` 로 들고, 실제로 바뀐 행만 올바른 `uOldState/uNewState` 로 알린다(해제는 old=SELECTED). 모델 `items-changed`·가드 중 변경·디자인 모드에서는 그림자만 맞춘다. 배달마다 생존 확인, 행 수 재확인 | `Gtk4CV_SelectionChanged`, `Gtk4CV_ModelItemsChanged`, `SyncSelShadow` |
| | N-02 | WS `ItemSetState(lisSelected)` 가 가드 밖 호출이고 네이티브 선택이 실제로 바뀌면 그 행에 대해 `LVN_ITEMCHANGED` 를 명시적으로 보낸다(qt5 `qtwidgets.pas:16268-16322` 와 같은 방식) | `gtk4wscomctrls.pp`, `NotifyItemSelection` |
| 편집형 콤보 | E-NT-06 | `CommitSelection` 이 글자도 색인도 그대로면 `LM_CHANGED` 를 보내지 않는다 | `TGtk4ComboBox.CommitSelection` |

#### 측정 (Xvfb, 수정 전 `base_pre/` 대비 — 의도한 줄만 바뀜)

| 시험 | 수정 전 gtk4 | 수정 후 gtk4 | qt5 |
| --- | --- | --- | --- |
| 시작 시 콤보 `Change` | 1회 | 0 | 0 |
| 라디오·토글·체크 코드 설정 변경 횟수 | 2 / 2 / 2 (rb2 3) | 1 / 1 / 1 (rb2 2) | 같음 |
| AllowGrayed 코드 3단계 | 5 | 3 | 3 |
| AllowGrayed 클릭 3회(I10) | 1, 0, … | 2 → 1 → 0 | 같음 |
| 달력 `DateTime:=` | 3 | 0 | 0 |
| 드롭다운 클릭 선택(I16) | Change 만 | DropDown, CloseUp, Change, Select | 같은 4종 |
| ListView 코드 선택·해제(probe2) | 통지 없음 | (i,True)/(i,False) | 같음 |
| ListView 클릭으로 다른 행 선택(I11) | 해제 통지 없음 | 해제 통지 있음 | 같음 |
| ListView 체크 클릭 | OnItemChecked 없음 | 1회 | 1회 |
| 체크 목록 코드·클릭 상태(J2) | 전혀 안 바뀜 | 바뀜, ClickCheck 1회 | 같음 |
| 편집 콤보 같은 행 재선택(J1) | Change 1 | 0 | 0 |
| OnSelect 안에서 색인 쓰기+항목 추가(J5) | — (보강 전 중간 빌드: Select 2회) | Select 1회, 색인 0 | Select 1회 |
| OnSelect 안에서 Style 변경=핸들 재생성(J7) | — | 정상 종료 | 정상 종료 |
| OnItemChecked 가 값을 되돌림(J3) | — | 최종 False, 다음 클릭이 다시 True 통지 | 최종 False |
| OnSelectItem 이 행 삭제(J4) | — | 정상, 범위 밖 접근 없음 | 같은 순서 |

- 하네스: `msgmatrix` 의 `probe`, `probe2`, `input`, 새 방식 `input2`(J1–J8, 적대적 처리기 포함).
- 회귀 묶음 `tools/parity/valsuite.sh`(기존 예제 39개를 수정 전·후로 실행해 비교): 달력(변경 횟수 0), 체크 목록(상태가 실제로 바뀜), 목록콤보(드롭다운 목록도 DropDown/CloseUp 1회씩) 외 차이 없음.
- 실행마다 달라지는 줄(회귀 아님, 수정 전 바이너리로도 재현): `listview_validation` 의 vsList `item80 after`, `wscontrols_validation` 의 `step10-paintto`, `toolbar_validation` 의 `paints=`, `treeview_validation` 의 `OnChange node=nil` 순서, `wsdialogs_validation` 의 `escape-sent`.

#### P1 에서 새로 드러나 뒤 단계로 넘긴 것

| ID | 내용 | 단계 |
| --- | --- | --- |
| N-06 | 핸들이 생긴 뒤 `Style := csDropDownList` 로 바꾸면 편집형 위젯(`TGtk4ComboBox`)이 그대로 남아, 글자 영역 클릭으로는 열리지 않고 화살표로만 열린다(qt5·gtk2 는 열림, J8) | P8a |
| N-07 | 다중 선택 목록에서 `gtk_single_selection_get_selected` 를 불러 `Gtk-CRITICAL` 이 난다(probe2 stderr 2줄, 수정 전부터) | P2 |
| N-08 | 드롭다운 목록 콤보 `Items[i] := s` 뒤 색인이 −1 이 된다(qt5·gtk2 는 유지) | P2 |
| N-09 | 체크 목록 `Items[i] := s`·`Move`·`Exchange`·`Sort` 는 모델 항목을 새로 만들어 체크·활성 상태를 잃는다. 정렬된 체크 목록의 핸들 재생성 경로도 확인할 것 | P2 |
| N-10 | 다중 선택 ListView 에서 Ctrl+클릭이 두 번 토글되어 선택이 누적되지 않는다(J9: (2,True) 뒤 곧바로 (2,False). 수정 전에도 selcount 가 1 에 머묾. qt5·gtk2 는 2) | P2 |
| 한계 | 선택 통지 처리기가 행을 지워 색인이 밀리면 그 뒤 행의 통지 1건이 빠질 수 있다(수정 전에는 해제 통지 자체가 없었다) | 기록만 |

### P2 — 목록 컨트롤 (구현·측정 완료, 2026-12-23)

패치: P1 이후 증분 `scratch/patches/p2_only.diff`(3개 파일), 누적 `scratch/patches/p2_cumulative.patch`.

#### 설계

| 항목 | 바꾼 것 | 위치 |
| --- | --- | --- |
| W-20 | 정렬된 목록의 `Add` 가 이진 탐색으로 자리를 찾아 넣고 그 색인을 돌려준다. 비교는 기본 `TStringList` 와 같은 `AnsiCompareText`(대소문자 무시), `Sort` 도 같은 비교 + 같은 문자열은 원래 순서 | `TGtkStringListStrings.SortedInsertPos`, `Sort` |
| N-08, N-09 | `GtkStringObject` 는 문자열을 바꿀 수 없어 항목 객체가 교체된다. `Put` 이 가드 안에서 선택 여부와 항목 데이터(체크·활성)를 새 객체로 옮긴다. 편집 콤보가 그 항목을 보여 주고 있었으면 편집란 글자도 새 글자로(qt5). `Move`/`Exchange`/`Sort` 는 순열을 만들어 `Reorder` 한 번으로 문자열·`Objects`·항목 데이터·선택을 함께 옮긴다(상속 구현은 삭제+삽입이라 모두 잃었다) | `TGtkStringListStrings.Put`, `Reorder`, `Move`, `Exchange` |
| W-19 | 단일 선택 TListBox/TCheckListBox 의 선택 모델을 `autoselect=False`, `can_unselect=True` 로 만든다. `ItemIndex := -1` 은 단일 선택에서 `gtk_single_selection_set_selected(INVALID)` 로 푼다(`GtkSingleSelection` 은 `unselect_all` 을 구현하지 않아 아무 일도 하지 않았다) | `TGtk4ListBox.CreateWidget`, `TGtk4CheckListBox.CreateWidget`, `SetItemIndex` |
| N-07 | 다중 선택 목록의 `GetItemIndex` 가 단일 선택 API 를 부르지 않는다(`Gtk-CRITICAL` 제거). 돌려주는 행은 아래 "N-07 보강" | `TGtk4ListBox.GetItemIndex` |
| N-04 | `ItemRect`/`ItemAtPos`/`TopIndex` 의 행 높이를 실제로 배치된 행 위젯에서 잰다(없으면 예전 추정) | `TGtk4ListBox.MeasuredRowHeight`, `gtk4wsstdctrls.pp` |
| W-23 | 편집 콤보에 목록에 없는 글자가 있으면 WS `GetItemIndex` 가 −1(qt5 의 `findText` 와 같은 규칙) | `TGtk4WSCustomComboBox.GetItemIndex` |
| N-06 | WS `SetStyle` 이 필요한 위젯 종류(편집형 ↔ 드롭다운 목록, 소유자 그리기 여부)가 달라지면 `RecreateWnd`(gtk2 와 같음. 주석은 "LCL 이 재생성한다"였으나 `TCustomComboBox.SetStyle` 은 WS 만 부른다) | `TGtk4WSCustomComboBox.SetStyle` |
| N-10 | GTK 4.6 ColumnView 는 셀과 행이 각각 release 때 `list.select-item` 을 실행한다(`gtklistitemwidget.c:351-392`, 셀 = `GtkColumnViewCell` ⊂ `GtkListItemWidget`). 셀의 list item 을 bind 때마다 `selectable=False` 로 두어 행만 선택을 처리하게 했다(gdb 역추적으로 두 번 호출 확인) | `Gtk4CV_FactoryBind`, `Gtk4CV_FactoryBind_OwnerDraw` |
| N-11 (신규) | 드롭다운 목록 콤보: `GtkDropDown` 내부 선택 모델이 첫 항목을 자동 선택한다(끌 방법 없음). 선택이 없던 콤보에 항목이 들어와도 −1 을 유지하게 했다 | `TGtkStringListStrings.KeepNoSelection` |
| N-12 (신규) | 편집 콤보 `Text := s` 가 OnChange 를 2회 발생시켰다(qt5·gtk2 0회). 코드 쓰기를 가드 | `TGtk4ComboBox.setText` |

#### 측정 (probe2, probe3, input, input2)

| 시험 | 수정 전 gtk4 | 수정 후 gtk4 | qt5 / gtk2 |
| --- | --- | --- | --- |
| 정렬 콤보에 a,Z,m 추가 | x,y,a,Z,m | a,m,x,y,Z | 같음 |
| 정렬 목록 `Items.Add('b')` 반환값 | 7 | 1 | 1 |
| 목록에 첫 항목 추가 뒤 ItemIndex | 0 | −1 | −1 |
| `ItemIndex := -1` | 2 그대로 | −1 | −1 |
| 선택 항목 삭제 뒤 | 1 | −1 | −1 |
| 드롭다운 목록 `Items[1] := 'yy'` | idx −1 | idx 1, text yy | 같음 |
| 다중 선택 목록 색인 읽기 | CRITICAL 2줄 | 없음 | — |
| 3항목 목록의 item1 사각형 / 그 좌표 클릭 | 0,36–72 / 2번 선택 | 0,20–40 / 1번 선택 | 1번 선택 |
| 편집 콤보에 글자 입력 뒤 ItemIndex(J13) | 2 | −1 | −1 |
| 다중 선택 ListView Ctrl+클릭(J9) | 누적 안 됨(1) | 2 → 1 | gtk2 와 같은 통지 순서 |
| 체크 목록 `Items[1]:=`·Move·Exchange·Sort 뒤 상태 | (P1 직후: 사라짐) | 항목을 따라감 | qt5 는 Sort 에서 자리에 남음, gtk2 는 사라짐 |
| 편집 콤보 `Text := 'typed'` 의 OnChange | 2회 | 0 | 0 |

- 회귀 묶음: `listbox_drag_repro` 의 초기 색인 0 → −1, `stdctrls_listcombo_validation` 의 행 사각형(추정 23 → 실측 22) 외 차이 없음.
- qt5·gtk2 와 일부러 다르게 둔 것: 재배열 뒤 선택이 **항목을 따라간다**(qt5 는 자리에 남거나 사라지고 gtk2 는 사라짐). 드롭다운 목록에서 선택 항목 삭제 뒤 색인은 GTK 의 이웃 선택을 따른다(qt5 와 같음, gtk2 는 −1).

#### 교차 검토 뒤 추가한 것 (아래 §6 "P2 구현 교차 검토" 참조)

| 항목 | 바꾼 것 | 위치 |
| --- | --- | --- |
| N-13 | 선택이 없는 드롭다운 목록을 열고 바로 Return 을 누르면 고르지 못하고 닫혔다(GtkDropDown 은 활성화된 행이 아니라 팝업의 *선택된* 행을 확정한다). 팝업 GtkListView 의 `activate` 를 GTK 처리 뒤에 받아, 확정된 것이 없으면 활성화된 행을 사용자 선택으로 확정 | `Gtk4DropDownRowActivated`, `TGtk4DropDown.FPopupList` |
| N-14 | 재배열·이름 변경 때 GTK 가 splice 안에서 행을 다시 bind 하므로 체크 상자가 빈 상태로 그려졌다. 데이터 복원 뒤 bind 된 행을 다시 맞춘다 | `TGtk4CheckListBox.SyncRow(-1)`, `Put`, `Reorder` |
| W-20 보강 | 핸들이 만들어지기 전에 켠 `Sorted`(lfm 로딩의 보통 경우)와 Style 변경 재생성 뒤의 `Sorted` 가 네이티브 목록에 전달되지 않았다(LCL 은 TStringList 에만 넘긴다). 생성 때 LCL 쪽 목록에서 가져온다(gtk2 방식) | `TGtk4ComboBox.CreateWidget`, `TGtk4DropDown.CreateWidget` |
| N-15 | 편집 콤보가 펼쳐진 동안 항목이 끼어들거나 지워지면 확정 색인이 옛 자리를 가리켰다. 삽입·삭제·재배열·이름 변경에서 확정 색인이 항목을 따라간다. 같은 글자로 `Items[i] :=` 하면 아무것도 하지 않는다 | `TGtk4ComboBox.ItemsShifted`, `CommittedIndex`, `TGtkStringListStrings.Insert/Delete/Put/Reorder` |
| N-16 | 재배열을 "전부 지우고 다시 넣기"에서 "움직인 구간만 같은 크기로 한 번에 교체"로 바꿨다. 스크롤 위치가 유지되고, splice 안에서 불리는 `OnMeasureItem` 이 `Objects[i] = nil` 을 보지 않는다 | `TGtkStringListStrings.Reorder` |
| N-07 보강 | 다중 선택 목록의 `ItemIndex` = 포커스가 있는 행이 선택돼 있으면 그 행(마지막에 클릭한 행), 아니면 첫 선택 행 | `TGtk4ListBox.FocusedRowIndex`, `Gtk4LB_FactoryUnbind`, `gtk4_widget_get_focus_child` |

input3 측정(K1–K9): 수정 뒤 gtk4 는 qt5 와 한 줄만 다르다 — 닫힌 정렬 편집 콤보에 앞 항목이 끼어들 때 색인이 항목을 따라간다(gtk4·gtk2: 2, qt5: 1).

### P3 — 클립보드·편집 (구현·측정 완료, 2026-12-23)

패치: P2 이후 증분 `scratch/patches/p3_only.diff`(2개 파일), 누적 `scratch/patches/p3_cumulative.patch`. 관문: `make bigide LCL_PLATFORM=gtk4` exit 0, IDE 기동 스모크(`tools/parity/idesmoke.sh`: 첫 실행 설정 대화상자를 지나 메인 창·소스 편집기·오브젝트 인스펙터·폼 4개 창, 프로세스 생존).

#### 설계

| 항목 | 바꾼 것 | 위치 |
| --- | --- | --- |
| C-CL-03 | 클립보드 읽기의 중첩 메인 루프 대기에 5000 ms 시한. 읽기 한 건의 상태를 힙에 두고(시한 뒤에 GDK 가 콜백을 부를 수 있다), 시한이 지나면 `Abandoned` 표시 + `GCancellable` 취소 → 뒤늦은 콜백이 결과와 레코드를 해제한다. 원시 text/plain 읽기가 시한을 넘기면 이어지는 텍스트 읽기는 하지 않는다. 호출자 스트림의 `Write` 가 예외를 던져도 결과·레코드를 해제(try/finally) | `gtk4winapi.inc` `Gtk4ClipboardWaitRead`, `Gtk4ClipboardReadFinished`, `Gtk4ClipboardReadMime`, `ClipboardGetData` |
| C-CL-01 | 내놓을 데이터가 하나도 없는데(`AsText := ''`) 이 응용이 올려 둔 이전 스냅숏이 남아 있으면 그것을 내린다(`gdk_clipboard_set_content(nil)`). 다른 응용이 가진 클립보드는 건드리지 않는다 | `ClipboardGetOwnerShip` |
| C-CL-08 | `gdk_clipboard_set_content` 뒤 합성 제공자 참조를 놓는다(클립보드가 자기 참조를 잡는다: `gdkclipboard.c` `gdk_clipboard_real_claim` 의 `g_object_ref(content)`; 자식 제공자는 합성 제공자 소유: `gdkcontentproviderimpl.c` finalize) | `ClipboardGetOwnerShip` |
| C-DD-14 | WS `Cut`/`Paste` 가 `ReadOnly` 면 아무것도 하지 않는다. `Paste` 는 읽은 글자가 비어 있으면(읽기 실패 포함) 선택을 지우지 않는다 | `TGtk4WSCustomEdit.Cut`, `Paste` |
| W-22 | TMemo `GetSelStart` = 선택이 있으면 선택 시작. `SetSelLength` 도 같은 기준점(선택 시작)을 쓴다 | `TGtk4WSCustomMemo.GetSelStart`, `SetSelLength` |

#### 측정 (clipmatrix S1–S17, msgmatrix input3 M1–M2)

| 시험 | 수정 전 gtk4 | 수정 후 gtk4 | qt5 / gtk2 |
| --- | --- | --- | --- |
| S3 `AsText := 'first'` 뒤 `''` — 외부에서 읽은 값 | `first` | 없음(대상 목록 NONE) | NUL 1바이트 / 빈 값 |
| S13 응답 없는 소유자에게서 `AsText` | 45초 한도에서 강제 종료 | 8초 미만(시한 5초)에 빈 값, 대기 중 타이머 동작 | 20초 미만 / 2초 미만 |
| S16 1 MB 텍스트 200회 복사 뒤 상주 메모리 증가 | 200 MB | 1 MB | — |
| S17 텍스트를 내놓던 소유자가 멈춘 뒤 전체 선택한 TEdit 에 붙여넣기 | (1차 구현) 5초 뒤 글자가 지워짐 | 글자 유지 | — |
| M1 메모에서 Shift+→ 3회 뒤 `SelStart`/`SelText` | 4 / `ef` | 1 / `bcd` | 1 / `bcd` |
| M1 이어서 `SelLength := 1` | (1차 구현) 4 / `e` | 1 / `b` | qt5 1 / `b`, gtk2 4 / `e` |
| M2 읽기 전용 TMemo 의 Cut / Paste | 지워짐 / 붙음 | 변화 없음 | 변화 없음 |
| M2 읽기 전용 TEdit 의 Cut / Paste | 지워짐 / 붙음 | 변화 없음 | qt5 지워짐·붙음, gtk2 글자 유지(Cut 은 복사만 함) |

- clipmatrix 의 나머지 줄(S1–S2, S4–S12, S14–S15)은 수정 전과 같다. S9 의 `FORMATS n=…` 줄은 수정과 무관하게 실행마다 0/1 로 흔들린다(P2 상태 두 번 실행에서 확인).
- 회귀: probe·probe2·probe3·input·input2 변화 없음, 검증 묶음은 알려진 흔들림 줄뿐.

#### 한계·새로 기록한 것

| ID | 내용 | 처분 |
| --- | --- | --- |
| N-17 | GTK 4.6.9/X11 에서 외부 X11 클라이언트가 약 256 KB 를 넘는 클립보드 텍스트를 읽으면 소유 응용의 메인 루프가 멈춘다. LCL 없이 순수 GTK4(파이썬) 응용으로 재현: 200 000 바이트는 정상, 300 000 바이트와 1 MB 는 읽는 쪽 0바이트·소유자 타이머 정지(대상 형식 무관). 역추적은 GTask 해제 → `g_output_stream_close` → GTK → `g_cond_wait` | 비수정 — GTK 결함, LCL 바깥. 사용자 보고 대상 |
| N-18 | `read_async` 가 스트림을 준 뒤의 `g_input_stream_read` 는 주 스레드에서 동기로 읽는다(`gdkselectioninputstream-x11.c` "blocks when no data is in buffer"). 전송 도중 멈춘 소유자에서는 시한이 닿지 않는다. P3 이전부터 같은 구조 | P12 로 이월(비동기 읽기로 바꾸는 별도 설계) |
| — | 시한으로 포기한 X11 요청은 GDK 안에 남는다(4.6.9 의 선택 입력 스트림에 취소·시한 처리 없음). 소유자가 끝내 답하지 않으면 요청 하나 분량이 남고, 늦게 답하면 콜백이 정리한다. 같은 소유자에게 곧바로 다시 읽을 때 늦은 응답이 섞일 수 있다는 지적은 확인하지 못했다 ⚠️ | 한계로 기록 |
| — | 읽기 전용 TEdit 를 코드로 Cut 하면 gtk2 는 클립보드에 복사만 하고 gtk4 는 복사도 하지 않는다 | 차이로 기록 |

### P4 — 키 코드 (구현·측정 완료, 2026-12-24)

대상: E-IN-03, E-IN-04, E-IN-05, E-IN-06(=A-WIN-13), E-IN-10. 변경 파일: `gtk4procs.pas`, `gtk4widgets.pas`, `gtk4winapi.inc`, `gtk4bindings/lazgtk4_compat.pas`. 패치: 스크래치패드 `patches/p4_only.diff`(494줄), 누적 `patches/p4_cumulative.patch`.

**설계**

| 항목 | 바꾼 것 | 바꾸지 않은 것 |
| --- | --- | --- |
| E-IN-03 | `GdkKeyToLCLKey`: ASCII 구두점을 `VK_OEM_*` 로, `!@#$%^&*()` 를 `VK_1..VK_0` 으로(US 표, gtk2 와 같은 값). 소문자는 대문자로 | 문자·숫자·공백·Latin-1(0xA0–0xFF)은 이전 값 그대로(qt5 `QtKeyToLCLKey` 의 `AKey in [0..255]` 와 같은 처리) |
| E-IN-04 | 새 `GdkKeyEventToLCLKey(keyval, keycode)`: ① keyval 에 VK 가 없으면 `gdk_display_map_keycode` 로 같은 하드웨어 키의 ASCII 항목(레벨 0 우선)을 찾는다 ② 기호(ASCII 구두점·Latin-1)가 숫자를 함께 가진 키에 있으면 그 숫자 키로 본다(AZERTY `&`/`é`, QWERTZ `Shift+7`=`/`). `GtkEventKey`, entry pre-dispatch, 디자이너 Ctrl+Z/Y 판정이 같은 함수를 쓴다. 0xFFFF 초과 keyval 을 Word 로 자르지 않는다 | entry pre-dispatch 는 **Ctrl/Alt 가 있을 때만** 키맵을 본다. 수식키 없는 데드키·조합 키는 이전처럼 IM 에 남는다 |
| E-IN-05 | Alt/Meta→`VK_MENU`, ISO_Level3_Shift→`VK_RMENU`, Super_L/R→`VK_LWIN/RWIN`, CapsLock, ScrollLock, Pause·Break→`VK_PAUSE`, Print·SysRq→`VK_PRINT`(실측: qt5·gtk2 모두 42), Cancel, Help | 문자 블록은 그대로(이 키들은 `gdk_keyval_to_unicode` 가 0 이라 문자 통지가 원래 없다 — python 실측) |
| E-IN-06 | 포인터 버튼을 **버튼 번호 집합**(`Gtk4HeldPointerButtons`)으로 기억하고 `GetKeyState` 가 `Gtk4PointerButtonHeld` 로 읽는다. 지연 배달 중에는 배달 중인 그 버튼만 그 이벤트 시점 값으로 답한다(빠른 클릭에서도 MouseDown 안에서 참). 버튼 없는 motion 이 1..3 을 지운다(교차 이벤트는 위젯에 오지 않는다 — P5a 에서 확인). `VK_LWIN/RWIN` 은 SUPER 또는 MOD4 | 마우스 메시지의 Shift 상태 계산(`BtnState`)은 그대로 — P5a(E-IN-09) |
| E-IN-10 | `GdkModifierStateToLCL`·`GdkModifierStateToShiftState` 의 Alt 를 `GDK_MOD1_MASK` 에서 읽는다 | `ShiftStateToGdkMods`(ssAlt→META, 메뉴 가속기 표시용) |
| 부수 | `LCLKeyToGdkKeyval` 에 `VK_OEM_1..7` 역방향 추가(메뉴 가속기) | — |

**실측** (msgmatrix `keys`·`keysru` 모드, Xvfb, xdotool; 수정 전 = `base_pre/gtk4_keys.log`·`gtk4_keysru.log`)

| 사례 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| `. - ' ; , / \` [ ] \\ =` 의 KeyDown/KeyUp | 46/45/39/… (Delete·Insert·Right 등과 충돌) | 190/189/222/186/188/191/192/219/221/220/187 | 같음(단 `/`→111, `?`→63, `\|`→124) | 같음 |
| 메모에서 `.` `-` `'` 입력 | OnKeyPress 없음, `'` 는 포커스 이동 | KD/UTF8/KP/KU 모두, 글 온전 | 〃 | 〃 |
| Alt, Super, CapsLock, ScrollLock, Pause, Print | 키 메시지 없음 | 18, 91/92, 20, 145, 19, 42 | 같음 | 같음 |
| 러시아 자판(ru,us) 메모: с / ы 단독, Ctrl+с / Ctrl+ы / Alt+ф | KeyDown 없음 | 67 / 83, 67 / 83 / 70 | 193 / 203, 67 / 83 / 176 | 67 / 83, 67 / 83 / 70 |
| 프랑스 자판 `&`(1 키) / Ctrl+`é` / Ctrl+`è` / Ctrl+`à` | 측정 안 함 | 49 / 50 / 55 / 48 | KeyDown 없음 / 201 / 200 / 192 | 49 / 50 / 55 / 48 |
| 독일 자판 Shift+7(`/`) / Ctrl+ü / Ctrl+ß | 측정 안 함 | 55 / 220 / 223 | 55 / 220 / 223 | 55 / 147 / 220 |
| us(intl) 데드키 `´` 뒤 `e` (메모·에디트) | 측정 안 함 | 글 `é è ë`, 데드키 KD 222/192 | 메모 `é` 만, 에디트 `´e` | 메모 `é è ë`, 222/192 |
| MouseDown 안 `GetKeyState(VK_LBUTTON)` | 거짓 | 참(누른 중·끌기 중 참, 뗀 뒤 거짓) | 참 | 거짓 |
| Alt+휠의 Shift | `[]` | `[Alt]` | — | `[Alt]` |

**회귀** (수정 후 최종 상태)

| 검사 | 결과 |
| --- | --- |
| msgmatrix gtk4 `probe, probe2, probe3, input2, input3` | P3 뒤 로그와 0줄 차이, rc 0, stderr 0 |
| msgmatrix gtk4 `input nox` | 스크롤 상자 끌기 위치(시간 의존)만 다름 |
| keymatrix gtk4 | 목록 상자·체크 목록의 space 줄이 P2 회귀 수정으로 원래대로. iso 의 treeview shift+Tab 은 알려진 시간 경합 |
| clipmatrix gtk4 | 로그 동일, rc 0 (stderr 의 `g_regex_match_full` 경고는 이전부터 있던 것) |
| valsuite 40개 | 39개 PROCEXIT 0, `toolbarpage_repro` 빌드 실패는 이전부터. 차이는 `escape-sent`·`OnChange node=nil` 두 줄 — 둘 다 이전 상태 바이너리 6회 재실행에서도 나왔다 나오지 않았다 함 |

**P2 회귀 수정(P4 중 발견)**: P2 에서 목록 상자·체크 목록의 단일 선택 모델에 `can_unselect True` 를 준 탓에 사용자가 space 로 선택을 지울 수 있었다(keymatrix 최종 선택 -1; qt5 4, gtk2 3). `can_unselect` 를 빼고 `SelectItem(…, False)` 는 `gtk_single_selection_set_selected(GTK_INVALID_LIST_POSITION)` 으로 지운다(`gtksingleselection.c` 에서 `set_selected` 가 `can_unselect` 를 보지 않음을 확인). 수정 뒤 4/3.

**한계·새로 기록한 것**

| ID | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-19 | `LCLKeyToGdkKeyval` 에 OEM 역방향을 더했다(메뉴 가속기 표시) | 코드 | 완료. 표시 실측 없음 ⚠️ |
| N-20 | 메모에서 메뉴 단축키가 처리한 키도 GTK 바인딩이 함께 실행된다(`GtkEventKey` 가 entry/memo 의 처리된 CN_KEYDOWN 에 False 반환). Ctrl+/ 는 이제 `VK_OEM_2` 로 메뉴에 맞으므로 GtkTextView 의 전체 선택과 겹칠 수 있다 | `gtk4widgets.pas` `GtkEventKey`, `gtktextview.c` 의 `GDK_KEY_slash`+Ctrl 바인딩. 실측 없음 ⚠️ | P12 로 이월(기존 동작, 모든 메모 단축키 공통) |
| N-21 | GTK 4.6.9 Wayland 는 버튼 수식 비트를 evdev 순서로 채운다(오른쪽=BUTTON2_MASK). 마우스 메시지의 `ssRight/ssMiddle` 이 뒤바뀔 수 있다 | `gdkdevice-wayland.c` `pointer_handle_button`. Wayland 실측 없음 ⚠️ | P5a 에서 함께 본다. `GetKeyState` 는 버튼 번호를 써서 영향 없음 |
| N-22 | GTK 4.6.9 Wayland 의 `gdk_display_map_keycode` 는 모든 레벨에 레벨 0 keyval 을 돌려준다. Wayland 의 AZERTY 에서 Shift 없는 숫자열(`&`)은 숫자를 찾지 못해 US 표 값(`VK_7`)이 된다 | `gdkkeys-wayland.c` 의 `xkb_keymap_key_get_syms_by_level(…, layout, 0, …)`. 실측 없음 ⚠️ | 한계. 사용자 실기 목록 |
| N-23 | 숫자를 갖지 않은 키의 `!` `)` 등은 US 표 값(프랑스 자판 `)`→`VK_0`, `!`→`VK_1`; gtk2 221/225) | `keysfr` 실측 | 한계(수정 전 값 41/33 = VK_SELECT/VK_PRIOR 보다는 덜 해롭다) |
| N-24 | 라틴 그룹이 없는 자판(ru 단독)은 여전히 VK 가 없다. 독일 자판 Ctrl+Shift+ß 는 KD 191 / KU 223(qt5 63/223) | 코드, `keysde` 실측 | 한계 |
| N-25 | 메모에서 데드키 조합 글자의 UTF8KeyPress 는 바탕 글자(`e`)로 온다(gtk2 `é`). 글 자체는 `é` | `keysintl` 실측. 수정 전 실측 없음 ⚠️ | 기록만(문자 경로는 P4 가 건드리지 않음) |
| N-26 | TEdit·TMemo 의 Ctrl+. 은 GTK 이모지 선택기를 연다(키보드를 잡음) | `keys` 실측 | 기록만 |
| N-27 | 뒤로/앞으로 버튼은 X11·Wayland 모두 GDK 8/9. `GetKeyState(VK_XBUTTON1/2)` 는 8/9 로 읽게 했다. 마우스 메시지 쪽 번호 처리는 보지 않았다 ⚠️ | `gdkdevicemanager-xi2.c`(4–7 은 스크롤), `gdkdevice-wayland.c`(`button - BUTTON_BASE + 4`) | P5b 에서 확인 |
| — | Super 를 누르면 `VK_LWIN`·`VK_RWIN` 둘 다 눌림으로 답한다. Alt KeyUp 의 Shift 는 `[Alt]`(qt5·gtk2 `[]`) | `gtk4winapi.inc`, `keys` 실측 | 기록만 |

### P5a — 마우스 배달 (구현·측정 완료, 2026-12-24)

대상: E-IN-02, E-IN-01, E-IN-15, E-IN-09, E-IN-08, E-IN-17. **E-IN-07 은 수정하지 않는다**(아래). 변경 파일: `gtk4procs.pas`, `gtk4widgets.pas`. 패치: 스크래치패드 `patches/p5a_only.diff`(418줄), 누적 `patches/p5a_cumulative.patch`. 관문: `make bigide` 오류 0, IDE 스모크 기동(창 4개).

**설계**

| 항목 | 바꾼 것 |
| --- | --- |
| E-IN-02 | `GTK4_XBUTTON1/2` = GDK 버튼 8/9(4–7 은 GDK 가 스크롤 이벤트로 바꾼다 — `gdkdevicemanager-xi2.c`) |
| E-IN-01, E-IN-15 | `GtkEventMouse` 가 LCL 공통 `CheckMouseButtonDownUp`(`controls.pp`)으로 메시지 종류와 클릭 수를 정한다(qt5 `qtwidgets.pas`, gtk2 `gtk2callback.inc` 와 같은 함수). 같은 컨트롤·같은 버튼·3px·`GetDoubleClickTime`, 컨트롤의 `csDoubleClicks/csTripleClicks/csQuadClicks` 반영, `LM_*TRIPLECLK/QUADCLK` 와 `MK_DOUBLECLICK/TRIPLE/QUAD` 추가. `Gtk4LegacyEventCB` 의 자체 클릭 계수는 없앴다 |
| (교차 검토 반영) | 시간 판정은 **이벤트 시각**(`gdk_event_get_time`)으로 한다 — 마우스 버튼은 지연 배달이므로 배달 시각으로 재면 멈춤 뒤 몰려온 두 클릭이 더블클릭이 된다. 배달하지 않는 누름(네이티브 스크롤바, 런타임 `TButtonControl`)은 그 시각을 기억해 순서대로 클릭 이력을 끊는다. 위치는 **화면 좌표**로 넘긴다(공통 함수가 `ScreenToClient` 로 대상 컨트롤을 찾는다). 래퍼가 파괴되면 이력을 지운다 |
| E-IN-09 | 놓임 메시지의 Keys 에서 놓은 왼쪽/오른쪽/가운데 버튼을 뺀다(GDK 상태는 이벤트 전 상태). 다른 눌린 버튼은 남는다. 확장 버튼은 놓임에도 표시(메시지로 X1/X2 를 구분할 다른 길이 없다 — qt5·gtk2 실측과 같음) |
| E-IN-08 | 처리되지 않은 `LM_CONTEXTMENU` 를 LCL 부모에게 가까운 순서로 넘긴다(gtk2 `DeliverContextMenuMessage` 와 같은 방식). entry/memo(GTK 자체 메뉴)와 디자인 모드는 제외. 매 단계 래퍼 생존 확인. 메시지를 `TLMContextMenu` 로 새로 만든다(이전에는 마우스 메시지 복사본이라 Keys 가 hWnd 자리에 들어갔다) |
| E-IN-17 | `WheelDelta` = 스텝 수 × 120(DISCRETE 컨트롤러의 dx/dy 는 정수 스텝이고 한 번에 여러 스텝이 올 수 있다 — `gtkeventcontrollerscroll.c`) |
| 부수 | LCL 메시지가 없는 버튼(6·7·10 이상)은 배달하지 않는다(이전: 메시지 0 과 놓임 때 `LM_CLICKED`) |

바꾸지 않은 것: `LM_CONTEXTMENU` 의 시점(오른쪽 놓임 뒤 — win32 순서, SynEdit 때문에 의도된 것), 버튼 뒤 `LM_CLICKED`, 휠의 대각 입력 처리, 키보드 컨텍스트 메뉴 경로.

**E-IN-07(`LM_MOUSEENTER`/`LM_MOUSELEAVE`) — 수정하지 않음**: 원인은 확인했다. `Gtk4LegacyEventCB` 의 ENTER/LEAVE 분기는 죽은 코드다(GTK 는 `GDK_ENTER/LEAVE_NOTIFY` 를 위젯으로 전파하지 않는다 — `gtkmain.c` "Crossing event propagation happens during picking"), `Gtk4EnterCB`/`Gtk4LeaveCB` 는 어디에도 연결되어 있지 않다(전수 grep). 고치려면 모든 위젯에 모션 컨트롤러를 새로 붙여야 하는데, 이 메시지는 `NotifyApplicationUserInput` 으로 힌트를 취소하므로 팔레트 hover 깜박임(S76) 계열의 회귀 위험이 있다. gtk2 도 이 메시지를 보내지 않고(실측), `OnMouseEnter`/`OnMouseLeave` 는 LCL 추적으로 정상 발생한다. 사용자 결정 사항으로 남긴다.

**실측** (msgmatrix `mouse` 모드 U1–U15, 3개 위젯셋; 수정 전 = `base_pre/gtk4_mouse.log`)

| 사례 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| U1 다섯 번 클릭 | 3번째부터 누름 없음, 놓임 Keys=버튼 | DOWN/DBLCLK/TRIPLECLK/QUADCLK/DOWN, 놓임 Keys 0000/0080/0100/0200 | 같음 | 같음 |
| U2 `csDoubleClicks` 없는 패널 더블클릭 | DBLCLK | DOWN 두 번 | 같음 | 같음 |
| U3 오른쪽·가운데 더블클릭 | Keys 에 Double 없음 | RBUTTONDBLCLK 0082, 놓임 0080 | 같음 | 같음 |
| U4 맞닿은 두 패널을 3px 간격으로 빠르게 | 두 번째가 DBLCLK | 각각 DOWN | 같음 | 같음 |
| U5 왼쪽 누른 채 오른쪽 누름·놓임 | 놓임 Keys 0003 | 놓임 0001(왼쪽만), 왼쪽 놓임 0000 | 0000/0000 | 0001/0000 |
| U6 휠 1스텝·빠른 3스텝·Shift | ±120 | 같음(xdotool 은 한 스텝씩만 낸다) | 같음 | 같음 |
| U7 자식 우클릭, 부모가 Handled | 자식에만 | 자식 → 부모에서 멈춤 | 같음 | 같음 |
| U8 조부모 우클릭 | 조부모에만 | 조부모 → 폼 | 같음(폼 2회) | 같음 |
| U9 에디트 우클릭 | 폼 통지 없음 | 없음 | 없음 | 없음 |
| U10 PopupMenu 가 있는 자식 | 메뉴 열림 | 메뉴 열림(부모에 묻지 않음) | 같음 | 같음 |
| U12 확장 버튼 8·9 | 아무것도 안 옴 | XBUTTONDOWN/UP 0020·0040, 더블 00A0 | 같음 | 같음 |
| U2b 그래픽 컨트롤(더블클릭 없음, 부모 폼은 있음) | DBLCLK | DOWN 두 번 | Double | Double |
| U2c 그래픽 컨트롤(더블클릭 있음, 부모 패널은 없음) | DBLCLK | Double | DOWN 두 번 | DOWN 두 번 |
| U14 700ms 간격 두 클릭이 1.6초 멈춤 뒤 함께 도착 | — | 단일 두 번 | Double | Double |
| U15 70ms 더블클릭, 첫 OnMouseDown 이 700ms | — | Double | 단일 두 번 | 단일 두 번 |

U2b·U2c·U14·U15 는 **의도적으로 qt5·gtk2 와 다르다**: 두 위젯셋은 공통 함수에 클라이언트 좌표를 넘겨 대상 컨트롤 조회가 창의 화면 위치에 좌우되고, 배달 시각으로 시간을 잰다. gtk4 는 컨트롤 자신의 스타일과 이벤트 시각을 쓴다.

**회귀** (최종 상태)

| 검사 | 결과 |
| --- | --- |
| msgmatrix gtk4 `probe, probe2, probe3, input2, input3, keysru` | P4 뒤 로그와 0줄 차이 |
| msgmatrix gtk4 `input nox`, `keys` | 예상한 줄만 다름: 놓임 Keys/Shift, Double·Triple·Quad 줄, 부모·폼의 ContextPopup, 스크롤 상자 끌기 위치(시간 의존) |
| mousematrix gtk4 전체 + `analyze.py --gate` | 실패 0. 수정 전 대비 차이는 목록 상자 초기 itemindex(0→-1, P2 의 결과이며 qt5·gtk2 와 같음)와 trough 반복 스크롤 위치(시간 의존) |
| valsuite 40개 | 39개 PROCEXIT 0(`toolbarpage_repro` 빌드 실패는 이전부터), 최종 두 번의 실행 사이 차이 없음 |
| `make bigide` + IDE 스모크 | 오류 0, 기동·창 4개. 스모크 로그 끝의 codetools "no pascal code found" 줄은 종료 전에 `fpc -va` 가 끝났는지에 따른 진행 차이(앞 84줄과 스크린샷 동일) |

참고: valsuite 의 `treeview_validation` 은 TTreeView 의 1ms 변경 타이머와 `ProcessMessages` 사이의 경합으로 `OnChange node=nil` 한 줄이 나왔다 안 나왔다 한다(P3 상태 바이너리 18회 중 1회, 이후 상태는 절반쯤). 동작 차이가 아니라 검사 자체의 시간 의존이다.

**한계·새로 기록한 것**

| ID | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-28 | 키보드 컨텍스트 메뉴(Menu 키, Shift+F10)는 부모로 올라가지 않는다 | `GtkEventKey` 의 `LM_CONTEXTMENU` 는 대상에만 배달. 실측 없음 ⚠️ | P12-k 에서 고침(§5): 폼까지 간다 |
| N-29 | 부모로 넘긴 컨텍스트 메뉴는 `TWinControl.WMContextMenu` 가 그 위치의 그래픽 자식에게 먼저 준다(겹친 그래픽 형제) | `wincontrol.inc` `WMContextMenu`. LCL 공통, gtk2 와 같은 경로 | 기록만 |
| N-30 | 자식의 `OnMouseUp`/`OnContextPopup` 이 직접 메뉴를 띄우고 Handled 를 두지 않으면 부모의 메뉴가 이어서 뜰 수 있다 | 코드. qt5·gtk2 의 전파도 같은 조건 | 기록만 |
| N-31 | 버튼 놓임 뒤 `LM_CLICKED` 가 버튼 종류와 무관하게 간다(기존) | `GtkEventMouse` | 기록만 |
| N-32 | Wayland(GTK 4.6.9)에서는 놓임 Keys 의 오른쪽/가운데가 여전히 뒤바뀔 수 있다(N-21) | `gdkdevice-wayland.c`. 실측 없음 ⚠️ | 사용자 실기 |
| N-33 | 대각 휠 입력은 세로만 전달(기존). 273스텝 초과는 잘린다 | `Gtk4ScrollCB` | 기록만 |

### P5b — 확장 버튼 뒤 오배달 (구현·측정 완료, 2026-12-24)

대상: E-IN-14. 변경 파일: `gtk4widgets.pas`. 패치: 스크래치패드 `patches/p5b_only.diff`(78줄), 누적 `patches/p5b_cumulative.patch`.

**원인 — GTK 4.6.9 자체 결함(X11)**: GTK 는 버튼 놓임의 상태에 버튼 1–5 마스크가 정확히 하나일 때만 암묵 그랩을 푼다(`gtkmain.c` `handle_pointing_event`). X11 백엔드는 버튼 1–3 만 상태에 넣는다(`gdkdevice-xi2.c` `_gdk_x11_device_xi2_translate_state`). 그래서 버튼 8·9 를 누르고 떼면 그랩이 남고, 다음 버튼 누름·놓임은 포인터 위치와 무관하게 그 위젯으로 간다. Wayland 는 BTN_SIDE/BTN_EXTRA 에 마스크(4·5)를 주므로 해당 없음(코드 확인, 실측 없음 ⚠️).

**격리 재현** (`tools/parity/gtk_implicit_grab_repro/`, 순수 C + xdotool, LCL 없음)

| 실험 | 결과 |
| --- | --- |
| A 에서 버튼 8 클릭 → B 에서 왼쪽 클릭 2회 | 첫 클릭의 누름·놓임이 A 로 감, 두 번째부터 B |
| A 에서 버튼 8 클릭 → GtkButton 클릭 2회 | 첫 클릭은 A 로 가고 `clicked` 없음, 두 번째에 `clicked` |
| 왼쪽을 누른 채 버튼 8 클릭 → B 로 옮겨 왼쪽 놓음 | 놓임이 B 로 감(상태에 마스크가 하나라 그랩이 일찍 풀림) |
| 우회 후보 1: 그랩 위젯의 `set_sensitive(FALSE/TRUE)` | 그랩은 풀림. 그 위젯에 포커스가 있으면 루트 포커스가 사라지고 `GtkText - did not receive a focus-out event` 경고, 이후 타이핑이 들어가지 않음 |
| 우회 후보 2: `set_child_visible(FALSE/TRUE)` | 그랩은 풀림. 포커스가 다른 위젯으로 넘어감 |

그랩을 직접 푸는 공개 API 는 없다(`gtk_window_set_pointer_focus_grab`, `gtk_grab_add` 는 비공개 — `nm -D` 로 미노출 확인). 두 우회 후보는 키보드 포커스를 건드리므로 **채택하지 않았다**(IME 불간섭 원칙).

**설계 — 잘못된 배달만 막는다**

| 항목 | 바꾼 것 |
| --- | --- |
| 상태 | 전역 `Gtk4ImplicitGrabStale`: 놓임마다 GTK 와 같은 규칙으로 갱신(마스크 1개 → 해제됨; 아니고 번호로 추적한 눌린 버튼이 없으면 → 남음) |
| 판정 | 남은 상태에서, 버튼 시퀀스의 첫 누름이 컨트롤러 위젯 밖 위치로 오면(`gtk_widget_pick` = nil) 그 컨트롤의 것이 아니다 → 기존 `FSeqOtherOwner` 래치로 누름·끌기·놓임을 LCL 에 넘기지 않는다 |
| 래치 해제 | "마지막 버튼 놓임" 을 마스크뿐 아니라 이 컨트롤러가 본 버튼 번호로도 확인(8·9 는 X11 에서 마스크가 없다) |

결과적으로 확장 버튼 뒤 다른 컨트롤을 누른 **첫 클릭은 (GTK 가 엉뚱한 곳으로 보내므로) 버려지고**, 두 번째 클릭부터 정상이다. 포인터 아래 컨트롤로 다시 보내는 방식은 택하지 않았다: 네이티브 위젯(GtkButton, 엔트리, 스크롤바)은 GTK 가 직접 처리하므로 LCL 쪽만 되돌려도 일부 컨트롤만 반응하게 되고, 전달 경로를 새로 만들어야 한다. 사용자 결정 사항으로 남긴다.

**실측** (msgmatrix `mouse` U13–U13f)

| 사례 | gtk4 수정 전 | gtk4 수정 후 | qt5 / gtk2 |
| --- | --- | --- | --- |
| U13 `ma` 에서 8·9 클릭 뒤 `mb` 왼쪽 클릭 2회 | 첫 클릭이 `ma` 로(MouseDown/Up) | 첫 클릭 없음, 두 번째 `mb` | 두 번 모두 `mb` |
| U13b 그 뒤 TButton 클릭 2회 | — | OnClick 1회(첫 클릭은 GTK 가 버림) | 2회 |
| U13c 그 뒤 같은 `ma` 클릭, 이어서 `mb` | — | 둘 다 정상 | 같음 |
| U13e 그 뒤 빈 폼 더블클릭 | — | MouseDown, Double(폼이 받음) | 같음 |
| U13d 왼쪽 누른 채 8 클릭, `mb` 로 옮겨 놓음 | — | 왼쪽 놓임이 `mb` 로(GTK 가 그랩을 일찍 품) | `ma` 로 |
| U13f 남은 그랩 상태에서 `mb` 위: 왼쪽·9 누름, 왼쪽·9 놓음 | — | `mb` 에 XBUTTONUP 만(누름 없음) | 전부 `mb` |

**회귀**: msgmatrix gtk4 `probe, probe2, probe3, input2, input3, keysru, keys` 0줄 차이, `input nox` 는 스크롤 상자 끌기 위치(시간 의존)만 다름. mousematrix 전체 + 게이트 실패 0(이전 실행과 차이 없음).

**한계·새로 기록한 것**

| ID | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-34 | X11 에서 뒤로/앞으로 버튼 직후, 다른 컨트롤의 첫 클릭이 무시된다(GTK 결함; 네이티브 위젯 포함) | 격리 재현, U13·U13b | 사용자 결정: (a) 그대로 (b) LCL 컨트롤만 포인터 아래로 재전달 (c) GTK 상위 버전 확인 |
| N-35 | 남은 그랩 동안 버튼 없는 이동은 예전 컨트롤로 배달된다(위치는 그 컨트롤 밖) | `Gtk4LegacyEventCB` 이동 분기. LCL 의 진입/이탈 추적이 이 이동으로 갱신되므로 막지 않았다 | 기록만 |
| N-36 | 왼쪽을 누른 채 확장 버튼을 클릭하면 GTK 가 그랩을 일찍 풀어 왼쪽 놓임이 포인터 아래 컨트롤로 간다 | 격리 재현, U13d | 기록만(GTK 결함) |
| N-37 | 남은 그랩 + 두 버튼 조합에서 누름 없는 놓임이 배달될 수 있다 | U13f | 기록만 |
| N-38 | 남은 그랩 상태의 누름에도 대상 위젯의 GTK 자체 동작은 일어난다(예: 엔트리의 자체 컨텍스트 메뉴) | `gtktext.c` 클릭 제스처. 실측 없음 ⚠️ | 기록만 |
| N-39 | 플래그는 장치·창 구분 없이 하나다. 그랩 위젯이 숨겨지거나 포인터가 창을 나가 GTK 가 그랩을 버려도 플래그는 다음 정상 놓임까지 남는다 — 이때는 위젯 밖 누름이 올 수 없어 영향 없음 | `gtkwindow.c` `gtk_window_update_pointer_focus_on_state_change`, `gtkmain.c` LEAVE 처리 | 기록만 |

### P6 — GDI 정확성 (구현·측정 완료, 2026-12-24)

대상: A-GDI-05·06·07·08·09·10·12·13·14·15·18·19·20·21·23·24·25·26·30 (19건) + 교차 검토에서 확인되어 같이 고친 것(아래 "검토에서 추가"). 변경 파일: `gtk4winapi.inc`, `gtk4objects.pas`, `gtk4lclintf.inc`, `gtk4int.pas`(uses 1줄). 패치: 스크래치패드 `patches/p6_only.diff`(1141줄), 누적 `patches/p6_cumulative.patch`. 되돌림 지점: `p5bstate/`(P6 직전), `p6state/`(P6 완료).

**설계**

| 항목 | 바꾼 것 | 지점 |
| --- | --- | --- |
| A-GDI-07 | `CombineRgn`: `RGN_COPY` 는 Src1 을 복사(Src2 는 0 가능), 결과가 비어도 Dest 에 넣고 `NullRegion`. 실패 시 Dest 불변 | `gtk4winapi.inc:617` |
| A-GDI-05·06 | 타원·둥근 사각형 영역: 좌표 정규화 → 원점에서 w×h 마스크로 그림 → `cairo_region_translate`. `nHeight` 반영, 크기 ≤0 은 빈 영역. 공통 경로 `Gtk4RoundRectPath` | `gtk4objects.pas:543, 605` |
| A-GDI-08 | `FillRgn` → `fillRegion`: 영역의 사각형들을 준 브러시로 채움, DC 브러시 복원 | `gtk4winapi.inc:2520`, `gtk4objects.pas:2569` |
| A-GDI-09 | `RectVisible`: `cairo_copy_clip_rectangle_list` 와 교차 여부(실패 시 `cairo_clip_extents`), 빈 사각형은 거짓 | `gtk4winapi.inc:4637` |
| A-GDI-12·13 | 배경색을 DC 상태로 분리(`FBkColor`/`FBkColorSet`; 브러시를 건드리지 않음). `fillRect(…,ABrush)` 가 `BkMode` 를 바꾸지 않음. 텍스트 배경·`ETO_OPAQUE` 는 이 배경색 사용 | `gtk4objects.pas:2505`, `gtk4winapi.inc:4956` |
| A-GDI-23 | `ExtTextOut`: `Rect = nil` 가드. `ETO_OPAQUE` 는 `fillRectBkColor` | `gtk4winapi.inc:2248` |
| A-GDI-14 | 펜 위치 `FPenPos` 를 DC 가 보관. `LineTo` 는 거기서 새 경로로 시작, `MoveToEx` 는 이전 위치 반환 | `gtk4objects.pas:2893` |
| A-GDI-15 | `SetWindowOrgEx`: 행렬의 이동 성분을 `fncOrigin - New` 로 **설정**(누적하지 않음; `GetWindowOrgEx` 의 정확한 역) | `gtk4winapi.inc:5678` |
| A-GDI-25 | `drawEllipse`: 음수 크기 정규화, 폭/높이 0 은 선(save/restore 안에서). `cairo_scale(0)` 을 부르지 않음 | `gtk4objects.pas:1980` |
| A-GDI-26 | `RoundRect`: 좌표 정규화, 반지름 `Abs` 후 절반 크기로 제한 | `gtk4objects.pas:2634` |
| A-GDI-21 | 글꼴 열거용 `pango_context_new` 에 기본 pango-cairo 글꼴 맵 지정(맵이 없어 0개였음) | `gtk4winapi.inc` `Gtk4GetFontFamiliesDefault`, `gtk4int.pas:38` |
| A-GDI-18 | `UpdateLogFont` 가 `FillChar` 전후로 `lfUnderline`/`lfStrikeOut` 보존 | `gtk4objects.pas:705` |
| A-GDI-19 | `lfWeight = FW_DONTCARE` 이면 Pango 굵기를 지정하지 않음 | `gtk4objects.pas` 글꼴 생성자 |
| A-GDI-20 | `GetTextMetrics`: `tmUnderlined`/`tmStruckOut` = LogFont, `tmPitchAndFamily` = 'M'/'i' 폭 비교(고정폭 → `TRUETYPE_FONTTYPE`, 가변 → `FIXED_PITCH or TRUETYPE_FONTTYPE`; qt5 규약) | `gtk4winapi.inc:3861` |
| A-GDI-30 | 메모리 DC 의 장치 크기 = 선택된 비트맵(이미지 표면) 크기 | `gtk4objects.pas:2871` |
| A-GDI-10 | `CreateBrushIndirect(BS_PATTERN)` → `CreatePatternBrush`(LCL 의 `TBrush.Bitmap` 은 이 경로로 온다 — 실측으로 확인). 비트맵을 cairo 바이트 순서로 읽음, `Style := BS_PATTERN`. `pat_buf` 해제를 `FreeMem` 으로(종전 `FreeAndNil` 은 종료 시 접근 위반 — 실측 exit 217) | `gtk4winapi.inc:742, 772` |
| A-GDI-24 | `ExtCreatePen`: `ColorToRGB`. 내장 대시 배열은 코스메틱이 아니고 폭 >1 인 펜에서 폭을 곱함 | `gtk4winapi.inc:2113`, `gtk4objects.pas:1606` |

**검토·측정에서 추가로 드러나 같이 고친 것** (모두 3개 위젯셋 실측으로 확인한 뒤 수정)

| 내용 | 수정 전 gtk4 | 수정 | 지점 |
| --- | --- | --- | --- |
| 비트맵 → 비트맵 그리기에서 빨강·파랑이 바뀜(GdkPixbuf 로 읽음) | 파랑 → `0000FF` | 항상 원본 DC 의 cairo 표면 사용(마스크 분기 포함) | `gtk4winapi.inc:5869` |
| 알파 채널이 없는 32bpp 원시 이미지의 넷째 바이트(패딩)를 알파로 읽음 | `LoadFromIntfImage([riqfRGB])` 의 파랑이 검정/투명 | `AlphaPrec = 0` 이면 불투명 | `gtk4lclintf.inc:394` |
| 크기 0 blit 이 cairo 컨텍스트를 오류 상태로 만듦(**내 변경이 만든 회귀** — 종전 pixbuf 경로에는 가드가 있었다) | 이후 그리기 전부 무시 | `drawSurface` 가 크기 0 이면 반환 | `gtk4objects.pas:2186` |
| 같은 비트맵 안 복사(`CopyRect` 자기 자신) | 겹치면 전부 0, P6 전에는 겹치지 않아도 0 | 원본 사각형의 사본에서 읽음(`CopyForSelfBlit`, 여백 1px, 사본 실패 시 직접) | `gtk4objects.pas:2156` |
| `FillRect`: 빈 사각형이 2열을 칠하고, 폭 1px 이 1픽셀 모자라며 선택된 펜의 대시를 따름. 뒤집힌 사각형은 12×12 를 칠함 | n=20 / 9 / 7 / 144 | 정확히 `[x,x+w)×[y,y+h)` 를 한 번 채움. 빈·뒤집힌 사각형은 그리지 않음(gtk2) | `gtk4objects.pas:2465, 2549` |
| `SaveDC`/`RestoreDC` 가 배경색·펜 위치를 되돌리지 않음 | 빨강, (20,20) | DC 에 상태 스택(`SaveState`/`RestoreState`). 저장 단계가 아닌 값(0, 범위 밖)은 실패·무변경(qt5). 비트맵을 바꿔 선택하면 단계 초기화 | `gtk4winapi.inc:4783, 4823`, `gtk4objects.pas:2524, 2984` |
| 배경색 기본값 | (P6 초안: 브러시 색) | `SetBkColor` 전에는 흰색(qt5·gtk2). `DrawText` 는 글자 주위에 빈 브러시를 선택하므로 브러시를 따르면 검정이 됨 | `gtk4objects.pas:2505` |
| `OPAQUE` 모드 글자 배경이 빈 브러시면 생략됨 | 0픽셀 | 브러시와 무관하게 배경색으로 칠함(qt5·gtk2 12픽셀) | `gtk4objects.pas:1922` |
| `ETO_OPAQUE` + `Rect=nil` | 채우지 않음 | 글자 사각형을 채움(`Count` 바이트만 측정, `Dx` 가 있으면 그 합) | `gtk4winapi.inc:2248` |
| `FillRgn`: 빈 브러시가 검정으로 칠함(**내 `fillRegion` 의 결함**), 브러시 0 이 현재 브러시로 칠함 | `000000` / True | 빈 브러시는 그리지 않음, 브러시 0 은 실패(gtk2) | `gtk4winapi.inc:2520` |
| `Ellipse` 뒤집힌 좌표가 1px 큼, 같은 x 가 2열을 칠함(**내 정규화가 불완전**) | 상자 9..20, n=38 | 좌표를 먼저 정규화하고 배타 경계를 뺌, 빈 상자는 그리지 않음 | `gtk4winapi.inc:1723` |
| `RoundRect` 반지름 하나가 0 이면 대각선 | 모서리 누락 | 사각형으로 그림 | `gtk4objects.pas:2634` |
| `GetDeviceCaps(GetDC(0), HORZRES)` | 0 (P6 초안: 1 — **내 변경**) | 화면·기본 컨텍스트는 화면 크기 | `gtk4winapi.inc:2958` |
| `EnumFontFamiliesEx` 가 이름을 준 글꼴에 다른 글꼴의 스타일을 보고(걸러진 목록의 색인으로 전체 목록을 읽음). 열거가 0개였을 때는 드러나지 않던 것 | Mono: Bold/Bold Italic/Italic/Regular | 이름으로 찾음 → Bold/Bold Oblique/Book/Oblique (= `fc-list`) | `gtk4winapi.inc:1942` |

**실측** (msgmatrix `c-*`, 40×40 비트맵 DC; 값은 TColor 16진 BBGGRR)

| 사례 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| `CombineRgn` and-disjoint | Dest 불변 | 빈 영역, NullRegion | 같음 | 같음 |
| `CombineRgn(RGN_COPY, Src1, 0)` | Src2 복사 | Src1 복사, 결과 2 | 접근 위반 | 0 반환 |
| 타원 영역 (10,10,50,40) 상자 | 11,11,40,30 | 10,10,50,40 | — | 같음 |
| `FillRgn`(타원, 라임 브러시) 중심/모서리 | 현재 브러시로 상자 전체 | 라임 / 흰색 | 같음 | 같음 |
| `RectVisible` 안/걸침/밖/빈 | 항상 True | T/T/F/F | 빈=True | 같음 |
| 분리된 두 클립의 교집합 뒤 그리기 | 그려짐 | 안 그려짐 | 같음 | 같음 |
| `SetBkColor(파랑)` 뒤 빨강 브러시 채움 | 파랑 | 빨강 | 같음 | 같음 |
| `ETO_OPAQUE` + nil 사각형 | EAccessViolation | 정상, 글자 사각형 채움 | 같음 | 같음 |
| 도형 뒤 `LineTo` | 선 없음 | 선 있음 | 같음 | 같음 |
| `SetWindowOrgEx` 두 번 (10,10) | (-20,-20) | (10,10) | 같음 | 같음 |
| 1px 타원 뒤 `FillRect` | 그려지지 않음 | 그려짐 | 같음 | 같음 |
| `Screen.Fonts.Count > 0` | False | True | True | True |
| `GetObject` 밑줄/취소선 | 0/0 | 255/255 | 같음 | 같음 |
| `GetTextMetrics` 밑줄·취소선·피치 | 0 | 1/1, 가변 5·고정 4 | 1/1, 5 (Monospace 도 5) | 0 |
| 비트맵 DC HORZRES/VERTRES | 0/0 | 40/40 | 같음 | 같음 |
| 패턴 브러시(캔버스로 그린 비트맵) | 칠해지지 않음 | 패턴대로 | 같음 | 같음 |
| 패턴 브러시(불러온 비트맵) | 칠해지지 않음 | 패턴대로 | 같음 | 같음 |
| 비트맵 → 비트맵 `Draw` (파랑) | `0000FF` | `FF0000` | 같음 | 같음 |
| 알파 50% 빨강 비트맵을 흰 바탕에 | `FD7F7F` | `7F7FFF` | 같음 | 같음 |
| `psDash` 폭 3 | 3-2 (폭 무시) | 9-6 | 13-4 | 15-3 |
| 시스템 색 펜(`clBtnFace`) | 테마 색 | 같음 | 같음 | 같음 |
| 겹치는 자기 복사(오른쪽 1px) | 0 0 0 0 0 0 | 0 0 40 80 120 160 | 같음 | 같음 |
| 크기 0 blit 뒤 `FillRect` | 그려짐 | 그려짐(중간 상태에서는 안 그려짐) | 같음 | 같음 |
| `FillRect` 빈 / 1px 폭 / 뒤집힘 | 20 / 9 / 144 픽셀 | 0 / 10 / 0 | 0 / 10 / 100 | 0 / 10 / 0 |
| `RestoreDC` 뒤 배경색·펜 위치 | 빨강, 20,20 | 흰색, 4,4 | 흰색, 20,20 | 흰색, 4,4 |
| `RestoreDC(0)` / `(-2)` / `(저장+1)` (1단계) | True 전부 | False 전부 | False 전부 | 접근 위반 |
| 배경색 미설정 raw DC 의 `OPAQUE` 글자 배경 | 브러시 색 | 흰색 | 흰색 | 흰색 |
| `Ellipse(20,10,10,30)` 상자 | 9..20 | 10..19 | 같음 | 같음 |
| `RoundRect(…,0,8)` | 모서리 하나 누락 | 사각형 256픽셀 | 같음 | 같음 |
| `GetDeviceCaps(GetDC(0), HORZRES)` | 0 | 1200 | 1200 | 1200 |
| `EnumFontFamiliesEx('DejaVu Sans Mono')` 스타일 | 다른 글꼴의 것 | Bold, Bold Oblique, Book, Oblique | Bold, … | 다른 글꼴의 것(같은 결함) |

**회귀**: msgmatrix gtk4 `probe, probe2, probe3, input2, input3, keys, keysru, mouse` 0줄 차이, `input nox` 는 스크롤 상자 끌기 위치만. mousematrix 게이트 실패 0. clipmatrix 0줄 차이. valsuite 39/40 `PROCEXIT 0`(`toolbarpage_repro` 빌드 실패는 기존), 차이는 시간 의존 3종뿐 — `toolbar_validation` paints 12↔18, `wscontrols_validation` 의 alloc (0,0), `wsdialogs` escape 재시도 횟수는 **P6 이전 바이너리를 번갈아 6회씩 돌려 같은 변동을 확인**, `treeview_validation` 은 알려진 1ms 타이머 경합. `make bigide` exit 0·오류 0, IDE 스모크 기동·창 4개.

**IDE 화면 비교**(P5a 관문 스크린샷 대비 524픽셀, 전부 확인): 소스 편집기 접기 트리의 세로선·끝 모서리가 그려짐(펜 위치), 오브젝트 인스펙터 격자 점선이 검정 → 테마 회색(`ColorToRGB`), 인스펙터 왼쪽·구분 세로선이 그려짐, 툴바 손잡이 두 막대가 아래에서 붙던 것이 분리됨, 편집기 거터 구분선이 맨 아래 1픽셀까지 그려짐(1px 폭 `FillRect`). 검토 수정 전후는 1픽셀 차이, 최종 두 번은 0픽셀.

**한계·새로 기록한 것**

| ID | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-40 | `TBitmap.Transparent`(투명색 마스크)를 캔버스로 그린 비트맵에 쓰면 마스크가 "가려짐 없음" 으로 읽히고 불투명하게 그려진다 | `c-rev` masked diag: gtk4 `masked(1,1)=False`, qt5·gtk2 True. 비트맵 → 비트맵만 측정, 화면은 미측정 ⚠️ | P12 개별 설계 |
| N-41 | `StretchBlt` 확대가 쌍선형 보간이라 가장자리가 이웃·투명과 섞인다(qt5·gtk2 는 최근접) | `c-rev` stretch: gtk4 `BF003F FF0000 FF0000 BF003F`, 8→16 모서리 `FF7070` | P12(필터 선택은 확대 아이콘 품질과 맞물림) |
| N-42 | 선의 ROP: `pmNop` 선이 검정으로 그려진다. `pmXor`/`pmNot` 도 다름 | `c-rev` nop line `000000`(qt5·gtk2 흰색), `c-rop` | P12(ROP 는 P6 범위 밖) |
| N-43 | `SaveDC`/`RestoreDC` 는 선택된 객체(펜·브러시·글꼴)·글자색·`BkMode` 를 되돌리지 않는다 | `gtk4winapi.inc:4783` — `cairo_restore` + 배경색·펜 위치뿐 | 기록만 |
| N-44 | 해치 브러시 밀도가 다르다(16픽셀 행에 8 대 2). 해치 버퍼는 브러시가 소유해 `SaveDC` 로 저장된 cairo 상태보다 먼저 해제될 수 있다(codex 지적, 재현 없음 ⚠️) | `c-pattern` hatch-fdiag | 기록만 |
| N-45 | `RectVisible` 은 cairo 가 클립을 사각형 목록으로 주지 못하면(분수 좌표) 경계 상자로 답한다. LCL 의 정수 클립으로는 도달하지 않음 | `gtk4winapi.inc:4637` | 기록만 |
| N-46 | `StretchMaskBlt` 가 원본 DC 의 창 원점을 반영하지 않는다(codex 지적; 코드상 `XSrc` 를 그대로 씀, 미측정 ⚠️) | `gtk4winapi.inc:5869` | 기록만 |
| N-47 | 대시 길이가 세 위젯셋 모두 다르다(폭 1: gtk4 3-2, 나머지 4-2) | `c-dash` | 기록만 |
| N-48 | `GetTextExtentPoint` 가 `StrPas(Str)` 로 빈 문자열을 검사해 `Count` 너머 NUL 까지 읽는다(기존) | `gtk4winapi.inc:3844` | 기록만 |
| N-49 | 공개 `GetDeviceSize` 는 비트맵 DC 에서 클립 크기를 준다. 화면·기본 컨텍스트의 `getDeviceSize` 는 1×1(이제 `GetDeviceCaps` 만 화면 크기로 답함) | `gtk4objects.pas:2871`; codex 지적 중 `gtk4lclintf.inc` 캡처 실패는 미확인 ⚠️ | 기록만 |
| N-50 | `ExtTextOut(Rect=nil, ETO_OPAQUE)` 의 글자 사각형은 한 줄 기준이다(여러 줄 문자열은 전체 레이아웃 크기) | `gtk4winapi.inc:2248` | 기록만 |
| N-51 | 참조 위젯셋의 결함(따르지 않음): qt5 `CombineRgn(…,nil)`·`FillRgn(…,0)` 접근 위반, gtk2 `RestoreDC` 범위 밖 값 접근 위반, gtk2 글꼴 열거의 같은 색인 결함, qt5 는 Monospace 에도 가변 피치(5) | `c-rgn`, `c-rev`, `c-font` | 기록만 |

### P7 — WinAPI 소규모 (구현·측정 완료, 2026-12-24)

대상: A-WIN-04, A-WIN-11, A-WIN-07, E-WA-04, A-WIN-05, E-WA-11. 변경 파일: `gtk4winapi.inc`, `gtk4widgets.pas`, `gtk4object.inc`. 패치: 스크래치패드 `patches/p7_only.diff`(154줄), 누적 `patches/p7_cumulative.patch`. 되돌림 지점: `p7pre/`(P7 직전 3개 파일), `p7state/`(완료).

**설계**

| 항목 | 바꾼 것 | 바꾸지 않은 것 | 지점 |
| --- | --- | --- | --- |
| A-WIN-04 | `EnableWindow` 반환 = "이전에 비활성이었나"(`not Enabled`) | 호출처 전수(`wincontrol.inc:6763, 7703`, `screen.inc:409, 466`)가 반환값을 버림 | `gtk4winapi.inc:1748` |
| A-WIN-11 | `GetScrollBarSize`: 세로 막대 = `SB_VERT`·`SM_CXVSCROLL`·`SM_CYVSCROLL`(`TControlScrollBar.GetSize` 는 세로에 `SM_CXVSCROLL`, 가로에 `SM_CYHSCROLL` 을 넘긴다 — `controlscrollbar.inc:177`), 그 밖은 가로. 값은 막대의 두께. `TScrollBar` 컨트롤은 위젯 방향을 따름. 표시되지 않은 막대(할당 ≤1 또는 mapped 아님)는 `gtk_widget_measure` 최소값 | `GetScrollbarVisible`(항상 참, A-WIN-12 KNOWN) | `gtk4winapi.inc:3474` |
| A-WIN-07 | `GetActiveWindow` 가 `Screen.CustomForms`(포커스 순서) 를 훑음. `IsValidHandle` 확인 뒤에만 `Widget` 을 읽고, 힌트 창은 건너뜀, GtkWindow 가 아닌 핸들(다른 컨트롤에 넣은 폼)은 건너뜀 | 네이티브 대화상자·팝업 대체 경로 없음(qt5 는 있음) | `gtk4winapi.inc:2635` |
| E-WA-04·A-WIN-05 | `ShowState` 의 `SW_SHOWNORMAL`·`SW_SHOWMAXIMIZED` 가 전체 화면일 때만 `unfullscreen` 을 먼저 부름 | 전체 화면이 아닌 창의 경로는 한 줄도 바뀌지 않음. 상태 알림 콜백 | `gtk4widgets.pas:15501` |
| E-WA-11 | `AppSetTitle` 을 빈 동작으로(qt5·gtk2 와 같음) | `Application.Title` 값 자체는 LCL 이 보관 | `gtk4object.inc:657` |

**실측** (msgmatrix `p7` 모드, Xvfb·창 관리자 없음)

| 사례 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| `EnableWindow` 활성→비활성 / 비활성→비활성 / 비활성→활성 / 활성→활성 | T / F / F / T | F / T / T / F | 같음 | 같음 |
| 스크롤 상자, 막대가 한 번도 안 보임: `SM_CXVSCROLL` / `SM_CYHSCROLL` | 1 / 1 | 15 / 15 | 14 / 14 | 16 / 16 |
| 세로 막대만 보임: `SM_CXVSCROLL`(세로 막대 폭) | 1 (가로 막대를 읽음) | 15 | 14 | 16 |
| `TScrollBar` 세로 20×100: `SM_CXVSCROLL` | 100 (길이) | 14 | 14 | 0 |
| `TScrollBar` 가로 100×20: `SM_CYVSCROLL` | 100 (길이) | 14 | 14 | 0 |
| 숨긴 `TScrollBar` | 0 | 0 | 14 | 0 |
| `TMemo`(ssNone / ssBoth) | 1 / 1 | 6 / 6 | 14 / 14 | 16 / 16 |
| `TCustomForm.CreateNew` 를 띄운 직후 `GetActiveWindow` | 0 | 그 창 | 그 창 | 그 창 |
| 힌트 창을 띄운 뒤 `GetActiveWindow` | 메인 폼 | 메인 폼 | 메인 폼 | 메인 폼 |
| `Application.Title := 'app-title'` 뒤 메인 폼 `Caption` | `app-title` | `main-caption` | `main-caption` | `main-caption` |
| 자동 스크롤 9개 사례의 Range/Page/`ClientSizeWithoutBar`/`ClientSizeWithBar` | (기준) | 전부 같음 | — | — |

전체 화면 해제(E-WA-04·A-WIN-05)는 **측정하지 못했다** ⚠️ — 이 기계에는 Xvfb 에서 쓸 창 관리자가 없고(`which openbox metacity xfwm4 mutter …` 0건), 창 관리자 없이는 X11 전체 화면 요청이 처리되지 않는다. 근거는 코드뿐이다: `gtk_window_unmaximize`·`maximize` 는 배치에 최대화 필드만 넣고(`gtk-4.6.9/gtk/gtkwindow.c` `gtk_window_compute_base_layout`), 전체 화면 필드는 `gtk_window_unfullscreen`(`gtkwindow.c:5582`)만 건드린다. 실기 확인 목록에 올렸다.

**회귀**: msgmatrix gtk4 `probe2, probe3, input2, input3, keys, keysru, mouse` 0줄 차이, `probe` 는 의도한 1줄(`ENABLEWINDOW disable-an-enabled=False enable-a-disabled=True`), `input nox` 는 스크롤 상자 끌기 위치만. mousematrix 관문 실패 0(2회). valsuite 39/40 `PROCEXIT 0`, 차이는 시간 의존 3종(`toolbar_validation` paints, `treeview_validation` 타이머 경합, `wsdialogs` escape 횟수). keymatrix 는 돌리지 않았다(키 경로에서 바뀐 것은 `GetActiveWindow` 가 TForm 아닌 창을 찾는 경우뿐이고 msgmatrix 키 모드 2종이 0줄 차이).

관문 실행 중 listbox `contentdrag` 행에 폼의 버튼 없는 motion 1건(`form:D0M1U0`, 관문 허용 범위)이 처음 보였다. listbox 를 P7 이전 빌드로 10회, 이후 빌드로 10회 돌려 1회 대 0회 — P7 과 무관한 변동이다. memo `contentdrag`(M=1 U=0 ↔ M=3 U=1)도 P6 의 세 기록에서 이미 두 형태가 나왔다.

**한계·새로 기록한 것**

| ID | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-52 | 스크롤 상자의 LCL 클라이언트 크기가 막대와 무관하게 컨트롤 크기다(200×150). 위젯셋 `GetClientRect` 는 185×135 를 주는데, 막대가 필요 없어진 뒤에도 그대로이고(한 번 보였던 막대의 할당 크기를 계속 뺌) 한 번도 안 보인 막대에서도 1px 씩 뺀다(99×99). Page 가 컨트롤 크기로 잡힌다(세로 400 내용에 vpage=150; qt5 134, gtk2 127) | `p7` autoscroll·fresh 행. `gtk4widgets.pas:14880` 이 `get_visible` 로 판단하는데 GtkScrolledWindow 는 막대를 child-visible 로 숨긴다 | P12 개별 설계(스크롤 컨테이너 기하는 7289a76 이후의 의도된 구조와 맞물림) → **P12 에서도 착수하지 않음(한계로 남김)**: P12-a 는 스크롤 통지만 다뤘다. 클라이언트 크기를 막대에 맞추면 자동 스크롤의 범위 계산과 2026-09 의 강제 할당 수정이 함께 바뀌므로 별도 설계와 실기 확인이 필요하다 |
| N-53 | 위 때문에 `ClientSizeWithoutBar` = `ClientSizeWithBar` = 컨트롤 크기 — 막대 크기 값은 지금 자동 스크롤 계산에 쓰이지 않는다. A-WIN-11 수정은 N-52·A-WIN-12 가 고쳐질 때 효과가 난다 | 같은 행(전후 동일) | 기록만 |
| N-54 | 전체 화면 요청이 아직 반영되지 않은 사이에 `wsNormal`/`wsMaximized` 로 바꾸면 해제가 생략된다(`gtk_window_is_fullscreen` 은 표면 상태가 바뀐 뒤에야 참). gtk2 도 보고된 상태로 판단한다 | `gtkwindow.c:1310, 5492`, `gtk2winapi.inc:9585-9590` | 기록만 — 조건 없이 부르면 일반 표시 경로가 바뀐다 |
| N-55 | 전체 화면 → 최대화에서 GTK 가 `fullscreened` 를 `maximized` 보다 먼저 알려, 콜백이 잠깐 `wsNormal` 을 보고하고 메인 폼이면 `IntfAppRestore` 를 부를 수 있다(창 관리자가 두 요청을 한 번에 반영해도 같은 순서) | `gtkwindow.c:4670-4682`, `gtk4widgets.pas:15103`. 미측정 ⚠️ | 실기 확인 뒤 판단 |
| N-56 | `TMemo` 의 막대 크기 6(오버레이 표시기의 최소 두께), 숨긴 `TScrollBar` 0(gtk2 와 같고 qt5 는 14) | `p7` memo·hidden 행 | 기록만 |
| N-57 | `EnableWindow` 반환은 위젯 자신의 상태 기준(gtk2 와 같음). qt5 는 부모까지 반영한 상태 | `gtk4winapi.inc:1748`, codex 지적(qt5 쪽은 미확인 ⚠️) | 기록만 |
| N-58 | `IsWindow` 는 넘겨받은 핸들의 래퍼를 먼저 읽는다 — 모달이 열린 사이 해제된 창의 핸들이 오면 해제된 메모리를 읽는다(기존) | `gtk4winapi.inc` `IsWindow`, `customform.inc:3013` | 기록만 |
| N-59 | 창 관리자 없는 Xvfb 에서 gtk4 는 둘째 최상위 창의 위치를 정하지 못해, 좌표로 누르는 측정은 그 창에 닿지 않는다(프로브의 "shown+clicked" 행이 gtk4 만 메인 폼) | `p7` custom form 두 행 | 측정 한계 |

### P8a — WS 소규모 (구현·측정 완료, 2026-12-24)

대상 16건: W-13, W-14, W-15, W-16, W-30, W-09, W-17, W-25, I-15, W-32, W-33, W-35, W-37, E-NT-16, W-11, E-NT-11. 고친 것 13건, 고치지 않은 것 3건(W-13 → P12, W-25 의 TextHint → 한계, W-32 → 재현 안 됨). 변경 파일: `gtk4widgets.pas`, `gtk4wsstdctrls.pp`, `gtk4wscomctrls.pp`, `gtk4wstrayicon.pas`. 패치: 스크래치패드 `patches/p8a_only.diff`(540줄), 누적 `patches/p8a_cumulative.patch`. 되돌림 지점: `p8pre/`(P8a 직전의 gtk4 최상위 소스 전부), `p8astate/`(완료 시점의 4개 파일).

**설계**

| 항목 | 바꾼 것 | 바꾸지 않은 것 | 지점 |
| --- | --- | --- | --- |
| W-14 | 정적 텍스트 생성 때 `BorderStyle` 을 위젯에 전달 | 테두리 그리는 방식 | `gtk4wsstdctrls.pp:1709` |
| W-15 | 정적 텍스트 `setText`: `ShowAccelChar` 이면 니모닉 라벨(`&` → `_`), 아니면 글자 그대로 | 단축키 동작(`DialogChar`, LCL 공통) | `gtk4widgets.pas:8076` |
| W-16 | 그룹 상자 캡션을 프레임의 GtkLabel 에 니모닉 글자로 직접 넣음(`_` → `__`, `&` → `_`) | 프레임 구조 | `gtk4widgets.pas:6358` |
| W-15·W-16 (교차 검토 뒤) | 정적 텍스트·그룹 상자는 캡션을 위젯에서 되읽지 않음(WS `GetText` = False). LCL 이 넣은 값을 보관하고(`wincontrol.inc:8387`), gtk2 도 편집 컨트롤만 되읽는다(`gtk2wscontrols.pp:279-295`) | 다른 컨트롤의 `GetText` | `gtk4wsstdctrls.pp:1695, 430` |
| W-30 | 탭 캡션을 마크업이 아닌 니모닉 글자로 넣음 | 탭 라벨 위젯 구성 | `gtk4widgets.pas:8370` |
| W-25 | `TMemo` 실행 중 `BorderStyle` 변경(WS `SetBorderStyle` 재정의) | `TextHint`(N-61) | `gtk4wsstdctrls.pp:1449` |
| W-09 | 색 대화상자: 넣을 때 알파 1, 꺼낼 때 최상위 바이트 0 | 알파 선택 UI | `gtk4widgets.pas:17243, 17256` |
| W-17 | `fsUnderline`/`fsStrikeOut` 을 위젯별 CSS 에 `text-decoration-line` 으로 추가 | CSS 공급자를 붙이는 범위(N-62) | `gtk4widgets.pas:5686` |
| I-15 | 파일 대화상자 버튼 문구를 NULL 로 넘겨 GTK 번역 기본값 사용(`gtkfilechoosernative.c:574, 580`) | 대화상자 종류·필터 | `gtk4widgets.pas:16996` |
| W-33 | `ItemSetImage`: 화면에 묶여 있는 행의 GtkImage 를 직접 갱신(모델을 다시 넣지 않음 — 그 행의 bind 안에서 불릴 수 있다). 첫 열 셀 상자를 찾으려고 bind 가 `lcl-column` 을 기록 | 그리드 뷰, 하위 항목 그림, 묶이지 않은 행(N-66) | `gtk4widgets.pas:12838, 12790, 11028` |
| W-35 | 실행 중 `Checkboxes` 전환 때 행을 다시 바인딩(`RebindAllRows`, 갱신 묶음 안에서는 `FRowsDirty`). 값이 같으면 아무것도 안 함 | 트리 뷰 경로 | `gtk4widgets.pas:13082` |
| W-37 | `DisplayRect` 의 `drIcon`/`drLabel`(항목 자체) = 첫 열의 그림/라벨 위젯 경계(`gtk_widget_compute_bounds`). 라벨은 셀 내용 끝까지(RTL 이면 왼쪽 끝까지). 위젯이 없으면 종전대로 행 사각형 | `drBounds`/`drSelectBounds`, 그리드·트리 뷰 | `gtk4wscomctrls.pp:790`, `gtk4widgets.pas:12818` |
| E-NT-16 | 소유자 그리기 상태에 `odDisabled`(위젯이 비활성), `odFocused`(ListView: 키보드 포커스를 가진 행, 콤보: 포커스된 콤보의 현재 항목) 추가 | `odHotLight`, 다시 그리는 시점(N-69) | `gtk4widgets.pas:11256, 14149` |
| W-11 | 트레이 메뉴 캡션을 DBusMenu 표기로 변환(`&` → `_`, `_` → `__`) | 메뉴가 한 번 만든 사본인 점(I-07, P12-i) | `gtk4wstrayicon.pas:596` |
| E-NT-11 | `GetCapabilities` 에서 `nbcShowCloseButtons` 제거 | 나머지 세 능력값(검증하지 않음) | `gtk4wscomctrls.pp:1952` |

**실측** (msgmatrix `p8-<이름>` 모드, Xvfb·창 관리자 없음. 화면은 `import -window root` 로 떠서 픽셀을 셈)

| 사례 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| 정적 텍스트 `sbsNone` 으로 생성: 위 가장자리 테두리 픽셀 | 92/94 | 0/94 | 0 | 0 |
| 정적 텍스트 `m&xm`, `ShowAccelChar=True`: 글자 픽셀 | 199(`&` 가 보임) | 142(= `mxm`) | 밑줄 포함 +8 | 밑줄 포함 +16 |
| 같은 것 `m&&xm` | 256 | 199 | — | — |
| 그룹 상자 `m_xm` / `m__xm` / `m&xm`: `mxm` 대비 증가 픽셀 | +15 / +29 / +8 | +8 / +15 / +0 | `m_xm` +8 | — |
| 캡션 되읽기 `&`, `a&`, `&_N`(그룹 상자) | `&&`, `a&&`, `_&N` | `&`, `a&`, `&_N` | 같음 | 같음 |
| 탭 폭 `m<m` / `m&&xm` / `<b>mxm</b>` | 30 / 30 / 37(굵게 표시) | 37 / 44 / 98(글자 그대로) | — | — |
| 같은 실행의 GTK 마크업 경고 | 2줄 | 0줄 | — | — |
| `TMemo` 실행 중 single→none / none→single: 위 가장자리 | 94 / 0 (안 바뀜) | 0 / 94 | 같음 | 같음 |
| 색 대화상자에서 `$112233` 확인 | `FF112233` | `00112233` | 미측정 ⚠️ | `00112233` |
| 파일 대화상자 버튼(한국어 로캘, 화면 캡처) | Cancel / Open | 취소(C) / 열기(O), 저장은 저장(S) | — | — |
| 밑줄·취소선 글꼴의 어두운 픽셀 [보통, 밑줄, 취소선, 둘 다]: 정적 텍스트 | 넷 다 같음 | 167 / 222 / 197 / 252 | 전부 반영 | 장식 없음 |
| 같은 것: 편집 / 메모(보통, 밑줄) | 같음 | 167 / 222 / 200 / 255, 153 / 205 | | |
| 같은 것: 버튼·체크 상자·목록 상자·그룹 상자(생성 때) | 같음 | 같음(167×4 등) — N-62 | | |
| ListView 항목을 넣은 뒤 `ImageIndex := 0`(3행): 노란 픽셀 | 0 | 768 | 768 | 768 |
| `Items[1].ImageIndex := 1`: 노랑 / 청록 | 0 / 0 | 512 / 256 | 512 / 256 | 512 / 256 |
| `SortType := stText`, `SortDirection := sdDescending` 뒤 화면의 행 순서 | 맞음 | 맞음 | 맞음 | — |
| `Checkboxes := True`: 글자 시작 x | 27(체크 상자 없음) | 47 | 47(27 → 47) | — |
| `Checkboxes := False` | — | 27 | 27 | — |
| `DisplayRect` 항목 0: bounds / icon / label | 세 값 모두 (0,25,300,57) | icon (6,33,22,49), label (26,33,194,49) | icon (2,0,18,19), label (20,0,150,19) | icon (1,24,17,40), label (21,26,149,47) |
| 소유자 그리기 ListView, 포커스를 준 목록의 선택 행(항목 1) | `odSelected` | `odSelected odFocused` | 항목 1 `odSelected`, 항목 0 `odFocused`(포커스 행이 0) | `odSelected` |
| 같은 것, 항목 0 을 클릭한 뒤 | 미측정 | `odSelected odFocused` | `odSelected odFocused` | 미측정 |
| 같은 것, 비활성 | 상태 추가 없음 | 모든 행 `odDisabled` | `odDisabled` | 없음 |
| 소유자 그리기 콤보, 펼친 목록의 현재 항목 | `odSelected` | `odSelected odFocused` | `odSelected odFocused` | `odSelected` |
| 같은 것, 비활성(닫힌 상태) | 상태 추가 없음 | `odDisabled` | `odDisabled` | `odInactive` |
| 트레이 메뉴 DBusMenu `label`(`&Open`, `A && B`, `x_y`) | `&Open`, `A && B`, `x_y` | `_Open`, `A & B`, `x__y` | — | — |
| `nbcShowCloseButtons in GetCapabilities` / `nboShowCloseButtons` 를 켰을 때 탭 폭 변화 | True / 52 → 52 | False / 52 → 52 | True / 80 → 104 | True / 58 → 81 |

트레이 측정은 사설 세션 버스(`dbus-run-session`)에 최소한의 `org.kde.StatusNotifierWatcher` 를 띄우고 `com.canonical.dbusmenu.GetLayout` 응답을 읽은 것이다 — 실제 트레이가 그 글자를 어떻게 그리는지는 보지 못했다 ⚠️.

**회귀**: msgmatrix gtk4 `probe2, probe3, input2, input3, keys, keysru, mouse` 0줄 차이. `probe` 는 의도한 줄만(P7 의 1줄 + `LISTVIEW item0..2` 의 `label=` 3줄: 행 사각형 → 라벨 사각형). `input nox` 는 스크롤 상자 끌기 위치만. mousematrix 관문 실패 0(2회, 차이는 기록된 변동 3종). 교차 검토 반영 뒤에는 `probe, probe2, probe3, input2, input3, keys, mouse` 와 mousematrix·valsuite 를 다시 돌렸고 `keysru`·`input nox` 는 반영 전 빌드의 결과다. valsuite 39/40 `PROCEXIT 0`(2회), 차이는 `page_status_validation` 의 `caps=` 줄(의도)과 시간 의존 2종(`treeview_validation` 타이머 경합, `wscontrols_validation` 할당 (0,0)). keymatrix 는 돌리지 않았다.

**한계·새로 기록한 것**

| ID | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-60 | W-13: 스크롤 상자·사용자 컨트롤은 `bsSingle` 로 생성해도 테두리가 없다(0/94; qt5·gtk2 94/94). 실행 중 none→single 은 된다 | `p8-border` 행 | 고치지 않음 → P12. 생성 때 기존 CSS 테두리 경로를 켜면 모든 TCustomControl·SynEdit·스크롤 상자에 테두리가 생기는데 그리기 원점 1px 어긋남과 줄지 않는 클라이언트 영역(TODO.md 기록)이 함께 드러난다 → **P12 에서도 착수하지 않음(한계로 남김)**: 사유는 같다 — 테두리를 켜면 스크롤 계열의 그리기 원점 1픽셀 어긋남(`TODO.md` I 절 끝)이 모든 사용자 컨트롤에 드러난다 |
| N-61 | W-25 의 `TextHint`: GtkTextView 에 자리표시자 기능이 없다. gtk2 도 표시하지 않는다(qt5 는 표시) | `p8-caption` memo 3행(힌트 유무에 픽셀 동일) | 한계로 기록 |
| N-62 | W-17: 생성 때 버튼·체크 상자·목록 상자·그룹 상자, 나중에 만들어지는 ListView 행, 탭 캡션에는 밑줄·취소선이 붙지 않는다. CSS 공급자는 처음 만들 때 있던 자손에만 붙고(`gtk4widgets.pas:4665` `ApplyWidgetCss`), `text-decoration-line` 은 상속되지 않는 속성이다(`gtkcssstylepropertyimpl.c:914-916` 플래그 0). 탭 캡션은 따로 CSS 를 만든다(`gtk4wscomctrls.pp:2210`). 버튼은 라벨이 생긴 뒤 실행 중에 바꾸면 반영된다(167 → 222) | `p8-font` 행, codex 지적 5 | 기록만 — 호출마다 자손에 다시 붙이면 컨테이너의 CSS 가 LCL 자식 컨트롤로 샌다 |
| N-63 | GTK4 는 Alt 를 누르기 전에는 니모닉 밑줄을 그리지 않는다. 정적 텍스트·그룹 상자의 단축 글자 밑줄이 평소에 안 보이는 것은 그 때문(qt5·gtk2 는 항상 보임) | `p8-caption` 픽셀 수(`m&xm` = `mxm`) | GTK 관례, 기록만 |
| N-64 | 색 대화상자의 qt5 값은 재지 못했다(Return 으로 닫히지 않아 시간 초과). gtk4 는 Alt+S 로 확인 | `p8-colordlg` | 측정 한계 |
| N-65 | W-32 는 재현되지 않았다. 수정 전에도 정렬 뒤 화면의 행 순서가 맞다 — `items-changed(0, N, N)` 이 보이는 행을 다시 바인딩한다 | `p8-lv` 수정 전 행, `gtk4widgets.pas:12689` | 코드 변경 없음 |
| N-66 | W-33 이 다루지 않는 것: 그리드 뷰(`vsIcon`/`vsSmallIcon`)와 하위 항목 그림은 종전대로 다시 그리기 요청뿐. 사용자 그리기(`OnCustomDrawItem`) 처리기가 있는 목록에서 그림을 없애면(`ImageIndex := -1`) 다음 바인딩까지 옛 그림이 남는다(종전과 같음) | `gtk4widgets.pas:12838`, codex 지적 2 | 기록만 |
| N-67 | `Checkboxes` 를 행의 bind·그리기 처리기 안에서 바꾸면 그 안에서 모델을 다시 넣는다. `ItemSetText` 와 같은 구조이고(`gtk4widgets.pas:12744`), LCL 은 값이 바뀔 때만 WS 를 부른다(`customlistview.inc:1841`). 실행 측정 없음 ⚠️ | codex 지적 1 | 기록만 |
| N-68 | `DisplayRect`: 그림이 없는 항목의 `drIcon` 과 화면에 묶이지 않은 행은 종전대로(행 사각형 / 빈 사각형). 사용처는 캡션 편집기 위치(`customlistview.inc:501`)와 IDE 팔레트 옵션의 사용자 그리기(`componentpalette_options.pas:664`, bind 안의 같은 호출과 상쇄됨 `gtk4widgets.pas:11073`). RTL 배치는 코드만 ⚠️ | `p8-lv`, codex 지적 3 | 기록만 |
| N-69 | 소유자 그리기: `odHotLight` 없음. 포커스만 옮겨질 때(Ctrl+↓)는 셀이 다시 그려지지 않아 상태가 전달되지 않는다(측정: 그리기 0회, qt5 는 다시 그림). 닫힌 콤보의 `odFocused` 도 다음 그리기 때에만. gtk4 는 `odBackgroundPainted` 를 항상 넣는다(gtk2 와 같고 qt5 는 없음). 목록 상자 소유자 그리기는 여전히 없다(E-NT-07, P12-c) | `p8-odl`, `p8-odc`, `p8-od` | 기록만 |
| N-70 | `nbcShowCloseButtons` 를 내리면 IDE 의 "닫기 버튼 표시" 선택 상자가 gtk4 에서 꺼진다(`editor_multiwindow_options.pas:221`). 닫기 버튼 자체의 구현은 하지 않았다 | 코드 | 의도한 결과 |
| N-71 | `TransformAmpersandsAndUnderscores` 는 끝의 홑 `&` 를 그대로 두므로 역변환이 `&&` 를 낸다(`gtk4objects.pas:3047`). 버튼 등 캡션을 위젯에서 되읽는 다른 컨트롤에는 남아 있다 | `p8-amp` 수정 전 그룹 상자 행 | 기록만(공용 함수) |

### P8b — 탭 페이지 식별 (구현·측정 완료, 2026-12-24)

**실측으로 드러난 원인 — 목록에 적힌 것보다 컸다.** GTK4 에서 노트북 페이지 위젯의 부모는 노트북이 아니라 내부 GtkStack 이다(`gtknotebook.c:4083`). 종전 `TGtk4NoteBook.RemovePage` 는 "부모가 노트북일 때만 제거"를 확인했으므로 **한 번도 제거하지 않았다**(임시 추적 출력으로 매 호출이 건너뛰는 것을 확인, 추적 코드는 제거함). 그래서 `TabVisible := False` 나 페이지 `Free` 뒤에도 탭이 남고, 다시 보이게 하면 탭이 하나 더 생겼다. 설치된 deb -8 의 LCL 로 같은 프로브를 돌려도 출력이 같다 — 이 작업이 만든 회귀가 아니라 원래 있던 결함이다. W-27·W-28·E-NT-12 는 이 결함 위에 얹힌 증상이다.

| 항목 | 설계 | 지점 |
| --- | --- | --- |
| 페이지 제거(근본) | 제거의 주인을 **페이지 핸들 파괴** 하나로 둔다. LCL 은 WS `RemovePage` 뒤에 항상 페이지 핸들을 파괴하고, 페이지를 `Free` 할 때는 `RemovePage` 없이 핸들만 파괴한다. `TGtk4Page.RemoveFromNotebook` 이 위젯으로 네이티브 번호를 찾아(`page_num`) 갱신 괄호 안에서 제거한다. 탭 컨트롤·소유 폼이 파괴 중이거나, 핸들을 다시 만드는 중이거나, 프로그램 종료 중이면 손대지 않는다(노트북이 통째로 정리한다 — 종료 경로의 과거 사고를 피하려는 조건) | `gtk4widgets.pas:8413`, 호출 `gtk4widgets.pas:8476` |
| W-28 | WS `RemovePage` 는 명시적 빈 동작(받는 값이 보이는 인덱스라 여기서 페이지를 특정하지 않는다) | `gtk4wscomctrls.pp:1897` |
| W-27 | `SetPageIndex`: LCL 인덱스 → 페이지 → 그 위젯의 네이티브 번호. 범위 밖·핸들 없음·탭 없는 페이지는 무시 | `gtk4wscomctrls.pp:2067`, `gtk4wscomctrls.pp:2090` |
| E-NT-12 | `AddPage`·`MovePage` 를 갱신 괄호로 감싼다(GTK 가 첫 페이지를 넣으며 내는 `switch-page` 가 `OnChanging` 으로 새지 않게). 처리기는 이미 `InUpdate` 를 본다(`gtk4widgets.pas:8576`, `gtk4widgets.pas:8634`) | `gtk4wscomctrls.pp:1833`, `gtk4wscomctrls.pp:1881` |
| (교차 검토 뒤 추가) 첫 네이티브 페이지 | 빈 노트북에 들어간 첫 페이지가 LCL 의 `PageIndex` 와 다르면(앞 페이지들이 탭 없음) `TCN_SELCHANGE` 를 한 번 보낸다 — gtk2 와 같은 결과 | `gtk4wscomctrls.pp:1867` |
| (교차 검토 중 발견) 루트 밖 realize | `ShowHide` 의 즉시 realize 를 최상위 창 안에 있을 때만 한다. 탭에서 빠진 시트가 자식과 함께 루트 밖에서 realize 되면 GTK 가 경고하고, 그 시트를 다시 넣을 때 `gtk_widget_root` 단정(`gtkwidget.c:2473`)으로 **프로세스가 중단**됐다(gdb 역추적으로 호출 지점 확인). 수정 전에도 있던 중단이다 | `gtk4wscontrols.pp:784`, `lazgtk4_compat.pas:328` |

**측정** (`p8-tabs`: 4쪽 A·B·C·D 를 색 패널로 구분, 단계마다 PageIndex·활성 쪽·보이는 색·탭 폭 목록·이벤트)

| 단계 | gtk4 수정 전 | gtk4 수정 뒤 | gtk2 | qt5 |
| --- | --- | --- | --- | --- |
| 생성 | 이벤트 `chging(0)` | 이벤트 없음 | 없음 | 없음 |
| `B.TabVisible := False` | 탭 4개 그대로 | 탭 3개 | 3개 | 3개 |
| D 도 숨김 | 4개 | 2개 | 2개 | 2개 |
| B 다시 보임 | 탭 5개(중복), 보이는 쪽이 C→B 로 바뀜 | 3개, C 유지 | 3개, C | 3개, C |
| `ActivePage := C`(A 를 뒤로 옮긴 뒤) | B 가 보임 | C | C | C |
| 활성 쪽 C 를 `Free` | 탭 5개 그대로 | 3개, A 가 보임 | 3개, A | (qt5 는 탭 수 표기가 다름) A |
| B 숨기고 `ActivePage := D` | A 가 보임 | D | D | D |
| 둘째 탭 클릭 | 빈 쪽, `chging(3)` 뿐 | A, `chging(3) chg(2)` | 같음 | 같음 |

수정 뒤 gtk4 는 16단계 전부 gtk2 와 같은 값(탭 폭만 테마 차이). `p8-tabs2`(탭 컨트롤·페이지의 `RecreateWnd`, `TabPosition`, 부모 이동, 활성 쪽 숨김, 쪽 해제, 둘째 폼 해제, 폼 숨김/표시/닫기)도 gtk2 와 같은 양상이고 stderr 0줄(수정 전: 중복 탭·빈 쪽·Gdk-CRITICAL). `p8-tabs3`(살아 있는 빈 컨트롤에 숨은 A, 보이는 B·C 추가 → 전부 숨김 → 다시 보임): 수정 전 gtk4 는 중단(exit 134), 수정 뒤 8단계가 gtk2 와 같다(B 추가 때 `pi=1`, `chg(1)`).

**IDE 실측**(Xvfb, 새 유닛 2개 추가 → 페이지 닫기 → 탭 전환 → 페이지 닫기 → 종료): 수정 전 빌드는 닫은 탭(Unit3, Unit1)이 탭 줄에 그대로 남았고, 수정 뒤에는 3 → 2 → 1 개로 줄어든다. 두 빌드 모두 종료 코드 0, 로그의 경고 줄은 같다(`g_regex_match_full`, codetools 의 "no pascal code found" — 둘 다 수정 전에도 나옴).

**회귀**: msgmatrix `probe2 probe3 input2 input3 keys keysru mouse` 차이 0줄, `probe` 는 의도한 줄만, `input nox` 는 스크롤 위치 줄만(알려진 타이밍). valsuite 39/40(실패 1 은 원래 빌드 안 되는 예제), 직전 결과와의 차이는 알려진 타이밍 3종뿐. mousematrix 관문 실패 0. `make bigide` 오류 0, IDE 스모크 정상.

**남은 한계**

| # | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-72 | 좀비 탭 결함은 배포된 deb -8 에도 있다(IDE 에서 닫은 편집기 탭이 남는 현상 포함). 이번 수정이 들어간 빌드부터 사라진다 | deb -8 LCL 로 돌린 `p8-tabs` 출력이 수정 전과 같음, IDE 수정 전/뒤 화면 | 사용자 실기 확인 |
| N-73 | 페이지 하나만 `RecreateWnd` 하면 그 탭이 사라지고 탭 컨트롤을 다시 만들 때 돌아온다 — gtk2 와 같다(qt5 는 유지). 수정 전에는 탭은 남고 쪽이 비어 보였다. gtk4 위젯셋 안에 페이지를 `RecreateWnd` 하는 곳은 없다 | `p8-tabs2` 3·4단계, `controls.pp:3098`, `custompage.inc:204`, codex 1회차 지적 1 | 기록만 |
| N-74 | `TGtk4NoteBook.RemovePage` 는 이제 호출되지 않는다(삭제하지 않음 — 범위 밖). 디자이너에서 `TabVisible=False` 쪽이 있을 때의 `NotebookPageRealToLCLIndex` 는 측정하지 않았다 ⚠️ | 코드 | 기록만 |
| N-75 | `OnChange`·포커스 처리기 안에서 지금 추가/제거 중인 쪽을 해제하면 LCL 공통 코드가 해제된 쪽을 건드린다. 수정 전(삽입 중 `switch-page` 가 동기로 왔다)과 gtk2 도 같은 구조다. 실행 재현 없음 ⚠️ | `p8-tabs3` 수정 전 행의 `chging(0) chg(1)`, codex 1회차 지적 3·2회차 지적 1 | 기록만 |
| N-76 | 핸들을 만들기 전에 탭 없는 쪽이 `PageIndex` 로 잡혀 있으면(숨은 A, 보이는 B) 세 위젯셋이 제각각이다: gtk4 는 B, gtk2 는 빈 쪽, qt5 는 A 를 보여 주고 `PageIndex` 는 모두 0. 생성 중 통지는 LCL 이 버린다(`customnotebook.inc:1122`). 수정 전 gtk4 도 같은 값이었고 그 뒤 A 를 보이게 하면 중단됐다(지금은 정상) | `p8-tabs4` | LCL 쪽 상태, 기록만 |
| N-77 | 루트 밖에서 보이게 된 컨트롤은 이제 붙을 때 GTK 가 realize 한다. 그 사이의 크기 조회가 달라졌는지는 회귀 세트로만 확인했다(개별 측정 없음) ⚠️. 탭이 하나도 없는 노트북에서 GTK 가 `GtkGizmo (tabs) reported min height -3` 경고를 한 번 낸다(수정 전에는 탭이 0개가 될 수 없었다) | `p8-tabs3` stderr 1줄, codex 2회차 B | 기록만 |
| N-78 | `Application.Terminate` 뒤에 쪽을 숨기면 그 탭은 남는다(종료 경로 보호 조건 때문) | `gtk4widgets.pas:8413` 의 조건, codex 1회차 "기타" | 의도한 절충 |

### P9 — 파일 드롭 (구현·측정 완료, 2026-12-24)

검토 때는 코드로만 확인했던 항목이다. Xvfb 에서 XDND 를 실제로 재현할 수 있었다: GTK4 파이썬 드래그 원본(`dragsrc.py`, `text/uri-list` 제공, 제안 동작 지정)을 띄우고 xdotool 로 끌어 하네스 폼에 놓는다(`p8-drop <동작>:<종류>:<대상>`). 원본 쪽 `drag-end` 의 선택 동작과 삭제 지시(`delete`)를 함께 기록한다.

| 항목 | 설계 | 지점 |
| --- | --- | --- |
| C-DD-01 | 원인은 호출부가 아니라 바인딩이다. `TGdkDragActionIdx` 가 GTK3 배열(DEFAULT·PRIVATE 포함)이라 모든 동작이 한 비트씩 밀려 있었다. GTK4 값(`gdkenums.h:246`)에 맞춰 COPY=0, MOVE=1, LINK=2, ASK=3 으로 고치고 없는 이름 둘을 뺐다. 이 열거형을 쓰는 곳은 파일 드롭 한 곳뿐(전수 grep). 대상의 동작은 복사·이동·링크 모두(qt5 와 같은 결과) — GTK 는 원본이 복사를 제안하면 항상 복사를 고른다(`gtkdroptarget.c:212`) | `lazgdk4.pas:2908`, `gtk4wsforms.pp:534` |
| C-DD-03 | 로컬 경로가 없는 항목은 URI 문자열로 넘긴다(qt5·gtk2 실측과 같음, `gtk2callback.inc:3423`) | `gtk4wsforms.pp:486` |
| (교차 검토) 목록 누수 | `gdk_file_list_get_files` 는 목록 컨테이너의 복사본을 준다(`gdkcontentformats.c:862`). 드롭마다 노드가 새고 있었다 — 끝에서 `g_slist_free`. 바인딩 주석("해제하지 말 것")도 바로잡음 | `gtk4wsforms.pp:495`, `lazgtk4_compat.pas:858` |

**측정** (원본의 선택 동작 / 삭제 지시 / 폼이 받은 항목 수)

| 원본 제안 : 내용 : 놓는 곳 | gtk4 수정 전 | gtk4 수정 뒤 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| 복사+이동+링크 : 파일 2개 : 폼 | **move / delete=True** / 2 | copy / False / 2 | copy / False / 2 | copy / False / 2 |
| 복사 : 파일 : 폼 | **거부**(no-target) / 0 | copy / False / 2 | copy / False / 2 | copy / False / 2 |
| 이동 : 파일 : 폼 | move / True / 2 | move / True / 2 | move / True / 2 | move / True / 2 |
| 링크 : 파일 : 폼 | link / False / 2 | link / False / 2 | link / False / 2 | 거부 |
| 전부 : sftp URI + 파일 : 폼 | move / True / **1**(URI 빠짐) | copy / False / 2(URI 그대로) | copy / False / 2 | copy / False / 2 |
| 이동 : sftp URI + 파일 : 폼 | (재지 않음) | move / True / 2 | move / True / 2 | move / True / 2 |
| 전부 : text/plain 만 : 폼 | 거부 | 거부 | 수락하나 이벤트 없음 | 거부 |
| 전부 : 파일 : 메모 위 | move / True / 2 | copy / False / 2 | copy / False / 2 | 거부 |
| 전부 : 파일+text/plain : 메모 위 | 메모에 글자 삽입, 폼 이벤트 없음 | 같음 | 폼 이벤트 2 | 메모 삽입 + 폼 이벤트 1 |
| 복사 : 파일 : `AllowDropFiles=False` | 거부 | 거부 | 거부 | 거부 |

수정 전의 첫 줄이 실제 피해 경로다: 파일 관리자에서 끌어다 놓으면 "이동"으로 협상되고 원본에 삭제 지시가 간다(원본이 지시를 따르면 파일이 지워진다).

**회귀**: msgmatrix `probe2 input2 mouse` 차이 0줄. 열거형은 다른 사용처가 없다(`lazarus/` 아래 GTK4 쪽 전수 grep, 바인딩의 선언만 남음).

**남은 한계**

| # | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-79 | 이동만 제안하는 원본은 이동으로 수락되고 삭제 지시가 간다. `OnDropFiles` 처리기가 아무것도 하지 않아도 그렇다 — 세 위젯셋이 같다 | 측정표 3·6행, codex 지적 1 | 기록만 |
| N-80 | URI 문자열(`sftp://…`)이 `OnDropFiles` 로 전달되므로 항목을 로컬 파일 이름으로만 다루는 처리기는 "파일 없음"을 낸다(IDE 포함). qt5·gtk2 도 같은 문자열을 준다(실측). 수정 전 gtk4 는 그 항목을 조용히 버렸다 | 측정표 5행, codex 지적 2 | 기록만 |
| N-81 | 드롭 데이터가 도착하기 전에 폼이 해제되면 콜백이 해제된 폼 포인터를 쓴다(`gtk4wsforms.pp:499`). 원래 있던 구조, 재현하지 않음 ⚠️ | codex 기존 결함 1 | 기록만(P12-e 에서 드롭 대상을 손볼 때 함께) |
| N-82 | 자식 편집 컨트롤 위에 떨어진 드롭이 텍스트 형식도 제안하면 자식이 먼저 받는다(C-DD-02) — 측정으로 확인. qt5 는 폼이 받고 gtk2 는 둘 다 받는다 | 측정표 9행 | P12-e |
| N-83 | `text/plain` 만 제안하는 원본은 받지 않는다(gtk2 와 같음, qt5 는 수락하지만 이벤트는 없음). 통지 순서는 gtk4·gtk2 가 폼 → 응용, qt5 가 응용 → 폼 | 측정표 7행 | 기록만 |

### P10 — 창 관리(X11) (구현·측정 완료, 2026-12-24)

검토 때는 "실기 필요"로 미뤘던 묶음이다. 창 관리자가 있어야 판정되는데, Xvfb 위에 **격리한 gnome-shell(mutter)** 을 X11 창 관리자로 띄워 측정할 수 있었다(`run_wm.sh`: 자체 D-Bus 세션, 자체 런타임·설정·캐시 디렉터리, 메모리 GSettings. 시작 직후 Activities 개요 상태라 Escape 를 한 번 보내야 창 활성화·복원이 된다). 하네스 `p10-<항목>` 모드가 `xprop`·`xdotool`·`xwininfo` 로 X 속성·위치·쌓임 순서를 읽는다. xdotool 의 `getwindowgeometry` 위치는 재부모화된 창에서 실제보다 (+10, +82) 크게 나오므로 절대값이 아니라 gtk2·qt5 와의 일치로 판정했다(IDE 측정은 `xwininfo` 절대 좌표).

단계는 넷으로 나눴고 단계마다 측정했다: P10a(생성 때 속성) → P10b(X11 상태) → P10c(위치) → P10d(측정 중 새로 찾은 모달 부모).

| 항목 | 설계 | 지점 |
| --- | --- | --- |
| E-WA-05, W-01, W-02 | 핸들 생성 때 `BorderStyle` 의 크기 조절 가능 여부와 `biSystemMenu`(닫기 버튼)를 적용한다(설계 중이 아닐 때). 지금까지는 실행 중에 속성을 바꿔야만 반영됐다 | `gtk4wsforms.pp:231`, `gtk4wsforms.pp:232` |
| E-WA-09, W-03 | LCL 은 `SetRealPopupParent` 를 나중 변경에만 부른다. 표시 직전(맵 전)에 `GetRealPopupParent` 를 transient-for 로 건다. 조건은 gtk2 와 같다(항상 위·모달·팝업 폼 제외, `gtk2wsforms.pp:719`) | `gtk4wsforms.pp:383` |
| E-WA-08, W-04 | GTK 4 의 GtkWindow 에는 작업 표시줄 속성이 없지만 X11 백엔드에 `gdk_x11_surface_set_skip_taskbar_hint` 가 남아 있다(dlsym). 원하는 값을 기억해 두었다가 표시 때마다 다시 건다 | `gtk4widgets.pas:15789`, `gtk4widgets.pas:15879` |
| E-WA-06, A-WIN-22, I-18 | GTK 4.6 에 keep-above 가 없어, 창 관리자에 `_NET_WM_STATE` 클라이언트 메시지(ABOVE 추가/제거)를 직접 보낸다. GDK 가 맵 때 `_NET_WM_STATE` 를 다시 쓰므로 표시 뒤마다 재전송. `AppRemoveStayOnTopFlags`/`AppRestoreStayOnTopFlags` 가 실제로 내리고 되돌린다. 해제 호출 횟수를 세어 **마지막 복원에서만** 되돌린다(중첩 모달) | `gtk4widgets.pas:15818`, `gtk4wsforms.pp:672`, `gtk4object.inc:686`, `gtk4object.inc:724` |
| E-WA-07 | `gtk_window_set_icon` 은 GTK 4 에서 없어졌다. 픽스버프를 텍스처로 바꿔 `gdk_toplevel_set_icon_list` 로 넘긴다(X11: `_NET_WM_ICON`). 표면이 생긴 뒤에만 가능하므로 표시 때 적용 | `gtk4widgets.pas:15865`, `lazgtk4_compat.pas:1863` |
| E-WA-03 | 최소화는 GtkWindow 속성에 없고 최상위 표면의 `notify::state` 에만 있다. 표면이 생기는 표시 시점에 연결하고, 폼이 아직 모르는 변화만 `LM_SIZE`(`SIZE_MINIMIZED`/복원)로 알린다. 메인 폼이면 `IntfAppMinimize`/`IntfAppRestore`. `AppRestore` 는 실제로 최소화된 창만 `present` 한다(`gtk_window_unminimize` 만으로는 mutter 에서 복원되지 않음 — 실측) | `gtk4widgets.pas:15891`, `gtk4widgets.pas:15918`, `gtk4widgets.pas:15945`, `gtk4object.inc:629` |
| E-WA-01, A-WIN-03 | **배치**: 장식 있는 폼을 맵 직후와 `SetBounds` 에서 `XMoveWindow` 로 옮긴다(창 관리자는 이 요청을 프레임 위치로 읽는다). 이미 그 자리로 알고 있으면 보내지 않는다(gtk2 의 규칙, `gtk2proc.inc:7179`). **추적**: GTK 4 에는 "창이 움직였다" 신호가 없어 GdkX11Display 의 `xevent` 신호(`gdkdisplay-x11.c:3086`)에서 추적 중인 폼의 ConfigureNotify 를 보고, idle 에서 위치를 읽어 `LM_MOVE` 로 알린다. **좌표**: 클라이언트 원점이 아니라 프레임 위치(원점 − `_NET_FRAME_EXTENTS`)로 보고해야 배치와 맞는다 — 기존 주석이 경고하던 "드리프트"의 원인이 이것이었다 | `gtk4widgets.pas:15745`, `gtk4widgets.pas:16653`, `gtk4wsforms.pp:488`, `gtk4widgets.pas:15684`, `gtk4widgets.pas:15635`, `gtk4widgets.pas:17169` |
| (P10c 보호 장치) | ① 모든 `gdk_x11_*` 호출은 창의 디스플레이 형이 `GdkX11Display` 일 때만(Wayland 무동작). ② 맵되지 않은 창은 보고하지 않는다(숨김/표시마다 제목 표시줄 높이만큼 밀리던 것을 측정으로 잡음 — qt5 에는 이 드리프트가 있다). ③ 최소화·최대화·전체 화면 중에는 배치도 보고도 하지 않는다. GTK 가 상태를 늦게 알기 때문에 LCL 의 `WindowState` 와 "요청해 둔 상태"(3초 한도)도 함께 본다. ④ 최대화로 시작한 폼은 프로그램이 `wsNormal` 을 요청해 정상이 될 때 폼 좌표로 옮긴다(사용자가 되돌린 경우는 옮기지 않고 그 자리를 보고). ⑤ `poDefault`/`poDefaultPosOnly` 의 첫 표시는 창 관리자에 맡긴다. ⑥ 설계 중 폼, 힌트 창, override-redirect 팝업은 대상이 아니다(기존 경로 유지) | `gtk4widgets.pas:15616`, `gtk4widgets.pas:17183`, `gtk4widgets.pas:15707`, `gtk4widgets.pas:15723`, `gtk4widgets.pas:17195`, `gtk4wsforms.pp:487` |
| (새 발견) 모달 부모 | 측정 중에 찾은 기존 결함: 첫 단계 모달 폼에 transient-for 가 없어, 사용자가 주 창을 누르면 창 관리자가 **주 창을 모달 창 위로 올린다**(응용이 멈춘 것처럼 보임). LCL 의 `GetRealPopupParent` 는 모달이면 활성 폼(없으면 메인 폼)을 돌려준다(`customform.inc:1471`). 표시 전에 그 폼이 보이는 상태면 transient-for 로 건다. `CloseModal` 에서 `PopupMode = pmNone` 이면 되돌린다 | `gtk4wsforms.pp:398`, `gtk4wsforms.pp:528` |

**측정** (mutter, 1600×1000. "=" 는 같은 값)

| 경우 | gtk4 수정 전 | gtk4 수정 뒤 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| 생성 때 `bsDialog`/`bsSingle` | 크기 조절 가능(최소 1×1) | 고정(최소=최대=현재 크기) | 고정 | 고정 |
| 생성 때 `bsToolWindow` | 크기 조절 가능 | 고정 | 크기 조절 가능 | 고정 |
| 생성 때 `BorderIcons = []` | 닫기 있음 | 닫기 없음 | 닫기 있음(최소·최대만 뺌) | 닫기 있음(생성 때만 반영) |
| 표시 전에 준 `PopupParent`(pmExplicit), pmAuto | transient-for 없음 | 메인 창 | 메인 창 | 메인 창 |
| `ShowInTaskBar = stNever`(표시 전/뒤), `stAlways` 로 복귀 | 변화 없음 | SKIP_TASKBAR 설정/해제 | 표시 전 값만 반영(표시 뒤 `stAlways` 로 바꿔도 남음) | 설정/해제 |
| `fsStayOnTop`·`fsSystemStayOnTop`(표시 전/뒤), `fsNormal` 복귀 | ABOVE 없음, 주 창 활성화 뒤 아래 | ABOVE, 위 유지 / 해제 | 표시 전에 준 것만 ABOVE | ABOVE(전·뒤) / 해제 |
| 아이콘(표시 전/뒤 설정, 없음, `Application.Icon`) | `_NET_WM_ICON` 없음 | 있음 / 없음 / 있음 | 표시 전에 준 것만 | 있음 / 없음 / 있음 |
| 창 관리자가 폼을 최소화/복원 | 상태·이벤트 없음 | `wsMinimized`/`wsNormal`, `OnWindowStateChange` | = | 상태·이벤트 없음 |
| 창 관리자가 메인 폼을 최소화/복원 | 없음 | 위 + `OnMinimize`/`OnRestore` | = | 최소화는 상태만 바뀌고 이벤트 없음, 복원은 이벤트 있음 |
| `Application.Minimize` → `Application.Restore` | 최소화되나 LCL 은 normal; **Restore 뒤에도 최소화 상태** | 최소화·복원, 이벤트 | = | Restore 뒤에도 최소화 상태 |
| `poDesigned` (300,200), `SetBounds(520,330)`, `Left := 100` | 항상 창 관리자가 정한 자리 | 요청한 자리 | = | = |
| 창 관리자가 (640,420) 으로 옮김 | LCL 좌표 그대로(100,330) | (640,420) | (640,383) — 37 어긋남 | (640,420) |
| 숨겼다 다시 표시 | 창 관리자 자리로 되돌아감 | 같은 자리 | 37 씩 올라감 | 같은 자리 |
| 최대화로 시작 → `wsNormal` | 창 관리자 자리, LCL 은 (50,50) 이라 믿음 | LCL (50,50), 실제 창도 그 자리 | LCL (50,50) | LCL (50,50), 실제 창도 그 자리 |
| 모달 폼 | transient 없음, 주 창 활성화 뒤 **모달이 아래** | 메인 창의 transient, DIALOG, 위 유지 | = | = |
| 항상 위 폼 + 모달 + 중첩 모달 | (ABOVE 자체가 없음) | 모달 중 해제, 중첩이 닫혀도 해제 유지, 모두 닫히면 복원 | 끝난 뒤에도 복원 안 됨 | 중첩이 닫힐 때 너무 일찍 복원 |
| 최소화 중 `SetBounds`(크기) | — | 최소화 유지, 복원 뒤 새 크기 | = | = |
| 전체 화면 ↔ 정상 ↔ 최대화(P7 의 N-54·N-55) | 모두 맞는 상태로 감 | 같음(중간에 `wsNormal` 통지 없음) | 전체 화면 → 최대화가 정상으로 감 | 전체 화면 진입 때 LCL 은 normal, 해제 안 됨 |

IDE(`idewm.sh`, 같은 설정 디렉터리로 두 번 실행): 주 창·객체 검사기·소스 편집기가 기본 배치 자리에 놓이고 10초 간격 두 번 측정이 같다. 객체 검사기를 옮기고 Alt+F4 로 끝낸 뒤 다시 실행하면 옮긴 자리(900,185)에 그대로 뜬다. 종료 코드 정상, 로그의 오류 줄은 기존 2건(`g_regex_match_full`, codetools "no pascal code found")뿐.

**회귀**: WM 프로브 15종은 수정 단계마다 직전 결과와 비교(의도한 줄만 다름). WM 없는 환경: msgmatrix `probe2 probe3 mouse keys input3` 0줄(`keysru` 는 1회차 수정 뒤 0줄, 2회차 뒤에는 다시 돌리지 않음); `probe`·`input`·`input2` 는 화면 좌표만 다르다(주 창이 이제 (0,0) 이 아니라 폼의 (50,50) 에 놓인다 — 클라이언트 기준 값은 같음). valsuite 39/40(P8 때 결과와 다른 줄은 진행 막대 예제가 찍는 GLib 소스 번호 90→91 하나 — 식별자 값일 뿐이다; 표준 오류 줄 수 1812 로 같음). mousematrix 관문 0 실패 — `formmenu` 의 클라이언트 클릭 좌표가 (320,208) 에서 qt5·gtk2 와 같은 (320,220) 이 됐다. `make bigide` 오류 0, IDE 스모크 창 4개.

**남은 한계**

| # | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-84 | 표시된 뒤에는 폭을 줄일 수 없다(500 → 250 요청에 창은 500, LCL 은 250). IDE 주 창의 폭 진동을 막으려는 기존 우회책이다 | `gtk4widgets.pas:16612`, `p10-resize` 실측(수정 전후 같음) | 기록만 — 건드리지 않음 |
| N-85 | 최대화·전체 화면 중에 LCL 의 `Left/Top/Width/Height` 는 정상 상태 값 그대로다(gtk2·qt5 는 1600×931 등 실제 값). 상태 자체는 맞다 | `p10-full`, `p10-minsize` 실측 | 기록만(크기 보고 경로는 P10 범위 밖) |
| N-86 | `BorderIcons` 에서 `biSystemMenu` 를 빼면 닫기 버튼이 없어진다(GTK 의 `deletable`). qt5 는 닫기를 남기고 최소·최대만 뺀다. `biMinimize`/`biMaximize` 는 GTK 4 에 수단이 없어 반영되지 않는다. LCL 의 작업 대화상자 에뮬레이션이 `BorderIcons := []` 를 쓴다(`lcltaskdialog.pas:885`) | `p10-icons` 실측 | 실기 확인 뒤 판단(§7) |
| N-87 | `poScreenCenter` 는 프레임 높이를 모르고 계산되어 19px 아래, `poMainFormCenter` 는 주 창 원점 없이 계산된다(gtk4 (170,130), 참조 (220,217)). `GetWindowRect` 가 할당 사각형을 돌려주기 때문(E-WA-10) | `gtk4winapi.inc:4096`, `p10-pos` 실측 | P12-j 에서 일부 해소: `poMainFormCenter` 는 (220,235)로 X 가 맞고 Y 가 18 아래, `poScreenCenter` 는 (640,410)으로 여전히 19 아래(참조 (220,217)·(640,391)). 남은 차이는 창이 보이기 전에는 프레임 높이(37)를 알 수 없어서다 — 한계로 둔다 |
| N-88 | `poDefault`/`poDefaultPosOnly` 첫 표시는 창 관리자가 정한다(gtk2·qt5 는 폼의 `Left/Top`). gtk4 의 `GetWindowRelativePosition` 이 표시 전에 (0,0) 을 주므로 그대로 옮기면 화면 구석으로 간다 | `p10-pos` 실측 | 기록만 |
| N-89 | 위치 지정·추적은 X11 전용이다(Wayland 는 프로토콜에 없음). 설계 중인 폼은 대상이 아니다. `GDK_SCALE` ≠ 1 에서는 X 장치 픽셀을 그대로 쓴다(기존 팝업·`ClientToScreen` 경로와 같은 가정) — 미측정 ⚠️. `_NET_FRAME_EXTENTS` 를 주지 않는 창 관리자에서는 제목 표시줄만큼 어긋난다 — 미측정 ⚠️ | `gtk4widgets.pas:15659`, codex 1회차 6 | 실기 확인(§7) |
| N-90 | 최대화로 시작한 폼을 **사용자가** 되돌리면 창 관리자가 고른 자리에 남는다(gtk2 는 폼 좌표). 프로그램이 되돌릴 때만 폼 좌표로 옮긴다 — 사용자의 끌기와 다투지 않기 위한 선택. 창 관리자가 상태 요청에 답하지 않으면 3초 동안 그 창의 위치 보고가 멈춘다 | `gtk4widgets.pas:17195`, `gtk4widgets.pas:15723`, codex 2회차 a·b | 기록만 |
| N-91 | 최소화로 시작한 메인 폼은 최소화되지 않는다(수정 전후 같음, qt5 도 같음, gtk2 만 최소화). 표시 뒤 한 번 보내는 `LM_SIZE` 가 `SIZE_RESTORED` 고정이라 초기 상태를 덮을 수 있다 | `p10-startmin` 실측, codex 1회차 1 | 기록만(기존 동작) |
| N-92 | 프로그램이 메인 폼을 `wsMinimized` 로 바꿔도 `OnMinimize` 가 온다(qt5 와 같고 gtk2 는 오지 않음). 통지 순서는 gtk4·gtk2 가 폼 → 응용, qt5 가 응용 → 폼 | `p10-min` 실측 | 기록만 |
| N-93 | `OnException` 처리기가 예외를 내면 LCL 이 `RestoreStayOnTop` 을 건너뛰어(`application.inc:1289`, finally 밖) 해제 횟수가 남고 항상 위가 돌아오지 않는다 — 재현하지 않음 ⚠️. `RemoveStayOnTop(False)` 중에 새로 표시한 `fsSystemStayOnTop` 폼도 복원 때까지 보류된다(LCL 내부 호출은 모두 True). EWMH 를 지원하지 않는 창 관리자에서는 ABOVE 가 무시된다 | codex 2회차 d | 기록만 |
| N-94 | mutter 는 모달 대화상자를 부모 가운데에 놓고 응용의 위치 요청을 무시한다(세 위젯셋 같음 — LCL 좌표는 실제 자리로 갱신된다). 부모가 숨어 있으면 transient-for 를 걸지 않는다 | `p10-modal` 실측 | 기록만 |
| N-95 | 창 관리자가 이동 요청을 무시하면서 ConfigureNotify 도 보내지 않으면 LCL 좌표가 요청값으로 남는다(ICCCM 은 합성 통지를 요구하고 mutter 는 보낸다 — 모달 측정에서 좌표가 실제 값으로 돌아온 것으로 확인) | codex 2회차 c | 기록만 |
| N-96 | (기존) 기본 크기 콜백이 `LM_SIZE` 를 보낸 뒤 같은 래퍼로 `CheckSendLMMove` 를 부른다. 처리기가 핸들을 다시 만들면 해제된 래퍼를 쓴다 — 재현하지 않음 ⚠️. 다른 디스플레이로 창을 옮기는 경우(LCL 에 호출 없음)는 표면 재연결이 없다 | `gtk4widgets.pas:16114`, codex 1회차 3·8 | 기록만 |

P7 의 N-54·N-55 는 이번에 처음 측정됐다: 보조 폼에서 전체 화면 ↔ 최대화 ↔ 정상 전환이 모두 맞는 X 상태와 LCL 상태에 도달했고 중간 `wsNormal` 통지는 관찰되지 않았다(메인 폼에서의 `OnRestore` 중복 여부는 재지 않음 ⚠️).

### P12-a — 스크롤 통지 (구현·측정 완료, 2026-12-24)

대상은 E-NT-01, E-NT-02, A-WIN-10, A-WIN-09 다. 착수 전에 하네스 `p12a` 모드(A 스크롤 상자, B TScrollBar, C `SetScrollInfo`→`GetScrollInfo`, D `ScrollWindowEx`)로 세 위젯셋을 먼저 쟀고, 등록부가 적은 것보다 결과가 무거웠다: `SB_THUMBTRACK` 만 온다는 것(E-NT-01)의 실제 결과는 **휠·막대로 스크롤한 TScrollBox 의 `Position` 이 0 으로 남는 것**이었고(`Tracking` 이 꺼져 있으면 LCL 이 그 코드를 버린다, `controlscrollbar.inc:302`), 그 상태에서 `Position := 0` 은 "이미 0" 이라 무시되고 상자 안의 TLabel 클릭은 사라졌다. 재는 동안 같은 구간의 결함 넷을 더 찾아 함께 고쳤다(표의 "새 발견").

| 항목 | 설계 | 지점 |
| --- | --- | --- |
| E-NT-01 | 창이 아닌 `TScrollingWinControl`(TScrollBox·TFrame)의 네이티브 스크롤을 `SB_THUMBPOSITION` 으로 알린다 → `Position` 이 따라온다. 위치는 반올림이 아니라 버림이다(GtkViewport 가 자식을 `-(int)value` 에 놓는다, `gtkviewport.c:545`; 끌기는 소수 값을 남긴다, `gtkrange.c:535`). 통지 동안 `NativeScrollAxis` 를 세워 두고, `ScrollBy` 는 그 축을 움직이는 **첫 호출**의 변화량만 버린다(뷰포트는 이미 그 자리다 — 다시 적용하면 두 번 스크롤). 변화가 없는 축의 adjustment 는 건드리지 않는다(`gtk_adjustment_set_value` 는 같은 값이어도 진행 중인 스크롤 애니메이션을 끝낸다). LCL 이 자기 범위 끝이라 위치를 바꾸지 않았는데 뷰포트가 더 나가 있으면 되돌린다(`SetPosition` 은 값이 같으면 스크롤 막대를 보기 전에 나간다, `controlscrollbar.inc:70`) | `gtk4widgets.pas:9729`, `gtk4widgets.pas:9733`, `gtk4widgets.pas:9767`, `gtk4wscontrols.pp:817`, `gtk4wscontrols.pp:834` |
| (새 발견) 좌표 계약 | `TScrollingWinControl.ClientToScreen` 은 위젯셋 결과에 스크롤 오프셋을 더한다 → 위젯셋은 **스크롤된 원점**을 돌려줘야 한다(qt5·gtk2 실측과 같음). gtk4 는 뷰포트 원점을 돌려줘 스크롤 양만큼 두 번 어긋났다. `ClientToScreen` 에서 빼고 `ScreenToClient` 에서 더한다(대칭) | `gtk4winapi.inc:113`, `gtk4winapi.inc:4922` |
| (새 발견) 막대와 클라이언트 영역 | GtkScrolledWindow 는 막대를 `child_visible` 로 켜고 끈다(`gtkscrolledwindow.c:1763`) — `visible` 은 늘 참이고 숨은 막대도 마지막 할당 크기를 갖는다. 클라이언트 사각형과 `SetScrollInfo` 의 뷰포트 계산이 `visible` 만 봐서 없는 막대를 뺐다. 그리고 막대가 생기거나 사라져도 LCL 의 클라이언트 사각형 캐시가 그대로였다 → adjustment 의 `changed` 에서 idle 을 하나 걸어 `DoAdjustClientRectChange` 를 부른다(LCL 이 직접 다시 묻고, 마지막으로 정렬한 사각형과 다를 때만 크기 조정, `wincontrol.inc:3783`). idle 은 래퍼 해체 때 제거 | `gtk4widgets.pas:15311`, `gtk4winapi.inc:5557`, `gtk4widgets.pas:9627`, `gtk4widgets.pas:9608`, `gtk4widgets.pas:9624`, `gtk4widgets.pas:9806` |
| (새 발견) 크기 변경 뒤 범위 | `SetScrollInfo` 는 스크롤 GtkFixed 의 크기를 (nMax − nPage) + 뷰포트로 잡는다. LCL 은 `Resize` 안에서, 즉 GTK 가 새 크기로 배치하기 전에 범위를 보내므로 옛 뷰포트가 쓰여 범위가 크기 변화만큼 틀렸다(60 높인 상자가 마지막 60 에 닿지 못함). 같은 idle 에서 저장해 둔 범위·페이지로 다시 계산한다(64비트 합, gint 를 넘으면 그 축은 건너뜀) | `gtk4widgets.pas:9568`, `gtk4widgets.pas:9599` |
| E-NT-02 | TScrollBar: 반올림한 값이 LCL `Position` 과 같으면 알리지 않는다(변화 한 번에 `OnScroll` 이 두 번 오던 것). 코드가 `scPosition` 하나뿐인 것은 그대로 — N-97 | `gtk4widgets.pas:7793` |
| A-WIN-10 | 스크롤되는 위젯(창·스크롤 막대 제외)에 준 범위와 페이지를 축마다 기억해 `GetScrollInfo` 가 그대로 돌려준다(지금까지는 GtkViewport 가 바꿔 놓은 내용 크기·뷰포트 크기가 나왔다). 페이지만/범위만 주는 호출은 나머지 반쪽을 기억한 값에서 채운다 | `gtk4winapi.inc:5529`, `gtk4winapi.inc:5471`, `gtk4winapi.inc:3677`, `gtk4winapi.inc:3673` |
| A-WIN-09 | `SW_SCROLLCHILDREN`: 옮길 픽셀이 없으므로 창을 가진 자식 컨트롤을 `SetBounds` 로 옮긴다(qt5 는 위젯 전체를 스크롤하고 LCL 이 이동 통지로 자리를 안다, `qtwinapi.inc:5652` — 결과가 같다). 자식 목록을 먼저 떠 두고, 처리기가 핸들을 없애면 거기서 끝낸다 | `gtk4winapi.inc:4978`, `gtk4winapi.inc:4990` |

폼은 대상에서 뺐다(`wtWindow`; 폼의 스크롤은 이번에 재지 않았고 이전 동작 그대로다 — N-100).

**측정** (Xvfb, 상자 200×100, 내용 900 높이. "실제" 는 자식의 화면 좌표로 잰 스크롤)

| 경우 | gtk4 수정 전 | gtk4 수정 뒤 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| 휠 두 칸 뒤 `Position` / 실제 | 0 / 43 | 43 / 43 | 30 / 30 | 36 / 36 |
| 막대 홈 아래쪽 클릭 | 0 / 800 | 800 / 800 | 128 / 128 | (변화 없음) |
| 그 뒤 `Position := 0` | 실제 800 그대로 | 0 / 0 | 0 / 0 | 0 / 0 |
| 썸 끌기 | 0 / 492 | 492 / 492 | 108 / 108 | (변화 없음) |
| `Position := 100` 뒤 자식과 상자의 화면 좌표 차 | −200 | −100 | −100 | −100 |
| 휠 한 칸 뒤 상자 안 TLabel 클릭 | `OnMouseDown` 없음 | x=8 y=7 | x=7 y=6 | x=6 y=5 |
| 가로 막대도 생김(내용 폭 500): 클라이언트 | 200×100 | 185×85 | 184×84 | 177×77 |
| 〃 끝까지 끌기 | `Position` 800, 실제 814 | 815 / 815 | — | — |
| 〃 가로 막대가 다시 없어짐: 클라이언트 | (재지 않음) | 185×100 | 184×98 | 177×77 |
| 상자를 60 높임 → `Position := 100000`(끝은 740) | 680 | 740 | 742 | 763 |
| 네이티브 범위만 100 늘림 → 끝에서 휠 세 칸·끝 너머로 끌기 | (재지 않음) | 800 유지 | 불규칙 | 823 유지 |
| TScrollBar 홈 클릭 한 번의 `OnScroll`(`input` 모드) | 2 | 1 | — | — |
| `SetScrollInfo(0..100, page 10)` → `GetScrollInfo` | max 175, page 85 | 100, 10 | 100, 10 | 100, 10 |
| 〃 min 5 | min 0 | 5 | 5 | 5 |
| 〃 페이지 50 > 범위 0..10 | max 85, page 85 | max 10, page 11 | max 50, page 50 | max 10, page 11 |
| 범위 0..1000·페이지 800 뒤 페이지만 500 | (재지 않음) | max 1000, page 500 | max 700, page 500 | max 1000, page 500 |
| 〃 그 뒤 범위만 0..60 | (재지 않음) | max 60, page 500 | max 560, page 500 | max 60, page 500 |
| `ScrollWindowEx(dy=5, SW_SCROLLCHILDREN)` 뒤 자식 (10,10) | (10,10) | (10,15) | (10,15) | (10,10) |

참조 쪽 특이점(맞추지 않았다): qt5 는 `Position :=` 뒤 `GetScrollPos` 가 옛 값을 돌려주고, 가로 막대가 있을 때 끝 위치가 15 어긋난다. gtk2 는 `SW_SCROLLCHILDREN` 에서 자식을 옮기지 않고, 범위를 줄여도 위치를 옛 값으로 둔다.

**회귀**: msgmatrix `probe2 probe3 mouse keys input3` 0줄, `probe`·`input2` 2줄(P10 의 창 위치), `input` 은 화면 좌표 줄과 의도한 줄만 다르다(`LM_VSCROLL` 코드 5 → 4, 상자의 `vpos` 가 따라옴, 중복 `Scroll` 줄 없어짐). allocmatrix 관문 strict 0 — 9월 Phase 3 기준선(`out_fixed_P3`)과 다른 174행은 모두 custom·scrollbox·synedit·treeview 의 내용 크기·범위 줄이고(내용 크기가 이제 (nMax − nPage) + 현재 뷰포트), 교차 검토 반영 전후 두 번의 재실행은 0행 차이. mousematrix 관문 0 실패(분석기가 "클라이언트 밖" 판정에 스크롤 페이지를 픽셀로 쓰고 있어 `READY` 줄의 클라이언트 크기를 쓰도록 고쳤다 — 옛 `out_p3` 자료로도 0 실패). valsuite 39/40(`toolbarpage_repro` 빌드 실패는 P10 때와 같음), P10 결과와 다른 줄: `autosize_repro` 의 스크롤 상자 클라이언트 폭(세로 막대 15 를 이제 뺀다 — 의도), `wscontrols` 의 스크롤 위치·상한(의도), `wsgrids` 의 첫 그리기 횟수 45 → 90(N-99), 나머지는 실행마다 바뀌는 줄. 최종 빌드로 세 번 돌린 중 한 번은 `listview` 아이콘 보기 두 줄과 `calendar` 한 줄이 처음 보는 값이었고 나머지 두 번은 이전과 같았다(같은 바이너리 — 원인을 찾지 않았다 ⚠️). 표준 오류 842줄(P10 때 906). `make bigide` 오류 0, IDE 스모크 창 4개, `idewm.sh` 위치 복원(900,185) 정상.

**남은 한계**

| # | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-97 | TScrollBar 의 `OnScroll` 코드는 여전히 `scPosition` 하나다. 홈 클릭은 GTK 기본 동작대로 누른 자리로 간다(max 100 에서 80·12; qt5·gtk2 는 쪽 단위 10) | `p12a` B 실측 | 기록만(GTK 설정을 바꾸지 않음) |
| N-98 | 끝에서 휠을 더 굴린 직후에는 GTK 의 넘침 되돌림 애니메이션이 프로그램의 스크롤을 덮는다(0.7초 뒤의 `Position := 0` 은 무시되고 3초 뒤에는 된다) | `p12a` A4 실측 | 기록만 |
| N-99 | 내용 크기를 배치 뒤에 한 번 더 잡으므로 그리드가 처음에 한 번 더 그려진다(`drawgrid drawcount` 45 → 90) | valsuite `wsgrids_validation` | 기록만 |
| N-100 | 폼(`TCustomForm` 의 스크롤 막대)은 이번 변경의 대상이 아니다: 통지 코드·좌표 보정 모두 이전 그대로. 재지 않았다 ⚠️ | — | 기록만 |
| N-101 | 메뉴가 있는 폼의 클라이언트 높이가 gtk4 416, qt5·gtk2 440(640×440 폼). P12-a 이전 소스에서도 같다 — P10 관문 때 440 으로 본 까닭은 찾지 못했다 ⚠️ | mousematrix `formmenu`, 이전 소스로 재측정 | **P12-j 에서 해소**(클라이언트 440, 창 464) |
| N-102 | TScrollBox 의 `BorderStyle` 은 처음에 적용되지 않는다(래퍼의 초기값이 `bsNone` 이라 같은 값으로 보고 나간다, `gtk4widgets.pas:9428`; 두 값에서 클라이언트가 같은 185×100, qt5 는 184×98 / 186×100). 실행 중 `bsNone` → `bsSingle` 로 바꾸면 내용 원점이 3 내려가는데 클라이언트 크기는 그대로다 | `p12a` A6·A7 실측 | 기록만(기존 동작, 범위 밖) |
| N-103 | `LM_VSCROLL`/`LM_HSCROLL` 을 직접 처리하는 후손: 범위 끝에서 통지를 무시해도 뷰포트는 LCL 위치로 되돌려진다. 처리기 안에서 통지 축의 `ScrollBy` 를 inherited **앞에** 부르면 그 호출이 버려진다. `SW_SCROLLCHILDREN` 은 `prcScroll` 밖의 자식도 옮긴다(qt5 와 같음). `SetScrollInfo` 의 즉시 변환은 gint 한계 근처 범위에서 넘칠 수 있다(기존) | codex 2회차 3·4·6·8 — 재현하지 않음 ⚠️ | 기록만 |

### P12-b — 메뉴 (구현·측정 완료, 2026-12-24)

대상은 E-NT-18, W-06, W-07, A-WIN-23, W-05, W-08, E-WA-17 이다. 착수 전에 하네스 `p12b` 모드(실행 중에 만든 TMainMenu: File[Open, Sub→Leaf, DSub(비활성)→DLeaf, Chk, Tog], Edit[Copy(비활성)], Rec[R1, RA, RB]; 팝업 메뉴 A, PSub→[PLeaf, PDeep→PDeepLeaf])로 세 위젯셋을 쟀다. gtk4 는 Xvfb 에서 드롭다운의 키보드 탐색이 재어지지 않아(N-112) 마우스 단계(`P12BMOUSE=1`: M·H·P·X 단계)를 따로 두었다. 수정 전 gtk4 는 등록부가 적은 것 말고도 두 가지가 더 나왔다: 프로그램 종료 때 `EAccessViolation`(PROCEXIT 217), 그리고 포인터가 메뉴바 제목 위에 있는 채 메뉴가 재구성되면 다음 클릭에서 `Gtk-CRITICAL gtk_widget_get_mapped: assertion 'GTK_IS_WIDGET (widget)' failed`(해제된 위젯 읽기).

| 항목 | 설계 | 지점 |
| --- | --- | --- |
| E-NT-18 · W-06 | 하위 메뉴를 가진 항목을 `g_menu_item_new_submenu` 로 만들고 두 속성을 준다. `submenu-action`: 항목마다 하나의 불리언 액션(`item-N-sub`) — GTK 는 하위 메뉴를 보일 때 TRUE, 숨길 때 FALSE 를 요청한다(`gtkmenutrackeritem.c:1015`). 요청 처리기가 TRUE 에서 `LM_ACTIVATE` 를 보낸다 = gtk2·qt5 가 부모 항목의 `OnClick` 을 부르는 때. 같은 열림에 요청이 두 번 오므로 요청 값이 현재 상태와 같으면 나간다. `action`: 항목 자신의 액션(상태 없는 것일 때만 — 상태가 있으면 체크 행이 된다) → GTK 가 `Enabled` 를 행의 sensitive 로 묶는다(`gtkmenusectionbox.c:362`) | `gtk4wsmenus.pp:303`, `gtk4wsmenus.pp:403`, `gtk4wsmenus.pp:410`, `gtk4wsmenus.pp:747`, `gtk4wsmenus.pp:767`, `gtk4wsmenus.pp:783` |
| 〃 열린 하위 메뉴 갱신 | `OnClick` 이 메뉴를 바꿨으면(모든 재구성 요청과 항목 핸들 해제가 표시를 세운다, `gtk4wsmenus.pp:244`) 또는 그 메뉴의 재구성이 아직 밀려 있으면, 열리는 그 항목의 하위 GMenu **하나만** 비우고 다시 채운다. 팝오버는 윗 모델의 항목에 딸려 있어 남고 행만 바뀐다. 메뉴 전체 모델은 지금까지처럼 팝오버가 닫힌 뒤에 재구성한다 | `gtk4wsmenus.pp:697`, `gtk4wsmenus.pp:794`, `gtk4wsmenus.pp:997` |
| W-05 | 일반 명령으로 만들어진 항목(상태 없는 액션)이 `Checked` 가 되면 **같은 이름의** 불리언 상태 액션으로 바꿔 넣는다. GMenuItem 은 이름으로 액션을 가리키므로 그대로이고, 열려 있는 메뉴도 곧바로 따라온다(`gtkmenutrackeritem.c:294`, `gtkmenutrackeritem.c:348`). 새 액션은 최종 상태로 만들고 그룹 교체를 마지막에 한다(교체 통지가 응용 코드에 닿을 수 있다). 라디오 항목은 액션 모양이 달라 핸들을 다시 만든다(LCL 은 같은 그룹의 다른 항목 `FRadioItem` 을 위젯셋 호출 없이 바꾼다, `menuitem.inc:1424`) | `gtk4widgets.pas:9434`, `gtk4widgets.pas:9464`, `gtk4wsmenus.pp:1235`, `gtk4wsmenus.pp:1269`, `gtk4wsmenus.pp:1264`, `gtk4widgets.pas:9352` |
| W-07 · A-WIN-23 | 주 메뉴가 보이는 폼을 `Owner` 가 아니라 `Parent` 로 찾고 그 폼의 `Menu` 가 이 메뉴인지 확인한다(gtk2: `gtk2wsmenus.pp:517`, `gtk2wsmenus.pp:520`; qt5 는 `Parent` 우선: `qtwsmenus.pp:435`). `TCustomForm.SetMenu` 가 `Parent` 를 놓는다(`customform.inc:1735`) | `gtk4wsmenus.pp:260`, `gtk4wsmenus.pp:263` |
| (새 발견) 해제된 메뉴바 항목 | GtkPopoverMenuBar 는 포인터가 올라간 항목을 `active_item` 에 기억하고(`gtkpopovermenubar.c:144`), 모델에서 항목이 빠질 때 그것을 지우지 않는다(`gtkpopovermenubar.c:369` 는 unparent 만). 바 자신의 모션 컨트롤러 "leave" 처리기가 드롭다운이 닫혀 있을 때 그것을 지운다(`gtkpopovermenubar.c:655`) → 루트 모델을 비우기 전에 그 "leave" 를 낸다 | `gtk4wsmenus.pp:664`, `gtk4wsmenus.pp:682`, `gtk4wsmenus.pp:855` |
| (새 발견) 메뉴 핸들 해제 | `TMenu.Items` 의 핸들은 메뉴(`TGtk4MenuShell`)인데 항목으로 취급해 다른 클래스의 필드를 읽고 있었다 → 구분한다. 그때 (1) 재구성 대기열(맨 `TMenu` 포인터를 담는다)에서 그 메뉴를 뺀다, (2) 폼 메뉴바의 모델을 비운다 — 지금까지는 `Menu := nil` 뒤에도 제목이 남았다. 드롭다운이 열려 있으면(메뉴 항목의 처리기가 메뉴를 떼는 경우: GTK 는 `activate` 뒤에 팝오버를 숨긴다, `gtkmenusectionbox.c:200`) 바에 표시를 남기고 타이머가 닫힌 뒤 비운다; 그 사이의 재구성은 표시를 지운다. `GetMenuModel` 은 바를 만들어 내므로(`gtk4widgets.pas:17152`) 바가 있는지를 먼저 본다 | `gtk4wsmenus.pp:1123`, `gtk4wsmenus.pp:1131`, `gtk4wsmenus.pp:1141`, `gtk4wsmenus.pp:1056`, `gtk4wsmenus.pp:1084`, `gtk4wsmenus.pp:1029`, `gtk4wsmenus.pp:1008`, `gtk4wsmenus.pp:960` |
| (새 발견) 힌트 콜백의 루트 | 행의 힌트 컨트롤러는 메뉴의 루트 항목 포인터를 들고 있다(`gtk4wsmenus.pp:627`). 행이 메뉴보다 잠깐 오래 남을 수 있으므로, 그 포인터가 지금 보이는 메뉴(어떤 폼의 `Menu`, 또는 열린 팝업)의 루트인지 포인터 비교로 확인한 뒤에만 쓴다 | `gtk4wsmenus.pp:553`, `gtk4wsmenus.pp:575` |
| 팝업 메뉴 | 같은 경로(`BuildMenuItems`)라 팝업의 하위 메뉴도 `OnClick` 을 받는다. 열린 팝업의 팝오버를 기억해 다시 채운 행에 아이콘·힌트를 다시 건다. 팝업은 하위 메뉴를 한 GtkStack 의 쪽으로 보이며 쪽 이름이 캡션이다 — 하위 메뉴를 가진 하위 메뉴는 열린 채 다시 채우지 않는다(N-106) | `gtk4wsmenus.pp:1575`, `gtk4wsmenus.pp:387`, `gtk4wsmenus.pp:721`, `gtk4widgets.pas:602` |
| W-08 · E-WA-17 | 고치지 않는다(아래 표와 N-111) | — |

**실측** (`p12b`; gtk4 는 마우스 단계, qt5·gtk2 는 키 단계. 원본: `scratch/p12b/b0x_p12b_gtk4.txt`(수정 전), `a5_p12b_gtk4.txt`(수정 후), `a3_p12b_qt5.txt`, `a3_p12b_gtk2.txt`)

| 동작 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
| --- | --- | --- | --- | --- |
| File 을 엶 | 없음 | `miFile` | `miFile` | `miFile` |
| File 의 `OnClick` 이 넣은 Added 를 고름 | `miOpen`(Added 가 안 보임) | `miFile miAdded` | `miAdded` | `miAdded` |
| Edit 의 `OnClick` 이 켠 Copy 를 고름 | 없음 | `miEdit miCopy` | `miCopy` | `miCopy` |
| 하위 메뉴 Sub 를 열고 Leaf | 부모 클릭 없음(Added 가 없어 행이 하나 밀려 Leaf 는 재지 못함) | `miFile miSub miSub`, `miLeaf`(N-105, N-107) | `miSub`, `miLeaf` | `miSub`, `miLeaf` |
| 비활성 DSub 를 누름 | 열림, 그 안의 `miDLeaf` 가 눌림 | 열리지 않음 | 건너뜀 | 건너뜀 |
| 나중에 `Checked := True` (열린 메뉴의 어두운 픽셀 수) | 4295 → 4295, `g_simple_action_set_state` CRITICAL | 4488 → 4512 → 4488 | 3340 → 3313 → 3340 | 3262 → 3271 → 3262 |
| 메뉴가 열린 채 `Checked := True`, 그 행을 누름 | 4114 → 4114, 눌림 없음 | 4488 → 4512, `miOpen` | (재지 않음) | (재지 않음) |
| `OnClick` 이 자신의 `Checked` 를 뒤집는 일반 항목 | 클릭 기록 없음(행이 밀림), 표시 없음 | `miTog`, 표시 바뀜 | (재지 않음) | (재지 않음) |
| File 의 `OnClick` 이 Edit 의 항목 이름을 바꾸고 포인터가 Edit 로 감 | (재지 않음) | Edit 가 새 이름 Copy2 를 보임, `miCopy` | (재지 않음) | (재지 않음) |
| `Owner` 가 폼이 아닌 주 메뉴(300×200 폼) | 바 없음, 클릭 없음 | 바 있음(클라이언트 176), `miGo` | `miGo`, `miGLeaf` | `miGo`, `miGLeaf` |
| `Menu := nil` (바 띠의 어두운 픽셀 수) | 1699 → 1699(제목이 남음) | 1699 → 6240(바가 사라짐) | 2306 → 6240 | 1065 → 6240 |
| 같은 폼의 둘째 주 메뉴를 `Menu` 로 | 클릭 없음 | `miZed`, `miZ`; 되돌리면 `miFile` | 같음 | 같음 |
| 메뉴 항목의 처리기가 `Menu := nil` / 둘째 메뉴로 바꿈 | (재지 않음) | 바가 사라짐(6240) / `miZed`, `miZ` | (재지 않음) | (재지 않음) |
| 라디오 그룹: `RA.RadioItem := True`, `RB.Checked := True`, `RA.Checked := True` | (재지 않음) | 점이 RB, 그다음 RA 하나에만 | (재지 않음) | (재지 않음) |
| 포인터가 제목 위에 있을 때 캡션 변경 뒤 클릭 | `Gtk-CRITICAL` 2 + `GObject-WARNING` 1 (두 번) | 없음 | — | — |
| 팝업 메뉴: PSub 를 누르고, 그 `OnClick` 이 넣은 PNew | 클릭 없음, `pmLeaf` | `pmSub`; PSub 에 하위 메뉴가 없을 때 `pmNew`(`a1_p12b_gtk4.txt`), 있을 때는 다음 팝업부터(N-106) | (재지 않음) | (재지 않음) |
| 팝업 3단: PSub → PDeep → 첫 행 | 클릭 없음 | `pmSub`, `pmDeep`, `pmDeepLeaf` | (재지 않음) | (재지 않음) |
| Ctrl+O (Open 의 단축키, `ShortCutKey2` = Ctrl+Shift+P) | `miFile miOpen` | 같음 | 없음; Ctrl+Shift+P 까지 눌러야 `miOpen` | `miFile miOpen` |
| 다른 폼에서 Alt+E | 없음 | 없음 | `miEdit`(주 폼의 메뉴가 열림) | 없음 |
| 프로그램 종료 | `EAccessViolation` ×2, PROCEXIT 217 | PROCEXIT 0 | 0 | 0 |
| stderr | CRITICAL/WARNING 11줄 + 아래 경고 2 | 아래 경고만 4 | 0 | 0 |

"아래 경고"는 `Gtk-WARNING … duplicate child name in GtkStack: PDeep` 다: 3단 팝업 메뉴의 모델을 재구성할 때마다 난다. 수정 전에도 2줄이고, 수정 후의 4줄은 `OnClick` 이 이제 실제로 항목을 넣어 재구성이 한 번 더 일어난 것이다(넣지 않게 하면 2줄 — `P12BNOPNEW=1` 로 확인). W-08: gtk4 는 gtk2 와 같다 — `ShortCutKey2` 는 qt5 만 두 타 조합으로 다룬다. E-WA-17: 다른 폼의 Alt+문자로 주 폼 메뉴를 여는 것은 qt5 뿐이다. 종료 때의 접근 위반은 사라졌으나 원인을 한 줄로 짚지는 못했다 ⚠️ (메뉴 핸들을 항목으로 읽던 것과 `Owner` 가 폼이 아닌 메뉴의 경로가 후보).

IDE: Xvfb 에서 주 메뉴의 Window 를 처음 열었을 때 창 목록(`OnClick` 에서 채운다)이 바로 보이고, Edit 의 Undo/Redo/Cut/Copy/Paste 는 비활성으로, 나머지는 활성으로 나온다(`scratch/idemenu1/`, `scratch/idemenu.sh`).

**회귀**: msgmatrix `probe probe2 probe3 mouse keys input2 input3` 0줄, `input nox` 는 스크롤 상자의 넘침 애니메이션 위치 줄만 다르다(다른 줄 0). valsuite 39/40(이전과 같음; `menu_validation` 동일, 다른 것은 알려진 타이밍 항목 `toolbar` paints·`treeview`·`wscontrols` alloc·`wsdialogs`), stderr 842줄 그대로. mousematrix 관문 0 failure(메모의 thumb/trough/drag 행만 이전 실행들 사이에서도 오가는 두 값 중 하나). `make bigide` rc 0, IDE 스모크(창 4, 오류 줄 1 = 기존 `g_regex`), idewm 통과. qt5·gtk2 의 `p12b` 는 하네스만 바뀌었고 공통 단계(S1–S9)는 수정 전 측정과 0줄 차이.

**남은 한계**

| # | 내용 | 근거 | 처리 |
| --- | --- | --- | --- |
| N-104 | 메뉴바 **최상위** 제목의 `Enabled = False` 는 보이지 않고 드롭다운도 열린다(GtkPopoverMenuBar 가 제목 위젯에 sensitive 를 묶지 않는다). 체크·라디오 상태를 가진 항목이 하위 메뉴도 가지면 `action` 을 주지 않으므로 마찬가지다. 어느 경우든 `OnClick` 은 불리지 않는다(`menuitem.inc:66`). 실측: 비활성 Rec 을 누르면 클릭 기록은 없고 드롭다운은 열려 `miR1` 이 눌린다 | `p12b` X5, codex 1회차 5 | 기록만 |
| N-105 | 드롭다운이 열린 채 Right 키를 누르거나 중첩 하위 메뉴의 항목을 고르면 옆 제목의 드롭다운이 열리고(Right 는 File↔Edit 가 계속 번갈아 열린다) — `submenu-action` 을 빼도 똑같다(팝오버 mapped 상태를 15ms 마다 찍어 확인). 이제는 그때마다 그 제목의 `OnClick` 이 불린다. Xvfb(포인터가 제목 위에 멈춰 있음) 밖에서도 그런지는 모른다 ⚠️ | `p12b` S4·M2, 임시 추적 | 사용자 실기(§7) |
| N-106 | 팝업 메뉴에서 하위 메뉴를 가진 하위 메뉴는 열린 채 다시 채우지 않는다(다음 팝업에 반영). 3단 팝업 메뉴는 모델 재구성 때마다 `duplicate child name in GtkStack` 경고가 난다(수정 전부터; GTK 가 지운 행의 쪽만 지운다, `gtkmenusectionbox.c:210`). 열린 팝업 안에서 하위 메뉴를 다른 가지로 옮기는 경우도 같은 경고가 날 수 있다 | `p12b` P1·P2, codex 1회차 2·2회차 6 | 기록만 |
| N-107 | 하위 메뉴가 닫혔다가 곧 다시 보이면(포인터를 올려 열린 뒤 누름) `OnClick` 이 그때마다 불린다(`miSub` 2회) | `p12b` M2 | 기록만 |
| N-108 | `OnClick` 이 자신의 항목을 모두 지우면 빈 드롭다운이 뜬다. 자식이 없는 최상위 항목은 GTK 가 `Don't know how to handle this item` 경고를 낸다(수정 전부터) | `P12BCLEAR=1` | 기록만 |
| N-109 | 한 번 `Checked` 가 된 항목은 해제한 뒤에도 상태 있는 액션으로 남는다(처음부터 체크 항목이던 것과 같은 모양 — 표시 칸이 남는지는 최종 구현에서 화면으로 확인하지 않았다 ⚠️) | 설계 | 기록만 |
| N-110 | 액션을 바꿔 넣는 순간 열린 메뉴의 그 행이 잠깐 포커스를 잃는다. 그 통지 안에서 응용 코드가 그 항목을 없애면 옛 이름의 액션이 그룹에 남고, LCL 의 `SetChecked` 는 없어진 항목으로 돌아온다 — 재현하지 못했다 ⚠️ | codex 2회차 1·3회차 2 | 기록만 |
| N-111 | `ShortCutKey2`(두 타 단축키, W-08)는 구현하지 않는다: 첫 키에서 실행된다(gtk2 와 같음; gtk2 는 메뉴에 둘째 키를 표시한다 — gtk4 는 표시하지 않는다). 다른 폼의 Alt+문자로 주 폼 메뉴 열기(E-WA-17)는 qt5 만의 동작이다 | `p12b` S7·S9 | 기록만 |
| N-112 | gtk4 는 Xvfb(창 관리자 없음)에서 드롭다운의 Down/Return 과 Alt+문자가 재어지지 않는다(수정 전후 같음) | `p12b` S1–S5·S9 | 사용자 실기(§7) |
| N-113 | 실행 중에 메뉴를 붙인 폼의 `ClientHeight` 가 440 그대로다(qt5 는 418; gtk2 도 440). 메뉴를 뗀 뒤에도 같다 | `p12b` 첫 줄, X1 | **P12-j 에서 해소**: 메뉴를 붙이면 창이 24 커지고 떼면 줄어든다(gtk2 와 같은 방식; 클라이언트는 440 유지) |

### P12-c — 소유자 그리기 (구현·측정 완료, 2026-12-24)

대상은 E-NT-07, W-26, E-NT-05, E-NT-17, E-NT-16 이다. 하네스 `p12c` 모드(고정 높이 목록 qf, 가변 높이 목록 qv, 처리기 없는 목록 qd, 체크 목록 qc, 편집형 소유자 그리기 콤보 qe, `psOwnerDraw` 패널을 가진 상태 표시줄 qsb; 각 그리기 호출의 인덱스·사각형·상태를 기록하고 화면 픽셀을 뜬다)로 세 위젯셋을 쟀다. 수정 전 gtk4 는 이 컨트롤들에 그리기 통지를 **전혀** 내지 않았고(`scratch/p12c/b0_p12c_gtk4.txt`), `ItemHeight` 도 무시되어 행이 20 이었다. qt5·gtk2 는 전부 낸다.

| 항목 | 설계 | 지점 |
| --- | --- | --- |
| E-NT-07 · W-26 목록 상자 | `Style <> lbStandard` 이면 행의 내용물을 레이블 대신 GtkDrawingArea 로 만든다(팩토리 setup/bind 를 따로 둔다). 그리기 함수가 `LM_DRAWLISTITEM` 을 보낸다: 인덱스·선택은 그 영역에 묶인 GtkListItem 에서 그때 읽고, 사각형은 **목록 좌표**(행의 부모까지 `gtk4_widget_translate_coordinates` — GTK4 는 double 이다; gint 바인딩 `gtk_widget_translate_coordinates` 는 틀린 값을 준다)로 넘기며 cairo 를 그만큼 되돌려 놓는다. 상태: `odSelected`, `odDisabled`, `odFocused`(행의 FOCUSED 또는 FOCUS_WITHIN), `odHotLight`(PRELIGHT), `odChecked`(체크 목록), 그리고 항상 `odBackgroundPainted`(행 배경은 GTK 가 칠한다 → 처리기가 없는 목록의 기본 그리기는 글자만 얹는다) | `gtk4widgets.pas:10650` |
| 〃 다시 그리기 | GTK 는 위젯의 렌더 노드를 캐시하므로 행의 상태가 바뀌어도 자식 영역은 다시 그려지지 않는다 → 행의 `state-flags-changed` 에서 영역을 `queue_draw` 한다. `Invalidate` 도 같은 이유로 영역마다 `queue_draw` 한다 | `gtk4widgets.pas:10635`, `gtk4widgets.pas:11331` |
| 〃 높이 | bind 때 `LM_MEASUREITEM` 을 보내 받은 높이를 영역의 content-height 로 준다(행 CSS 의 padding·min-height 는 클래스 `lcl-ownerdraw` 로 0). 항목 목록이 바뀌는 도중(래퍼가 `InUpdate`)의 bind 는 측정을 idle(우선순위 `G_PRIORITY_HIGH_IDLE` = GTK 의 크기 재계산 110·그리기 120 보다 앞)로 미룬다 — GTK 는 모델 변경 **안에서** 아래 행들을 다시 묶는데 그때 LCL 쪽 `Objects` 는 아직 한 칸 어긋나 있다. 미뤄진 영역은 측정될 때까지 그리지 않는다. 측정 처리기가 목록을 굴려 그 행이 다른 항목에 다시 쓰였으면 받은 높이를 버린다 | `gtk4widgets.pas:10830`, `gtk4widgets.pas:10785`, `gtk4widgets.pas:10756`, `gtk4object.inc:413` |
| 〃 가변 높이의 좌표 | `lbOwnerDrawVariable` 의 `ItemRect`·`ItemAtPos` 는 실제 행 위젯의 위치에서 얻는다(행이 없으면 지금까지의 균일 높이 계산) | `gtk4widgets.pas:11351`, `gtk4widgets.pas:11381`, `gtk4wsstdctrls.pp:606`, `gtk4wsstdctrls.pp:668` |
| E-NT-05 체크 목록 | 행 = 체크 버튼 + 그리기 영역. 체크 버튼은 GTK 가 그리고 영역만 응용이 그린다(사각형은 체크 버튼 오른쪽에서 시작 — gtk2 와 같다). `ItemEnabled` 는 체크 버튼만 비활성으로 만들므로 `odDisabled` 는 모델에서 읽는다. 열(Columns) 격자에서는 테마가 칸의 box 에 주는 12px 여백을 없앤다 | `gtk4widgets.pas:10650`, `gtk4object.inc:415` |
| E-NT-17 편집형 콤보 | `csOwnerDrawEditableFixed/Variable` 의 팝업 목록이 같은 행을 쓴다. 소유자 그리기 여부나 가변 여부가 바뀌면 핸들을 다시 만든다. `ItemHeight` 변경은 있는 행을 다시 측정한다(0 = 기본값으로도). `Invalidate` 가 팝업 행에 닿는다. 고정 높이일 때 팝업 높이 = `DropDownCount × ItemHeight`(그 밖에는 지금까지처럼 ×24) | `gtk4wsstdctrls.pp:1118`, `gtk4wsstdctrls.pp:1198`, `gtk4widgets.pas:14869`, `gtk4widgets.pas:14861`, `gtk4widgets.pas:14848` |
| E-NT-16 상태 표시줄 | `psOwnerDraw` 패널을 GtkDrawingArea 로 만들고 그리기 함수가 `LM_DRAWITEM`(패널 인덱스, 사각형 0,0,w,h)을 보낸다. 패널 종류가 바뀌면 다시 만든다 | `gtk4widgets.pas:6157`, `gtk4widgets.pas:6213`, `gtk4widgets.pas:6291` |
| (새 발견) 핸들보다 먼저 만든 패널 | `TStatusBar.UpdateHandleObject` 는 핸들이 없으면 나가고 `CreateWnd` 는 미뤄 둔 갱신만 되풀이하므로, 핸들 생성 전에 꾸민 패널은 **표시되지 않고 있었다**(첫 변경이 있어야 나타났다). qt5·gtk2 처럼 `CreateHandle` 이 패널을 만든다. 그러자 바의 선호 높이가 글자 높이(16)가 되어, 25 미만이면 0 을 돌려 LCL 의 기본 25 를 쓰게 한다(지금까지의 높이) | `gtk4wscomctrls.pp:1736`, `gtk4wscomctrls.pp:1783` |
| 수명 | 그리기·측정 콜백은 래퍼를 `Gtk4IsLiveWidgetPointer` 로 확인하고, 그 영역이 그 래퍼의 위젯 아래에 있는지(`gtk_widget_is_ancestor`) 본다(같은 주소에 새 래퍼가 생긴 경우). 팩토리는 참조를 하나 더 잡아 `DetachEvents` 에서 시그널을 끊고 놓는다. 측정 처리기 동안 영역을, idle 동안 목록 위젯을 참조로 잡는다 | `gtk4widgets.pas:10650`, `gtk4widgets.pas:6157` |

측정(`p12c`, gtk4 전 = `scratch/p12c/b0_p12c_gtk4.txt`, 후 = `scratch/p12c/a8_p12c_gtk4.txt`; qt5·gtk2 = `a8_p12c_<ws>.txt`):

| 단계 | gtk4 전 | gtk4 후 | qt5 / gtk2 |
| --- | --- | --- | --- |
| A 첫 그리기(고정 24) | 통지 없음, 행 20 | 5행 `148x24` @ 0,24,48…; 픽셀 red/lime/blue/yellow/fuchsia; `ItemRect` 0..24, 24..48 … | 그린다 |
| A 가변(16,24,32,40) | 통지 없음 | `measure` 4회, 행 16/24/32/40, `ItemRect` 0..16, 16..40, 40..72, 72..112 | 그린다 |
| A 체크 목록 | 통지 없음 | `130x24@20,y`, 체크 상자 자리는 흰색(GTK 가 그림) | 그린다(qt5 는 0 부터, gtk2 는 21 부터) |
| A 처리기 없는 소유자 그리기 목록 | 표준 행 그대로(글자 14픽셀, 행 20) | LCL 기본 그리기의 글자(14픽셀), 행 24 | 글자 있음 |
| B 클릭 | — | `ItemIndex=2`, 그 행이 `Selected Focused HotLight` 로 다시 그려진다 | 같다 |
| C 가변 목록의 y=50 클릭 | — | 항목 2(`ItemAtPos` 도 2) | 2 |
| D 체크 | — | `Checked` 상태가 전달된다 | 같다 |
| E·J 편집형 콤보 | 통지 없음 | 팝업 행 3개(red/lime/blue), `ItemIndex` 행이 `Selected`; 가변 16/24/32; `ItemHeight := 30` → 30; 열린 채 `:= 0` → 19 | 그린다 |
| F 실행 중 변경 | — | 항목 추가·`ItemHeight := 16`·`Style` 왕복·`Enabled := False`(→ `Disabled`) 모두 반영 | 같다 |
| H 1000개 | — | 처음에 205개 항목을 그린다(N-114) | qt5 6, gtk2 10 |
| H 2열·다중 선택 | — | `74x24` 칸 6개, 선택 2개 | 같다 |
| M `OnMeasureItem` 이 `Items.Objects` 를 읽는 동안 삽입·삭제·이동·정렬 | — | 어긋남 0 (지연 측정 전에는 `InsertObject(0)` 과 `Delete(1)`, 정렬 목록의 `AddObject` 에서 다른 항목의 객체를 보았다) | 0 |
| M 체크 목록 2열 / `ItemEnabled[1] := False` | — | 칸 `47x24`(여백 제거 전 23) / `Disabled` | qt5 `Disabled` |
| A·F·K 상태 표시줄 | 통지 없음 | `panel[1] 80x25@0,0`, 폭 변경·`Invalidate` 에서 다시; 패널이 하나뿐인 바 `300x25`; 높이 25 | 그린다 |
| K2 표시 전에 준 글자 패널 | 글자 픽셀 0(`CreateHandle` 수정 직전의 측정; `b0` 에는 이 단계가 없다) | 39 | qt5 38, gtk2 44 |

회귀: msgmatrix `probe probe2 probe3 mouse keys input2 input3` 차이 0줄, `input` 은 스크롤 타이밍 줄만; valsuite 39/40(`toolbarpage_repro` 는 전부터 빌드 실패), stderr 842줄 그대로, 차이는 알려진 타이밍 항목뿐(`wscontrols_validation` 의 메모 스크롤 범위 줄은 같은 실행 파일을 4번 돌려 흔들림임을 확인); mousematrix 게이트 실패 0; `make bigide` 오류 0; idesmoke 창 4개·오류 줄 1(전부터 있던 `g_regex_match_full`), idewm 오류 줄 2(전과 같다); IDE 편집기의 상태 표시줄 모양은 그대로다.

고치지 않고 남긴 것:

| 한계 | 내용 | 근거 |
| --- | --- | --- |
| N-114 | GTK 는 화면 밖 행도 묶어 두고 스냅숏한다: 1000개 목록에서 첫 표시에 205개 항목의 `OnDrawItem`·`OnMeasureItem` 이 불린다(qt5 6, gtk2 10) | `p12c` H |
| N-115 | `odFocused` 는 키보드 포커스가 그 행(또는 체크 목록에서 그 행의 체크 버튼)에 있을 때다. 코드로 `SetFocus`/`ItemIndex` 만 준 직후에는 어느 행에도 없다. 콤보 팝업에서는 포커스 행이 0번이라 `Focused` 가 0번, `Selected` 가 `ItemIndex` 행에 붙는다 | `p12c` A·E·J |
| N-116 | 가변 높이 목록에서 화면 밖(행 위젯이 없는) 항목의 `ItemRect` 와 `TopIndex` 는 균일 높이 추정이다. 행에 테두리·여백을 주는 테마에서는 사각형이 그만큼 어긋날 수 있다(기본 테마에서는 0 으로 맞췄다) | 코드 열람(`gtk4wsstdctrls.pp:668`), codex 1회차 9 |
| N-117 | 격자(Columns > 0)에서는 한 줄의 칸들이 가장 높은 칸의 높이를 받는다(GtkGridView). 체크 목록의 행은 체크 표시 높이보다 낮아지지 않는다 | codex 1회차 8, `gtk-4.6.9/gtk/gtkgridview.c` |
| N-118 | 그리기 사각형은 그릴 때의 위치다. GTK 가 굴리기에서 캐시된 그림을 옮겨 쓰면 처리기는 다시 불리지 않는다(사각형의 화면 위치에 따라 그림을 바꾸는 처리기만 해당) | codex 1회차 10 |
| N-119 | `OnDrawItem`·`OnDrawPanel`·`OnMeasureItem` 안에서 그 컨트롤을 해제하거나 항목·패널을 지우는 것은 지원하지 않는다(LCL 공통 코드가 처리기 뒤에 컨트롤을 쓴다: `customlistbox.inc` 의 `LMDrawListItem`, `statusbar.inc` 의 `LMDrawItem` — 세 위젯셋 공통) | codex 1회차 1·2 |
| N-120 | 텍스트만 있는 상태 표시줄도 선호 높이가 25 미만이면 25 가 된다(전에는 패널이 생긴 뒤의 재계산에서 글자 높이가 될 수 있었다; gtk2 는 스타일 위젯의 고정 높이) | codex 1회차 11 |
| N-121 | 항목 목록 변경의 GTK 통지 안에서 누군가 메시지 루프를 돌리면 미뤄 둔 측정이 `Objects` 가 맞춰지기 전에 실행될 수 있다(LCL 자체에는 그런 경로가 없다) | codex 2회차 3 |
| N-122 | 체크 목록 상자를 눌러 체크만 바꾸면 `ItemIndex` 가 −1 그대로다(qt5·gtk2 는 그 행). 이번 변경과 무관한 기존 차이 | `p12c` D |
| (G3 근거) | 표준·소유자 그리기 목록 모두 ↓ 키가 선택을 옮기지 않는다(`KeyDown` 은 LCL 에 온다). TODO G3 의 화살표 키 정책이라 손대지 않았다 | `p12c` B·G |
| N-69 (유지) | ListView·드롭다운의 `odHotLight` 는 여전히 없다. 목록 상자·체크 목록·편집형 콤보에는 생겼다 | `p12c` B |

### P12-d — 편집 컨트롤 (구현·측정 완료, 2026-12-24)

대상은 C-DD-10, C-DD-11, C-DD-12, C-DD-13 이다. 하네스 `p12d` 모드(TEdit·TMemo·편집형 콤보; A0 코드로 쓴 텍스트와 Ctrl+Z, A1 경계 사례, A 코드 잘라내기/복사/붙여넣기/실행 취소, B 키보드, C 콤보, D 우클릭·Shift+F10·Menu 키, E 텍스트 드래그)로 세 위젯셋을 쟀다. 재현 결과 등록부의 서술보다 문제가 컸다: 마우스 우클릭으로는 `PopupMenu`·`OnContextPopup` 이 아예 동작하지 않았고(GTK 메뉴만 뜸), 코드로 쓴 `Text` 는 `OnChange` 를 두 번(처음은 빈 문자열) 내고 Ctrl+Z 한 번에 필드가 비었다.

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| C-DD-11 우클릭 메뉴 | GtkText/GtkTextView 가 우버튼 **누름**에서 자기 메뉴를 열고 시퀀스를 가져가, LCL 은 놓음을 받지 못해 `LM_CONTEXTMENU` 를 보내지 못했다 | 컨트롤에 `PopupMenu` 나 `OnContextPopup` 이 있을 때만(편집·메모·편집형 콤보, 디자인 중 아님, 좌·중 버튼을 누른 채가 아님) 캡처 단계에서 그 누름을 GTK 에 넘기지 않고, 미뤄 둔 누름을 전달할 때 `LM_CONTEXTMENU` 를 함께 보낸다. 아무도 처리하지 않으면 GTK 의 `menu.popup` 액션으로 원래 메뉴를 연다. 표시는 큐의 레코드에 실려 간다 | `gtk4widgets.pas:1773`, `gtk4widgets.pas:1788`, `gtk4widgets.pas:2090`, `gtk4widgets.pas:1511` |
| C-DD-10 코드로 쓴 텍스트(TEdit) | `gtk_editable_set_text` 는 삭제+삽입이라 `changed` 두 번, 실행 취소 기록 두 단계 | 삭제·삽입을 직접 하되 삭제 쪽 `changed` 는 삽입이 뒤따를 때 알리지 않고, 쓰는 동안 실행 취소를 껐다 켜 기록을 비운다(가려진 입력란은 다시 켜지 않음). 기준 텍스트는 위젯이 실제로 받은 값 | `gtk4widgets.pas:7319`, `gtk4widgets.pas:6834` |
| C-DD-10 `SelText`·코드 붙여넣기/잘라내기(TEdit) | LCL 기본 구현이 전체 텍스트를 다시 썼다 | 선택 삭제 + 캐럿 위치 삽입(사용자 편집과 같은 연산이라 실행 취소 가능, 변경 통지 1회). 같은 글자로 바꾸면 선택만 접는다. `MaxLength` 에 들어갈 만큼만 넘긴다 | `gtk4widgets.pas:7410`, `gtk4wsstdctrls.pp:186` |
| (재현 중 발견) 같은 프로세스 안 네이티브 복사 뒤 `Clipboard.AsText` 가 옛 값 | 소유 상실 통지를 "로컬이 아닐 때"만 처리해, 같은 프로세스의 GtkText 가 복사한 경우 LCL 캐시가 남았다 | LCL 이 올린 제공자를 기억해 두고, 로컬이라도 내용이 그 제공자가 아니면 소유 상실로 처리 | `gtk4winapi.inc:487`, `gtk4winapi.inc:503` |
| C-DD-12 | qt5 도 편집·콤보 어디에도 `LM_CUT/COPY/PASTE` 를 보내지 않는다(실측) | 바꾸지 않음 | — |
| C-DD-13 | gtk2 도 다른 편집란으로 끌면 복사된다(실측), qt5 만 꺼져 있다 | 바꾸지 않음 | — |

측정(`p12d`, gtk4 전 = `scratch/p12d/b0_p12d_gtk4.txt`, 후 = `scratch/p12d/a4_p12d_gtk4.txt`; qt5·gtk2 = `a2_p12d_<ws>.txt`):

| 단계 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| `Edit.Text := 'xyz'` (내용 있음) | OnChange 2회, 본 값 `''`,`xyz` | 1회, `xyz` | 1회 | 1회 |
| `SelText := 'QQ'` | 2회 | 1회 | 1회 | 1회 |
| 코드로 `abc` 쓰고 x 입력 뒤 Ctrl+Z | 빈 필드, 다시 누르면 되살아남 | `abc`, 더 눌러도 `abc` | `abc` | `abcx`(실행 취소 없음) |
| `PasteFromClipboard`(선택 위) | 2회, CanUndo False, Undo → 빈 필드 | 1회, CanUndo True, Undo → `abef`(한 번 더 하면 원문) | 1회, Undo → `abcdef` | Undo 없음 |
| `CutToClipboard` 뒤 Undo | 빈 필드 | `abcdef` | `abcdef` | 그대로 |
| Ctrl+C/X 뒤 `Clipboard.AsText`(편집·메모·콤보) | 옛 값 `XY` | 복사한 글자 | 복사한 글자 | 복사한 글자 |
| 우클릭, `OnContextPopup`(Handled 그대로) | 처리기 안 불림, GTK 메뉴 | 처리기 불림(30,12), GTK 메뉴 | 처리기, Qt 메뉴 | 처리기 |
| 우클릭, `PopupMenu`(편집·메모·콤보) | GTK 메뉴(173x211, 메모 207x284) | `OnPopup`, LCL 메뉴(139x78) | LCL 메뉴 | LCL 메뉴 |
| 우클릭, `OnContextPopup` 이 Handled | GTK 메뉴 | 메뉴 없음 | 없음 | 없음 |
| 우클릭, 둘 다 없음 / Shift+F10 / Menu 키 | GTK 메뉴 / 동작 | 그대로 | — | — |

회귀: msgmatrix probe·probe2·probe3·mouse·keys·input2·input3 차이 0줄, input 은 스크롤 줄뿐. valsuite(`scratch/val/p12d3`) ok=39, stderr 842줄 그대로; 달라진 것은 `editmemo_validation` 5줄(코드 `SelText` 뒤 CanUndo True, Undo 결과 `ac`, 복사 뒤 클립보드 `ac` — 모두 이번 변경의 의도)과 알려진 타이밍 항목. 한 번씩 벗어난 `updown_validation`(18회 재실행 모두 기준값)·`listview_validation`(12회 모두 기준값)·`page_status_validation`(실행마다 다름)은 타이밍으로 판정. mousematrix 관문 0건, clipmatrix 는 전과 같음(한 번은 `reentered` 표시 1줄만 다름; 다른 한 번은 Xvfb 가 도중에 죽어 무효), `make bigide` 오류 0, IDE 스모크 창 4개·경고 1줄(기존), idewm 2줄(기존).

한계와 남긴 것:

| 번호 | 내용 | 근거 |
|---|---|---|
| (G4 근거) | TMemo 의 `OnChange` 는 코드로 쓰든 입력하든 오지 않는다. TODO G4 라 손대지 않았다 | `p12d` A0·B |
| N-123 | TMemo 는 이번에 바뀌지 않았다: 코드 `Undo` 는 아무 일도 하지 않고 CanUndo False, 코드 붙여넣기/잘라내기는 LCL 재기록이다(gtk2 와 같음). C-DD-10 의 메모 쪽은 남는다 | `p12d` A |
| N-124 | 선택을 바꿔 쓴 것(코드 붙여넣기, `SelText`)의 실행 취소는 두 단계다: 삽입이 먼저 취소되고 한 번 더 해야 지운 글자가 돌아온다(GTK 는 삭제와 삽입을 한 단계로 묶지 않음; qt5 는 한 번) | `p12d` A |
| N-125 | `OnContextPopup` 이 Handled 를 주지 않아 여는 GTK 메뉴는 마우스 자리가 아니라 캐럿 자리에 뜬다 | `p12d` D2 화면 |
| N-126 | 우클릭 메뉴가 있는 편집 컨트롤은 누를 때 메뉴가 뜬다(다른 컨트롤은 놓을 때). 다음은 재지 않았다: `OnMouseDown` 에서 우버튼 드래그를 시작하는 프로그램, 편집형 콤보의 화살표 버튼 우클릭, 좌버튼을 누른 채 우버튼을 놓는 경우 | 미확인 |
| N-127 | C-DD-12 는 바꾸지 않았다: gtk4 는 편집·메모에 `LM_CUT/COPY/PASTE` 를 보내고 콤보에는 보내지 않는다. qt5 는 어디에도 보내지 않는다 | `p12d` B·C |
| N-128 | C-DD-13 은 바꾸지 않았다: 선택한 글자를 다른 편집란으로 끌면 복사된다(gtk2 같음, qt5 안 됨). 같은 편집란 안에서 끌면 글자가 옮겨진다(gtk4 만) | `p12d` E |
| N-129 | `NumbersOnly` 편집란은 코드로 쓴 숫자 아닌 글자도 거부한다: `123` 에서 `2` 위에 `SelText := 'x'` → `13`(통지 1회), `Text := '4x6'` → 빈 필드. qt5 는 받아들이고(`1x3`, `4x6`) gtk2 는 원래 글자를 지킨다(`123`) | `p12d` A1 |
| N-130 | GTK 4.6.9 자체 결함: `MaxLength` 에 잘린 붙여넣기(Ctrl+V)를 Ctrl+Z 하면 원래 있던 글자까지 지워진다(`abc`, 한도 5, `WXYZ` → `aWXbc` → `a`). 코드 `SelText` 경로만 피했다 | `p12d` A1 |
| N-131 | 가려진(`emPassword`) 편집란은 입력한 글자를 실행 취소할 수 없다(GTK 가 기록을 끔). qt5 는 Ctrl+Z 가 필드를 비우고 gtk2 는 그대로다 | `p12d` A1 |
| N-132 | 교차 검토 지적 중 재현 수단이 없어 판정하지 못한 것: `OnChange` 안에서 그 편집란을 `Free` 하는 경우, 응용이 네이티브 GTK 시그널 처리기를 직접 단 경우, 실행 중 기본 디스플레이 전환 | 미확인 |
| N-133 | 높이 28 인 편집란의 글자가 조금 아래에 그려져 보인다(화면 갈무리에서 본 것, 원인 미확인) | 미확인 |

### P12-e — 드래그·커서·도킹 (구현·측정 완료, 2026-12-24)

대상은 C-DD-02, C-DD-04, A-WIN-15, C-DD-05, A-WIN-06, C-DD-06, E-IN-11, E-IN-16 이다. 하네스 `p12e` 모드(A 겹친 폼과 `WindowFromPoint`, B `Screen.Cursor` 와 자식 위 `WindowFromPoint`, C 도킹 미리보기 창, D 마우스 캡처, E 누름+이동 순서 20회, F 파일 드롭, G 마우스 처리기에서 연 모달 폼, H 모달 폼이 뜰 때 이미 기다리던 클릭)로 세 위젯셋을 쟀다. 커서는 XFixes 커서 지문 도우미(`curs`), 파일 드롭은 GTK4 드래그 원본 도우미(`dndsrc`)로 쟀다. 등록부에 없던 결함 하나(G)를 재는 중에 찾았다: 마우스 처리기 안에서 `ShowModal` 을 부르면 그 모달 폼은 마우스 버튼을 전혀 받지 못했다(대기열을 비우는 루틴이 재진입하면 바로 나갔기 때문).

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| A-WIN-15 `WindowFromPoint` 가 자식 대신 폼 | 모든 LCL 컨테이너 위에 입력을 받지 않는 그리기 층이 있는데, 그것까지 집는 플래그로 집었다 | 입력을 받는 위젯만 집되 비활성 위젯은 포함 | `gtk4winapi.inc:6372` |
| A-WIN-06 겹친 폼의 순서 | `gtk_window_list_toplevels` 는 쌓인 순서가 아니다 | 묻는 점이 포인터 위치와 같으면(끌기·도킹이 묻는 경우) 포인터 아래 표면의 최상위 창을 먼저 본다. 표면과 위치는 한 번의 질의로 얻는다 | `gtk4winapi.inc:6298` |
| C-DD-04 `Screen.Cursor` 가 보이지 않음 | GTK4 에는 덮어쓰는 커서가 없고 LCL 컨트롤마다 자기 커서를 건다 | 전역 커서가 있는 동안 모든 최상위 창의 위젯 트리에 그 커서를 걸고 원래 커서를 위젯에 기억해 둔다. 위젯이 스스로 커서를 바꾸면(GtkText 가 상태 변경 때) 새 값을 기억하고 다시 덮는다. 해제하면 되돌린다. 전역 커서는 참조를 잡아 둔다 | `gtk4procs.pas:1525`, `gtk4procs.pas:1445`, `gtk4procs.pas:1488`, `gtk4widgets.pas:6213` |
| E-IN-16 누름보다 먼저 오는 "버튼 눌린 이동" | 버튼 이벤트는 대기열로 미루는데 이동은 바로 전달했다 | 대기 중인 버튼 이벤트가 있으면 이동도 그 뒤에 줄 세운다(없으면 전처럼 바로) | `gtk4widgets.pas:2204` |
| (재는 중 발견) 마우스 처리기에서 연 모달 폼이 버튼을 받지 못함 | 대기열 처리 루틴이 실행 중이면 재진입을 바로 끝냈다 | 재진입을 허용하고 전달 중 상태를 저장·복원한다. 모달 폼이 뜨기 전에 대기하던 것은 GTK 의 모달 규칙(`gtkmain.c:1603`)대로 모달 폼과 그 위의 창에만 전달한다. 누름·이동은 컨트롤이 아직 화면에 있을 때만, 놓음은 그대로 전달 | `gtk4widgets.pas:1606`, `gtk4widgets.pas:1581`, `gtk4widgets.pas:1678` |
| E-IN-11 숨긴 컨트롤이 캡처를 쥐고 있음 | 숨길 때 캡처를 풀지 않았다 | 컨트롤·폼을 숨길 때 캡처가 그 안에 있으면 푼다. 래퍼가 해제될 때 캡처 포인터도 지운다 | `gtk4widgets.pas:1718`, `gtk4wscontrols.pp:775`, `gtk4wsforms.pp:362`, `gtk4widgets.pas:5517` |
| C-DD-02 편집란 위에 떨어진 파일 | 폼의 파일 드롭 대상이 버블 단계라 자식 편집란이 먼저 받아 경로를 글자로 넣었다 | 폼의 파일 드롭 대상을 캡처 단계로 | `gtk4wsforms.pp:620` |
| (교차 검토) 우클릭 표시가 재진입에서 덮어쓰임 | 표시를 처리기 뒤에 읽었다 | 처리기를 부르기 전에 지역 변수로 옮긴다 | `gtk4widgets.pas:4790` |
| (교차 검토) X11 전용 호출이 백엔드를 확인하지 않음 | `Gtk4X11GetWindowOrigin` 에 이웃 함수의 확인이 없었다 | 같은 확인 한 줄 | `gtk4widgets.pas:17230` |
| C-DD-06 도킹 미리보기 | 재현되지 않았다: 미리보기는 LCL 힌트 폼으로 제자리에 뜬다 | 바꾸지 않음 | — |
| C-DD-05, E-IN-11 의 나머지(캡처한 컨트롤로 이벤트 보내기) | qt5 는 포인터가 다른 컨트롤 위에 있어도 캡처한 컨트롤로 보낸다. gtk4 는 포인터 아래 컨트롤로 보낸다 | 바꾸지 않음(입력 소유 규칙 전체를 건드려야 한다) — N-134 | — |

측정(`p12e`, gtk4 후 = `scratch/p12e/a5_p12e_gtk4.txt`, qt5 = `scratch/p12e/a4_p12e_qt5.txt`, gtk2 = `scratch/p12e/a4_p12e_gtk2.txt`, 모달 규칙을 끈 gtk4 = `scratch/p12e/b1_p12e_gtk4_nofilter.txt`. gtk4 "전" 값은 수정 전 실행에서 읽은 것이고, 그때의 로그 파일은 뒤의 하네스 판으로 덮어써서 남아 있지 않다):

| 단계 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| A 자식 위의 `WindowFromPoint` | 항상 폼 | 자식(`bg@form`, `cp@form`, `xe@form`) | 자식 | 섞임 |
| A 겹친 두 폼, 포인터가 그 점에 있을 때 | 목록 순서(틀림) | 앞에 온 폼 | 틀림 | 틀림 |
| A 포인터가 다른 곳일 때 | 목록 순서 | 그대로(N-135) | 틀림 | 틀림 |
| B `Screen.Cursor := crCross` | 어디에서도 안 바뀜 | 폼·패널·손 커서 패널(움직이지 않아도)·편집란 모두 십자, 풀면 손/글자/기본으로 복귀 | 같음 | 같음 |
| C 도킹 미리보기 창 | 제자리에 뜸 | 그대로 | 뜸 | — |
| D 캡처한 컨트롤을 숨김 | 캡처 유지 | 풀림 | 풀림 | — |
| D 캡처 중 다른 컨트롤 위 이동·클릭 | `Move:pb`, `Down:pb` | 그대로(N-134) | `Move:pa`, `Down:pa` | — |
| E 누름+이동+놓음 20회, 누름 전의 "버튼 눌린 이동" | 20/20 | 0/20 | — | — |
| F 폼 위 파일 드롭 | `OnDropFiles` | 그대로 | 같음 | 같음 |
| F 편집란 위 파일 드롭(파일만, 파일+글자) | `OnDropFiles` 없음, 경로가 글자로 들어감 | `OnDropFiles`, 편집란 그대로 | 같음 | 둘 다 |
| G `OnMouseUp` 에서 연 모달 폼의 패널 클릭 | `Up:pg Move:pm` 뒤 시간 초과 | `Up:pg Move:pm Down:pm Down:pc ModalClosed` | 같음 | 같음 |
| H 모달 폼을 여는 클릭 직후 뒤 폼의 `pb` 를 클릭 | (재진입 허용만 하면) `Down:pb` 가 모달 뒤에서 실행 — 2/2 | `Up:pg Down:pc ModalClosed` | 같음 | 같음 |

회귀(최종 소스): msgmatrix `probe probe2 probe3 mouse keys input2 input3` 차이 0줄, `input` 은 스크롤 줄뿐; `p12d`·`p12c` 는 앞 묶음의 최종 로그와 같음; mousematrix 관문 rc=0 실패 0; valsuite ok=39·stderr 842줄, P12-d 대비 차이는 `listview` item80·`toolbar` paints·`treeview` changes(모두 실행마다 달라지는 값); clipmatrix 차이 없음; `make bigide` rc=0 오류 0; IDE 스모크 창 4개 errlines=1, 창 관리자 스모크 errlines=2(앞 묶음과 같음). 부하가 큰 동안 한 번씩 나온 실패 둘은 다시 돌려 사라졌다: `p12e` gtk4 한 번(B 단계에서 종료, 같은 실행에서 qt5 의 G 도 비어 있었음)과 IDE 스모크 한 번(창 0개).

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-134 | 캡처한 컨트롤로 마우스 이벤트가 가지 않는다(포인터 아래 컨트롤이 받는다). qt5 는 캡처한 컨트롤이 받는다 | 미구현 — 입력 소유 규칙(커밋 24d1d09)을 건드려야 해 따로 다뤄야 한다 |
| N-135 | `WindowFromPoint` 의 폼 순서는 묻는 점이 포인터 위치일 때만 맞다. 다른 점은 전처럼 목록 순서(qt5·gtk2 도 틀림) | 한계 |
| N-136 | 전역 커서: 덮는 동안 새로 만든 위젯, 팝오버 안은 덮이지 않을 수 있다(재지 않음). 커서가 걸린 채 끝나면 그 커서의 참조 하나가 남는다 | 한계 |
| N-137 | 들어옴/나감·휠·키·포커스는 대기 중인 마우스 버튼보다 먼저 전달될 수 있다(원래 구조). 포커스 처리(`OnEnter`) 안에서 메시지 루프를 돌리면 대기 중인 버튼이 그 안에서 전달된다 | 한계 — 막으면 `OnEnter` 에서 연 모달 폼이 마우스를 받지 못한다 |
| N-138 | 대기 중인 이벤트의 대상이 해제되고 같은 주소에 새 래퍼가 생기면 옛 이벤트가 새 래퍼로 갈 수 있다(버튼 이벤트는 원래부터 같은 구조) | 미확인, 재현 수단 없음 |
| N-139 | 우클릭 표시: `Application.OnUserInput` 이 메시지 루프를 돌리거나 우버튼 누름 처리기가 놓음까지 처리하게 하면 메뉴가 두 번 뜰 수 있다는 지적 | 미확인, 재현 수단 없음 |
| N-140 | 숨겨서 캡처가 풀릴 때 `LM_CAPTURECHANGED` 는 가지 않는다(`ReleaseCapture` 가 원래 보내지 않는다) | 한계 |
| N-141 | `AllowDropFiles` 폼은 파일이 섞인 드롭을 모두 가져간다(자식의 글자 드롭 대신). `OnDropFiles` 처리기가 없어도 성공으로 답한다 | qt5 와 같은 쪽으로 바꾼 결과 |
| N-142 | Wayland: `WindowFromPoint` 의 포인터 우선 경로와 좌표는 X11 원점 질의에 기대므로 Wayland 에서는 전과 같다(재지 못함) | 미확인 |
| N-143 | gtk4 주 폼의 X 창 폭이 660 이다(`SetBounds` 는 620, qt5 는 620) — 재는 중 본 것 | 미확인 |

### P12-f — GDI 2차 (구현·측정 완료, 2026-12-24)

대상은 A-GDI-17, 01, 02, 03, 04, 11, 16, 22, 27, 28, 29, 31, 33, 34, I-19, I-21 이다. 하네스 `p12f` 모드(항목 번호별 구획 + 교차 검토 확인용 `R` 구획)와 `p8-lv2`(위젯에 넘긴 아이콘의 색), `p10-icon2`(창 아이콘의 색)로 세 위젯셋을 쟀다.

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| A-GDI-17 `SaveDC`/`RestoreDC` 가 펜·붓·글꼴·글자색·배경 모드를 되돌리지 않음 | 저장하는 것이 cairo 상태뿐이었다 | 선택된 펜·붓·글꼴(포인터), 글자색, 배경 모드, ROP2, 맵 모드와 범위, 뷰포트 원점을 단계마다 저장·복원. 저장된 객체가 먼저 지워지면 그 객체가 스스로 저장 목록에서 빠지고, 그때는 현재 선택이 유지된다 | `gtk4objects.pas:2728`, `gtk4objects.pas:2831`, `gtk4objects.pas:540`, `gtk4objects.pas:2744` |
| I-19 / A-GDI-33 비트맵에서 읽어 낸 색의 빨강·파랑이 뒤바뀜(`SaveToFile`, `Assign`, `CreateIntfImage`) | 비트맵의 픽셀 메모리는 cairo 순서(파랑 먼저)인데 설명은 빨강 먼저라고 했다 | 32비트 설명을 파랑 먼저로 | `gtk4lclintf.inc:619` |
| (위 수정이 드러낸 것) 위젯·창·커서·트레이로 넘기는 이미지 | 같은 메모리를 GTK 에 그대로 넘겼다. 읽어 낸 색이 한 번 뒤바뀐 덕에 캔버스에 그린 그림은 우연히 맞았고, `.ico` 에서 온 창 아이콘은 원래부터 뒤바뀌어 있었다 | GTK 로 넘기는 모든 곳에서 한 번 순서를 바꾼 사본을 준다(알파 채널이 있는 것만) | `gtk4procs.pas:573`, `gtk4widgets.pas:1445`, `gtk4widgets.pas:17091`, `gtk4winapi.inc:1013`, `gtk4wstrayicon.pas:304` |
| A-GDI-33 투명색 비트맵이 불투명하게 그려짐 | 읽어 낸 마스크가 1비트 마스크 형식이 아니었다 | 마스크를 1비트(켜진 비트 = 투명)로 내보낸다. 마스크가 전부 투명이면 마스크 없음으로 본다(N-151) | `gtk4lclintf.inc:1038` |
| (교차 검토) 폭이 4의 배수가 아닌 마스크 | A8 표면의 줄 길이를 바이트 단위로 잡아 cairo 가 거부했고, 그림 전체가 보이지 않았다 | 줄 길이를 4바이트 단위로 | `gtk4lclintf.inc:464` |
| (교차 검토) `CreateBitmap` 에 준 32비트 픽셀 | 생성자가 빨강 먼저를 기대하는데 DIB 는 파랑 먼저라 빨강·파랑이 뒤바뀌어 그려졌다 | 넘기기 전에 순서를 바꾼다 | `gtk4winapi.inc:779` |
| A-GDI-01 펜 모드 16가지가 무시됨 | DC 의 ROP2 값은 저장만 되고, 그리기는 아무도 설정하지 않는 펜 객체의 모드를 봤다 | 선·도형의 테두리와 채움에 DC 의 ROP2 를 적용(cairo 연산자로, N-144). 글자·`FillRect`·비트맵 그리기에는 적용하지 않는다(gtk2 와 같음) | `gtk4objects.pas:1688` |
| A-GDI-02 `BitBlt` 래스터 연산이 복사·검정·흰색뿐 | 나머지는 구현이 없었고 `SRCINVERT` 는 틀린 연산자였다 | `SRCINVERT`, `SRCPAINT`, `SRCAND`, `NOTSRCCOPY`, `SRCERASE`, `NOTSRCERASE`, `MERGEPAINT`, `DSTINVERT`, `PATCOPY`, `PATINVERT`. 대상을 먼저 뒤집는 둘은 자기 표면 복사일 때 원본을 먼저 떠 둔다 | `gtk4winapi.inc:6290`, `gtk4winapi.inc:6164` |
| A-GDI-11 해치 붓의 빈 곳이 언제나 흰색, 선택하지 않은 붓의 `FillRect` 는 단색 | 무늬를 선택할 때만, 흰 바탕으로 만들었다 | 그릴 때 DC 의 배경 모드·배경색으로 무늬를 맞춘다(투명이면 빈 곳을 비움, qt5 와 같음). 무늬의 픽셀은 cairo 표면이 소유한다 | `gtk4objects.pas:1664`, `gtk4objects.pas:1548`, `gtk4objects.pas:1568` |
| A-GDI-16 `MM_ANISOTROPIC`/`MM_ISOTROPIC` 가 적용되지 않음 | 범위를 저장만 했다 | 뷰포트/창 범위의 비를 cairo 행렬에 둔다(창 원점은 그대로). 다른 비트맵을 선택해도 유지. 등방 모드는 뷰포트 범위를 공통 비로 맞춰 저장 | `gtk4objects.pas:1741`, `gtk4winapi.inc:5941` |
| A-GDI-28 삼각형 `GradientFill` 이 `False` | 구현이 없었다 | cairo 메시 패턴(꼭짓점마다 색). 꼭짓점 번호는 그리기 전에 모두 검사 | `gtk4winapi.inc:2491`, `gtk4winapi.inc:2607`, `gtk4bindings/lazgtk4_compat.pas:803` |
| A-GDI-27 `DrawEdge` 의 오른쪽 아래 모서리 8픽셀이 빠짐 | 선이 마지막 픽셀의 절반에서 끝났다 | 가장자리를 1픽셀 폭 사각형으로 채운다. 남은 사각형이 비면 그리지 않는다 | `gtk4winapi.inc:1274` |
| A-GDI-31 `HORZSIZE`/`VERTSIZE` | 식이 틀려 1200 픽셀에 49 mm 가 나왔다 | 픽셀 × 25.4 / 96 | `gtk4winapi.inc:3110` |
| A-GDI-34 `Frame3d(bvNone)` 이 사각형을 줄이지 않음 | 바로 끝났다 | `bvSpace` 와 같이 줄인다 | `gtk4winapi.inc:2664` |
| (교차 검토) 픽셀이 없는 비트맵을 DC 에 선택하면 해제된 cairo 컨텍스트가 남음, 그리기 DC 에 비트맵을 선택하면 빌린 컨텍스트를 해제 | 확인보다 해제가 먼저였고, 소유 여부를 보지 않았다 | 먼저 확인하고, 자기 것일 때만 해제 | `gtk4objects.pas:3291` |
| A-GDI-03 뒤집힌 `StretchBlt` | 대상 쪽 음수는 세 위젯셋이 같다. 원본 쪽 음수는 gtk4 만 뒤집어 그리고 참조는 아무것도 그리지 않는다 | 바꾸지 않음 | — |
| A-GDI-22 `DrawText` 의 생략 부호·탭 | 이 측정으로는 세 위젯셋에 차이가 없다 | 바꾸지 않음 | — |
| A-GDI-29 / I-21 `CreateIconIndirect` 의 마스크 | LCL 을 거치는 경로로는 세 위젯셋 결과가 같다 | 바꾸지 않음(N-154) | — |
| A-GDI-04 창 DC 를 원본으로 한 `BitBlt` | 그리기 밖의 `GetDC` 는 공용 DC 다 | 바꾸지 않음(N-146) | — |

측정(`p12f`; gtk4 전 = `scratch/p12f/b0_p12f_gtk4.txt`, gtk4 후 = `scratch/p12f/a5_p12f_gtk4.txt`, qt5 = `scratch/p12f/a5_p12f_qt5.txt`, gtk2 = `scratch/p12f/a5_p12f_gtk2.txt` — gtk2 는 1비트 비트맵 구획에서 X 오류로 끝나므로 참고용. 아이콘 색은 `scratch/p12f/gtk4_p8-lv2.log`, `scratch/p12f/gtk4_p10-icon2.log` 와 같은 이름의 qt5 로그):

| 측정 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| 17 빨강 펜·연두 붓 저장, 바꾼 뒤 복원하고 사각형 | 바꾼 펜·붓 그대로(`border=FF0000 fill=00FFFF`) | `border=0000FF fill=00FF00` | 같음 | 같음 |
| 33b `SaveToFile` 한 `F0 60 30` 색 | 빨강·파랑 뒤바뀜(수정 전 실행에서 읽은 값, 그 로그는 남기지 않았다) | `r=F0 g=60 b=30` | 같음 | (그 구획 전에 끝남) |
| 33 투명색 비트맵을 연두 위에 | 흰색으로 덮음 | 연두가 보임 | 같음 | 같음 |
| R5 폭 5 투명색 비트맵의 불투명한 열 | (후속 수정 전) 보이지 않음 | 그려짐 | 그려짐 | 그려짐 |
| R6 `CreateBitmap` 빨강 | 파랑으로 그려짐 | 빨강 | 빨강 | (예외) |
| `p8-lv2` ListView·BitBtn 의 노란 아이콘 | 노랑 | 노랑(설명만 고친 중간 상태에서는 하늘색) | 노랑 | — |
| `p10-icon2` `.ico` 에서 온 창 아이콘(노랑) | `ff00ffff`(뒤바뀜) | `ffffff00` | `ffffff00` | — |
| 01 `pmXor` 흰 펜을 `C08040` 위에 한 번/두 번 | 재지 않음 | `3F7FBF`/`C08040` | 같음 | 같음 |
| 01 `pmXor` 펜 `3060F0` 을 `C08040` 위에 | `3060F0`(모드 무시) | `9020B0`(근사) | `F0E0B0` | `F0E0B0` |
| 02 `SRCINVERT` `3060F0` 을 `C08040` 위에 | `000000` | `9020B0`(근사) | `F0E0B0` | `F0E0B0` |
| R9 `SRCINVERT` 흰색을 흰색 위에 | 재지 않음 | 검정, 경계 밖은 그대로 | 같음 | 같음 |
| 11 선택하지 않은 해치 붓의 `FillRect`, 투명 / 불투명 | 무늬 없이 단색(1600픽셀 모두 붓 색) | 빈 곳 = 바탕 / 배경색 | 같음 | 둘 다 배경색 |
| 16 2배 비, `FillRect(2,2,6,6)` | 2,2..5,5 | 4,4..11,11 | 같음 | 같음 |
| 28 삼각형 그러데이션 | `False`, 그리지 않음 | 450 픽셀 | 450 | 465 |
| 27 `BF_RECT` 바뀐 픽셀 | 216 | 224 | 224 | 341(바깥 1픽셀 더) |
| 31 화면 DC `HORZSIZE`(1200 픽셀) | 49 | 318 | 305(100 dpi 기준) | 47 |
| 34 `Frame3d(bvNone)` 뒤 사각형 | 그대로 | 7,7,33,33 | 같음 | 같음 |
| R3 저장 안에서 바꾼 뷰포트 원점 | 복원 안 됨 | 0,0 | 0,0 | 0,0 |
| IDE 툴바의 저장·열기 아이콘(원본 PNG 는 파랑 `#A9C3EE`·노랑 `#F1DA8A`) | 주황 디스켓·파란 폴더(`scratch/p12f/ide_top_before.png`) | 파란 디스켓·노란 폴더(`scratch/p12f/ide_top_after.png`) | — | — |
| R10 자기 자신에 `cmMergePaint`(검정) | 검정 | 흰색 | 검정 | 흰색 |

회귀: `make bigide` rc=0 오류 0, IDE 기동(`tools/parity/idesmoke.sh`) 창 4개·오류 줄 1(전과 같음), 창 관리자 아래(`tools/parity/idewm.sh`) 오류 줄 2(전과 같음). msgmatrix `c-*` 15개 모드 중 13개 차이 0줄, `c-rev`·`c-rop` 는 각 6줄이 의도한 변화(`pmNop` 선이 그려지지 않음, 투명색 비트맵이 투명, `pmXor`·`pmNot` 이 동작 — 모두 qt5 로그와 같은 값). `eto`, `p8-od/odc/odl/lv/border/font/caption/tabs/tabs2`, `probe/probe2/probe3`, `mouse`, `keys`, `input2`, `input3`, `p12c`, `p12d`, `p12e` 차이 0줄, `input`·`p12a` 는 스크롤 위치 줄만. valsuite `scratch/val/p12f4` ok=39, 파일별 stderr 줄 수 같음, 차이는 시간에 따라 달라지는 항목과 `wsimglist_validation` 의 `draw nonwhite` 1024→632(같은 예제의 qt5 빌드가 632 — `AddMasked` 가 실제로 가린다). mousematrix 게이트 rc=0, 실패 0. clipmatrix 차이 0줄.

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-144 | 비트 단위 래스터 연산은 cairo 연산자로 흉내 낸다: XOR = 차, OR = 밝은 쪽, AND = 어두운 쪽. 어느 한쪽의 색 채널이 0 이나 255 일 때만 정확하다(흰 펜 고무줄, 흑백 마스크 합성은 정확). 임의 색 `pmXor` 를 두 번 그려도 지워지지 않을 수 있다. 뒤집힌 대상이 필요한 `R2_MERGEPENNOT`, `R2_MASKPENNOT`, `R2_NOTMERGEPEN`, `R2_NOTMASKPEN` 과 `MERGECOPY`, `PATPAINT` 는 복사로 그린다 | 한계 — 창 DC 는 대상 픽셀을 읽을 수 없어 소프트웨어 연산으로 통일할 수 없다 |
| N-145 | 마스크가 있는 그림에는 래스터 연산이 적용되지 않는다(원래 그랬다). `DSTINVERT`·`PATCOPY` 도 유효한 원본 DC 가 있어야 한다(qt5 는 없으면 죽는다) | 한계 |
| N-146 | 그리기 밖에서 얻은 창 DC(`GetDC(Handle)`)는 공용 DC 라서 원본으로 쓰면 흰색이 나오고, `HORZRES` 는 화면 크기다(qt5·gtk2 는 창 내용·클라이언트 크기) | 한계 — DC 구조 |
| N-147 | 1·8·16·24비트 비트맵은 32비트로 올려서 다룬다(`PixelFormat` 은 pf24bit/pf32bit 로 읽힌다). 24비트 픽셀을 준 `CreateBitmap` 은 쓸 수 없는 비트맵을 만든다(LCL 은 이 경로를 쓰지 않는다) | 한계 |
| N-148 | 캔버스로 그린 반투명 픽셀은 알파가 곱해진 채로 읽히고 GTK 로 넘어간다 | 한계(원래 구조) |
| N-149 | 맵 모드: 미터법 모드는 비를 적용하지 않는다. 폭 1 펜이 비만큼 굵어진다(2배에서 2픽셀, qt5·gtk2 는 1). 다른 비트맵을 선택하면 창·뷰포트 원점은 사라진다. `LPtoDP` 는 뷰포트 원점을 넣지 않는다. 픽셀 읽기는 장치 좌표다(gtk2 와 같음) | 한계 |
| N-150 | 해치 무늬의 간격이 qt5·gtk2 보다 촘촘하다(40×40 에 무늬 픽셀 700 대 375) | 한계(원래 그랬다) |
| N-151 | 전부 투명한 마스크는 읽어 낼 때 마스크 없음이 된다(`CreateMask` 의 빈 자리 마스크와 구별할 수 없다) | 한계 |
| N-152 | `HORZSIZE`/`VERTSIZE` 는 96 픽셀 = 1인치로 셈한 값이고 모니터가 알려 주는 mm 가 아니다(`HORZRES` 가 전체 가상 화면 폭이라 한 모니터의 mm 와 짝이 맞지 않는다). `LOGPIXELSX` 는 96(qt5·gtk2 는 이 환경에서 100) | 한계 |
| N-153 | `DrawEdge` 의 `BF_FLAT`, `BF_MONO`, `BF_DIAGONAL` 은 구현하지 않았다(gtk2 도 같음) | 한계 |
| N-154 | `CreateIconIndirect` 의 `hbmMask` 는 쓰지 않는다. LCL 을 거치는 측정으로는 세 위젯셋에 차이가 없다 | 미확인 — 차이를 보이는 경로를 찾지 못함 |
| N-155 | 저장된 DC 상태 목록의 잠금은 목록만 지킨다. 여러 스레드에서 GDI 를 부르는 것은 지원하지 않는다 | 한계 |
| N-156 | 직사각형 그러데이션에서 꼭짓점이 한 축만 뒤집힌 경우의 색 방향은 세 위젯셋이 같은 값이다(교차 검토 지적, 바꾸지 않음) | 차이 없음 |

### P12-g — ListView·탭 (구현·측정 완료, 2026-12-25)

대상은 W-34, W-36, W-38, W-31, W-29 이다. 하네스 `p8-g` 모드(구획 `34`·`38`·`col`·`hdr`·`click`·`36`·`size`·`29`·`pos`·`31`)로 세 위젯셋을 쟀다. 측정하다가, 그리고 교차 검토 4회를 거치며 드러난 것을 같이 고쳤다(표의 "(측정 중)"·"(교차 검토)" 줄).

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| W-34 하위 항목 이미지(`SubItemImages`)가 보이지 않음 | 셀 바인드와 `ItemSetImage` 가 0번 열만 다뤘다 | 열마다 그 열의 이미지를 고른다(0번 열 = 항목 이미지, 그 밖 = `SubItemImages[열-1]`). `ItemSetImage` 는 해당 열의 셀을 찾아 바꾼다 | `gtk4widgets.pas:12277`, `gtk4widgets.pas:14348`, `gtk4widgets.pas:14423` |
| W-38 `vsList` 가 보고서처럼 보임(머리글 줄, 모든 열) | `vsReport` 와 같은 GtkColumnView 를 그대로 썼다 | 머리글 줄을 숨기고 첫 열(캡션)만 보인다. 열이 없으면 캡션용 열 하나를 둔다. 이 모드에서는 열에 고정 폭을 주지 않는다(GTK 가 숨긴 열의 고정 폭도 전체 폭에 더한다) | `gtk4widgets.pas:13769`, `gtk4widgets.pas:13809` |
| W-36 `vsIcon` 의 `IconOptions.WrapText` 가 무시됨, 캡션이 한 글자 폭으로 눌림 | 줄바꿈 설정이 없었고, 격자 칸의 폭이 최소 폭(생략 부호 하나)으로 정해졌다 | 바인드할 때마다 줄바꿈/생략을 적용하고, 캡션 라벨에 글자 10개의 최소 폭을 준다 | `gtk4widgets.pas:12787`, `gtk4widgets.pas:12760`, `gtk4wscomctrls.pp:617` |
| W-29 `TabWidth`/`TabHeight` 가 적용되지 않음 | 능력 목록에 `nbcTabsSizeable` 이 없어 LCL 이 값을 버렸고, 있던 CSS 는 노트북 노드에만 걸려 탭에 닿지 않았다 | 능력을 알리고, 탭마다 크기 요청을 한다(탭의 안쪽 여백·테두리를 뺀 값). 나중에 넣는 페이지와 탭 위치 변경에도 적용 | `gtk4wscomctrls.pp:1915`, `gtk4wscomctrls.pp:2131`, `gtk4widgets.pas:9050` |
| W-31 탭 이미지가 `ImagesWidth` 를 따르지 않음 | 이미지 목록 변경을 받는 WS 메서드가 없었고, GtkImage 는 픽스버프를 16 픽셀 아이콘 크기로 그렸다 | `SetImageList` 를 구현하고, 요청한 폭의 해상도에서 비트맵을 얻어 그 크기로 그린다 | `gtk4wscomctrls.pp:2150`, `gtk4widgets.pas:8988` |
| (측정 중) ListView 의 이미지가 언제나 16 픽셀 | 위와 같은 GtkImage 의 기본 크기 | 비트맵 크기를 픽셀 크기로 준다(32 픽셀 `LargeImages`/`SmallImages` 가 제 크기로) | `gtk4widgets.pas:12787` |
| (측정 중) `vsIcon`/`vsSmallIcon` 에서 행이 그려진 뒤에 준 `ImageIndex` 가 보이지 않음 | `ItemSetImage` 가 격자 보기를 다루지 않았다 | 격자 칸의 이미지를 바꾼다 | `gtk4widgets.pas:14423` |
| (측정 중) 실행 중 `ShowColumnHeaders` 가 듣지 않음 | 구현이 없었다 | 머리글 줄을 숨기고 보인다 | `gtk4wscomctrls.pp:600` |
| (교차 검토) 앞 열을 지우거나 끼우면 뒤 열이 엉뚱한 하위 항목을 보임 | 열의 팩토리가 만든 때의 열 번호를 그대로 들고 있었다(글자는 원래부터, 이미지와 `vsList` 는 이번 변경으로) | 열을 넣고 뺄 때 모든 팩토리의 번호를 다시 매기고 행을 다시 바인드한다 | `gtk4widgets.pas:13787` |
| (교차 검토 확인 중) **머리글을 눌러도 `OnColumnClick` 이 한 번도 오지 않음** | 눌린 열을 열별 정렬기의 비교 함수에서 알아냈는데, 이 정렬기로 정렬하는 것이 없어(LCL 이 직접 정렬한다) 비교 함수가 불리지 않았다 | 정렬 순서가 바뀌었다는 신호를 받을 때 보기 정렬기에 비교를 한 번 시켜 첫 정렬 열을 얻는다. 열은 번호가 아니라 열 객체로 식별한다. 코드로 바꾼 정렬 표시와 열 삭제는 누름으로 보고하지 않는다 | `gtk4widgets.pas:12875`, `gtk4widgets.pas:12864`, `gtk4widgets.pas:13881` |
| (교차 검토) 지운 열·정렬기·`vsList` 캡션 열의 참조가 남음 | 생성자가 준 참조를 놓지 않았다 | 지울 때와 소멸자에서 놓는다 | `gtk4widgets.pas:13260`, `gtk4widgets.pas:13179` |
| (측정 중) **탭 높이가 바뀌어도 페이지의 클라이언트 크기가 그대로** — `TabHeight := 50` 에서 페이지 아래 20 픽셀 패널이 5 픽셀만 보임 | 컨트롤 크기가 그대로라 LCL 이 클라이언트 사각형을 다시 묻지 않았다 | 탭 크기·탭 이미지·탭 위치·`ShowTabs`·페이지 추가 뒤에 클라이언트 사각형을 다시 읽게 한다(유휴 시점, 대기 중인 것은 하나로) | `gtk4widgets.pas:9533`, `gtk4widgets.pas:9241` |
| (위 수정이 드러낸 것) 탭이 아래·오른쪽일 때 클라이언트 높이가 탭 바 높이(37)로, 왼쪽·오른쪽·탭 숨김일 때는 틀린 크기로 계산됨 | "노트북의 첫 자식 = 탭 바, 그 할당 높이를 뺀다"는 계산이었다. 아래·오른쪽에서는 첫 자식이 페이지 쪽이고, 할당 값은 직전 배치의 것이다. 지금까지는 처음 한 번 얻은 값(높이 − 37)이 계속 쓰여 드러나지 않았다 | 탭 바(GtkBox 자식)를 찾아 자연 크기를 재고, 위·아래면 높이에서, 왼쪽·오른쪽이면 폭에서 뺀다. 숨긴 탭 바는 0. 페이지가 아직 없어 탭 바가 숨겨진 동안은 전과 같이 37 | `gtk4widgets.pas:9313`, `gtk4wscomctrls.pp:1807` |

측정(`p8-g`; gtk4 전 = 수정 전 소스로 같은 하네스를 돌린 `scratch/p12g/b9_gtk4_original.txt`·`scratch/p12g/b16_gtk4_original.txt`, gtk4 후 = `scratch/p12g/a17_gtk4.txt`, qt5 = `scratch/p12g/a16_qt5.txt`, gtk2 = `scratch/p12g/a16_gtk2.txt`):

| 측정 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| 34 둘째·셋째 열의 하위 항목 이미지(빨강 16×16, 연두 16×16) | 항목 이미지뿐(빨강 256, 연두 0) | 빨강 512·연두 256, `-1` 로 지우면 사라짐, 행마다 따로 | 같음 | 같음 |
| 38 `vsList`, 열 2개 | 머리글 줄 + 모든 열(첫 행 y45, 글자 x8..359) | 머리글 없음, 캡션만(첫 행 y20, x7..42) | 캡션만 | 캡션만 |
| 38 `vsList`, 120 높이에 12개 | 3행 보임 | 4행 보임 | — | — |
| col `Columns.Delete(0)` 뒤 첫 열 | 하위 항목 글자, 이미지 없음 | 항목 이미지(빨강 256) | 빨강 256 | 빨강 256 |
| col `Columns.Insert(0)` 뒤 | 이미지 없음 | 빨강 256·연두 256 | 빨강 256·연두 0 | 빨강 256·연두 256 |
| col `vsList` 에서 첫 열 `Visible := False` | 캡션 열이 숨겨지고 다른 열의 글자만 | 캡션 보임, 항목 폭 400 | 보임 | 보임 |
| hdr 실행 중 `ShowColumnHeaders := False` | 그대로(첫 행 y45) | 머리글 사라짐(첫 행 y20), `True` 로 돌아옴 | 사라짐 | 사라짐 |
| click 머리글 A·B·C 를 차례로 누름 | 이벤트 없음 | A(0), B(1), C(2) | A(0), C(2), — (열 폭이 달라 x 250·350 이 다른 열) | A(0), C(2), C(2) |
| click 마지막에 누른 열을 삭제하는 동안 | — | 이벤트 없음 | 없음 | 없음 |
| click 같은 머리글 4번 | 이벤트 없음 | 4번 | 4번 | 4번 |
| click 코드로 `SortIndicator` 3번 변경 | — | 이벤트 없음 | 없음 | 없음 |
| click `AutoSort` + 누름 3번 뒤 첫 항목 | `mmm`(정렬되지 않음) | `m1` | `m1` | `m1` |
| click 핸들러 안에서 눌린 열을 삭제 | — | 끝까지 동작, 열 1개 | 같음 | 같음 |
| 36 `vsIcon` 긴 캡션, `WrapText = True` | 한 줄(x16..38, 생략) | 6줄(x41..89) | 여러 줄(x6..56 이 5줄) | 로그로는 판독 불가 |
| 36 같은 캡션, `False` | x16..38 | 한 줄 x16..107, 생략 부호 | 한 줄 | 로그로는 판독 불가 |
| 36 짧은 캡션 4개, 폭 400 | 칸 57×46 | 칸 133×46, 한 줄에 3개 | 칸 34×17 | 칸 32×21 |
| size 32 픽셀 `LargeImages`(`vsIcon`) | 보이지 않음(0) | 1024 픽셀(32×32) | 1024 | 1024 |
| size 32 픽셀 `SmallImages`(`vsReport`) | 256(16×16 으로 줄어듦) | 1024 | 1024 | 1024 |
| size `vsSmallIcon` 에서 나중에 준 `ImageIndex` | 보이지 않음 | 보임, 바꾸고 지우는 것도 따름 | 같음 | 같음 |
| 29 `TabsSizeable` | `False` | `True` | `True` | `False` |
| 29 `TabWidth := 120` 탭 사각형 폭 | 30(값은 0 으로 읽힘) | 96(탭 전체 120, 안쪽 여백 제외), 값 120 | 120 | 30(미지원) |
| 29 `TabHeight := 50` 탭 사각형 높이 | 30 | 43 | 50 | 19(미지원) |
| 29 `TabHeight` 0 → 50 → 0 일 때 페이지 클라이언트 높이와 아래 패널 | (1차 구현) 113 그대로, 패널 5 픽셀만 보임 | 113 → 100 → 113, 패널 18줄 모두 보임 | 119 → 146 → 119(50 에서 탭이 그려지지 않음) | 119 그대로(미지원) |
| pos 탭 위·아래·왼쪽·오른쪽·숨김에서 클라이언트 크기(컨트롤 500×150) | 모두 500×113 | 500×113, 500×113, 446×150, 446×150, 500×150 | 496×119, 496×119, 469×146, 469×146, 496×146 | 496×119, 496×119, 458×146, 458×146, 496×146 |
| pos 탭 숨김일 때 페이지에 가득 채운 패널의 아래 끝 | y113(아래 37 픽셀이 빔) | y148 | y147 | y147 |
| 31 탭 이미지 `ImagesWidth` 0 / 32 / 8 | 256 / 256 / 256 | 256 / 1024 / 64 | 같음 | 같음 |

회귀(최종 소스): `make bigide` rc=0 오류 0, IDE 기동(`tools/parity/idesmoke.sh`) 창 4개·오류 줄 1(전과 같음)·화면이 P12-f 때의 `scratch/smoke_p12f/ide.png` 와 픽셀 단위로 같음, 창 관리자 아래(`tools/parity/idewm.sh`) 두 번 모두 오류 줄 2(전과 같음). msgmatrix `p8-lv p8-tabs p8-tabs2 p8-tabs3 p8-caps p8-od p8-odl p8-odc probe probe2 probe3 p12c p12e input2 input3 mouse keys p8-lv2` 는 P12-f 최종 로그와 차이 0줄(`p8-tabs3` 의 GTK 경고 1줄과 `p8-lv2` 의 메뉴바 경고 1줄은 수정 전 소스에서도 같다). `p8-g` 는 `G_DEBUG=fatal-criticals` 로 두 번 돌려 끝까지 갔다. mousematrix 관문 rc=0 실패 0, clipmatrix 는 P12-f 기준과 차이 0줄(한 번은 실행 도중 Xvfb :97 이 사라져 뒤쪽 구획이 "cannot open display" 로 실패했고, 그 뒤 다섯 번은 모두 0줄). valsuite(`scratch/val/p12g7`) ok=39·`toolbarpage_repro` 빌드 실패(전과 같음)·stderr 합 1684줄(P12-f 와 같음). P12-f(`scratch/val/p12f4`) 대비 달라진 줄은 의도한 것과 실행마다 흔들리는 것뿐이다: `listview` 의 `vsList` 줄(머리글이 없어져 보이는 행 11 → 12)과 `vsIcon` 항목 크기 119×74 → 119×90(32 픽셀 이미지가 제 크기), `page_status` 의 `sizeable` 능력·탭 사각형·최소 탭 크기(예제가 `TabWidth 120`/`TabHeight 42` 를 준다)와 클라이언트 크기(위 233 → 228, 아래 228, 왼쪽·오른쪽 300×270, 숨김 420×270), 그리고 흔들리는 `toolbar` paints·`treeview` changes·`wscontrols`.

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-157 | `TabWidth`/`TabHeight` 는 최소 크기다. 캡션이 더 길면 탭이 넓어진다(qt5 는 고정 폭). `TabRect` 는 탭 안쪽(라벨 상자)이라 120 을 주면 96 으로 읽힌다 | 한계 |
| N-158 | `TTabControl` 의 `ImagesWidth`·`TabWidth`/`TabHeight` 는 안쪽 노트북으로 넘어오지 않는다(`tabcontrol.inc` 는 `Images` 만 넘긴다 — LCL 공통 코드) | 한계 — 공통 코드 |
| N-159 | `vsSmallIcon` 의 긴 캡션은 여전히 생략 부호로 눌린다(이 묶음에서 건드리지 않았다). `vsIcon` 칸의 폭은 글자 10개 기준으로 고정이고 `IconOptions.Arrangement`/`AutoArrange` 에 해당하는 것이 없다 | 한계 |
| N-160 | 사용자 그리기(`OnCustomDraw*`)로 그리는 행의 아이콘은 16 픽셀 기본 크기다. 열보다 넓은 하위 항목 이미지는 잘린다 | 한계 |
| N-161 | `WrapText` 변경과 앞쪽 열의 삽입·삭제는 모든 행을 다시 바인드한다(행이 아주 많으면 느리다). 다시 바인드하는 동안 `OnData`·사용자 그리기 이벤트가 온다 | 한계 |
| N-162 | 머리글 누름의 열은 보기 정렬기의 첫 정렬 열로 알아낸다(GTK 4.6 에는 그것을 돌려주는 API 가 없다). 열에 다른 정렬기를 단 경우는 다루지 않는다(이 위젯셋은 달지 않는다). 첫 열이 남는 폭을 가져가므로 같은 x 좌표가 qt5·gtk2 와 다른 열일 수 있다 | 한계 |
| N-163 | 머리글 줄 숨김은 "GtkColumnView 의 첫 자식이 머리글 줄"이라는 GTK 4.6 내부 구조에 기댄다(공개 API 없음). 형이 다르면 아무것도 하지 않는다 | 한계 |
| N-164 | 노트북의 클라이언트 크기에 노트북 자신의 테두리(1 픽셀)가 들어 있다: 500 으로 읽히는데 보이는 폭은 498 이다(qt5 는 496 = 496). 원래 그랬고 바꾸지 않았다 | 한계(원래 그랬다) — 모든 탭 컨트롤의 배치가 2 픽셀 달라지는 변경이라 따로 판단 |
| N-165 | 탭이 왼쪽일 때 노트북의 클라이언트 원점은 여전히 (0,0) 이다(`GetClientAreaOffset` 은 위쪽 탭만 다룬다, `gtk4widgets.pas:9275`). 페이지 자신은 GTK 가 놓으므로 그림은 맞다 | 한계(원래 그랬다) |
| N-166 | 캡션 변경·페이지 제거로 탭 바 높이가 바뀌는 경우는 클라이언트 크기를 다시 읽지 않는다. 다시 읽는 것은 유휴 시점이라 바꾼 직후에 읽은 `ClientHeight` 는 옛 값이다. 탭이 다 들어가지 않거나 왼쪽·오른쪽 탭 바가 컨트롤보다 넓을 때의 값은 근사다 | 한계 |
| N-167 | 폭 500 의 PageControl 을 400 이나 450 으로 바꾸면 페이지 내용이 350 폭까지만 보인다(`P12G pos` 줄의 `aqua x=1..349`; 300 으로 줄이면 299 로 맞다). 수정 전 소스에서도 같고 qt5 는 397 까지 채운다. 원인을 찾지 않았다 | 미확인 — P12-k 에서 재현·원인 확인 → **P12-k 에서 재현·고침**(§5) |
| N-168 | qt5 는 이 하네스에서 `TabHeight := 50` 뒤에 탭을 그리지 않는다(참조 쪽의 현상, gtk4 와 무관) | 기록만 |

### P12-h — 테마·아이콘 (구현·측정 완료, 2026-12-25)

대상은 I-01 … I-06 이다. 하네스 `p12h` 모드(64×40 비트맵의 (4,4)–(60,36) 에 테마 요소를 그려 바뀐 픽셀 수와 범위를 센다; `ThemeServices.DrawElement` 78종, `DrawFrameControl` 23종, `DrawText`, `GetStockImage`, 크기)와 `p12hc` 모드(실제 `TSplitter`·`TCoolBar`·체크 열이 있는 `TStringGrid` 를 화면에서 뜬다)로 세 위젯셋을 쟀다.

측정으로 드러난 사실: **gtk4 에서는 `ThemeServices` 로 그리는 체크 상자·라디오 단추가 전혀 그려지지 않았다.** 그래서 그리드의 체크 열, IDE 객체 검사기의 Boolean 속성 체크 상자가 비어 있었고(`scratch/p12h/ctl_before_gtk4.png`, `scratch/p12h/oi_cmp.png`), 툴바 단추의 드롭다운 화살표와 스플리터·쿨바의 손잡이도 보이지 않았다(`scratch/p12h/ide_top_cmp.png`). 원인은 세 가지였다 — 스타일용 위젯이 아예 만들어지지 않는 종류가 있었고(체크·라디오는 `GetStyleWidget` 이 nil), GTK 4 에서는 체크 표시·트로프·슬라이더·탭이 위젯의 **자식 노드**라 위젯 자신의 스타일로는 아무것도 나오지 않으며, `gtk_render_arrow` 는 스타일의 아이콘을 그릴 뿐이라 단추·스크롤바 스타일에서는 빈 그림이다.

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| I-01 체크 상자·라디오 단추(`DrawElement` 와 `DrawFrameControl` 둘 다) | 스타일 위젯이 없었고, 있어도 단추 노드의 스타일로 `gtk_render_check` 를 부르면 아무것도 그려지지 않는다 | 체크 단추(라디오는 그룹에 넣은 체크 단추)를 스타일 위젯으로 만들고 그 자식인 표시 노드의 스타일로 바탕·테두리·표시를 그린다. 상자는 테마의 제 크기로, 받은 사각형의 가운데에 | `gtk4procs.pas:1369`, `gtk4procs.pas:1509`, `gtk4procs.pas:1552`, `gtk4themes.pas:337`, `gtk4objects.pas:3002` |
| I-01 콤보 단추, 편집란 테두리, 스핀 단추, 진행 막대, 스크롤바(화살표·손잡이·트랙), 트랙바, 목록 항목, 탭 항목, 그룹 상자 | `DrawElement` 에 해당 분기가 없어 기본 클래스로 넘어갔고, 기본 클래스는 이 요소들을 그리지 않는다(그룹 상자는 누름 단추 전체를 그렸다) | 요소마다 GTK 위젯(단추·entry·progressbar·scrollbar·scale·treeview·notebook·frame)의 스타일로 바탕·테두리를 그린다. 트로프·슬라이더·progress·tab 은 CSS 노드 이름으로 자식 위젯을 찾는다 | `gtk4themes.pas:360`, `gtk4themes.pas:370`, `gtk4themes.pas:381`, `gtk4themes.pas:399`, `gtk4themes.pas:409`, `gtk4themes.pas:425`, `gtk4themes.pas:478`, `gtk4themes.pas:516`, `gtk4themes.pas:664`, `gtk4procs.pas:1600`, `gtk4procs.pas:1621` |
| (측정 중) 자식 노드를 찾아 그려도 아무것도 나오지 않음 | `gtk_style_context_save` 가 만드는 임시 노드는 그 위젯 노드의 **자식**이라(`gtk-4.6.9/gtk/gtkstylecontext.c` 의 `gtk_style_context_save`), `progressbar > trough` 같은 자식 선택자가 더는 맞지 않는다 | 상태를 스타일 문맥에 직접 주고, 그린 뒤 원래 상태로 되돌린다 | `gtk4procs.pas:1494` |
| (측정 중) 진행 막대의 채움(`PP_CHUNK`)만 그려지지 않음 | 스타일용 진행 막대의 값이 0 이면 `progress` 노드가 빈 그림이다(측정) | 스타일 위젯의 값을 0.5 로 둔다 | `gtk4procs.pas:1352` |
| I-02 `TSplitter`·`TCoolBar`(`gsGripper`)·`TDividerBevel` 의 손잡이 | `teRebar` 분기가 없었다 | 점 5개까지를 한 줄로 그린다(색은 테마의 `borders`). GTK 4 에는 손잡이 그림이 없다 | `gtk4themes.pas:505`, `gtk4procs.pas:1678` |
| I-03 창 제목 표시줄 단추(닫기·최소화·최대화·복원)와 제목 표시줄 | 단추는 `DrawFrameControl(DFC_CAPTION)` 으로 넘겼는데 그쪽이 비어 있었다(확인: 세 위젯셋 모두 `False`). 제목 표시줄 분기는 없었다 | 단추는 기호를 그리고, 마우스가 올라오거나 눌린 상태에서만 단추 바탕을 깐다(GTK 4 제목 표시줄 단추의 모양). 제목 표시줄·테두리는 headerbar 스타일의 바탕 | `gtk4themes.pas:618`, `gtk4themes.pas:637`, `gtk4procs.pas:1718` |
| I-01 툴바 드롭다운 화살표, 머리글 정렬 화살표, `DrawFrameControl(DFC_SCROLL)` 화살표 | `gtk_render_arrow` 가 그리는 것이 없었다 | 삼각형을 직접 그린다(색은 단추 스타일의 글자색, 비활성은 그 상태의 색) | `gtk4themes.pas:544`, `gtk4themes.pas:602`, `gtk4objects.pas:3045`, `gtk4procs.pas:1768` |
| I-04 `ThemeServices.DrawText`(DC 판) | 재정의가 없어 기본 클래스의 빈 구현이 불렸다 | DC 의 글꼴·색으로, 바탕을 칠하지 않고 그린다(qt5·gtk2 와 같이 상태에 따른 색은 주지 않는다) | `gtk4themes.pas:256` |
| I-05 요소 크기가 상수 | 체크 상자·라디오 14 는 테마의 상자(14 + 테두리 1씩 = 16)보다 작았다 | 표시 노드를 재어 얻는다. 그 밖의 크기(트리 글리프 16, 드롭다운 12)는 그대로 | `gtk4themes.pas:710`, `gtk4procs.pas:1541` |
| I-06 `GetStockImage` 없음 | — | **구현하지 않았다**(N-169) | — |
| (교차 검토) `DrawFrameControl` 의 누름 단추·스크롤 화살표가 공유 스타일 위젯에 상태를 남김 | 상태를 주고 되돌리지 않았다(원래 그랬다) | 같은 도우미로 그려 되돌린다. 스크롤은 종류를 먼저 확인 | `gtk4objects.pas:3013`, `gtk4objects.pas:3042` |

측정(`p12h`; 바뀐 픽셀 수와 그 범위의 폭×높이. gtk4 전 = 수정 전 소스로 같은 하네스를 돌린 `scratch/p12h/before_gtk4.txt`, gtk4 후 = `scratch/p12h/after_gtk4.txt`, qt5 = `scratch/p12h/qt5.txt`, gtk2 = `scratch/p12h/gtk2.txt`. 눈으로 본 것은 `scratch/p12h/sheet_before_gtk4.png`·`scratch/p12h/sheet_after_gtk4.png`·`scratch/p12h/sheet_qt5.png`):

| 요소 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| button checkbox checked | 0 | 268 (16×17) | 196 (14×14) | 961 (31×31) |
| checkbox unchecked | 0 | 268 (16×17) | 196 (14×14) | 961 (31×31) |
| checkbox mixed | 0 | 268 (16×17) | 196 (14×14) | 961 (31×31) |
| checkbox checked disabled | 0 | 252 (16×16) | 196 (14×14) | 961 (31×31) |
| button radio checked | 0 | 224 (16×17) | 164 (14×14) | 793 (31×31) |
| button groupbox | 1828 (56×33) | 164 (56×32) | 605 (55×11) | 1792 (56×32) |
| combo dropdown button | 0 | 1828 (56×33) | 1788 (56×32) | 44 (7×11) |
| edit text normal | 0 | 1772 (56×32) | 224 (56×32) | 0 |
| spin up | 0 | 1828 (56×33) | 80 (11×32) | 0 |
| progress bar | 0 | 1788 (56×32) | 1874 (57×33) | 0 |
| progress chunk | 0 | 1782 (56×32) | 1788 (56×32) | 0 |
| scrollbar arrow up | 0 | 1792 (56×32) | 461 (42×32) | 0 |
| scrollbar arrow right dis | 0 | 1792 (56×32) | 461 (42×32) | 0 |
| scrollbar thumb vert | 0 | 1120 (48×24) | 986 (29×34) | 0 |
| scrollbar thumb pressed | — | 1120 (48×24) | 986 (29×34) | 0 |
| scrollbar track vert | 0 | 1792 (56×32) | 0 | 0 |
| trackbar track | 0 | 1788 (56×32) | 270 (54×5) | 0 |
| trackbar thumb | 0 | 1466 (56×33) | 183 (15×13) | 0 |
| rebar gripper | 0 | 20 (2×18) | 24 (2×17) | 0 |
| rebar gripper vert | 0 | 20 (18×2) | 24 (17×2) | 0 |
| listview item selected | 0 | 1792 (56×32) | 1792 (56×32) | 0 |
| listview item hot | 0 | 1792 (56×32) | 0 | 0 |
| tab item selected | 0 | 224 (56×4) | 1594 (57×28) | 0 |
| window caption | 0 | 1792 (56×32) | 1620 (53×32) | 0 |
| window small caption inactive | 0 | 1792 (56×32) | 1776 (56×32) | 0 |
| window frame left | 0 | 1792 (56×32) | 284 (56×32) | 0 |
| window close button | 0 | 17 (9×8) | 1776 (56×32) | 0 |
| window small close button | 0 | 17 (9×8) | 73 (11×11) | 40 (8×8) |
| window small close hot | 0 | 1828 (56×33) | 73 (11×11) | 40 (8×8) |
| window min button | 0 | 8 (8×1) | 1724 (54×32) | 0 |
| window max button | 0 | 32 (9×9) | 1724 (54×32) | 0 |
| window restore button | 0 | 39 (9×9) | 1776 (56×32) | 0 |
| toolbar dropdown button | 0 | 30 (10×5) | 0 | 0 |
| toolbar split dropdown | 0 | 30 (10×5) | 20 (8×4) | 33 (9×5) |
| header sort arrow up | 0 | 20 (8×4) | 0 | 1792 (56×32) |
| header sort arrow down | 0 | 30 (10×5) | 0 | 1792 (56×32) |
| DrawFrameControl button check checked | 0 | 268 (16×17) | 196 (14×14) | 961 (31×31) |
| DrawFrameControl button radio checked | 0 | 224 (16×17) | 164 (14×14) | 793 (31×31) |
| DrawFrameControl scroll up/down/left/right | 바탕만(가운데 색 `CECECE`) | 바탕 + 화살표(가운데 색 `36342E`, 비활성 `959592`) | 화살표만 | 0 |
| toolbar split dropdown hot | 바탕만 | 바탕 + 화살표 | 화살표만 | 화살표만 |
| 체크 상자 크기(`GetDetailSizeForPPI`, 96) | 14×14 | 16×16 | 13×13 | 13×13 |
| `DrawText`(DC) "Wg" | 0 | 149 픽셀, 검정. DC 의 글자색(빨강)을 따름 | 154(검정), 빨강은 그려지지 않음 | 154, 빨강 |
| `GetStockImage` 10종 | 모두 `False` | 모두 `False` | 단추 16×16, 대화상자 48×48 | 단추 20×20, 대화상자 48×48 |

실제 컨트롤(`p12hc`, `scratch/p12h/ctl_before_gtk4.png` → `scratch/p12h/ctl_after_gtk4.png`, 참조 `scratch/p12h/ctl_qt5.png`·`scratch/p12h/ctl_gtk2.png`): 그리드 체크 열의 세 상태(빈 칸·체크·회색)가 보이고, 세로·가로 스플리터에 점 손잡이가 보인다. IDE(`scratch/smoke_p12h/ide.png`): P12-g 때의 화면(`scratch/smoke_p12g/ide.png`)과 2744 픽셀이 다르다. 다른 곳을 연결 영역으로 나눠 보면 주 툴바의 드롭다운 화살표 4개(10×5), 쿨바 손잡이 점 5개, 객체 검사기 위·아래 스플리터의 손잡이 점 5개씩, 객체 검사기 Boolean 속성 4줄의 체크 상자(16×17)와 그만큼 오른쪽으로 밀린 `(False)` 글자가 전부다.

회귀(최종 소스): `make bigide` rc=0 오류 0, IDE 기동(`tools/parity/idesmoke.sh`) 창 4개·오류 줄 1(전과 같음), 창 관리자 아래(`tools/parity/idewm.sh`) 두 번 모두 오류 줄 2(전과 같음). msgmatrix `p8-lv p8-tabs p8-tabs2 p8-tabs3 p8-caps p8-od p8-odl p8-odc probe probe2 probe3 p12c p12e input2 input3 mouse keys` 는 P12-f 기준 로그와 차이 0(2차 교차 검토 반영 뒤 전부, 3차 반영 뒤 `p8-od p8-odl p8-odc p8-lv p8-tabs probe probe3 p12c p12e mouse keys` 를 다시), `p8-lv2` 차이 0, `p8-g` 는 P12-g 최종 로그와 차이 0. valsuite(`scratch/val/p12h1`, 2차 반영 뒤) 성공 39·실패 1(`toolbarpage_repro` 빌드 실패, 전과 같음), 표준 오류 합계 1684 줄(= `p12g7`), 로그 차이는 타이밍 항목 2개뿐(`treeview_validation` 의 changes, `wsdialogs_validation` 의 escape-sent). mousematrix 관문 실패 0(`scratch/mm_gate_p12h.txt`), clipmatrix 차이 0. 3차 반영(체크 표시의 음수 여백 방어, 누름 단추의 상태 복원)과 미사용 변수 정리 뒤에는 `p12h` 로그가 직전과 같고 시트 그림이 픽셀 단위로 같음을 확인하고 bigide·IDE 기동·idewm 을 다시 돌렸다(valsuite·mousematrix·clipmatrix 는 다시 돌리지 않았다).

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-169 | `GetStockImage`(I-06)는 구현하지 않았다. GTK 4 에는 단추·대화상자용 스톡 그림이 없고, 돌려주지 않으면 LCL 이 자기 그림을 쓴다(`lcl/buttons.pp:667`, `lcl/dialogs.pp:1204` 를 읽음). 아이콘 테마에서 찾는 방법은 테마마다 모양(단색 기호)이 달라 넣지 않았다. LCL 그림이 실제로 뜨는지는 재지 않았다 | 구현하지 않음 |
| N-170 | 여전히 그려지지 않는 요소: 상태 표시줄 칸·크기 조절 손잡이, 스크롤바 손잡이 무늬·크기 상자, rebar 띠·바탕, 메뉴 항목, 도움말 단추, 보통 상태의 탭 항목(테마가 투명), `DrawFrameControl` 의 `DFC_CAPTION`·`DFCS_SCROLLCOMBOBOX`. `DFC_MENU` 는 전과 같이 단추 바탕만 그린다. rebar 띠·바탕은 `TSplitter`·`TCoolBar` 가 요청하지만(`lcl/include/customsplitter.inc:874`, `lcl/include/coolbar.inc:1243`) qt5·gtk2 도 그리지 않는다(측정 0). 그 밖의 것을 요청하는 곳은 `lcl`·`components/lazcontrols`·`components/anchordocking`·`components/ideintf`·`components/synedit`·`ide` 에서 찾지 못했다(요소 이름을 grep) | 한계 |
| N-171 | 손잡이 점·화살표·제목 표시줄 단추의 기호는 테마 그림이 아니라 직접 그린 도형이다(색만 테마에서). 테마가 달라져도 모양은 같다 | 한계 |
| N-172 | 초점 테두리는 그리지 않는다. `ETS_FOCUSED` 는 편집란 테두리를 바꾸지 못한다(테마는 `:focus-within` 을 쓰고 바인딩의 상태 집합에 그 값이 없다). 비활성(disabled) 제목 표시줄은 비활성(inactive)과 같게 그린다. `SCRBS_HOVER` 와 화살표의 hover 상태는 보통 상태로 그린다("포인터가 스크롤바의 다른 부분 위"라는 뜻으로 본 내 해석 — 문서로 확인하지 않음) | 한계 |
| N-173 | 세로 진행 막대는 가로 스타일 위젯으로 그린다(모서리 둥글림이 다를 수 있음). 스크롤바 손잡이는 테마의 투명 테두리(4 픽셀) 때문에 사각형이 8 픽셀 이하이면 보이지 않는다. 트랙바 트랙은 받은 사각형 전체를 채운다(qt5 는 가는 줄) | 한계 |
| N-174 | 스타일용 위젯은 끝날 때 놓이지 않는다: `ReleaseAllStyles` 는 레코드만 지운다(원래 그랬다; 불리는 곳은 위젯셋 소멸 한 곳, `gtk4object.inc:444`). 이 묶음으로 위젯이 9종 늘었다 | 한계(원래 그랬다) |
| N-175 | `DrawElement` 의 `ClipRect` 인자는 쓰이지 않는다(원래 그랬다). `lcl`·`components/lazcontrols` 에는 nil 이 아닌 값을 넘기는 호출이 없다(grep) | 한계(원래 그랬다) |
| N-176 | `DrawText` 에 `DT_SINGLELINE or DT_NOPREFIX or DT_NOCLIP` 을 같이 주면 `DT_VCENTER`·`DT_BOTTOM` 이 무시된다(y 7..19; qt5 는 15..27). gtk2 도 같은 결과(7..19)다. 이 묶음과 무관한 기존 동작(`gtk4winapi.inc:1705`) | 기록만 |
| N-177 | 체크 상자의 크기는 가로로만 재고 여백을 정수로 뺀다(정사각형이 아니거나 소수 여백을 쓰는 테마에서는 어긋날 수 있다 — 재현하지 않음) | 미확인 |
| N-178 | `DrawFrameControl(DFC_MENU)` 는 여전히 공유 스타일 위젯에 상태를 남긴다(이 묶음에서 건드리지 않음) | 한계(원래 그랬다) |
| N-179 | 그리드 머리글의 정렬 화살표(`thHeaderSortArrow*`)는 요소 단위로만 확인했다. `p12hc` 의 실제 그리드에서는 세 위젯셋 모두 화살표가 나타나지 않아(하네스가 정렬 상태를 만들지 못함) 실제 모습은 보지 못했다 | 미확인 — 사용자 실기 |

### P12-i — 트레이·대화상자 (구현·측정 완료, 2026-12-25)

대상은 I-07, I-11, I-09, I-10, I-14, I-16, I-17 이다. 하네스에 세 모드를 더했다 — `p12i`(파일·글꼴 대화상자를 열어 키·클릭으로 닫고 이벤트와 결과를 적는다; 세 위젯셋), `p12it`(트레이 아이콘의 DBus 메뉴를 `gdbus` 로 읽고, 열림을 알리고, 항목을 누른다; gtk4 만 — qt5 는 자체 구현, gtk2 는 XEmbed 라 같은 방법으로 잴 수 없다), `p12iw`(창 관리자 아래에서 힌트 창이 보이는지 화면에서 센다; 세 위젯셋). 고친 것은 I-07, I-11, I-14 의 일부, 그리고 측정 중에 찾은 글꼴 대화상자의 결함이다. I-09·I-10·I-17 은 측정해 보니 차이가 없어 고치지 않았고, I-16 은 구현하지 않았다.

측정으로 드러난 사실 두 가지. **gtk4 의 글꼴 대화상자는 `Font` 에 준 글꼴을 고르지 않은 채 목록의 첫 행(이 기계에서는 Noto Sans Brahmi)을 고른 상태로 열렸고, 그대로 "선택"을 누르면 그 글꼴이 돌아왔다**(9개 경우 모두). 그리고 **트레이 메뉴에서 이미 해제된 항목을 누르면 프로그램이 죽었다**(접근 위반).

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| I-07 해제된 메뉴 항목을 누르면 접근 위반 | DBus 메뉴는 LCL 메뉴의 사본이고 사본의 항목은 `TMenuItem` 의 주소만 갖는다 | 눌린 항목의 주소가 지금 보이는 트레이 아이콘의 팝업 메뉴 안에 있을 때만 `Click` 을 부른다 | `gtk4wstrayicon.pas:265`, `gtk4wstrayicon.pas:283` |
| I-07 메뉴를 바꿔도 반영되지 않음, `OnPopup` 없음 | 사본은 아이콘을 보일 때와 `InternalUpdate` 때만 만들었다 | 루트 항목의 `about-to-show`(호스트가 메뉴를 열기 직전에 보냄)에서 `TPopupMenu.PopUp` 이 하는 일(`DoPopup`, 액션 갱신)을 하고 사본을 다시 만든다. 메뉴의 내용을 문자열로 요약해 두고 달라졌을 때만 다시 만들어, 그대로인 메뉴는 항목 id 가 유지된다 | `gtk4wstrayicon.pas:297`, `gtk4wstrayicon.pas:659`, `gtk4wstrayicon.pas:692`, `gtk4wstrayicon.pas:708` |
| (측정 중) 사본을 만들 때마다 항목이 새어 나감 | `dbusmenu_menuitem_child_append` 와 `dbusmenu_server_set_root` 는 제 참조를 따로 잡는데(측정: 추가 뒤 참조 수 1 → 2) 만든 쪽의 참조를 놓지 않았다. 애니메이션 아이콘은 프레임마다 `InternalUpdate` 가 불려 그때마다 메뉴 전체가 새었다 | 붙인 뒤 만든 쪽 참조를 놓는다. 위의 "달라졌을 때만"으로 애니메이션 중의 재구성도 없어졌다 | `gtk4wstrayicon.pas:703`, `gtk4wstrayicon.pas:786` |
| I-11 파일·폴더 대화상자의 `OnShow` 가 오지 않음 | 위젯셋이 "`DoShow` 는 내가 부른다"고 알려 놓고(`cdecWSPerformsDoShow`) 네이티브 대화상자 경로에서는 부르지 않았다(위젯이 아니라 `realize` 가 없다) | `gtk_native_dialog_show` 바로 뒤에 부른다. 처리기가 대화상자를 닫거나 예외를 내는 경우를 처리한다 | `gtk4wsdialogs.pp:1268` |
| (교차 검토) 프로그램이 열린 파일 대화상자를 닫으면(`Close`) `Execute` 가 돌아오지 않음 | 핸들이 없어지면 대기 루프는 끝나지만 선택 값이 비어 있어 `TCommonDialog.DoExecute` 가 계속 기다린다. `OnShow` 가 생기기 전에도 타이머에서 닫으면 같았다 | 핸들이 없어졌고 선택이 없으면 취소로 둔다 | `gtk4wsdialogs.pp:1281`, `gtk4wsdialogs.pp:1319` |
| I-14 저장 대화상자가 `FileName` 의 경로를 무시 | 이름 부분만 넘겼다 | `FileName` 에 디렉터리가 있고 그 디렉터리가 있으면 거기서 연다(`InitialDir` 보다 먼저 — qt5·gtk2 와 같다). 폴더는 한 번만 지정한다(두 번 지정하면 Return 이 먹지 않는 경우가 측정됐다) | `gtk4widgets.pas:19153` |
| (측정 중) 글꼴 대화상자가 준 글꼴을 고르지 않음 — ① | GTK 는 서술이 어떤 face 의 서술과 **모든 필드에서** 같을 때만 그 행을 고른다(`gtk-4.6.9/gtk/gtkfontchooserwidget.c:1336`). 보통 굵기를 400 으로 넘겼는데 DejaVu Sans 의 보통 face 는 "Book"(380)이다 | 그 이름의 family 가 가진 face 가운데 굵기·기울임·폭이 가장 가까운 것의 서술을 넘긴다. 그런 family 가 없으면(없는 이름, `default`) Pango 가 대신 주는 글꼴의 family 에서 고른다(qt5 와 같은 결과) | `gtk4widgets.pas:19216`, `gtk4widgets.pas:19348` |
| (측정 중) 글꼴 대화상자가 준 글꼴을 고르지 않음 — ② | GTK 4.6 은 대화상자가 보인 뒤 목록을 프레임마다 몇 행씩 채우면서 그때마다 글꼴을 다시 찾는데, **고른 행이 없을 때만** 찾는다(`gtk-4.6.9/gtk/gtkfontchooserwidget.c:1093`). 그런데 목록은 첫 행이 생기자마자 스스로 그것을 고른다(`autoselect`) | 글꼴 목록의 선택 모델을 찾아 `autoselect` 를 끈다. 고른 행이 없는 동안은 0.2초마다(최대 50번) 다시 요청한다 | `gtk4widgets.pas:19275`, `gtk4widgets.pas:19380`, `gtk4widgets.pas:19390`, `gtk4widgets.pas:19445` |
| I-09 애니메이션 트레이 아이콘 | — | 고치지 않음: 측정에서 아이콘이 시간에 따라 바뀐다(`IconPixmap` 속성의 값이 2가지) | — |
| I-10 힌트 창의 소유 창이 언제나 메인 폼 | — | 고치지 않음: 재현되지 않았다(N-188) | — |
| I-16 `ofReadOnly`/`ofEnableSizing`/`ofViewDetail` | — | 구현하지 않음(N-186) | — |
| I-17 글꼴 대화상자의 `Font.Pitch` | — | 고치지 않음: 세 위젯셋 모두 고정폭 글꼴에도 `fpDefault` 를 돌려준다(측정) | — |

측정(`p12i`; gtk4 전 = 수정 전 소스에 최종 하네스, `scratch/p12i/before_gtk4.txt` · gtk4 후 = `scratch/p12i/after_gtk4.txt` · `scratch/p12i/qt5.txt` · `scratch/p12i/gtk2.txt`. 글꼴 대화상자는 gtk4 에서 "선택" 단추를 마우스로, qt5·gtk2 에서 Return 으로 닫았다):

| 경우 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| 열기·저장·폴더 대화상자를 열고 Esc — 온 이벤트 | close | show close | show close | show close |
| 저장, `InitialDir` 없음, `FileName=/usr/share/doc/p12i_none.txt` → 결과 | 현재 디렉터리의 `p12i_none.txt` | `/usr/share/doc/p12i_none.txt` | 같음 | 같음 |
| 저장, `InitialDir=/usr/share`, `FileName` 은 위와 같음 | `/usr/share/p12i_none.txt` | `/usr/share/doc/p12i_none.txt` | 같음 | 같음 |
| 저장, `InitialDir=/usr/share`, `FileName=p12i_none.txt` | `/usr/share/p12i_none.txt` | 같음 | 같음 | 같음 |
| 저장, `FileName=/nosuchdir_p12i/p12i_none.txt`(없는 디렉터리) | 현재 디렉터리 | 현재 디렉터리 | `/p12i_none.txt` | 확인되지 않음(`Execute` 거짓) |
| 글꼴 `DejaVu Sans Mono` → 그대로 확인했을 때의 `Font.Name` | Noto Sans Brahmi | DejaVu Sans Mono | 같음 | 같음 |
| 글꼴 `DejaVu Sans` | Noto Sans Brahmi | DejaVu Sans | 같음 | 같음 |
| 글꼴 `DejaVu Sans`, 굵게 | Noto Sans Brahmi, 굵지 않음 | DejaVu Sans, 굵게 | 같음 | 같음 |
| 글꼴 `Cantarell`, 굵게+기울임(기울임 face 가 없는 family) | Noto Sans Brahmi | Cantarell, 굵게+기울임 | 같음 | 같음 |
| 글꼴 `DejaVu Math TeX Gyre`, 굵게+기울임(보통 face 뿐) | Noto Sans Brahmi | 그 글꼴, 굵게+기울임 | 같음 | 같음 |
| 글꼴 `Sans` | Noto Sans Brahmi | Sans | DejaVu Sans | Sans |
| 글꼴 `Monospace`, 굵게 | Noto Sans Brahmi | Monospace, 굵게 | DejaVu Sans Mono, 굵게 | Monospace, 굵게 |
| 글꼴 `NoSuchFontXyz`(없는 이름) | Noto Sans Brahmi | DejaVu Sans | DejaVu Sans | Sans |
| 글꼴 `default` | Noto Sans Brahmi | DejaVu Sans | DejaVu Sans | Sans |
| 위 글꼴 경우들의 `Font.Pitch` | fpDefault | fpDefault | fpDefault | fpDefault |
| `OnShow` 처리기가 `Close` 를 부름 | (`OnShow` 가 오지 않음) | `Execute` 거짓, close 가 옴 | 접근 위반 | `Execute` 거짓, close 가 옴 |
| 열린 대화상자를 타이머에서 `Close` | 돌아오지 않음(시간 초과로 종료) | `Execute` 거짓, close 가 옴 | (앞 경우에서 중단) | `Execute` 거짓, close 가 옴 |
| `OnShow` 처리기가 예외를 냄 | — | 예외가 호출자에게, 핸들 정리됨, 다음 `Execute` 정상 | (재지 못함) | 예외 뒤 접근 위반으로 종료 |

트레이(`p12it`, `scratch/p12i/tray_before.txt` → `scratch/p12i/tray_after.txt`):

| 경우 | gtk4 전 | gtk4 후 |
|---|---|---|
| 캡션을 바꾸고 항목을 더한 뒤, 메뉴를 열지 않고 읽은 배치 | 그대로 | 그대로(의도: 열릴 때 맞춘다) |
| `AboutToShow(0)` 뒤의 배치 | 그대로(first second third sub inner) | changed second third sub inner added, second 는 비활성 |
| `AboutToShow(0)` 때 `OnPopup` | 오지 않음 | 옴 |
| 바뀌지 않은 메뉴를 다시 열었을 때 항목 id | 같음 | 같음(다시 만들지 않음) |
| 항목·하위 메뉴 항목을 누름(`Event … clicked`) | `OnClick` 옴 | 옴 |
| 배치를 읽은 뒤 해제한 항목을 누름 | **접근 위반** | 무시됨 |
| `OnPopup` 처리기가 아이콘을 숨김 | — | 문제 없음. 다시 보이면 메뉴가 새로 만들어짐 |
| 애니메이션(0.2초, 2장) 중 `IconPixmap` 의 종류 | 2 | 2 |

힌트 창(`p12iw`, gnome-shell 아래. `scratch/p12i/wm_all.png`, `scratch/p12i/wm_gtk4.txt`): 활성인 둘째 폼 위에 띄운 빨간 힌트(100×30)의 빨간 픽셀 — gtk4 2494, qt5 2419, gtk2 2470. 셋 다 보인다. 창 관리자 없이 본 `WM_TRANSIENT_FOR` 는 gtk4 = 메인 폼, qt5 = 그룹 리더 창, gtk2 = 없음으로 서로 다르지만 보이는 결과는 같다.

회귀(최종 소스): `make bigide` rc=0 오류 0, IDE 기동 창 4개·오류 줄 1(전과 같음), 창 관리자 아래 두 번 모두 오류 줄 2(전과 같음). msgmatrix `p8-od p8-odl p8-odc p8-lv p8-tabs p8-caps probe probe3 p12c p12e mouse keys input2` 와 `p8-filedlg`·`p8-tray` 는 기준 로그와 차이 0. `p8-colordlg` 는 기준 로그와 달랐는데(`FF112233` ↔ `00112233`) 이 묶음의 수정 전 소스에서도 `00112233` 이고 그것이 P8a 에서 고친 값(gtk2 와 같음)이다 — 기준 로그가 낡은 것이라 갱신했다(옛 것은 `scratch/p12f/ref/gtk4_p8-colordlg.log.stale`). valsuite(`scratch/val/p12i1`): 성공 39·실패 1(`toolbarpage_repro`, 전과 같음), 로그 차이 없음(`p12h1` 대비), 표준 오류 합계 1684 줄로 같음. mousematrix·clipmatrix 는 다시 돌리지 않았다(바뀐 곳이 트레이 유닛, 파일 대화상자의 생성·표시, 글꼴 대화상자의 초기화뿐). `p12i` 의 gtk4 표준 오류 23줄은 모두 GTK 자신의 경고다(저장을 확인할 때 "recently used" 5줄, 글꼴 대화상자를 열 때 `GtkEventControllerScroll.flags` 18줄).

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-180 | 트레이 메뉴의 사본은 호스트가 루트 메뉴를 연다고 알릴 때(`AboutToShow`)와 `InternalUpdate` 때만 맞춰진다. libdbusmenu 는 처리기가 끝나기 전에 "갱신 필요 없음"으로 답하므로 호스트가 옛 배치를 잠깐 보일 수 있고, 새 배치는 뒤이어 가는 갱신 신호로 전해진다. 비어 있다가 `OnPopup` 에서 채우는 메뉴는 호스트가 아예 열지 않을 수 있다. 실제 호스트(gnome-shell 확장, KDE)로는 재지 못했다 | 미확인 — 사용자 실기 |
| N-181 | 눌린 항목의 확인은 주소로 한다. 해제된 항목의 자리에 새 항목이 같은 주소로 만들어지고 메뉴가 다시 열리기 전이면, 옛 항목을 누른 것이 새 항목으로 간다. 숨겼다 곧바로 다시 보인 아이콘의 핸들 주소도 같다 | 한계 |
| N-182 | 트레이 메뉴 항목의 `OnClick`, 아이콘의 `OnClick`/`OnMouseDown` 처리기가 낸 예외는 라이브러리의 호출 스택을 지나간다(원래 그랬다; 새로 넣은 열림 경로만 `Application.HandleException` 으로 받는다). 액션의 `OnUpdate` 가 형제 항목을 해제하면 `InitiateActions` 가 범위를 벗어난다(LCL 의 팝업 메뉴도 같다) | 한계(원래 그랬다) |
| N-183 | `g_bus_get_sync` 로 얻은 연결의 참조를 놓지 않는다(아이콘을 보일 때마다 하나; 연결은 프로세스에 하나라 실제 누수는 참조 수뿐) | 한계(원래 그랬다) |
| N-184 | 글꼴 대화상자의 "선택" 단추는 처음 글꼴의 행이 로드될 때까지 꺼져 있다. 이 기계(face 1140개)에서 늦게 로드되는 글꼴은 6초를 넘겼다(DejaVu Math TeX Gyre; 6.0초에 누르면 6번 중 1~2번 실패, 10.5초에는 5번 모두 성공). 전에는 곧바로 켜져 있었지만 엉뚱한 글꼴이 골라져 있었다. 고른 행으로 목록이 스크롤되지는 않는다 | 한계 — 사용자 실기 |
| N-185 | 글꼴 목록의 선택 모델은 GTK 4.6 의 내부 구조(목록 보기 → 단일 선택 → 필터 모델)로 찾는다. 구조가 다른 GTK 에서는 찾지 못하고, 그때는 전과 같이 동작한다. 0.2초 재요청을 넣은 이유(필터도 나눠 처리되어 마지막 탐색이 행보다 먼저일 수 있다)는 **내 해석이고 확인하지 못했다** — 재요청 없이 5번 중 1번 실패를 본 것이 근거의 전부다. 재요청은 고른 행이 없을 때만 하므로, 처음 10초 안에 사용자가 검색어로 고른 행을 가리면 처음 글꼴이 다시 골라질 수 있다 | 미확인 |
| N-186 | I-16: `ofReadOnly`·`ofEnableSizing`·`ofViewDetail` 은 구현하지 않았다(`GtkFileChooserNative` 에 대응하는 것이 없다) | 구현하지 않음 |
| N-187 | I-14 의 나머지: `InitialDir` 가 비고 `FileName` 에 경로가 없으면 GTK 가 정한 곳에서 연다. 이 측정에서는 세 위젯셋 모두 현재 디렉터리였다(데스크톱에서는 GTK 가 최근 폴더를 쓸 수 있다 — 재지 못함). 없는 디렉터리를 준 경우는 셋이 서로 다르다(위 표) | 기록만 |
| N-188 | I-10: gnome-shell 아래에서 둘째 폼 위의 힌트가 세 위젯셋 모두 보여 고치지 않았다. 모달 폼 위의 힌트는 재지 않았다 | 재현 안 됨 |
| N-189 | `OnShow` 는 `gtk_native_dialog_show` 를 부른 직후에 온다. 포털을 쓰는 환경에서는 창이 그보다 늦게 나타날 수 있다 | 한계 |
| N-190 | `TSavePictureDialog` 는 `TSaveDialog` 의 자손이 아니어서(`lcl/extdlgs.pas:102`) 저장 동작인데도 "열기" 쪽의 `set_file` 경로를 탄다(원래 그랬다; 결과는 재지 않았다) | 미확인 |
| N-191 | 글꼴 대화상자가 돌려주는 `Font.Pitch`(I-17), 밑줄·취소선은 전과 같다 | 한계(세 위젯셋 같음) |
| N-192 | 참조 위젯셋에서 본 것(고칠 대상 아님): qt5 는 `OnShow` 에서 `Close` 하면 접근 위반, gtk2 는 `OnShow` 가 예외를 내면 그 뒤 접근 위반으로 끝난다 | 기록만 |

### P12-j — 응용·화면 정보 (구현·측정 완료, 2026-12-25)

하네스에 두 모드를 더했다 — `p12j`(폼·자식의 화면 사각형, 커서, 모니터·작업 영역, DPI, 캐럿 색, z 순서, 응용 활성 이벤트, 메뉴가 있는 폼의 높이; 창 관리자 없이(`run.sh`)와 gnome-shell 아래(`run_wm.sh`) 세 위젯셋), `p12jc`(컨트롤 종류 37개의 클라이언트 원점과 마우스 좌표). DPI 는 `Xft.dpi: 144`, 배율은 `GDK_SCALE=2` 로 따로 쟀다(`MMPRE` 로 실행 전 설정).

측정으로 드러난 사실: **gtk4 의 `GetWindowRect` 는 폼에 (0,0)을, 자식에 부모 안의 위치를 돌려주었다**(화면 좌표가 아니다). **단추·편집란·트랙바 같은 잎 컨트롤의 클라이언트 원점이 CSS 여백만큼 안쪽이어서**(단추 (17,5), 편집란 (9,3), 트랙바 (12,12)) `ClientToScreen` 과 마우스 좌표가 그만큼 어긋났다. **메뉴가 있는 폼은 설계 높이에서 메뉴 바 높이(24)를 잃었다**(640×440 폼의 실제 클라이언트 416). **배율 2 에서는 X11 의 장치 픽셀과 GTK 의 응용 픽셀이 섞여** 폼이 (200,150)에 놓이지 않고 커서 위치가 틀렸다. **창 관리자가 메뉴 폼을 옮기면 폼 높이가 24 커지는 경합**이 있었다(아래 4회차).

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| E-WA-10 / A-WIN-01 `GetWindowRect` | 위젯 할당 사각형을 그대로 돌려줬다 | 폼: X11 창 원점과 프레임 범위(`_NET_FRAME_EXTENTS`)로 프레임을 포함한 화면 사각형. 자식: 테두리 상자의 화면 원점과 크기. X11 이 아니면 전과 같다 | `gtk4winapi.inc:4257`, `gtk4widgets.pas:5777`, `gtk4widgets.pas:17896` |
| (측정 중) 잎 컨트롤의 클라이언트 원점 | GTK4 의 위젯 좌표는 내용 상자에서 시작한다(`gtk-4.6.9/gtk/gtkwidget.c:9977` 부근의 할당 설명). LCL 의 클라이언트 원점은 테두리 상자여야 한다 | `getClientOffset` 이 잎 컨트롤에 테두리 상자의 원점을 준다(탭 컨트롤 제외) | `gtk4widgets.pas:5634` |
| C-DD-09 / A-WIN-08 `GetCursorPos` | 포인터가 자기 창 밖이면 (-1,-1) | X11 `XQueryPointer` 로 화면 위치를 읽는다. `SetCursorPos` 는 배율을 곱한다 | `gtk4winapi.inc:2962`, `gtk4winapi.inc:5360`, `gtk4widgets.pas:17865` |
| A-WIN-17, E-WA-16 / A-WIN-16 / A-WIN-18 작업 영역·주 모니터 | 모니터 전체를 작업 영역으로, 모니터 0 을 주 모니터로 가정 | `gdk_x11_monitor_get_workarea`, `gdk_x11_display_get_primary_monitor` 를 실행 때 찾아 쓴다. `SM_C?MAXIMIZED`·`SPI_GETWORKAREA`·`MonitorFromPoint`·`GetMonitorInfo` 가 따른다 | `gtk4widgets.pas:17971`, `gtk4widgets.pas:17937`, `gtk4winapi.inc:3454`, `gtk4winapi.inc:4580`, `gtk4winapi.inc:4006` |
| E-WA-15 / A-WIN-19 DPI | 96 × 정수 배율 | `gtk-xft-dpi`/1024(없으면 96). 글꼴의 포인트→픽셀, Pango 컨텍스트 해상도, `GetDeviceCaps(LOGPIXELS*)`, `GetDpiForMonitor` 가 같은 값을 쓴다. 배율은 GTK 가 따로 곱하므로 DPI 에 넣지 않는다 | `gtk4procs.pas:392`, `gtk4objects.pas:829`, `gtk4objects.pas:850`, `gtk4winapi.inc:3237` |
| (측정 중) 배율 2 에서 X11 좌표 | X11 은 장치 픽셀, LCL 은 응용 픽셀. 바인딩의 `get_scale_factor` 는 1 을 돌려주는 빈 구현이었다 | `gdk_surface_get_scale_factor` 를 실행 때 찾아, X11 에서 읽은 값은 나누고 X11 에 주는 값(`XMoveWindow`)은 곱한다 | `gtk4widgets.pas:17397`, `gtk4widgets.pas:17409`, `gtk4widgets.pas:17773`, `gtk4widgets.pas:17836` |
| E-WA-22 응용 활성·비활성 | 포커스 위젯의 전환으로만 추정해, 포커스 받은 컨트롤이 없는 폼에서는 `OnDeactivate` 가 오지 않았다 | 최상위 창의 `is-active` 변화에서 150ms 뒤 "활성인 최상위 창이 하나라도 있는가"로 판정한다 | `gtk4widgets.pas:2690`, `gtk4widgets.pas:2710`, `gtk4widgets.pas:2729` |
| A-WIN-14 캐럿 | 항상 검정 | 컨트롤 바탕이 어두우면 흰색. 비트맵 인자는 여전히 무시(N-200) | `gtk4object.inc:67` |
| N-101 / N-113 메뉴 폼의 높이 | 창 높이에 메뉴 바를 더하는 계산은 있었지만(`SetBounds`), 그때 바는 비어 있어 높이가 0 이었다(항목은 idle 에서 만든다) | ① 바의 높이가 바뀌면 창 높이·높이 제약을 그만큼 옮긴다(`SyncNonClientOverhead`). ② 폼을 처음 보이기 직전에 밀린 메뉴 구성을 끝낸다 — 보인 직후의 크기 변경은 mutter 의 첫 배치와 겹쳐 사라졌다(측정). ③ 항목이 없는 바는 숨긴다. ④ 최대화·전체 화면 중에는 건드리지 않고 정상으로 돌아온 뒤 idle 에서 맞춘다 | `gtk4widgets.pas:18409`, `gtk4widgets.pas:17056`, `gtk4wsforms.pp:411`, `gtk4wsmenus.pp:935`, `gtk4wsmenus.pp:869`, `gtk4wscontrols.pp:308` |
| (4회차 측정) 창 관리자가 메뉴 폼을 옮기면 높이가 24 커짐 | `TWinControl.WMMove` 는 인터페이스가 알린 이동에서 높이를 `GetWindowSize` 로 읽는다(`lazarus/lcl/include/wincontrol.inc:6984`). gtk4 는 메뉴 바를 포함한 창 높이를 돌려줬다(qt5 는 클라이언트 크기: `lazarus/lcl/interfaces/qt5/qtwinapi.inc:4438`). 위 수정 전에는 창이 24 작았기에 드러나지 않았다 | 폼의 `GetWindowSize` 에서 메뉴 바 높이를 뺀다 | `gtk4winapi.inc:4367` |
| E-WA-02 `LM_MOVE` 가 조사로 감 | — | 고치지 않음: 1.5초 방치·최대 크기 제약·다시 그리기에서 `LM_MOVE` 0, 이동 1번에 1~2개(세 위젯셋 같음) | — |
| E-WA-18 / A-WIN-21 `GetLCLCapability` | — | 고치지 않음: gtk4 는 gtk2 와 `lcTextHint` 하나만 다르다(측정). qt5 와 다른 6개는 실제 능력의 차이다 | — |

측정(gnome-shell 아래 1600×1000, 상단 패널 32. gtk4 전 = 수정 전 소스에 최종 하네스 `scratch/p12j/before_wm_gtk4.txt` · gtk4 후 = `scratch/p12j/g_wm_1.txt` · `scratch/p12j/fwm_qt5_0.txt` · `scratch/p12j/fwm_gtk2_0.txt`):

| 경우 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| 폼 (200,150) 400×300 의 `GetWindowRect` | (0,0 400×300) | (200,187 400×337) | 같음 | 같음 |
| 패널 안 단추의 `GetWindowRect` 원점 / `ClientToScreen(0,0)` | (50,40) / (287,252) | (270,247) / (270,247) | 같음 | 같음 |
| 커서를 창 밖 (1100,850)에 — `GetCursorPos` | (-1,-1) | (1100,850) | 같음 | 같음 |
| `Screen.WorkAreaRect`, `SPI_GETWORKAREA` | (0,0 1600×1000) | (0,32 1600×968) | 같음 | 같음 |
| `SM_CYMAXIMIZED` | 1000 | 968 | 968 | 968 |
| 다른 프로그램이 활성(포커스 컨트롤 없는 폼) — deactivate / 돌아옴 activate | 0 / 0 | 1 / 1 | 1 / 1 | 1 / 1 |
| 메인 메뉴를 0.9초 열어 둠 — deactivate | 0 | 0 | 0 | 0 |
| 검정 바탕의 캐럿 색(5번 표본) | 모두 검정(보이지 않음) | 흰색으로 깜박임 | 흰색 | 검정(보이지 않음) |
| 메뉴 폼 640×440: 클라이언트 높이 / X 창 높이 | 440(실제 416) / 440 | 440 / 464 | 440 / 462 | 440 / 467 |
| 그 폼의 아래 정렬 패널(높이 20)이 화면에 보이는 행 | 없음(잘림) | 581~600(`scratch/p12j/menu_wm_crop.png`; 하네스가 재는 열은 다른 창에 가려 비어 나온다) | 579~598 | 584~603 |
| 메뉴를 뗌 → 창 높이 | 440 | 440 | 462(클라이언트 462) | 440 |
| 메뉴 항목의 처리기에서 메뉴를 뗌 | 440 | 440, 문제 없음 | 462 | 440 |
| 최대화 중 메뉴를 떼고 복원 | 440 | 창 464, 클라이언트 464 | 462 / 462 | 467 / 467 |
| 최대화 중 메뉴를 붙이고 복원 | 440 | 창 464, 클라이언트 440 | 462 / 440 | 467 / 440 |
| 높이 최소=최대=200 인 폼에 메뉴를 붙임 → 창 높이 | 200(클라이언트 176) | 224(클라이언트 200) | 200 | 227 |
| 창 관리자가 폼을 옮긴 뒤 `GetWindowRect` | (0,0 450×300) | (320,257 450×337) | (320,220 450×337) ⚠ | (320,257 450×337) |
| 보통 폼을 최대화했을 때 `ClientWidth×ClientHeight` | 400×300 | 400×300(N-193) | 1600×931 | 1600×931 |
| `SetWindowPos` z 순서, `BringToFront`/`SendToBack` 뒤의 창 순서 | 바뀌지 않음 | 바뀌지 않음 | `HWND_TOP` 만 바뀜 | 바뀌지 않음 |

DPI·배율(창 관리자 없음. `scratch/p12j/before_dpi144_gtk4.txt` → `scratch/p12j/r1_dpi144_gtk4.txt`, 참조 `scratch/p12j/b0dpi_qt5.txt`·`scratch/p12j/b0dpi_gtk2.txt`; `scratch/p12j/before_scale2_gtk4.txt` → `scratch/p12j/r2_scale2_gtk4.txt`):

| 경우 | gtk4 전 | gtk4 후 | 참조 |
|---|---|---|---|
| `Xft.dpi: 144` — `LOGPIXELSY`, `Font.PixelsPerInch` | 96 | 144 | 144 (qt5·gtk2) |
| 같은 조건 — 기본 글꼴의 `TextHeight` / 10pt 의 `Font.Height` | 17 / -13 | 24 / -20 | 24 / -20 |
| DPI 설정 없음 — `LOGPIXELSY` | 96 | 96 | 100(qt5·gtk2 는 화면 크기에서 계산) |
| 배율 2 — `LOGPIXELSY` | 192 | 96(글자 크기는 GTK 가 2배로 그린다) | — |
| 배율 2 — 폼 `Left=200` 의 X 창 x | 200 | 400 | — |
| 배율 2 — 장치 (300,250)의 커서 → `GetCursorPos` | (250,200) | (150,125) | — |
| 배율 2 — `SetCursorPos(123,77)` → X 포인터 / 다시 읽은 값 | (123,77) / (86,64) | (246,154) / (123,77) | — |
| 배율 2 — 창 관리자 없이 밖에서 X (320,220)으로 옮김 → `Left,Top` | 320,220 | 160,110 | — |

컨트롤 종류별 원점(`p12jc`, `scratch/p12j/before_c_gtk4.txt` → `scratch/p12j/final_c_gtk4.txt`; "원점 차이"는 `ClientToScreen(0,0)` − 위젯의 화면 원점): 수정 전 15종이 0 이 아니었고 그 가운데 단추·비트맵 단추·토글 (17,5), 편집란 (9,3), 트랙바 (12,12), 스핀 (1,1), 달력 (1,1)이 0 이 됐다. 남은 것은 테두리·제목이 있는 컨트롤(메모·리스트 (1,1), 그룹 상자 (1,25), 탭 (1,38), 라디오·체크 그룹 (1,1))로 qt5·gtk2 에도 같은 종류의 차이가 있고, `TStaticText` (4,4)는 gtk4 에만 있다(N-197). mousematrix 의 단추·트랙바·스핀·메뉴 폼 좌표가 qt5 와 같아졌다.

회귀(최종 소스 — 4회차 수정 뒤 전부 다시 돌렸다): `make bigide` rc=0 오류 0. IDE 기동 창 4개·오류 줄 1, 화면이 P12-i 때와 픽셀 단위로 같다(`compare -metric AE` 0). 창 관리자 아래 두 번 모두 오류 줄 2(전과 같음)이고, **객체 검사기·소스 편집기가 32 아래에서 열린다**(작업 영역을 알게 되어서다. 전에는 편집기의 제목줄이 메인 바에 가려 있었다 — `scratch/p12j/idewm_ij.png`). msgmatrix 36개 모드: 수정 전 기준(`scratch/p12j/ref_pre/`) 대비 32개 차이 0, `probe`(창 사각형)·`p12a`(자식의 화면 좌표)·`p12b`(메뉴 폼의 클라이언트 높이 176→200, 메뉴 폼에서 Alt+E 가 항목을 누름)·`input`(콤보·편집란의 위치)은 의도한 변화; 4회차 수정 전후(`scratch/p12j/post/` ↔ `scratch/p12j/post2/`)는 34개 차이 0, 나머지 둘(`p12a`, `input`)은 스크롤 위치 표본 줄뿐이다(실행마다 다르다). mousematrix 19개 중 18개 ok(`treeview_gdb` 는 전에도 1), `analyze.py --gate` 실패 0. clipmatrix 는 4회차 전 소스에서 차이 0(4회차 수정은 클립보드와 닿지 않아 다시 돌리지 않았다). valsuite(`scratch/val/p12j2`): 성공 39·실패 1(`toolbarpage_repro`, 전과 같음), 표준 오류 합계 1684 줄로 같음. 로그 차이는 `wscontrols_validation` 의 메뉴 폼 줄(클라이언트 196→220, 의도)과 실행마다 달라지는 줄들(`page_status` 탭 사각형, `pairsplitter` 쪽 크기, `toolbar` 그리기 횟수, `treeview`, `progressbar`, `listview` item80, `wsdialogs`) — 앞의 둘은 같은 빌드를 3번 돌려 값이 오가는 것을 확인했다(`scratch/val/one_p12j/`).

이번 관문 중의 환경 문제(소스와 무관): 다른 작업으로 기계 부하가 높아(로드 평균 50~60) gnome-shell 이 그려지기 전에 Escape 가 가서 개요 화면이 남았고, IDE 의 "Start IDE" 클릭이 먹지 않았다. `tools/parity/idewm.sh` 와 `run_wm.sh` 가 Escape 를 두 번 보내고, 대화상자가 남아 있으면 다시 누르게 했다.

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-193 | 최대화한 폼의 `ClientWidth/Height` 가 최대화 전 값이다(gtk4 400×300, qt5·gtk2 1600×931; `WindowState := wsMaximized` 로 최대화). 수정 전에도 같다. 클라이언트 크기를 창의 기본 크기에서 읽기 때문이다(`gtk4widgets.pas:18522`) | 한계(원래 그랬다) — 별도 과제 |
| N-194 | 사용자·창 관리자가 최대화/복원했을 때의 `LM_SIZE`(`gtk4widgets.pas:17116`)는 할당 높이를 그대로 보낸다 — 메뉴 폼이면 바 높이가 포함된다. 코드로만 확인했고 재지 않았다(하네스는 `WindowState` 로 바꾸므로 이 경로를 타지 않는다: 추적 출력 0회) | 미확인 |
| N-195 | `GetWindowSize` 는 최소 크기 요청으로 올리는 보정이 없어, 기본 크기가 최소보다 작은 동안 `getClientRect` 와 다른 값을 준다. 부모가 있는 폼(위젯이 `GtkWindow` 가 아님)에서는 `gtk_window_get_default_size` 가 값을 쓰지 않고 돌아와(`gtk-4.6.9/gtk/gtkwindow.c:3698`) 초기화되지 않은 값을 읽는다. 둘 다 원래 그랬다 | 한계(원래 그랬다) |
| N-196 | gtk4 의 단추는 100×30 자리 안에 96×26 으로 그려지고(`GetWindowRect` 크기도 96×26), 가장자리 2px 의 클릭은 부모로 간다. 단추 위의 클릭이 `OnMouseDown` 으로 오지 않는 것도 전과 같다(qt5·gtk2 는 온다) | 기록만(원래 그랬다). 누름 미전달은 C-DD-08 — P12-k 에서 사용자 결정 뒤 고쳤다(§5) |
| N-197 | `TStaticText` 의 클라이언트 원점이 (4,4) 안쪽, `TEdit` 의 마우스 Y 가 참조보다 1 크다 | 한계 |
| N-198 | 다중 모니터는 재지 못했다: Xvfb 의 `xrandr --setmonitor` 가상 모니터를 GDK4 가 세지 않는다(gtk4 1개, gtk2 2개). 주 모니터 번호, 모니터별 작업 영역(GDK 는 주 모니터에만 `_NET_WORKAREA` 를 쓴다: `gtk-4.6.9/gdk/x11/gdkmonitor-x11.c:76`), 가장 가까운 모니터 판정, 가상 화면 크기는 코드로만 맞췄다 | 미확인 — 사용자 실기 |
| N-199 | 배율은 정수 2(`GDK_SCALE=2`)만 쟀다. 모니터마다 배율이 다른 경우, Wayland(X11 도우미가 없으므로 `GetCursorPos` 창 밖·`GetWindowRect` 의 화면 위치·작업 영역은 전과 같다)는 재지 못했다 | 미확인 — 사용자 실기 |
| N-200 | 실행 중에 DPI·테마가 바뀌어도 이미 만든 글꼴·컨텍스트는 따라가지 않는다(E-WA-13). 캐럿은 색만 고쳤고 `CreateCaret` 의 비트맵은 무시한다 | 한계 |
| N-201 | 응용 활성 판정은 GTK 최상위 창만 본다: 네이티브·포털 대화상자(파일 선택)가 떠 있는 동안은 비활성으로 판정될 수 있다. 포커스 전환 타이머로 하던 옛 판정도 그대로 남아 있다 | 한계 — 사용자 실기 |
| N-202 | 메뉴가 생기거나 없어지면 **창 높이가 바뀐다**(전에는 클라이언트가 줄었다). 높이 최소=최대인 폼도 바만큼 커진다(gtk2 와 같고 qt5 와 다르다). 최대화 중 메뉴를 떼고 복원하면 창은 그대로고 클라이언트가 커진다(qt5·gtk2 도 같다). 폼을 처음 보일 때 밀린 메뉴 구성을 전부(다른 폼의 것도) 그 자리에서 끝내므로, 그 안에서 폼을 해제하는 처리기가 있으면 핸들을 다시 확인하고 빠진다 | 동작 변화 — 사용자 실기 |
| N-203 | 하지 않은 것: E-WA-12(세션 종료 통지), E-WA-13(테마·글꼴 변경 통지), E-WA-14(`GetSysColor` 고정 표), E-WA-19(`HideAllHints`), E-WA-21 / A-WIN-02(`SetWindowPos` z 순서 — 측정에서 gtk2 도 바꾸지 않고 qt5 는 `HWND_TOP` 만 바꾼다; mutter 가 다른 창을 앞으로 올리는 요청을 막기 때문이라는 것은 내 해석이고 확인하지 않았다), A-WIN-20 / I-20(`SM_CYMENU` 24 고정 — 이 테마의 실제 바 높이도 24), E-IN-13(터치) | 구현하지 않음 |
| N-204 | 창이 보이기 전에는 프레임 높이를 몰라 `poScreenCenter`·`poMainFormCenter` 가 세로로 18~19 아래다(N-87 의 나머지) | 한계 |

### P12-k — 남은 표준 컨트롤 (구현·측정 완료, 2026-12-25)

하네스에 `p12k` 모드를 더했다(굵게 해제, 콤보 `Style` 전환, 목록의 `ExtendedSelect`, 키보드·마우스 컨텍스트 메뉴, 단추 종류 6개(`TPanel` 대조군, `TButton`, `TBitBtn`, `TToggleBox`, `TCheckBox`, `TRadioButton`)에 왼쪽·오른쪽·가운데·두 번·Ctrl 클릭, 누른 채 나갔다 돌아오기, Space·Return, `PopupMenu`, 비활성 상태, 처리기 안에서 상태 쓰기, 라디오 묶음, `OnMouseUp` 에서 연 모달 폼). N-167 은 `p8-g` 모드에 격리 구획(`P12K n167 …`)을 더해 쟀다.

측정으로 드러난 사실: **N-167 은 실제 결함이었다** — 탭 페이지 위젯에 처음 크기가 최소 크기 요청으로 박혀 있어, 탭 컨트롤을 그보다 줄이면 GtkStack 이 넘치는 페이지를 가운데에 놓았다(`gtk-4.6.9/gtk/gtkstack.c:2533`). 내용이 (처음 폭 − 지금 폭)/2 만큼 왼쪽으로 밀려 잘렸다. 같은 원인으로, 줄이지 않아도 **페이지는 언제나 1픽셀씩 밀려 있었다**: 탭 컨트롤의 테두리(1픽셀, `.frame` 클래스: `gtk-4.6.9/gtk/gtknotebook.c:1553`)를 클라이언트 크기에서 빼지 않아 LCL 이 아는 페이지가 실제보다 2픽셀 넓고 높았다.

**계획에서 벗어났던 것(되돌림)**: 측정에서 gtk4 의 단추·체크 상자·라디오·토글이 마우스 누름과 뗌을 LCL 에 주지 않는 것(`OnMouseDown`/`OnMouseUp` 없음, 우클릭 메뉴 안 열림)이 보였고, 나는 이것을 새 발견으로 보고 고쳤다. 그러나 이것은 등록부의 C-DD-08(`TODO.md` I-P)이고, 이 계획의 "비수정 사유"에 **사용자 결정 대기 — 착수하지 않는다**고 적어 둔 항목이다. 문서 정리 중에 알아채고 그 부분만 소스에서 뺐다. 구현은 `scratch/patches/p12k_button_mouse_optional.diff`(262줄, 지금 소스에 그대로 적용된다)로, 적용한 소스는 `scratch/p12k_full/` 에 남겼다. 아래의 "선택 패치" 절이 그 측정이다. 뺀 상태의 단추 동작은 수정 전과 같았다(`p12k` 의 단추 줄 119개가 수정 전 로그와 같음). **그 뒤 2026-12-25 사용자가 이 패치를 넣기로 결정해 소스에 적용했다** — 아래 "단추 종류의 마우스 누름·뗌" 절.

소스에 넣은 것:

| 항목 | 원인 | 고친 방법 | 위치 |
|---|---|---|---|
| N-28 키보드 컨텍스트 메뉴(Menu 키, Shift+F10)가 폼까지 가지 않음 | 폼의 컨테이너 키 컨트롤러는 자식이 포커스를 가지면 키를 무시한다 | 자식이 처리하지 않은 메뉴 키를 폼에 한 번 넘긴다(설계 모드 제외). 메뉴 키 판정과 전달을 한 곳으로 모았다 | `gtk4widgets.pas:2521`, `gtk4widgets.pas:2557`, `gtk4widgets.pas:5071` |
| W-18 기본 글꼴에서 굵게 해제가 반영되지 않음 | ① 글꼴 이름이 기본이면 Pango 컨텍스트의 글꼴 설명 **그 객체**를 고쳐 다시 넣었다 — GTK 는 바뀐 것이 없다고 본다. ② 굵기를 "굵게"로만 쓰고 되돌리는 쓰기가 없었다 | ① 사본을 고친다. ② 굵지 않으면 보통 굵기를 쓴다 | `gtk4widgets.pas:6160`, `gtk4widgets.pas:6186` |
| N-167 탭 컨트롤을 줄이면 페이지가 밀려 잘림 | 위젯 초기화가 모든 위젯에 LCL 크기를 최소 크기 요청으로 넣는데, 페이지는 그 뒤로 갱신되지 않는다(`TGtk4WSCustomPage.SetBounds` 는 빈 본문: `gtk4wscomctrls.pp:2221`) | ① 페이지에는 크기 요청을 넣지 않는다. ② 페이지 안의 GtkFixed 는 최소 크기를 0 으로 알린다(자연 크기는 그대로) — 페이지 밖으로 나가는 자식이 있어도 밀리지 않는다 | `gtk4widgets.pas:5532`, `gtk4widgets.pas:3530`, `gtk4widgets.pas:9156` |
| (측정 중) 페이지가 실제보다 2픽셀 넓고 높음 | 탭 컨트롤의 클라이언트 크기를 "전체 − 탭 띠"로 계산했다. GTK 는 탭 컨트롤의 테두리 안쪽(500×150 중 498×148)만 탭 띠와 페이지에 준다 | CSS 노드의 테두리·안쪽 여백을 먼저 뺀다 | `gtk4widgets.pas:9582` |
| W-21 콤보 `Style` 전환 | — | 고치지 않음: 전환 6가지에서 gtk4 = gtk2. qt5 와는 두 줄이 다르다(목록형에서 편집형으로 돌아오면 qt5 는 전에 썼던 글자, gtk4·gtk2 는 고른 항목) | — |
| W-24 `ExtendedSelect := False` | — | 고치지 않음: gtk4 = gtk2(클릭이 선택을 바꿔 치운다). qt5 만 클릭마다 켜고 끈다 | — |

측정(Xvfb, 창 관리자 없음. gtk4 전 = 수정 전 소스에 최종 하네스 `scratch/p12k/before_p12k.txt` · gtk4 후 = `scratch/p12k/final_p12k.txt` · `scratch/p12k/final_p12k_qt5.txt` · `scratch/p12k/final_p12k_gtk2.txt`):

| 경우 | gtk4 전 | gtk4 후 | qt5 | gtk2 |
|---|---|---|---|---|
| 단추에 포커스, Menu 키 — `OnContextPopup` 이 온 곳(단추·패널·폼에 처리기) | 단추, 패널 | 단추, 패널, 폼 | 단추, 패널, 폼, 폼 | 단추, 패널, 폼 |
| 같은 상태에서 Shift+F10 | 단추, 패널 | 단추, 패널, 폼 | 없음 | 단추, 패널, 폼 |
| 목록 상자에 포커스, Menu 키 | 없음 | 폼 | 폼, 폼 | 폼 |
| 편집란에 포커스, Menu 키 | 없음 | 없음 | 없음 | 없음 |
| `TButton` 굵게 → 해제(글꼴 이름 기본), 글자 픽셀 수 | 217 → 374 → 374 | 217 → 374 → 217 | 638 → 857 → 638 | 674 → 861 → 674 |
| `TEdit` / `TCheckBox` / `TStaticText` 같은 경우 | 338 / 329 / 337 에 머묾 | 200 / 189 / 189 로 돌아옴 | 돌아옴 | 돌아옴 |
| `TButton` Space 키 | `KU32` 뿐(클릭 없음) | 같음(N-205) | `KD32 KU32 CLICK` | qt5 와 같음 |
| `TCheckBox` Return 키 | `KD13 KU13` | 같음 | 같음 | `KD13 KU13 CHANGE CLICK` |
| 비활성 단추에 왼쪽 클릭 | 폼에 `D U` | 같음(N-207) | 없음 | 없음 |

탭 페이지(`p8-g`; 수정 전 `scratch/p12k/before_p8-g.txt`, 후 `scratch/p12k/n167_final_gtk4.txt`, 참조 `scratch/p12k/n167_final_qt5.txt`·`scratch/p12k/n167_final_gtk2.txt`. 숫자는 탭 컨트롤 왼쪽 끝에서 잰 화면 열):

| 경우 | gtk4 전 | gtk4 후 | qt5·gtk2 |
|---|---|---|---|
| 500 폭 탭 컨트롤의 페이지를 채운 패널: 500 → 400 → 300 → 450 | 1..498, 1..349, 1..199, 1..424 | 1..498, 1..398, 1..298, 1..448 | 2..497, 2..397, 2..297, 2..447 |
| 정렬하지 않은 200 폭 패널, 500 → 400 | 1..149 | 1..200 | 2..201 |
| 페이지의 100 에서 시작하는 350 폭 패널, 탭 컨트롤 500 / 400 / 300 | 100..449 / 50..398 / 1..298 | 101..450 / 101..398 / 101..298 | 102..451 / 102..397 / 102..297 |
| 페이지 클라이언트 크기(500×150 탭 컨트롤) | 500×113 | 498×111 | 496×119 |
| 채운 패널의 오른쪽 끝 4픽셀 띠가 보이는 폭 | 3 | 4 | 4 |
| 아래 정렬 20 높이 패널이 보이는 행 수 | 18 | 20 | — |

회귀(단추 부분을 뺀 소스 — 뺀 뒤 전부 다시 돌렸다; 단추 패치를 넣은 뒤의 회귀는 아래 절): `make bigide` rc=0 오류 0. IDE 기동 창 4개·오류 줄 1(전과 같음). 창 관리자 아래 두 번 모두 오류 줄 2(전과 같음), 창 위치 같음. **메인 바의 높이가 88 → 90** 이 됐다(컴포넌트 팔레트의 탭 컨트롤이 테두리 2픽셀을 셈에 넣는다). IDE 화면은 P12-j 때와 50858 픽셀 다르다 — 확대해 보니 팔레트·객체 검사기·편집기의 페이지 내용이 1픽셀 오른쪽·아래로 옮겨졌고(전에는 1픽셀 밀려 있었다) 객체 검사기 격자의 오른쪽 끝이 다 보인다. msgmatrix 36개 모드: P12-j 기준(`scratch/p12j/post2/`) 대비 33개 차이 0, `keys` 1줄(Menu 키 뒤 폼의 `ContextPopup` — 의도), `p12a`·`input` 은 전부터 실행마다 다른 스크롤 상자 줄뿐, 종료 코드 모두 0. `p8-g` 는 탭 크기 줄만 바뀌었다(500×113 → 498×111, 탭 사각형 줄은 그대로). `p12j` 차이 0, `p12jc` 1줄(`TPageControl` 클라이언트 150×23 → 148×21; 원점 차이 (1,38) 그대로 — 이제 1+148+1=150 으로 맞는다). mousematrix 19개 중 18개 정상(`treeview_gdb` 는 전부터 1), 관문 실패 0, 바뀐 줄은 `tab2` 행의 페이지 좌표 (299,180) → (298,179) 와 전부터 실행마다 다른 스크롤 줄. clipmatrix 차이 0(N-167 수정 전의 소스로 돌렸다 — 그 뒤 클립보드 경로는 바꾸지 않았다). 검증 예제 40개(39개 실행, `toolbarpage_repro` 는 전부터 빌드 실패): 종료 코드·stderr 줄 수(1684)는 P12-j 와 같다. 로그는 `page_status_validation` 10줄(탭 컨트롤의 클라이언트 420×233 → 418×231 — 탭 페이지 수정의 결과)과 `toolbar_validation` 6줄(그리기 횟수, 실행마다 다른 값)이 다르다(처음에 "모두 같다"고 적은 것은 틀렸다 — 2026-12-26 다시 비교). `p12jc` 의 stderr 한 줄(`GtkGizmo highlight` 할당 경고)은 수정 전 소스에서도 같다.

#### 단추 종류의 마우스 누름·뗌 (C-DD-08 — 2026-12-25 사용자 결정으로 소스에 적용)

`scratch/patches/p12k_button_mouse_optional.diff` 를 그대로 적용했다(적용 뒤의 `gtk4widgets.pas`·`gtk4wsstdctrls.pp` 는 `scratch/p12k_full/` 의 파일과 `cmp` 로 같다 — 아래의 `scratch/p12k_full/` 줄 번호는 적용 직후 소스의 줄 번호다(그 뒤 G2 수정으로 `gtk4widgets.pas` 의 줄이 더 밀렸다)). 하는 일: 캡처 단계에서 실행 중의 `TButtonControl` 누름·뗌을 버리던 것을 다른 컨트롤처럼 지연 큐로 보낸다(`scratch/p12k_full/gtk4widgets.pas:2126`); 이 컨트롤들에 `LM_CLICKED` 는 보내지 않고(`scratch/p12k_full/gtk4widgets.pas:5027`) `TGtk4Button` 이 더하던 `csClickEvents` 를 뺀다(`scratch/p12k_full/gtk4widgets.pas:16634`) — 클릭은 GTK 의 `clicked`/`toggled` 가 한다; 그 신호의 처리기가 **그 컨트롤의 누름·뗌이 큐에 남아 있을 때만** 큐를 먼저 비워 `Click` 이 `OnMouseUp` 뒤에 오게 한다(`scratch/p12k_full/gtk4widgets.pas:1783`, `scratch/p12k_full/gtk4widgets.pas:1791`, `scratch/p12k_full/gtk4widgets.pas:16527`); 비우는 동안 체크 상자·토글의 `RetrieveState` 는 옛 값을 답하고, 처리기가 상태를 쓰면 밀린 토글을 쓴 값 위에 다시 적용한다(`scratch/p12k_full/gtk4widgets.pas:1382`, `scratch/p12k_full/gtk4widgets.pas:16669`, `scratch/p12k_full/gtk4wsstdctrls.pp:509`, `scratch/p12k_full/gtk4wsstdctrls.pp:1845`, `scratch/p12k_full/gtk4wsstdctrls.pp:1866`).

적용했을 때의 측정(`scratch/p12k/full_p12k.txt`; D/U = `OnMouseDown`/`OnMouseUp`, CTX = `OnContextPopup`):

| 경우 | gtk4 적용 전 | gtk4 지금(적용 뒤) | qt5 | gtk2 |
|---|---|---|---|---|
| `TButton` 왼쪽 클릭 | `ENTER CLICK` | `ENTER D U CLICK` | 같음 | 같음 |
| `TButton` 우클릭(단추·폼에 처리기) | 없음 | `D U CTX:단추 CTX:폼` | `D CTX:단추 CTX:폼 CTX:폼 U` | `D CTX:단추 CTX:폼 U` |
| `TButton` 우클릭, `PopupMenu` 있음 | 없음(메뉴 안 열림) | `D U CTX POPUP` | `D CTX POPUP` | `D CTX POPUP` |
| 다른 곳에 포커스, 단추에 우클릭·가운데 클릭 | 포커스 안 옴 | 포커스 옴 | 옴 | 옴 |
| `TButton` 두 번 클릭 | `CLICK CLICK` | `D U CLICK D U CLICK` | 같음 | 같음 |
| `TButton` 누른 채 나가서 뗌 | 없음 | `D U`(클릭 없음) | 같음 | 같음 |
| `TCheckBox` 왼쪽 클릭 — 처리기가 읽은 `Checked` | `CHANGE CLICK` | `D{0} U{0} CHANGE CLICK` | 같음 | 같음 |
| 체크 상자의 `OnMouseUp` 이 `Checked := False` 를 씀, 체크된 상태에서 클릭 | `CHANGE CLICK` → 꺼짐(처리기가 불리지 않는다) | `CHANGE CLICK CHANGE CLICK` → 켜짐 | 같음 | 같음 |
| 라디오 묶음(0번 선택)에서 1번 클릭 | `CHANGE:0 CHANGE:1 CLICK` | `CHANGE:0 D U CHANGE:1 CLICK` | `D U CHANGE:0 CHANGE:1 CLICK` | qt5 와 같음 |
| `OnMouseUp` 에서 연 모달 폼의 단추를 두 번 누름 | `OPEN CLICK CLICK CLOSED` | `OPEN D U CLICK D U CLICK CLOSED` | 같음 | 같음 |

패치를 적용한 소스로도 같은 관문을 돌렸다(단추 부분을 빼기 전): msgmatrix 36개 모드 종료 코드 0·위와 같은 차이, mousematrix 관문 실패 0(단추의 `client` 행이 `D=0 U=0` 에서 `D=1(300,200) U=1(300,200)`), 검증 예제 로그 차이 없음, `make bigide` 오류 0, IDE 기동·창 관리자 아래 두 번 정상, keymatrix 의 단추·체크 상자·라디오·목록 상자 차이 0. 패치에만 있는 한계는 N-209, N-212 다.

**적용 뒤의 회귀(2026-12-25, 기준 = 단추 부분을 뺀 소스의 결과)**: `make lcl`·`make bigide` 오류 0. `p12k` 는 위 표의 측정(`scratch/p12k/full_p12k.txt`)과 차이 0. msgmatrix 36개 모드 종료 코드 0, 34개 차이 0, `input` 17줄·`p12a` 18줄은 전부터 실행마다 다른 스크롤 상자 줄, stderr 줄 수 같음. `p12j` 는 단추 클릭 2줄(단추가 누름을 받는다 — 의도)과 캐럿 깜박임 표본 3줄(같은 소스로 두 번 돌려도 서로 다르다), `p12jc` 는 `TButton`·`TBitBtn`·`TToggleBox` 3줄(누름·뗌이 온다 — 의도), `p8-g` 차이 0. mousematrix 관문 실패 0, 바뀐 줄은 단추의 `client` 행 하나(`D=0 U=0` → `D=1(300,200) U=1(300,200)`, 경고 표시가 사라짐). keymatrix 단추·체크 상자·라디오·목록 상자: 프로세스 번호가 든 GLib 경고 줄 말고 차이 0. clipmatrix 차이 0. IDE 기동 창 4개·오류 줄 1·로그 84줄(같음), 화면은 단추 부분을 뺀 소스의 화면과 **픽셀 차이 0**; 창 관리자 아래 두 번 모두 오류 줄 2, 창 위치·크기 같음. 검증 예제 39개 종료 코드 0·stderr 1684줄(같음); 로그는 `toolbar_validation`(그리기 횟수)·`wscontrols_validation`(할당 크기)·`wsdialogs_validation`(Escape 재시도 횟수) 등이 달랐는데, **이때 다른 작업으로 기계 부하가 높았고(load 23~32) 단추 부분을 뺀 소스로 바꿔 같은 부하에서 세 번씩 돌려도 같은 값들이 섞여 나왔다**(`scratch/val/ab_base1`~`3`, `scratch/val/ab_btn1`~`3`) — 패치가 아니라 부하에 따른 차이다. 부하가 없는 상태의 검증 예제 비교는 다시 하지 못했다.

남긴 한계:

| 번호 | 내용 | 처분 |
|---|---|---|
| N-205 | 단추·체크 상자·라디오·토글에서 **Space 가 클릭·토글하지 않고 `OnKeyDown` 도 오지 않는다**(gtk4 `KU32` 뿐, qt5·gtk2 `KD32 KU32 CLICK`). 수정 전에도 같다. TODO G2(글자 키 누름을 입력기가 먼저 가져감)와 같은 원인으로 보인다 — 원인은 재지 않았다 | 고치지 않음 — G2 는 사용자 결정 대기 |
| N-206 | 우클릭의 순서가 gtk4 `D U CTX`, 참조 `D CTX U`. `PopupMenu` 가 있으면 gtk4 는 메뉴가 뜨기 전에 뗌이 오고 참조는 뗌이 오지 않는다(`TPanel` 로 측정. 원래 그랬다) | 한계 |
| N-207 | 비활성 컨트롤 위의 클릭이 부모 폼에 간다(폼 좌표로 `D U`, 우클릭이면 폼의 `CTX`). 참조는 아무것도 오지 않는다(qt5 의 우클릭만 컨트롤에 `CTX`). `TPanel` 포함, 원래 그랬다 | 한계 |
| N-208 | `TPanel` 에 포커스를 주고 Menu·Space·Return 을 눌러도 아무것도 오지 않는다(참조는 `KD`/`KU`, Menu 는 `CTX POPUP`). 원래 그랬다 | 한계 |
| N-209 | (단추 마우스 전달) 라디오 묶음에서 **밀려나는 쪽의 `OnChange` 가 마우스 메시지보다 먼저 온다**(GTK 가 눌린 단추를 켜기 전에 짝을 끈다: `gtk-4.6.9/gtk/gtkcheckbutton.c:811` 의 함수). 그 사이의 마우스 처리기에서 짝은 이미 꺼진 값으로 읽힌다(코드로만 확인) | 한계 |
| N-210 | 체크 상자·라디오를 누른 채 밖으로 나갔다 돌아와 떼면 gtk4 는 토글한다(참조는 하지 않는다; `TButton` 은 셋 다 클릭한다). 원래 그랬다 | 한계 |
| N-211 | 폼의 글꼴을 굵게 하면 `ParentFont = False` 인 체크 상자도 굵어진다(gtk4 189 → 329 → 189, 참조는 변화 없음). 수정 전에는 329 에 머물러 드러나지 않았다. `Font.Size` 를 0 으로 되돌리는 경우는 재지 않았다 | 한계 |
| N-212 | (단추 마우스 전달 — 소스에 들어갔다) 수명 경계 — 코드로만 확인, 재지 않음: ① `Application.OnUserInput` 처리기가 그 단추를 해제하면 `GtkEventMouse` 가 해제된 래퍼를 계속 쓴다(`gtk4widgets.pas:4965` — 모든 컨트롤에 있는 구조인데 패치를 넣으면 단추에서도 닿는다). ② 마우스 처리기가 라디오의 `Checked` 를 쓰고 그때 꺼지는 짝의 `OnChange` 가 그 라디오를 없애면 `SetState` 의 `finally` 가 핸들을 다시 읽는다(`scratch/p12k_full/gtk4wsstdctrls.pp:1866` 아래). ③ "옛 값으로 답하기" 표시는 자리가 하나라, 마우스 처리기가 연 모달 폼 안에서 다른 체크 상자가 토글되면 바깥 것의 표시가 가려진다. ④ B 의 `OnMouseUp` 이 짝 A 의 `Checked := True` 를 쓰면 B 의 밀린 토글은 다시 적용되지 않는다. ⑤ 큐에 남은 누름이 모달·매핑 검사로 버려져도 GTK 의 클릭은 온다 | 미확인 |
| N-213 | 탭 페이지 크기는 탭 컨트롤 노드의 테두리·안쪽 여백만 뺀다. 테마가 탭 띠·스택에 바깥 여백을 주거나 1픽셀보다 작은 여백을 쓰면 다시 어긋난다. 테마가 실행 중에 바뀌면 다음 크기 변경까지 옛 값이다. 페이지에 `Constraints.MinWidth` 를 주면 최소 크기 요청이 다시 생긴다(`gtk4wscontrols.pp:330`, `gtk4wscontrols.pp:376`). 넷 다 재지 않았다 | 미확인 |
| N-214 | 탭 컨트롤의 클라이언트 원점 계산(`GetClientAreaOffset`: `gtk4widgets.pas:9535`)은 위쪽 탭의 탭 띠 높이만 더한다 — 테두리 1픽셀과 왼쪽 탭의 폭은 들어 있지 않다. 원래 그랬고 이번에 바꾸지 않았다 | 한계(원래 그랬다) |
| N-215 | **탭 페이지가 2픽셀 작아진다**(가로·세로). 페이지 크기에 맞춰 자동으로 커지는 부모는 2픽셀 커진다(IDE 메인 바 88 → 90) | 동작 변화 — 사용자 실기 |

### G2(일부) — 단추 종류의 Space·글자 키 (2026-12-25~26, 사용자 결정: 권장안대로)

사용자 결정: `TODO.md` G2 를 고친다, E-IN-07 은 고치지 않는다(그대로 둔다). 범위는 내가 권고에서 말한 것 — **단추·체크 상자·라디오·토글에서 Space 와 글자 키** — 로 잡았다. G2 의 나머지(리스트·트랙바·`TCustomControl` 등 다른 비텍스트 컨트롤의 글자 키 `OnKeyDown`)는 입력기를 실제로 쓰는 컨트롤이 섞여 있어 손대지 않았다(N-216).

변경 파일: `gtk4widgets.pas` 하나. 패치 `scratch/patches/g2_button_no_im.diff`(60줄), 직전 소스 `scratch/g2_pre/`.

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| 단추 종류의 키 컨트롤러에 입력기 컨텍스트를 붙이지 않는다 | 가상 함수 `KeyControllerUsesIM`(기본 참), `TGtk4Button` 이 거짓(토글·체크 상자·라디오가 상속). 컨텍스트가 글자 키와 Space 의 누름을 먼저 가져가 `key-pressed` 가 나지 않았고 GTK 의 Space 바인딩도 돌지 않았다(원인은 `PLAN_GTK4_KEY_PREDISPATCH.md` §3-B 에 이미 확정) | `gtk4widgets.pas:135`, `gtk4widgets.pas:5595`, `gtk4widgets.pas:16692` |
| LCL 이 쓰지 않은 글자 키는 단추에서 끝낸다 | `Gtk4KeyPressedCB` 의 끝: 입력기가 없는 컨트롤에서 Ctrl/Alt 없는 글자 키·죽은 키·`Multi_key`·Shift+Space 는 TRUE. 맨 Space 는 GTK 에 맡긴다(단추의 활성화 키). 값은 처리기가 돌기 전에 읽는다 | `gtk4widgets.pas:2569`, `gtk4widgets.pas:2581` |

측정(`g2` 모드 — 폼·패널·단추·체크 상자·토글·라디오에 `OnKeyDown`/`OnKeyPress`/`OnUTF8KeyPress`, `&Save` 단추와 `&Check` 체크 상자; 64개 경우 + 연속 키 20개; 로그 `scratch/g2/g2_gtk4_before.log`, `scratch/g2/g2_gtk4_after3.log`, `scratch/g2/g2_qt5_after.log`, `scratch/g2/g2_gtk2_after.log`):

| 경우 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
|---|---|---|---|---|
| 단추에서 Space | `U8` 뿐, 클릭 없음 | `KD32 U8 KP CLICK` | 같음 | 같음 |
| 체크 상자·토글·라디오에서 Space | `U8` 뿐, 토글 없음 | `KD32 U8 KP CHANGE` | 같음 | 체크·토글 같음, 혼자 있는 라디오는 변화 없음 |
| 단추에서 `x` | `U8` 뿐 | `KD88 U8 KP#120` | 같음 | 같음 |
| 단추에 포커스, `s`(다른 단추가 `&Save`) | `U8` 뿐 | `KD U8 KP` 뒤 **`&Save` 가 클릭된다** | 같음 | 같음 |
| 단추에 포커스, `c`(`&Check` 체크 상자) | `U8` 뿐 | 체크 상자가 토글되고 포커스가 옮겨 간다 | 같음 | 같음 |
| `KeyPreview` 폼, 단추에서 `x` | 폼 `U8`, 단추 `U8` | 폼·단추 순으로 `KD`, `U8`, `KP` | 같음 | 같음 |
| Shift+Space | `U8` 뿐 | `KD32 U8 KP`(클릭 없음) | 클릭·토글한다 | gtk4 와 같음 |
| 단추에서 Return | `KD13 U8 KP CLICK` | 그대로 | 같음 | 같음 |

64개 경우 중 56개가 qt5 와 글자 그대로 같다. 남은 8개는 수정 전에도 같던 차이다: 패널 안의 컨트롤에서 Shift·Alt 를 누르면 그 `OnKeyDown` 이 부모 패널에도 온다(N-218). keymatrix 의 단추·체크 상자·라디오: Space 와 `a` 줄이 `FORMKD KEYDOWN UTF8KEY KEYPRESS FORMKU KEYUP` 으로 qt5·gtk2 와 같아졌다(전에는 `UTF8KEY FORMKU KEYUP`); 없어진 줄은 없다. `p12k` 의 Space 줄 10개가 바뀌었다(`KU32` → 단추 `KD32 KU32 CLICK`, 체크 상자 `KD32 CHANGE CLICK KU32` 등).

회귀(기준 = 단추 마우스 패치까지 넣은 소스의 결과): `make lcl`·`make bigide` 오류 0. msgmatrix 36개 모드 종료 코드 0, 33개 차이 0, `keys` 76줄은 전부 늘어난 줄(단추의 `KD` 38 + `KP` 38 — 글자 키가 이제 단추에 온다; qt5 로그와의 차이는 118줄에서 47줄로 줄었다), `input`·`p12a` 는 전부터 실행마다 다른 스크롤 상자 줄뿐, stderr 줄 수 같음. mousematrix 관문 실패 0, 실행 결과 줄 차이 없음. keymatrix 6개 컨트롤(목록 상자·`TEdit`·`TMemo` 포함) 은 위에 적은 것 말고 차이 0. IDE 기동 창 4개·오류 줄 1, 화면은 수정 전과 픽셀 차이 0; 창 관리자 아래 두 번 오류 줄 2·창 위치 같음. 검증 예제 39개 종료 코드 0·stderr 1684줄; 부하가 낮아진 뒤의 실행(`scratch/val/g2`)은 단추 부분을 빼고 잰 기준(`scratch/val/p12k`)과 `toolbar_validation` 의 그리기 횟수 6줄만 다르다(이 값은 같은 소스에서도 실행마다 12·18·24 로 달라진다 — `scratch/val/ab_base1`~`3`).

**이 절을 쓰며 찾은 앞 절의 오류**: 위 P12-k 의 회귀 문단은 검증 예제 로그가 "P12-j 와 같다"고 적었으나 틀렸다. `scratch/val/p12j2` 와 `scratch/val/p12k` 를 다시 비교하니 `page_status_validation` 10줄(탭 컨트롤의 클라이언트 420×233 → 418×231 — 탭 페이지 2픽셀 수정의 결과, 의도)과 `toolbar_validation` 6줄(그리기 횟수)이 다르다. 그 문단을 고쳤다.

남긴 한계:

| # | 내용 | 처리 |
|---|---|---|
| N-216 | G2 의 나머지: 단추 종류가 아닌 비텍스트 컨트롤(리스트, 트랙바, `TCustomControl` 파생 등)은 여전히 글자 키의 `OnKeyDown` 을 받지 못한다 | 손대지 않음 — 입력기를 쓰는 컨트롤이 섞여 있다 |
| N-217 | 단추 종류 위에서는 조합 입력(죽은 키, Compose, 입력기)이 되지 않는다. xdotool 로 보낸 `dead_acute` + `e` 는 세 위젯셋 모두 `e` 로 왔다(이 방법으로는 참조에서도 조합되지 않아 비교가 되지 않는다). 실제 입력기(fcitx5 한글)가 켜진 상태에서 단추에 포커스를 두고 글자를 치는 경우는 재지 못했다 | 한계 — 실기 확인(§7) |
| N-218 | 패널 안의 컨트롤에서 Shift·Alt·F5 처럼 아무도 쓰지 않은 키는 부모 패널의 `OnKeyDown` 에도 온다(qt5·gtk2 는 오지 않는다). 수정 전에도 같다 | 기록만 |
| N-219 | 단추에서 글자 키가 다른 컨트롤의 단축 문자(`&`)를 Alt 없이 실행한다. qt5·gtk2 와 같지만 gtk4 에서는 **새로 생긴 동작**이다 | 동작 변화 — §7 |
| N-220 | 단추의 처리기가 Space 누름 중에 그 단추를 숨기거나 비활성으로 만들면 GTK 가 Space 를 받지 않아 부모의 입력기로 갈 수 있다. Ctrl+Shift+U(유니코드 입력 시작)도 부모로 간다. 코드로만 확인, 재지 않음 | 미확인 |
| N-221 | Shift+Space 는 qt5 에서 클릭·토글하고 gtk4·gtk2 에서는 하지 않는다 | 기록만 |

### 결정 대기 항목 — G1·G2 나머지·G3–G7·A-WIN-12 (2026-12-26, 사용자 지시: "결정 대기 항목들을 신중하게 진행")

`TODO.md` G 절의 G1, G2 의 나머지(N-216), G3, G4, G5, G6, G7 과 등록부 A-WIN-12 를 고쳤다. N-34 는 조사만 했고 고치지 않았다(아래 "고치지 않은 것"). C-DD-07 은 착수하지 않았다(같은 곳).

변경 파일: `gtk4widgets.pas`, `gtk4private.pas`, `gtk4winapi.inc` 셋. 패치 `scratch/patches/dp5_w.diff`(887줄)·`scratch/patches/dp5_p.diff`(54줄)·`scratch/patches/dp5_winapi.diff`(37줄), 직전 소스 `scratch/dp/pre/`.

| 항목 | 무엇 | 어떻게 | 위치 |
|---|---|---|---|
| G6 | Ctrl+글자의 문자는 제어 문자 | `Gtk4BuildKeyEvent`: Ctrl 이 있고 Alt 가 없으면 `@`..`_` 와 `a`..`z` 를 #0..#31 로, Space 는 문자 없음 | `gtk4widgets.pas:2631` |
| G3 | Tab 이 다른 키처럼 간다 | `GtkEventKey` 가 Tab 을 먼저 가로채 `SelectNext` 하던 것을 없앴다. `CN_KEYDOWN`(`OnKeyDown`) → `LM_KEYDOWN`(LCL 의 `DoTabKey` 가 포커스를 옮긴다). Ctrl/Alt 가 붙은 Tab 은 LCL 이 쓰지 않으면 예전 동작 | `gtk4widgets.pas:4977`, `gtk4widgets.pas:5113` |
| G3 | 화살표 키 | 가상 함수 둘. `ArrowKeysNative`(트랙바·목록 상자·스핀): LCL 이 쓰지 않은 화살표를 GTK 에 넘긴다. `ArrowKeysToLCL`(단추 종류): `LM_KEYDOWN` 을 보내 `DoArrowKey` 가 포커스를 옮긴다(qt5 규칙). 나머지는 전과 같다 | `gtk4widgets.pas:5037`, `gtk4widgets.pas:5744`, `gtk4widgets.pas:5750` |
| G1 | 목록의 Space, 드롭다운의 Return·Space | CAPTURE 단계 키 컨트롤러(`HasKeyCapture`/`WantsKeyAtCapture`)를 컨테이너 위젯에 단다. 그 키는 LCL 에 먼저 가고, LCL 이 쓴 때만 GTK(행·토글 단추)에서 뗀다. 같은 이벤트의 BUBBLE 사본은 건너뛴다. TRUE 로 답한 누름의 뗌은 GTK 가 이 컨트롤러에서 끝내므로(`pressed_keys`) 그 키의 `KeyUp` 은 여기서 보낸다 | `gtk4widgets.pas:2871`, `gtk4widgets.pas:2930`, `gtk4widgets.pas:6015`, `gtk4widgets.pas:12651`, `gtk4widgets.pas:17087` |
| G2 나머지 | 목록 상자·ListView·트랙바·드롭다운의 글자 키 | 입력기 컨텍스트를 붙이지 않는다(`KeyControllerUsesIM` 거짓) — 단추 종류와 같은 방식 | `gtk4widgets.pas:12640`, `gtk4widgets.pas:14044`, `gtk4widgets.pas:8876`, `gtk4widgets.pas:17072` |
| G2 나머지 | `TCustomControl` 파생(그리드·트리뷰·SynEdit)의 글자 키 | 입력기는 그대로 둔다. 입력기가 글로 바꿀 수 있는 키(문자가 있고 Ctrl/Alt 없음)의 **누름 부분만**(`CN_KEYDOWN`·`LM_KEYDOWN`) CAPTURE 컨트롤러에서 입력기보다 먼저 보낸다(gtk2 의 순서). LCL 이 쓴 때만 입력기에서 뗀다. 입력기가 받지 않아 BUBBLE 에 온 같은 이벤트는 문자 부분만 보낸다. 입력기 커밋의 1바이트 문자는 `OnUTF8KeyPress` 뒤에 `CN_CHAR`/`LM_CHAR`(`OnKeyPress`)도 보낸다 | `gtk4widgets.pas:17818`, `gtk4widgets.pas:17813`, `gtk4widgets.pas:2742`, `gtk4widgets.pas:2487` |
| G1·G2 | CAPTURE 는 포커스를 가진 컨트롤만 | CAPTURE 는 창에서 포커스 위젯으로 내려가므로 부모의 컨트롤러가 자식의 키를 먼저 본다. 포커스 위젯의 소유 컨트롤(`Gtk4ResolveFocusOwner`)이 자기일 때만 보낸다 | `gtk4widgets.pas:2857` |
| G5 | 닫힌 콤보의 Up/Down | 가상 함수 `KeyLeftByLCL`: LCL 이 쓰지 않은 Up/Down 을 드롭다운은 `set_selected`, 편집 콤보는 `CommitSelection` 으로 앞뒤 항목 선택(사용자 선택으로 통지) | `gtk4widgets.pas:2778`, `gtk4widgets.pas:17098`, `gtk4widgets.pas:16124` |
| G7 | 스핀이 스스로 고쳐 쓴 글을 타이핑으로 보지 않는다 | `KeyCanTypeText`: Up/Down/PageUp/PageDown/Tab/Return 누름 중의 `insert-text` 는 `OnKeyPress` 를 내지 않는다(조합 중이면 예외) | `gtk4widgets.pas:8523`, `gtk4widgets.pas:7763` |
| G4 | `TMemo.OnChange` | 버퍼의 `changed` → `CM_TEXTCHANGED`. 지우고 넣는 두 동작이 한 번으로 오도록 잠금(`LockChange`/`UnlockChange`): 사용자 동작(`begin-user-action`..`end-user-action`), `undo`·`redo`(앞뒤 연결), 코드의 쓰기(`setText`, `TGtk4MemoStrings.SetTextStr`·`Put`) | `gtk4widgets.pas:11619`, `gtk4widgets.pas:11639`, `gtk4widgets.pas:11697`, `gtk4widgets.pas:11843`, `gtk4private.pas:1301`, `gtk4private.pas:1421` |
| G3 뒤처리 | LCL 이 쓴 Tab 은 편집란·메모에서도 GTK 에 가지 않는다 | `CN_KEYDOWN` 이 처리한 Tab 은 TRUE(전에는 편집란·메모 분기가 FALSE 를 돌려 GTK 가 포커스를 옮기거나 탭 문자를 넣었다) | `gtk4widgets.pas:5045` |
| A-WIN-12 | `GetScrollbarVisible` | 언제나 참이던 것을 실제 상태로: 막대의 `visible` 과 `child-visible`(클라이언트 사각형과 같은 판정이라 둘이 언제나 맞는다). 예외 하나 — LCL 이 방금 켠 막대(정책 ALWAYS)는 다음 배치 전에도 참(그래야 직후의 `ScrollInView` 가 움직인다; 수정 전의 답과 같다) | `gtk4winapi.inc:3657`, `gtk4winapi.inc:3703` |
| 부수 | `TGtk4Memo.setText` 가 반복자를 nil 로 넘기던 것 | 지역 변수의 주소를 넘긴다(GTK 는 nil 을 거부한다). 이번에 고친 함수 안이라 함께 고쳤다. 이 경로가 실제로 불리는지는 확인하지 않았다 | `gtk4widgets.pas:11843` |

**측정** — keymatrix(15개 컨트롤 × 20개 키, 격리·연속 두 방식; 기준선 `scratch/dp/km_base/`, 결과 `scratch/dp/km_fin/`, 표 `scratch/dp/km_fin_seq.txt`·`scratch/dp/km_fin_iso.txt`). gtk4 가 qt5 와 다른 줄: 연속 163 → 76, 격리 154 → 82.

| 경우 | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
|---|---|---|---|---|
| Tab (어느 컨트롤이든) | `KeyDown` 없음, 포커스 이동 | `KD9` 뒤 LCL 탭 순서로 이동 | 같음 | 같음 |
| `goTabs` 그리드의 Tab | 포커스를 잃는다 | 그리드 안에서 칸 이동 | 같음 | 같음 |
| `WantTabs` 메모의 Tab | `KeyDown` 없음 | `KD9 U8 KP#9`, 탭 입력 | 같음 | 같음 |
| 단추·체크 상자·라디오의 화살표 | 아무 일 없음 | 포커스가 옮겨 간다 | 같음(연속 방식) | 같음 |
| 트랙바·목록 상자·체크 목록·스핀의 화살표 | 아무 일 없음(`KD` 만) | 값·선택이 바뀐다 | 같음 | 같음 |
| Ctrl+A | `U8 "a" KP#97` | `KP#1` | 같음 | 같음 |
| 목록 상자·체크 목록·ListView·트랙바의 Space, `a` | `KU` 뿐(또는 `U8` 뿐) | `KD U8 KP KU` | 같음 | 같음 |
| 목록 상자: `OnKeyDown` 이 Space 를 지움 | 선택이 바뀐다 | 선택 그대로, `KU` 는 온다 | — | — |
| 드롭다운 목록의 Return | `KU` 뿐, 팝업이 열린다 | `KD13 KP#13 KU`, 기본 단추 실행, 팝업 안 열림 | 같음 | 같음 |
| 드롭다운 목록·편집 콤보의 Up/Down | 변화 없음 | 항목 이동, `OnChange`·`OnSelect` 한 번씩 | 같음 | 같음 |
| 스핀의 Up/Down/PageUp/PageDown/Tab/Return | 헛 `OnKeyPress` | 없음, 값은 바뀐다 | 없음 | 없음 |
| 그리드·트리뷰의 `a`, Space, `A`, `1` | `U8` 뿐 | `KD U8 KP KU` | 같음 | 같음 |
| 그리드: `OnKeyDown` 이 `a` 를 지움 | — | `KD` 뒤 문자 없음, `KU` 는 온다 | — | — |
| 메모 `OnChange`: 타이핑, `Lines.Add`, `Text:=`, `Lines[0]:=`, `SelText:=`, `Insert`, `Delete`, `Clear`, 붙여넣기, 잘라내기, Ctrl+Z | **한 번도 오지 않는다** | 한 번씩(`Text:=` 같은 값은 0) | 같음 | `Lines[0]:=` 2번, 그 밖은 같음 |
| 메모: 한 글자를 고르고 덮어 침, Ctrl+V 로 덮어씀 | 0 | 1 | 1 | 2 |
| 메모: 여러 글자를 고르고 덮어 침 | 0 | 2 | 1 | 2 |
| 메모·편집란: `OnKeyDown` 이 Tab 을 지움 | (Tab 이 오지 않았다) | 아무 일 없음 | 같음 | 같음 |
| `GetScrollbarVisible`(스크롤 상자, 막대 없음 / 세로만 / 가로만) | 참·참 / 참·참 / 참·참 | 거짓·거짓 / 세로만 참 / 가로만 참 | 같음 | — |
| `ClientSizeWithBar`(막대 없는 200×150 스크롤 상자) | 200,150 | 185,135 | 184,134(막대 14) | — |

자동 스크롤의 Range·Page 는 `p7` 의 모든 줄에서 수정 전과 같다(바뀐 것은 `visible` 과 `withbar` 열뿐).

**한글 입력기 아래의 측정** — 사용자의 fcitx5 를 건드리지 않도록 **따로 띄운 fcitx5**(자체 D-Bus 세션·설정 디렉터리·Xvfb, `scratch/dp/fcitx_iso.sh`)에 한글 입력기를 켜고 xdotool 로 자판을 보냈다. 변경 전(`scratch/dp/gtk4widgets_s3.pas` 로 지은 것)과 변경 후를 같은 입력으로 비교:

| 대상 | 입력 | 결과 |
|---|---|---|
| 그리드, 트리뷰 | `r k s` Space `a` `.` BackSpace `r k` Return | 조합 결과와 순서가 같다(`"간"`, `"ㅁ"`, `"가"`). 늘어난 줄은 자판마다의 `KeyDown` 과 1바이트 커밋(Space, `.`)의 `KeyPress` 뿐 |
| SynEdit(`scratch/dp/syn/syntest.lpr`) | 같은 입력 + `g` | 글 내용과 `OnChange` 순서가 글자 그대로 같다(`"간 ㅁ"`/`"가ㅎ"`). 늘어난 것은 `KeyDown` 뿐 |
| 메모, 편집란 | 같은 입력 | 차이 0줄 |
| 그리드, 1 ms 간격으로 14타(`rkskekfkakqktk`), 한글·영문 각각 | | `KeyDown` 14, `KeyUp` 14, 중복·누락 없음. 한글 `"가""나""다""라""마""바"`, 영문은 `KeyPress` 14 |

**회귀**(기준 = G2(일부)까지의 결과 `scratch/g2/post`, `scratch/val/g2`; 결과 `scratch/dp/gate_k4/` — 마지막 소스 상태에서 돌린 것; 그 전 상태들의 결과는 `scratch/dp/gate_k1/`·`scratch/dp/gate_k3/`): `make bigide` 오류 0. msgmatrix 36개 모드 종료 코드 0, stderr 줄 수 같음, 30개 차이 0. 차이가 난 6개는 전부 의도했거나 전부터 실행마다 다른 줄이다 — `keys` 8줄(Ctrl+`]` 가 #29), `input` 의 콤보 3줄(Down 이 항목을 옮긴다)과 스크롤 상자 줄, `p12a`(스크롤 상자 줄), `p12c` 20줄(목록 상자의 Down 이 선택을 옮긴다 — `Down=0 Down=0` → `Down=1 Down=2`), `p12d` 20줄(메모의 `changes=0` → 1), `p7` 18줄(위 표). mousematrix 관문 실패 0, 실행 결과 줄 차이 없음. 검증 예제 40개: 종료 코드 0 인 것 39(기준과 같음), stderr 는 1686줄(기준 1684) — 늘어난 것은 `wsdialogs_validation` 의 GTK 경고 한 건(`Trying to snapshot GtkGizmo … without a current allocation`)으로, **수정 전 소스로도 난다**(같은 예제를 수정 전 소스로 30번 돌려 1번, 수정 후 67번 중 5번; 네이티브 대화상자가 뜨고 닫히는 시점에 달린 GTK 안쪽의 경고이고, 이 예제는 `GetScrollbarVisible` 을 한 번도 부르지 않는다 — gdb 중단점 0회); 핸들·그리기 횟수를 지우고 비교하면 다른 것은 `treeview_validation`(`OnChange node=nil` 한 줄의 위치 — 지난 실행들에서도 `changes` 가 1~3 으로 오간다), `wscontrols_validation`·`wsdialogs_validation`(숨은 패널의 그리기 시점, Escape 재시도 횟수 — 같은 소스로 세 번 돌려도 오간다). `g2` 모드(단추 종류의 키)는 기준 `scratch/g2/g2_gtk4_after3.log` 와 24줄이 다르다 — 전부 Down 이 포커스를 옮긴 결과(`focus now=gplain` → `ginpanel`, `gcheck` → `gtoggle`)이고 qt5·gtk2 의 같은 줄과 같다(`scratch/g2/g2_qt5_seq_cur.log`, `scratch/g2/g2_gtk2_seq_cur.log`). `p12k` 는 차이 0, `p12j` 는 캐럿 깜박임의 표본 줄만 다르다(실행마다 다른 줄). IDE 기동: 창 4개, 화면은 기준과 픽셀 차이 0. 오류 줄은 2(기준 1) — 늘어난 한 줄은 `TCodeToolManager.HandleException … unit1.pas` 로, 기준의 창 관리자 실행 로그에는 늘 있던 줄이고 이번에는 40초 안에 거기까지 진행해 찍혔다(줄이 중간에 잘려 있다 — 종료 시점). 창 관리자 아래 두 번: 오류 줄 2(기준과 같음), Alt+F4 로 닫힘.

**고치지 않은 것**

| 항목 | 한 일 | 결론 |
|---|---|---|
| N-34 (뒤로/앞으로 버튼 뒤 첫 클릭) | 선택지 (c) 확인: GTK 4.12 와 4.16 의 `gtk/gtkmain.c` 를 받아 놓임 조건을 읽었다 — 4.6.9 와 같다(버튼 1~5 의 마스크만 센다; `scratch/dp/up/gtkmain_gtk-4-12.c` 의 1469행, `scratch/dp/up/gtkmain_gtk-4-16.c` 의 1474행; 4.6.9 는 `gtk-4.6.9/gtk/gtkmain.c:1458`). 상위 버전에서도 고쳐지지 않았다 | (a) 그대로 둔다. (b) 는 P5b 에 적은 까닭(네이티브 위젯은 되돌릴 수 없어 일부 컨트롤만 반응)이 그대로다 |
| C-DD-07 (드래그 이미지 목록) | 착수하지 않았다. 방법은 둘 — X11 에서 따로 창을 띄워 `XMoveWindow` 로 따라가게 하거나, 폼 안에 겹쳐 그리거나 — 인데 앞의 것은 끌기 도중 새 창이 뜨며 암묵 그랩·활성화가 흔들릴 수 있고(P5b·P10 에서 다룬 영역), 뒤의 것은 폼의 배치 코드에 남의 자식을 끼워야 한다 | 심각도 하·작업량 대. 별도 작업으로 남긴다 → **2026-12-26 구현**(아래 "수정 후보" 절: 앞의 방법, 입력 영역을 비운 override-redirect 창) |

**남긴 한계·새로 적은 것**

| # | 내용 | 처리 |
|---|---|---|
| N-222 | 목록 상자: 코드로 `ItemIndex` 를 바꾼 뒤의 첫 화살표는 GTK 의 포커스 행(코드가 고른 행이 아니라 마지막으로 포커스가 있던 행)에서 움직인다. GTK 4.6 에는 포커스 행을 옮기는 공개 API 가 없다 | 한계 → **해소(2026-12-29, §5 "콤보의 F4 · 실행 취소 · N-222")** |
| N-223 | 스핀: 한 번 올리고 내릴 때 `OnChange` 가 두 번(qt5 한 번). 원래 그랬다 | 기록만 |
| N-224 | 스핀·편집 콤보의 Return/Left/Right/Home/End/Insert/BackSpace 는 `KeyDown` 이 없고 Return 이 기본 단추에 가지 않는다(예전 계획의 Phase 3/4). 편집란의 글자 키도 `KeyDown` 이 없다(전의 결정) | 손대지 않음 → **2026-12-26 수정**(아래 "수정 후보" 절; 글자 키는 그대로) |
| N-225 | 드롭다운 목록의 Home/End/PageUp/PageDown 은 항목을 옮기지 않는다(참조는 옮긴다). Space 로 연 팝업이 떠 있는 동안 키는 팝업으로 가서 LCL 에 오지 않는다(원래 그랬다) | 한계 |
| N-226 | 체크 상자·라디오는 Space 를 누를 때 바뀐다(참조는 뗄 때). 체크 목록의 Up/Home/End 는 gtk4·gtk2 가 선택을 옮기고 qt5 는 옮기지 않는다 | 기록만 |
| N-227 | 메모: 여러 글자를 고르고 덮어 치면 `OnChange` 가 두 번(지운 뒤, 넣은 뒤) — GTK 가 사용자 동작을 둘로 나눈다(`gtk-4.6.9/gtk/gtktextview.c:8508`). gtk2 와 같고 qt5 는 한 번. 코드의 `Memo.Undo`(붙여넣기 뒤)는 `CanUndo` 가 거짓이라 아무 일도 없다(원래 그랬다) | 한계 |
| N-228 | 메모의 `OnChange` 처리기가 그 메모를 해제하면 LCL 공통 코드가 해제된 객체를 쓴다(`lcl/include/custommemo.inc:165`). 위젯셋에서 막을 수 없다 — 다른 위젯셋도 같다 | 기록만 |
| N-229 | **부모 컨트롤로의 키 중복 전달(원래 그랬다, 이번에 재서 범위를 알았다)**: 아무도 쓰지 않은 키(F3 등)와 모든 키의 뗌이 포커스 컨트롤에서 폼까지 부모마다 한 번씩 더 전달된다 — 탭 안의 그리드에서 F3 은 그리드·탭 시트·탭 컨트롤의 `OnKeyDown` 과 `KeyPreview` 폼의 `OnKeyDown` 세 번(`scratch/dp/syn/n_s3_pcgrid.log`). N-218 과 같은 원인. 이번 변경은 이 수를 늘리지 않는다(스크롤 상자 안 그리드의 `a`: 폼·그리드 한 번씩 — `scratch/dp/syn/n_s5_sbgrid.log`) | **고쳤다 — 아래 "N-229" 절** |
| N-230 | 소유 검사는 그 시점의 창 포커스를 읽으므로, 누름이 내려오는 도중 다른 처리기가 포커스를 옮기면 엉뚱한 컨트롤이 받을 수 있다(그런 처리기는 찾지 못했다). CAPTURE 전달은 "방금 본 이벤트 하나"로 중복을 가린다. 입력기가 앞의 키를 뒤의 키보다 늦게 되돌려 보내면 `KeyDown` 이 한 번 더 갈 수 있다. 1 ms 간격 14타로는 나오지 않았다 | 미확인(재현 못 함) |
| N-231 | 키를 누른 채 포커스가 옮겨 가면 그 키의 뗌이 옛 컨트롤에 오지 않고, 다음에 같은 키를 누르면 반복(`KF_REPEAT`)으로 표시될 수 있다. Shift+글자를 눌러 LCL 이 쓰고 Shift 를 먼저 떼면 뗌의 키 값이 달라 `KeyUp` 이 CAPTURE 가 아닌 BUBBLE 로 온다. 코드로만 확인 | 미확인 |
| N-232 | 스크롤 막대를 켠 직후부터 다음 배치까지 클라이언트 크기는 옛 값(200)인데 막대는 보인다고 답하므로 `ClientSizeWithBar` 가 막대 폭만큼 크다(200, 맞는 값 185). **수정 전에도 같은 값이었다**(언제나 참). 배치 뒤에는 맞는다. qt5 는 클라이언트 크기가 바로 바뀌어 이런 사이가 없다. 측정 `scratch/dp/sbt/out_hyb.txt`·`scratch/dp/sbt/out_qt5.txt` | 한계(수정 전과 같음) |
| N-233 | ListView 의 `vsIcon`/`vsSmallIcon`(GtkGridView)에서 화살표·Space 가 어떻게 가는지 재지 않았다(keymatrix 는 `vsReport`) | 미확인 |
| N-234 | 패널·폼처럼 입력기를 가진 다른 컨트롤에 포커스가 있을 때의 글자 키는 여전히 `KeyDown` 이 없다(커밋의 `KeyPress` 는 이제 온다). Ctrl+한글·키릴 자판 글자는 제어 문자로 바뀌지 않는다 | 손대지 않음 |

### N-229 — 부모 컨트롤로의 키 중복 전달 (2026-12-26, 사용자 결정: "신중하게 진행")

**증상(원래 있던 것)**: 포커스 컨트롤이 쓰지 않은 키 누름과 모든 키의 뗌이, 그 컨트롤에서 폼까지 부모 컨트롤마다 한 번씩 더 전달됐다. 부모의 `OnKeyDown`/`OnKeyUp`(일부 `OnKeyPress`)이 불리고 `KeyPreview` 폼의 `OnKeyDown`/`OnKeyUp` 이 부모 수만큼 더 불렸다.

**원인**: LCL 컨트롤마다 BUBBLE 단계의 키 컨트롤러가 있다. GTK 는 처리되지 않은 키 이벤트를 포커스 위젯에서 창까지 올려 보내고, 지나는 컨트롤러마다 자기 컨트롤의 키로 다시 전달했다. 폼만 예외였다(`Gtk4FormKeyBelongsToChild`).

**수정**(`gtk4widgets.pas` 한 파일, 패치 `scratch/patches/n229_key_once.diff` 173줄, 직전 소스 `scratch/dp/pre229/gtk4widgets.pas`):

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| 전달한 이벤트를 기억 | BUBBLE 콜백이 LCL 에 전달하기 직전(자기 CAPTURE·편집란 선전달의 사본을 건너뛸 때도) 그 `GdkEvent` 와 받은 컨트롤을 적는다. 참조를 쥐므로 주소가 다른 이벤트에 다시 쓰이지 않는다 | `gtk4widgets.pas:2542` |
| 부모는 건너뛴다 | 같은 이벤트 객체이고, 받은 컨트롤이 다른 컨트롤이며, 그 컨트롤이 살아 있고 그 위젯이 묻는 컨트롤러의 위젯 안에 있을 때. 누름·뗌 둘 다 | `gtk4widgets.pas:2567`, `gtk4widgets.pas:2760`, `gtk4widgets.pas:2830` |
| 컨텍스트 메뉴 키는 그대로 부모에게 제안 | Menu·Shift+F10 은 전처럼 부모마다 `LM_CONTEXTMENU` 를 제안한다(gtk2·qt5 도 컨트롤 → 패널 → 스크롤 상자 → 폼 순서로 `OnContextPopup` 이 온다 — 측정) | `gtk4widgets.pas:2760` |
| 화살표에 대한 GTK 쪽 답은 그대로 | 부모가 전에 화살표 누름에 TRUE 로 답하던 것(`GtkEventKey` 의 화살표 규칙, `gtk4widgets.pas:5037`)을 전달 없이 그대로 답한다. 이것이 자식이 남긴 화살표를 GtkWindow 의 포커스 이동 바인딩(`gtk-4.6.9/gtk/gtkwindow.c:570`)에서 막아 왔다 | `gtk4widgets.pas:2584` |
| 기억의 수명 | 기억된 컨트롤이 이벤트를 떼면(파괴) 기억을 지우고 참조를 놓는다 | `gtk4widgets.pas:2554`, `gtk4widgets.pas:6132` |
| 디자인 모드 | 손대지 않는다(전과 같은 경로) | `gtk4widgets.pas:2760` |

**측정** — keymatrix 에 `KEYMATRIX_OPT=inpanel`(모든 컨트롤을 패널 안에)·`inbox`(스크롤 상자 안 패널 안에)을 넣어 부모가 받는 것을 찍었다(`PARENTKD/KU/KP/U8`, `CTXPOPUP`). 15개 컨트롤 × 25개 키, 실행 스크립트 `scratch/dp/n229/runset.sh`, 로그 `lazarus/example_gtk4_keymatrix_validation/out/<위젯셋>_<컨트롤>{_f,_f_iso,_p,_p_iso,_b}.log`(수정 전 gtk4 는 `gtk4pre`).

| 배치 | | gtk4 수정 전 | gtk4 수정 후 | qt5 | gtk2 |
|---|---|---|---|---|---|
| 패널 안(연속) | 부모 `OnKeyDown` / `OnKeyUp` | 145 / 290 | 0 / 0 | 0 / 0 | 0 / 0 |
| 패널 안(격리) | 부모 `OnKeyDown` / `OnKeyUp` | 149 / 299 | 0 / 0 | 0 / 0 | 0 / 0 |
| 스크롤 상자 안 패널 안 | 부모 `OnKeyDown` / `OnKeyUp` | 289 / 579 | 0 / 0 | 0 / 0 | 0 / 0 |
| 패널 안(연속) | 폼 `KeyPreview` 의 `OnKeyDown` / `OnKeyUp` | 503 / 687 | 358 / 397 | — | — |
| 폼 바로 위(연속) | 폼 `KeyPreview` 의 `OnKeyDown` / `OnKeyUp` | 358 / 397 | 358 / 397 | — | — |
| 어느 배치든 | 컨트롤 자신의 `OnKeyDown` / `OnKeyUp` / `OnKeyPress` | 358 / 397 / 109 | 358 / 397 / 109 | — | — |
| 패널 안 / 스크롤 상자 안 | `OnContextPopup` 횟수 | 61 / 80 | 61 / 80 | 40 / 49 | 64 / 82 |

- 수정 전후의 gtk4 로그를 줄 단위로 맞대면(`scratch/dp/n229/cmp.py` — 수정 전 로그에서 부모 줄과 그에 딸린 `KeyPreview` 줄을 지우고 비교) 폼 위 15개는 차이 0, 패널·스크롤 상자 안 30개에서 다른 것은 **메모의 Escape 한 줄**뿐이다: 패널 안 메모에서 Escape 가 이제 취소 단추를 누른다. 폼 바로 위의 gtk4(수정 전후)·qt5·gtk2 가 모두 그렇다 — 전에는 패널이 그 Escape 에 TRUE 로 답해 막았다.
- 탭 안 그리드의 F3(`scratch/dp/syn/n229_s5_pcgrid.log` → `scratch/dp/syn/n229_s7_pcgrid.log`): 그리드·탭 시트·탭 컨트롤의 `OnKeyDown` 과 폼 `KeyPreview` 세 번 → 그리드 한 번, 폼 한 번. 뗌도 같다.
- 화살표·Ctrl+화살표·Ctrl+Tab(`scratch/dp/n229/arrset.sh`, 15개 컨트롤, 폼 위·패널 안): 누가 다음 키를 받는지(포커스)가 수정 전과 15개 모두 같다.
- `WantTabs` 메모·`goTabs` 그리드를 패널 안에 둔 Tab·Shift+Tab·Ctrl+Tab·Return·Escape: 수정 전과 같다.
- 한글 입력(따로 띄운 fcitx5, 스크롤 상자 안 패널 안의 그리드·메모·트리뷰·편집란, `r k s` Space `a . ` BackSpace `r k` Return F3): 그리드·메모·트리뷰는 수정 전과 줄 단위로 같다. 편집란은 아래 N-237.
- msgmatrix `g2` 모드: `KD:gpanel=…` 이 붙던 줄 10개에서 그것만 없어졌다(N-218 의 Shift·Alt·F5).

**회귀**(결과 `scratch/dp/gate_k5/`; 직전 상태 `scratch/dp/gate_k4/` 와 비교): `make bigide` 오류 0. msgmatrix 36개 모드 종료 코드 0, stderr 줄 수 같음; 직전과 다른 것은 `g2`(위)와 실행마다 다른 줄(스크롤 상자의 관성 스크롤 위치, 캐럿 깜박임 표본)뿐. mousematrix 관문 실패 0, 실행 결과 줄 차이 없음. 검증 예제 39/40(같음), stderr 1684줄(기준과 같음); 핸들·그리기 횟수를 지운 비교에서 다른 것은 실행마다 오가는 `wscontrols_validation`·`wsdialogs_validation` 뿐. IDE 기동: 창 4개, 화면 픽셀 차이 0, 오류 줄 2(직전과 같음). 창 관리자 아래 두 번: 오류 줄 2, Alt+F4 로 닫힘.

**남긴 한계·새로 적은 것**

| # | 내용 | 처리 |
|---|---|---|
| N-218, N-229 | 위 수정으로 해소 | 해소 |
| N-235 | 기억은 이벤트 하나다. 키 처리기가 안에서 메시지 루프를 돌려(`Application.ProcessMessages`, 모달 대화상자) 다른 키가 전달되면 기억이 바뀌어, 원래 키가 부모로 올라갈 때 전처럼 한 번 더 전달된다. 처리기가 위젯을 다른 부모로 옮겼을 때, 컨트롤을 해제했을 때도 같다. 어느 경우든 **수정 전의 동작으로 돌아갈 뿐**이다. 재지 않았다(코드로 확인) | 한계 |
| N-236 | 부모가 전에 쓰이지 않은 Return·Escape·Tab 누름에 TRUE 로 답하던 것(`FKeysToEat`, `gtk4widgets.pas:5215`)은 따라 하지 않았다 — 그 답이 패널 안 메모의 Escape → 취소 단추를 막고 있었다(측정, 참조와 다름). 그래서 패널 안 컨트롤이 남긴 Return·Escape·Tab 은 이제 폼 바로 위의 컨트롤과 똑같이 GtkWindow 까지 간다. 재 본 15개 컨트롤 × 25개 키와 Tab 묶음에서 달라진 것은 그 Escape 하나다 | 의도한 변화 — §7 |
| N-237 | 따로 띄운 fcitx5 로 편집란에 조합 중 Return 을 보낸 실행 가운데 **수정 후 51번 중 1번**(수정 전 54번 중 0번) 글이 `"가"` 만 남았다: Return 의 뗌이 입력기의 커밋보다 1 ms 먼저 와서, 뗌에서 전체 선택된 글(LCL `AutoSelect`)을 커밋이 덮어썼다(`scratch/dp/n229/fx_edit_gtk4.log`). 부모 컨트롤과는 상관없는 순서 문제로 보이지만 한 번뿐이라 이번 수정과 무관함을 증명하지는 못했다 | **미확인 — §7 실기** |
| N-238 | 입력기가 없는 컨트롤(트랙바·ListView)에서 Space 는 부모 패널의 입력기 컨텍스트로 가서 패널이 `OnUTF8KeyPress`/`OnKeyPress`(" ")를 받는다(15개 컨트롤 중 3개 실행, 수정 전에도 같다). 키 이벤트의 전달이 아니라 부모 입력기의 커밋이라 이번 수정의 범위 밖 | 기록만 |
| N-239 | **폼 바로 위**의 편집란·스핀에서 Ctrl+Up/Down 이 옆 컨트롤로 포커스를 옮긴다(GtkWindow 의 바인딩; qt5 는 그대로 있다). 원래 그랬다 — 패널 안에서는 패널의 답이 막아 주고(위 표) 폼 위에서는 폼의 컨트롤러가 자식의 키에 답하지 않는다. Ctrl+Tab 도 gtk4 는 다음 컨트롤로 간다(qt5 는 그대로) | 수정 후보 — 손대지 않음 → **2026-12-26 수정**(아래 "수정 후보" 절; Ctrl+Tab 은 N-240) |

### 수정 후보 — N-239·N-224·C-DD-07 (2026-12-26, 사용자 지시: "수정 후보를 신중하게 진행")

앞 절들에서 "손대지 않음"으로 남긴 세 항목을 고쳤다. 항목마다 측정 → 최소 수정 → 관문 → 교차 검토(§6) 순서로 했다. 직전 소스는 `scratch/dp/gtk4widgets_s9.pas`(N-239 뒤)·`_s13.pas`(N-224 뒤)·`_s15.pas`(C-DD-07 뒤), 커밋 39c35ac 가 N-239 앞의 상태다.

#### N-239 — 폼 바로 위 컨트롤의 Ctrl+화살표

**측정**(`scratch/dp/n229/arrset.sh`: 화살표·Ctrl+화살표·Ctrl+Tab·F3, 컨트롤 15개 × 폼 위/패널 안 × gtk4·qt5·gtk2): 폼 위와 패널 안이 다른 것은 gtk4 의 세 경우뿐이었다 — 편집란의 Ctrl+Down(스핀으로 감), 스핀·실수 스핀의 Ctrl+Up(앞 컨트롤로 감). qt5 는 어디서도 옮기지 않는다. gtk2 도 폼 위 스핀·편집 콤보의 Ctrl+Up 에서 옮긴다.

**수정**(패치 `scratch/patches/n239_form_arrow.diff` 26줄): 폼의 키 컨트롤러 둘 중 **GtkWindow 에 붙은 것**이, 자식이 이미 받은 키에 대해 패널이 하던 답(`Gtk4KeyParentKeepsArrow`)을 한다 — `gtk4widgets.pas:2886`. 폼의 컨테이너(GtkFixed) 쪽 컨트롤러는 답하지 않는다: 그 위에 폼의 GtkScrolledWindow 가 있고 거기에 Ctrl+화살표 스크롤 바인딩이 있다(`gtk-4.6.9/gtk/gtkscrolledwindow.c:905-908`).

**결과**: 위 세 경우가 그대로 있다(= 패널 안 = qt5). 25개 키 묶음(폼 위·패널 안·스크롤 상자 안)은 수정 전과 0줄 차이. 관문 `scratch/dp/gate_k6/`: bigide 오류 0, msgmatrix 전 모드 종료 코드 0(k5 대비 차이는 관성 스크롤 위치 표본과 캐럿 깜박임 표본뿐), mousematrix 실패 0, valsuite 39/40(전과 같음), IDE 스모크·창 관리자 2회 통과.

**손대지 않은 것**: Ctrl+Tab 은 gtk2 도 다음 컨트롤로 간다(qt5 만 그대로) — N-240.

#### N-224 — 스핀·편집형 콤보의 키 선전달 (예전 계획의 Phase 3·4)

**측정**(수정 전, 폼 위, 키마다 포커스를 되돌리는 방식): 스핀·실수 스핀·편집형 콤보는 Return·KP_Enter·Left·Right·Home·End·Delete·BackSpace·Insert(실수 스핀·콤보는 Ctrl+A 도)에 `OnKeyDown` 이 없고 Return 이 기본 단추에 가지 않았다. 콤보는 Return 에 `OnEditingDone` 도 없었다.

**수정**(패치 `scratch/patches/n224_spin_combo_keys.diff` 190줄, `gtk4widgets.pas` 한 파일):

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| 스핀 | 편집란(TGtk4Entry)의 선전달을 스핀에서 켠다(`KeyPreDispatchEnabled`) | `gtk4widgets.pas:9039` |
| 스핀의 Up/Down | 편집란은 수식 키 없는 Up/Down 을 GTK 에 넘기지 않는데, 스핀은 그 키로 값을 바꾸므로(`ArrowKeysNative`) 넘긴다. 값은 처리기가 컨트롤을 없앨 수 있으므로 전달 전에 읽는다 | `gtk4widgets.pas:8243`, `gtk4widgets.pas:8255` |
| 스핀의 Return | LCL 이 쓰지 않은 Return 은 `FKeysToEat` 때문에 GTK 에 가지 않는다. GtkSpinButton 은 Return(`activate`)에서 친 글자를 값으로 확정하므로, 수식 키 없는 Return 에 한해 같은 일(`gtk_spin_button_update`)을 직접 한다 | `gtk4widgets.pas:8269`, `gtk4widgets.pas:9119` |
| 편집형 콤보 | 목록 상자 등이 쓰는 CAPTURE 컨트롤러를 켠다(`HasKeyCapture`). 가져가는 키는 `WantsKeyAtCapture` 가 정한다 — 조합 중·목록이 열려 있을 때·수식 키 자체·글자 키·Tab·Escape·Up·Down 은 뺀다 | `gtk4widgets.pas:16706`, `gtk4widgets.pas:16711` |
| 〃 `AutoDropDown` | 이 속성이 켜진 콤보는 글자·숫자·Space 를 수식 키가 있어도 빼 둔다. `TCustomComboBox.KeyDown` 이 그 키들에 목록을 여는데(`lazarus/lcl/include/customcombobox.inc:596`) gtk4 의 목록은 키보드를 가져가는 팝오버다 | `gtk4widgets.pas:16737` |
| CAPTURE 컨트롤러 | LCL 이 쓰지 않은 화살표는 소비하지 않는다. `GtkEventKey` 의 "쓰지 않은 화살표는 GTK 에 주지 않는다"는 BUBBLE 용 규칙이라, CAPTURE 에서는 위젯이 아직 키를 못 본 상태다(측정: 콤보에서 Left/Right 가 캐럿을 못 옮겼다) | `gtk4widgets.pas:3086` |

**결과**(gtk4 수정 후 / 수정 전 / qt5 / gtk2 네 실행 파일, `scratch/dp/n224/`):

| 측정 | 결과 |
|---|---|
| 25개 키, 스핀·실수 스핀·편집형 콤보 | Return·KP_Enter 가 `KeyDown KeyPress(#13) KeyUp EditingDone` + 기본 단추(= qt5). Left·Right·Home·End·Insert·BackSpace·Ctrl+A 가 qt5 와 같다. Delete 에 `KeyDown` 이 온다. Up·Down·Prior·Next·F3·Tab·Escape 는 전과 같다 |
| 스핀 시나리오 sA–sK·sM(숫자 입력 뒤 Return/Up/Tab, 빈 칸 Return, Return 을 지우는 처리기, 자동 반복, 누른 채 다른 키, Ctrl+Left·Shift+Home·Delete, 캐럿 이동 뒤 편집) | 최종 값이 모두 수정 전과 같다. 예외 하나: Ctrl+A 뒤 입력 — N-243 |
| 콤보 시나리오 cA–cL(입력 뒤 Return, 목록 열고 Down·Return / Escape, 자동 반복, Ctrl+C/V/Z, 캐럿·선택 위치를 키마다 확인) | 최종 글·항목·선택 위치가 모두 수정 전과 같다 |
| `AutoDropDown` 콤보(oB–oD) | 수정 전과 같다(Ctrl+C/V 에 목록이 열리지 않는다) |
| `OnKeyPress` 가 #13 을 지우는 경우(oA) | 스핀·콤보 모두 qt5 와 같은 이벤트, 최종 값 같음 |
| 패널 안(부모가 받는 키) | 0건 |
| 따로 띄운 fcitx5 로 한글(조합, Space, BackSpace, 조합 뒤 화살표·Return) — 스핀·콤보 각 2회 | 자판마다 한 번씩 전달, 최종 글이 수정 전과 같다 |
| 관문 `scratch/dp/gate_k7/` | bigide 오류 0, msgmatrix 전 모드 종료 코드 0(k6 대비 차이는 관성 스크롤 표본뿐; 편집형 콤보를 쓰는 `p12c`·`p12d` 0줄), mousematrix 실패 0, valsuite 39/40, IDE 스모크·창 관리자 2회 통과 |

#### C-DD-07 — 드래그 이미지 목록(`TDragImageList`)

**측정**(`scratch/dp/cdd07/dragimg.lpr`: `GetDragImages` 를 돌려주는 패널을 xdotool 로 끌고, 화면을 떠서 이미지 위치를 찾는다. 대상은 `csDisplayDragImage` 가 있는 패널 pa, 없는 패널 pb, 폼): gtk4 는 이미지가 없었다. qt5·gtk2 는 이미지가 포인터를 따라온다 — 다만 이미지 창이 포인터 밑을 가려 **pb 는 `OnDragOver` 를 한 번도 받지 못한다**(qt5 는 src 도 못 받는다).

**수정**(패치 `scratch/patches/cdd07_drag_image.diff` 215줄):

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| 이미지 창 | 장식 없는 GtkWindow 에 GtkPicture. 맵 전에 override-redirect 로 만든다(자동 완성 팝업의 `PreparePopupShow` 와 같은 방법) — 창 관리자가 배치·포커스·활성화하지 않는다 | `gtk4widgets.pas:21309`, `gtk4widgets.pas:21354` |
| 포인터 통과 | 입력 영역을 비운다. 이미지는 늘 포인터 밑에 있으므로, 포인터를 받는 창이면 밑의 컨트롤이 끌기 대상에서 사라진다(위 qt5·gtk2 측정). 입력 모양을 못 쓰는 X 서버에서는 이미지를 만들지 않는다 | `gtk4widgets.pas:21357`, `gtk4widgets.pas:21330` |
| 이동 | `XMoveWindow`(화면 배율 반영) + 맨 위로 | `gtk4widgets.pas:21370` |
| 투명 부분 | 합성되는 화면에서는 GtkWindow 의 배경 클래스를 뗀다(안 떼면 테마 창 색 사각형이 깔린다) | `gtk4widgets.pas:21342` |
| 수명 | 창에 참조 하나를 쥐고, 끝낼 때 파괴 + 해제 | `gtk4widgets.pas:21359`, `gtk4widgets.pas:21295` |
| 위젯셋 메서드 | `BeginDrag`·`DragMove`·`ShowDragImage`·`HideDragImage`·`EndDrag` 가 위 함수를 부른다. 반환값은 전처럼 늘 True(False 면 `TDragImageList.BeginDrag` 가 실패한다) | `gtk4wscontrols.pp:894`, `gtk4wscontrols.pp:930` |

X11 에서만 동작한다. 다른 백엔드에서는 아무것도 만들지 않고 전처럼 이미지 없이 끈다.

**결과**:

| 측정 | 결과 |
|---|---|
| 이미지 위치 | 포인터 − 핫스팟. 핫스팟 (0,0)·(8,6) 모두 qt5·gtk2 와 같은 픽셀. `GDK_SCALE=2` 에서도 포인터 위치(크기 2배) |
| 보임/숨김 | pa 와 (`csDisplayDragImage` 를 준) 폼 위에서 보이고 pb 위에서 숨는다 — LCL 의 규칙 그대로. 놓은 뒤·Escape 뒤에는 없다. 두 번 연속 끌기 정상 |
| 이벤트 로그(끌기 시작·`OnDragOver` 63건의 대상 순서·놓기·마우스·활성화·포커스·끌기 뒤 편집란 타이핑) | 기본·폼 표시·Escape·두 번 끌기·배율 2·이미지 없는 끌기 여섯 경우 모두 **수정 전과 한 줄도 다르지 않다** |
| 투명 색이 있는 비트맵 | 합성기가 없는 Xvfb 에서는 투명 부분에 테마 창 색이 보인다(qt5·gtk2 는 밑이 비친다) — N-248. 합성되는 화면은 재지 못했다(§7) |
| 관문 `scratch/dp/gate_k8/` | bigide 오류 0, msgmatrix 전 모드 종료 코드 0(k7 대비 차이는 관성 스크롤 표본뿐), mousematrix 실패 0, valsuite 39/40(`wscontrols_validation` 의 기존 `step13-drag-image`·끌기 메시지 단계가 k7 과 같은 줄), IDE 스모크·창 관리자 2회 통과 |

#### 남긴 한계

| 번호 | 내용 | 판단 |
|---|---|---|
| N-240 | 폼 위 컨트롤의 Ctrl+Tab 이 다음 컨트롤로 간다(gtk4·gtk2; qt5 는 그대로). gtk2 는 폼 위 스핀·편집 콤보의 Ctrl+Up 도 옮긴다 | 참조끼리 다르다 — 손대지 않음 → **2026-12-27 qt5 쪽으로 수정**(아래 "수정 후보 — N-240·N-280 ④·N-281") |
| N-241 | `AutoScroll` 폼에 내용이 넘쳐도 gtk4 는 폼의 스크롤 막대가 보이지 않는다(범위는 맞게 잡힌다; qt5·gtk2 는 보인다). N-239 검증 중 측정값으로만 확인 | 조사하지 않음(폼의 스크롤 막대는 이 작업들에서 건드리지 않았다) → **2026-12-26 수정**(아래 "수정 후보 — N-241·N-244") |
| N-242 | 스핀·편집형 콤보의 Menu 키·Shift+F10 이 이제 `OnContextPopup`·`PopupMenu` 로 간다(편집란과 같음). 전에는 GTK 의 자체 메뉴만 떴다 | 편집란과 같아진 것 — 실기 확인(§7) |
| N-243 | 스핀에서 Ctrl+A(전체 선택)가 동작하지 않게 됐다. `TCustomFloatSpinEdit.KeyPress` 가 허용 목록 밖의 문자를 지우는데(`lazarus/lcl/include/spinedit.inc:136` — ^C ^X ^V ^Z 만 허용) 이제 그 처리가 GTK 보다 먼저 돈다. qt5·gtk2 도 같다(측정: Ctrl+A 뒤 "34" 입력 → 셋 다 뒤에 붙는다) | 참조와 같아진 것. gtk4 에서는 달라진 동작 — 실기 확인(§7) |
| N-244 | 그대로인 차이: 스핀·콤보의 글자 키에 `OnKeyDown` 이 없다(전의 결정). 편집형 콤보의 글자 키에 `OnKeyPress`·`OnUTF8KeyPress` 가 없다. 스핀의 Up/Down/PageUp/PageDown 에 `OnChange` 가 두 번 온다. 빈 스핀에서 Return 을 치면 0 이 된다(qt5·gtk2 는 전 값을 둔다) | 범위 밖 — 손대지 않음 → **2026-12-26 뒤의 셋을 수정**(아래 "수정 후보 — N-241·N-244"; 글자 키의 `OnKeyDown` 은 그대로) |
| N-245 | 콤보가 쓰는 CAPTURE 기록은 이벤트 한 개짜리다(`gtk4widgets.pas:3065`). 입력기가 누름을 뒤늦게 다시 넣는 사이에 다른 누름이 지나가거나, 처리기가 메시지 루프를 돌리면 같은 누름이 두 번 전달될 수 있다(스핀 쪽 기록은 16개짜리) | fcitx 측정에서는 나오지 않았다. 목록 상자·드롭다운이 전부터 같은 구조 |
| N-246 | `AutoDropDown` 콤보의 Ctrl+글자는 전처럼 `OnKeyDown` 이 없다. qt5 는 Ctrl+C 에도 목록을 열고(키는 계속 편집란으로 간다), gtk2 는 목록이 열리며 뒤의 키를 가져간다. gtk4 는 글자를 쳐도 `AutoDropDown` 이 동작하지 않는다(원래 그랬다) | 팝오버가 키보드를 가져가므로 열지 않는 쪽을 택했다 |
| N-247 | 누름에서 목록이 열리면 그 키의 `OnKeyUp` 이 오지 않는다(뗌이 팝오버로 간다; 수정 전에도 같았다 — F9 측정). CAPTURE 가 소비한 누름이면 거울 목록에 그 키가 남는데, GTK 자신의 `pressed_keys` 도 똑같이 남으므로(`gtk-4.6.9/gtk/gtkeventcontrollerkey.c:125-133`) 다음 뗌은 한 번만 전달된다 | 손대지 않음 |
| N-248 | 드래그 이미지: X11 전용. 한 번에 하나(qt5·gtk2 와 같은 구조 — 두 목록이 동시에 끌면 창을 같이 쓴다). 끄는 도중 목록을 해제하면 창이 남는다(qt5·gtk2 도 `EndDrag` 에서만 지운다). 합성기 없는 X 에서는 투명 부분에 테마 창 색이 깔린다(GDK4 에 창 모양을 자르는 호출이 없다). 대상에 `csDisplayDragImage` 가 없으면 숨는데, qt5·gtk2 는 이미지 창이 대상을 가려 계속 보인다 | 기록 |

### 수정 후보 — N-241·N-244 (2026-12-26, 사용자 지시: "수정 후보 작업을 진행, N-240 은 이번에 신경쓰지 않음")

위 절에서 수정 후보로 남긴 둘을 고쳤다. 직전 소스는 `scratch/dp/gtk4widgets_s15.pas`·`scratch/dp/n241/gtk4winapi_pre.inc`(N-241 앞), `scratch/dp/gtk4widgets_s16.pas`·`scratch/dp/gtk4winapi_s16.inc`(N-241 뒤 = N-244 앞), 최종은 `scratch/dp/gtk4widgets_s19.pas`.

#### N-241 — `AutoScroll` 폼의 스크롤 막대

**측정**(`scratch/dp/n241/fsm.lpr`: 내용이 넘치는 `AutoScroll` 폼, gtk4·qt5·gtk2): gtk4 는 막대가 보이지 않고(`IsScrollBarVisible` False) 휠과 `VertScrollBar.Position` 대입이 아무 일도 하지 않았다. qt5·gtk2 는 막대가 보이고 스크롤된다.

**원인**: 폼(`TGtk4Window`)은 GtkScrolledWindow 를 갖고 있지만, 막대 정책·범위·위치를 다루는 코드가 모두 "폼이면 건너뜀" 이었다(예전에 클라이언트 크기가 막대를 세지 않아 크기가 진동해서 막아 둔 것).

**수정**(패치 `scratch/patches/n241_form_scrollbars.diff` 212줄, `gtk4widgets.pas`·`gtk4winapi.inc`):

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| 막대 정책·범위·위치 | `GetScrollInfo`·`SetScrollInfo`·`ShowScrollBar` 의 폼 제외를, **디자인 중인 폼만** 제외하는 것으로 바꿨다(LCL 은 디자인 중 스크롤 처리기를 돌리지 않는다 — `lazarus/lcl/include/controlscrollbar.inc:286`) | `gtk4winapi.inc:3714` |
| 스크롤 통지 | 폼의 두 adjustment 에 스크롤 상자와 같은 콜백을 단다. 폼도 `SB_THUMBPOSITION` 을 받는다 | `gtk4widgets.pas:19017`, `gtk4widgets.pas:20350`, `gtk4widgets.pas:11767` |
| 클라이언트 크기 | 정책이 ALWAYS 이고 실제로 보이는 막대의 두께를 뺀다. 수평 막대가 ALWAYS 면 GtkScrolledWindow 의 자연 높이에 막대가 이미 들어 있으므로 비클라이언트 높이는 뷰포트가 아니라 스크롤 창으로 잰다 | `gtk4widgets.pas:19043`, `gtk4widgets.pas:20602`, `gtk4widgets.pas:20647`, `gtk4widgets.pas:20545` |
| 막대가 생기고 사라질 때 | 스크롤 상자와 같은 유휴 콜백이 LCL 의 클라이언트 크기를 다시 맞춘다(폼 제외를 뺐다) | `gtk4widgets.pas:11668` |
| 키 | GtkScrolledWindow 의 `scroll-child` 바인딩(Ctrl+화살표·Page Up/Down·Home/End — `gtk-4.6.9/gtk/gtkscrolledwindow.c:905`)은 막대가 보이면 동작하고 키를 끝낸다. 막대가 생기면서 폼의 키 전달이 달라지지 않도록 방출을 멈춘다 | `gtk4widgets.pas:19035`, `gtk4widgets.pas:20352` |

**결과**(Xvfb, `scratch/dp/n241/out/`):

| 측정 | 결과 |
|---|---|
| 기본 묶음 S0–S15 | 막대가 보이고 클라이언트가 385x300(qt5 386x300). `Position:=100`, 자식·폼 클릭 좌표, 휠, `ScrollInView`, 내용에 따라 막대가 사라지고 생김, 두 막대(385x285), 수평 위치, 손잡이 끌기(50→490, 자식의 화면 위치 일치), `AutoScroll` 끄고 켜기가 qt5 와 같다. 다른 둘은 N-249 |
| 경계(`edge`: 내용이 딱 맞음 / 1픽셀 넘침 / 앵커 / 크기 훑기) | 막대 상태가 qt5 와 같고, 유휴 중 크기 변경·그리기 0회(진동 없음) |
| 수평 막대만(`cx`) | 400x285, 원점 이동 없음. 수동 범위(`AutoScroll=False`, `Range=1000`) 동작. 막대를 숨겼다 다시 보인 뒤 휠 동작 |
| 메뉴 있는 폼(`FSM_MENU=1`) | 같다 |
| 디자인 중(`FSM_DESIGN=1`: 기본·`cx`·`edge`) | 수정 전과 출력이 같다 |
| 키(`keys.sh`: Ctrl+Up/Down, Page Up/Down, Ctrl+Page/Home/End, Down, Tab) | 위치 0 그대로, LCL 키 로그가 수정 전과 같다(N-251) |
| 창 관리자 아래(`fsmwm.sh`, gnome-shell) | 창 관리자의 크기 변경을 qt5 처럼 따라가고 막대가 켜지고 꺼진다, 유휴 중 변화 0 |
| 관문 `scratch/dp/gate_k9/`(첫 번째 교차 검토 반영 뒤) | bigide 오류 0, msgmatrix 전 모드 종료 코드 0, mousematrix 실패 0, IDE 스모크·창 관리자 2회 통과. valsuite 에서 **1픽셀 회귀**가 나왔다(표시 직후 폼 클라이언트 859x619 등 다섯 곳) — 첫 할당 전의 막대(정책 NEVER, 두께 1)를 뺀 것. 정책 검사를 넣고 다시 돌린 valsuite(`scratch/dp/n241/val_a/`)는 k8 과 그 줄들이 같다. 최종 상태의 관문은 아래 k10 |

#### N-244 — 편집형 콤보의 문자 이벤트, 스핀의 `OnChange` 두 번, 빈 스핀

**측정**(`scratch/dp/n244/spk.lpr`: 편집란·스핀·실수 스핀·편집형 콤보에 xdotool 로 키·휠·클릭, gtk4 수정 전·qt5·gtk2):

- 스핀의 값이 한 단계 바뀔 때마다(Up/Down/Page, 휠, 화살표 클릭, 코드의 `Value:=`; 정수·실수 모두) gtk4 는 `OnChange` 가 두 번 — 첫 번째는 `Text = ''` 인 채로 — 왔다. qt5 는 한 번.
- 스핀을 비우고 Return 또는 Tab: gtk4 는 0, qt5·gtk2 는 전 값(5).
- 편집형 콤보에 글자를 치면 gtk4 는 `OnChange` 만 온다. qt5·gtk2 는 `OnUTF8KeyPress`·`OnKeyPress` 가 먼저 온다.

**원인**: (b) GtkSpinButton 은 값의 글을 `gtk_editable_set_text` 로 쓰는데(`gtk-4.6.9/gtk/gtkspinbutton.c:1688`) 그것은 지움 + 넣음이라 `changed` 가 두 번 난다. (c) GTK 의 기본 `input` 은 빈 글을 0 으로 읽는다(`gtk-4.6.9/gtk/gtkspinbutton.c:1654`). (a) 콤보의 delegate `insert-text` 훅은 입력기 순서 보정만 하고 LCL 에 문자를 전달하지 않았다.

**수정**(패치 `scratch/patches/n244_combo_chars_spin_change.diff`, `gtk4widgets.pas` 한 파일):

| 무엇 | 어떻게 | 위치 |
|---|---|---|
| (b) 스핀 `OnChange` | `output` 신호(GTK 가 글을 다시 쓰기 직전)에 표시를 세우고, 그 사이의 **빈 글 `changed`** 는 LCL 에 보내지 않는다. 표시는 넣음의 `changed` 에서, 우리가 부른 호출(`update`·`set_value`·`set_digits`·`set_range`)이 돌아왔을 때, 그 밖에는 다음 이벤트 전에 도는 유휴 소스에서 내린다 | `gtk4widgets.pas:9069`, `gtk4widgets.pas:7814`, `gtk4widgets.pas:9057`, `gtk4widgets.pas:9048` |
| (c) 빈 스핀 | `input` 신호에서 글이 비어 있으면 지금 값을 돌려준다. GTK 가 그 값의 글을 다시 쓴다 | `gtk4widgets.pas:9082` |
| (a) 콤보의 문자 | delegate `insert-text` 에서, 키가 눌린 동안 들어오는 글을 코드 포인트마다 `IntfUTF8KeyPress` → `CN_CHAR` → `LM_CHAR` 로 보낸다(편집란의 `Gtk4EntryDelegateInsertTextCB` 와 같은 방식 — `gtk4widgets.pas:8409`). 처리기가 지우거나 바꾼 글은 방출을 멈추고 다시 넣는다 | `gtk4widgets.pas:16999`, `gtk4widgets.pas:17109`, `gtk4widgets.pas:17164` |
| 〃 타이핑 판정 | 수식 키(Ctrl·Alt) 없는 누름 중이고, 그 키에 글자가 있거나 조합 중(누를 때 또는 지금)일 때만. Shift+Insert 를 누르고 있는 동안의 붙여넣기는 타이핑이 아니다 | `gtk4widgets.pas:17093`, `gtk4widgets.pas:16958` |
| 〃 미뤄 둔 글 | 입력기 커밋 뒤로 미뤘다가 넣는 글(한글 뒤 Space 등)도 그때 문자 이벤트를 낸다. 그 동안 처리기가 쓴 글은 타이핑으로 보지 않는다 | `gtk4widgets.pas:17055`, `gtk4widgets.pas:16875` |

`OnKeyDown` 은 더하지 않았다(gtk4 의 편집란·스핀도 글자 키에는 없다 — 전의 결정). 편집란의 함수는 건드리지 않았다.

**결과**(`scratch/dp/n244/out/`; gtk4 수정 후 / 수정 전 / qt5 / gtk2):

| 측정 | 결과 |
|---|---|
| 스핀 단계(b1 정수 Up·Down·Page, b2 실수, b4 휠·화살표 클릭, b6 `Value:=` 뒤 Up) | 단계마다 `OnChange` 한 번, 값·글이 qt5 와 같다 |
| 스핀에 숫자 입력(b3·b5·b7 — "12" Return Up, "7" Tab, "007" Return) | 문자 이벤트·최종 값이 수정 전과 같다. "007" Return 의 다시 쓰기는 한 번(전에는 두 번) |
| 빈 스핀(c1 Return, c2 Tab, c3 실수 Return, c5 "9" 입력 뒤 Return) | 값이 5 / 5 / 5.25 로 남는다(= qt5·gtk2). c5 는 9 |
| 빈 스핀에서 Up(c4) | 5 로 되돌린 뒤 6(qt5 는 아무 일 없음, gtk2 는 1) — N-256 |
| 콤보에 글자(a1 "xy" Return, a3 "hello" BackSpace·Delete, a6 Shift+A·Space·1·−) | 글자마다 `OnUTF8KeyPress`·`OnKeyPress`·`OnChange` 순서, qt5 와 같다 |
| 처리기가 지우고 바꿈(a2: `OnKeyPress` 가 x 를 지우고 y 를 Z 로, `OnUTF8KeyPress` 가 q 를 지움) | 최종 글 "abcZ", 이벤트가 qt5·gtk2·gtk4 편집란(e1)과 같다 |
| `AutoComplete`(a4), 붙여넣기·`Text:=`·목록에서 고르기(a5) | 완성된 글·붙여넣은 글·코드가 쓴 글에는 문자 이벤트가 없다(= qt5·gtk2) |
| Shift+Insert 를 누른 채(r9) | 문자 이벤트 없음(= qt5·gtk2). gtk4 편집란은 붙여넣은 글자마다 문자 이벤트가 온다(r10, 원래 그렇다 — N-256) |
| 처리기 안에서 `Text:=`(r6) | qt5 와 같은 글("Pz") |
| 따로 띄운 fcitx5 로 한글(키마다 측정 + keymatrix 의 콤보 2묶음·스핀 1묶음, 각 2회) | 최종 글·선택 위치가 수정 전과 같다. 커밋된 글자마다 `OnUTF8KeyPress` 한 번(한글은 `OnKeyPress` 없음), 미뤄 둔 Space 는 `OnUTF8KeyPress`+`OnKeyPress` 한 번 |
| keymatrix 의 N-224 시나리오(스핀·실수 스핀 sA–sH, 콤보 cA–cJ; `scratch/dp/n244/kmcmp.sh`) | 수정 전과 다른 줄은 스핀의 중복 변경 줄이 없어진 것, 빈 스핀 Return 의 값(0 → 5), 콤보의 `UTF8KEY`·`KEYPRESS` 줄이 생긴 것뿐 |
| 재지 못한 것 | 죽은 키·Compose(Xvfb 에 그 자판 배열이 적용되지 않았다 — §7) |
| 관문 `scratch/dp/gate_k10/`(N-241·N-244 최종 상태) | bigide 오류 0. msgmatrix 전 모드 종료 코드 0 — k8 대비 다른 것은 `p12a`·`input` 의 관성 스크롤 표본뿐(`p12c` 는 0줄: k9 의 1픽셀 줄이 없다). mousematrix 실패 0, 실행 결과 차이 0. valsuite 39/40, stderr 1684줄(k8 과 같음); k8 대비 다른 것은 `spinedit_validation` 의 `OnChange` 횟수(2 → 1, 4 → 2 — 의도한 변화), 진행 막대의 타이머 번호, 실행마다 오가는 `treeview_validation`·`wscontrols_validation`(N-254)·`wsdialogs_validation`. IDE 스모크 창 4개, 창 관리자 2회 Alt+F4 로 닫힘 |

#### 남긴 한계 (N-241·N-244)

| 번호 | 내용 | 판단 |
|---|---|---|
| N-241, N-244 | 위 수정으로 해소(N-244 의 "글자 키에 `OnKeyDown` 이 없다"는 전의 결정대로 그대로) | 해소 |
| N-249 | gtk4 의 스크롤 컨테이너(스크롤 상자, 이제 폼도)가 참조와 다른 것 셋: 화면 밖 자식에 `SetFocus` 하면 그 자식이 보이게 스크롤한다(qt5·gtk2 는 그대로), 폼을 넓히면 수평 위치가 0 이 된다(qt5 114, gtk2 1), 수동 범위의 막대를 숨기면 위치가 0 이 된다(qt5·gtk2 는 200 유지). 같은 측정을 `TScrollBox` 로 하면(`scratch/dp/n241/fbox.lpr`) 앞의 둘이 똑같이 나온다 | 스크롤 컨테이너의 기존 성질 — 손대지 않음 |
| N-250 | 폼의 `Canvas` 에 그린 것은 스크롤해도 클라이언트 좌표에 그대로 있다(qt5·gtk2 는 내용과 같이 움직인다). gtk4 `TScrollBox` 도 같다 | 〃 |
| N-251 | `AutoScroll` 폼은 키로 스크롤되지 않는다(qt5·gtk2 는 일부 키에 한 쪽씩 움직인다). GtkScrolledWindow 의 바인딩은 일부러 막았다 — 켜 두면 Ctrl+화살표·Page 키가 폼의 `OnKeyDown`/`KeyPreview` 에 오지 않게 된다. gtk4 `TScrollBox` 도 Ctrl+Down·Ctrl+Page 에 스크롤하지 않는다(원인은 조사하지 않았다) | 수정 전의 키 전달을 지키는 쪽 — §7 |
| N-252 | gnome-shell 아래에서(수정 전후 gtk4 모두): 보이는 폼에 코드로 `Width:=400`(600 에서) 을 줘도 줄지 않는다, `WindowState:=wsMaximized` 가 아무 일도 하지 않는다, 창 관리자로 최대화한 뒤 LCL 의 크기가 500x400 으로 남고 복원한 뒤에야 1600x931 이 된다(qt5 는 맞다) | **뒤에 고쳤다 — 아래 "수정 후보 — N-251(측정만)·N-252·N-253"**. 이 줄의 "`wsMaximized` 가 아무 일도 하지 않는다"는 틀린 표현이었다: 창은 최대화되고 LCL 의 크기 보고가 틀렸다 |
| N-253 | 폼을 만들 때 준 `ActiveControl` 이 표시 뒤 지켜지지 않고 첫 컨트롤이 포커스를 갖는다(`spk.lpr` 측정; qt5·gtk2 는 지킨다). 하네스는 `SetFocus` 를 직접 부른다 | **뒤에 고쳤다 — 아래 절** |
| N-254 | `wscontrols_validation` 의 `step10-paintto-hidden-panel-shown-later` 는 실행마다 오간다: 수정 전 실행 파일 12번 중 6번, 수정 후 12번 중 6번 실패 | 기존의 불안정한 검사 |
| N-255 | (N-241, 코드로 확인) 막대 정책을 바꾼 직후 할당 전까지는 `GetScrollbarVisible`(정책 기준)과 클라이언트 크기(할당된 막대 기준)가 잠깐 어긋난다 — 유휴 콜백이 맞춘다; 경계 측정에서 진동은 없었다. 스크롤 창에 테마가 세로 여백을 주면 막대가 켜진 동안 클라이언트 높이가 그만큼 크게 나온다(기본 테마는 0 — 막대 유무에 따른 높이가 측정에서 같다). 최대화 상태의 크기 보고는 N-252 | 기록 |
| N-256 | (N-244) 남은 차이: 콤보·스핀·편집란 모두, 선택된 글 위에 친 키를 처리기가 지우면 **선택된 글은 지워진다**(GTK 가 `insert-text` 전에 지운다 — `gtk-4.6.9/gtk/gtktext.c:4362`; qt5·gtk2 는 남는다). 선택 위에 치면 빈 글의 `OnChange` 가 한 번 더 온다. 빈 스핀에서 Return/Tab 으로 값이 되돌아올 때 `OnChange` 가 온다(qt5 는 없음), 빈 스핀의 Up 은 5 → 6 이다(qt5 무동작, gtk2 1). `CharCase` 콤보는 대문자로 바뀐 문자의 `OnKeyPress` 가 온다(qt5·gtk2 는 `OnUTF8KeyPress` 만). **gtk4 편집란**은 Shift+Insert 를 누르고 있는 동안의 붙여넣기를 타이핑으로 보고한다(콤보는 아니다) | 편집란 쪽은 손대지 않음 → **2026-12-27: 선택 위에서 지운 키·Shift+Insert 는 고쳤다(§5 "수정 후보 — N-256·N-259·N-260"), 나머지는 N-269** |
| N-257 | (N-244) 입력기 커밋을 `OnUTF8KeyPress` 가 지우거나 바꾸면 다음 조합 시작 때 `Pango-CRITICAL pango_layout_get_cursor_pos` 경고가 두 줄 나온다(격리 fcitx 측정; 글은 맞다). gtk4 편집란도 같다 | 기존 편집란과 같은 성질 — 조사하지 않음 |
| N-258 | (N-244, 코드로 확인) GTK 가 스스로 낸 `output` 뒤에 글이 다시 쓰이지 않았고(값의 글이 이미 같음), 같은 이벤트 처리 안에서 응용이 그 스핀의 글을 코드로 비우면 그 `OnChange` 한 번이 빠진다. LCL API 로는 만들지 못했다(`Value:=` 같은 값 뒤 `Text:=''` 은 둘 다 온다). 콤보의 `ApplyPendingSelStart`·중첩 쓰기 관련 지적은 §6 | 기록 |

### 수정 후보 — N-251·N-252·N-253 (2026-12-26, 사용자 지시: "N-251 은 gtk2 는 어떻게 되어있나, 이후 N-252 N-253 진행"; N-251 은 같은 날 "qt5 의 동작을 따라간다"는 결정으로 구현)

변경 파일은 `lazarus/lcl/interfaces/gtk4/gtk4widgets.pas`(N-252, N-251), `gtk4wsforms.pp`(N-253), `gtk4wscalendar.pp`(N-253 의 관문에서 나온 달력 판정 수정) 셋이다. 되돌림 지점: `scratch/dp/gtk4widgets_s19.pas`(N-252 전)·`scratch/dp/gtk4wsforms_s21.pp`(N-253 전)·`scratch/dp/gtk4widgets_s24.pas`(N-251 전)·`scratch/dp/gtk4wscalendar_orig.pp`, 변경분 `scratch/patches/n252_form_size_state.diff`·`scratch/patches/n253_first_focus.diff`·`scratch/patches/n253_calendar_hittest.diff`·`scratch/patches/n251_key_scroll.diff`. 최종 상태의 사본은 `scratch/dp/gtk4widgets_s26.pas`·`scratch/dp/gtk4wscalendar_s26.pp`.

#### N-251 — `AutoScroll` 폼의 키 스크롤: gtk2·qt5 측정, qt5 방식으로 구현

하네스 `scratch/dp/n251/fsk.lpr`(AutoScroll 폼, `KeyPreview`, 편집란·단추·메모; 키마다 스크롤 위치와 `OnKeyDown` 을 받은 쪽을 찍는다), Xvfb(창 관리자 없음), 시작 위치 가로 300·세로 600. 로그 `scratch/dp/n251/out/`.

| 포커스 | gtk2 | qt5 | gtk4 |
|---|---|---|---|
| 폼(컨트롤 없음) | Page Down/Up 세로, Ctrl+Page 가로, End/Home 맨 아래/위, Ctrl+End/Home 가로 끝. 화살표·Ctrl+화살표는 무동작 | 어떤 키도 스크롤하지 않는다 | 어떤 키도 스크롤하지 않는다 |
| 편집란 | Page Down/Up(±270)·Ctrl+Page(가로)는 스크롤, 화살표·Home/End 는 아님 | Down/Up ±8, Page Down/Up ±286(한 쪽), Alt+Down +8. Left/Right·Home/End·Ctrl 조합은 아님 | 없음 |
| 메모 | 없음 | Ctrl+Down/Ctrl+Up ±8, Alt+Down +8. 나머지는 아님 | 없음 |

폼의 `OnKeyDown` 은 세 위젯셋 모두 모든 경우에 온다(gtk4 편집란의 Space 만 예외 — 기존). 위치는 누적이다(키 사이에 되돌리지 않는다 — Up·Page Up 은 앞 키의 이동을 되돌린 값으로 찍힌다). qt5 의 8 은 `TControlScrollBar.Increment` 의 기본값(막대의 한 단계), 286 은 클라이언트 높이(한 쪽)다: 포커스 컨트롤이 쓰지 않은 키가 부모 스크롤 영역으로 올라가 한 단계/한 쪽 스크롤되는 Qt 의 동작으로 보인다(Qt 소스는 이 저장소에 없어 확인하지 않았다). 참조 둘이 서로 다르다 — 처음에는 그대로 두었고, **사용자 결정(2026-12-26: "gtk2 와는 멀어져도 된다, qt5 의 동작을 따라간다 — 구현이 가능하고 성능상 큰 문제가 없다면")으로 qt5 방식으로 구현했다**(아래).

**qt5 의 규칙(측정으로 정리)**: 하네스 `scratch/dp/n251/fsk2.lpr`(컨트롤 20종; 키마다 폼 위치를 가로 100·세로 200, 스크롤 상자를 100·100 으로 되돌린 뒤 이동량을 찍는다), `run2.sh`·`cmp2.py`, 로그 `scratch/dp/n251/out2/`, 비교표 `scratch/dp/n251/cmp_final.txt`. 포커스 컨트롤과 LCL 이 쓰지 않은 키가 가장 가까운 스크롤 영역(폼 또는 `TScrollBox`)을 화살표는 한 단계(`Increment` 8), Page 키는 한 쪽 움직인다. 처리기가 키를 지우면(`Key := 0`, 컨트롤·폼 어느 쪽이든) 움직이지 않는다. 막대가 없는 폼은 움직이지 않는다. 넘치지 않는 스크롤 상자 안의 편집란은 폼도 움직이지 않는다(가장 가까운 스크롤 영역에서 멈춘다).

| 포커스 | qt5 | gtk4 수정 전 | gtk4 수정 후 |
|---|---|---|---|
| 편집란(폼 위·패널 안·그룹 상자 안·탭 페이지 안) | Down/Up ±8, Page Down/Up 한 쪽(+286 / 시작 위치까지 −200), Alt+·Shift+Down/Up ±8. Left/Right·Home/End·Ctrl 조합·Shift+Page 는 아님 | 없음 | qt5 와 같다(한 쪽은 +285) |
| 스크롤 상자 안의 편집란 | 같은 키가 **상자**를 움직인다(±8, 한 쪽 ±84); 폼은 그대로 | Page 키만 상자를 움직였다(GtkScrolledWindow 의 바인딩, ±76) | qt5 와 같다(한 쪽 ±85) |
| 단추·체크 상자·토글 단추 | Page Down/Up 만 | 없음 | qt5 와 같다 |
| 메모 | Ctrl+Down/Up ±8, Alt+Down/Up ±8 | 없음 | Alt+Down/Up ±8. Ctrl+Down/Up 은 GtkTextView 가 문단 이동에 쓴다 — 그대로(N-264) |
| 스핀·슬라이더·콤보(편집형·목록형) | 없음(목록형 콤보만 Left/Right ±8) | 없음 | 없음(제외 목록) |
| 트리·그리드 | 없음 | 없음 | 없음 |
| 처리기가 키를 지움 / `AutoScroll` 없는 폼 / 넘치지 않는 상자 | 없음 | 없음 | 없음 |
| 라디오 단추·탭 컨트롤의 탭·목록 상자·리스트 뷰 | 일부 화살표 조합이 ±8(라디오: Ctrl/Alt/Shift+화살표, 탭: Down/Up 과 조합, 목록 상자·리스트 뷰: Left/Right 등) | 없음 | Page 키만 qt5 와 같다. 화살표 조합은 따르지 않았다(N-264) |

원인(수정 전): gtk4 는 폼의 GtkScrolledWindow 가 가진 키 바인딩을 일부러 막아 두었고(N-239·N-241), 쓰이지 않은 키로 스크롤하는 경로가 없었다.

수정(`gtk4widgets.pas`):
- `Gtk4KeyScrollsParent`(`gtk4widgets.pas:2669`): 키를 받은 컨트롤에서 위로 가장 가까운 `TScrollingWinControl` 을 찾아, 그 방향의 막대가 보이면(`gtk4widgets.pas:2726`) `LM_VSCROLL`/`LM_HSCROLL`(`SB_LINEUP/DOWN`, `SB_PAGEUP/DOWN`)을 보낸다 — 막대를 누른 것과 같은 LCL 경로(`TControlScrollBar.ScrollHandler`)라 `Increment`·`Page`·범위 제한이 그대로 적용된다. 대상 키는 화살표(편집란의 Ctrl+화살표 제외)와 수식 키 없는 Page Up/Down. 스핀·슬라이더·콤보는 제외(`gtk4widgets.pas:2683`), Super/Hyper/Meta 가 눌린 키 제외(`gtk4widgets.pas:2695`), 디자인 중인 대상 제외. 사이에 스스로 스크롤하는 부모(막대가 보이는 `TCustomControl`)가 있으면 그쪽 몫으로 남긴다(`gtk4widgets.pas:2711`).
- 부르는 곳은 "자식이 이미 받은 키의 사본이 부모 컨트롤러에 온 자리" 둘(`gtk4widgets.pas:2891`·`gtk4widgets.pas:2935`, `Gtk4KeyCopyScrollsParent` `gtk4widgets.pas:2747`)과, 한 줄 편집란이 쓰지 않는 Up/Down 을 먹던 자리(`gtk4widgets.pas:8261` — 전에도 먹었고, 이제 먹으면서 스크롤한다). 사본이 부모에 왔다는 것은 컨트롤의 GTK 위젯이 그 키를 쓰지 않았다는 뜻이다.
- LCL 이 쓴 키(처리기가 지움, 메뉴 단축키)는 스크롤하지 않는다: 메모처럼 LCL 이 쓴 키도 GTK 에 넘기는 컨트롤이 있어, 전달한 쪽이 "LCL 이 썼다"를 사건에 적어 둔다(`Gtk4KeyNoteHandled` `gtk4widgets.pas:2608`; 캡처 단계 전달분은 `FCapturedKeyHandled`). 입력기가 같은 사건을 다시 넣어도 한 번만 스크롤한다(`Gtk4KeyDeliveredScrolled` `gtk4widgets.pas:2589`).
- 성능: 쓰이지 않은 화살표·Page 키를 누를 때만 부모 사슬을 한 번 훑는다. 다른 키·다른 경로에는 비교 한두 번이 더해질 뿐이다.

수정 후 측정: 위 표(컨트롤 20종 × 키 30여 개, 옵션 `eat`·`formeat`·`noauto`·`nobfar`·`more`). 메모에서 처리기가 지운 Alt+Down: 첫 구현 +8(틀림) → 0(qt5 와 같다). 따로 띄운 fcitx5(한글 활성, `scratch/dp/n251/fx2.sh`)에서 스크롤 상자 안 편집란: 조합(ㄱ·ㅏ) 뒤의 Down +8, Page Down +85 — 한 번씩. 기존 gtk4 의 다른 움직임(포커스가 옮겨 가며 그 컨트롤이 보이게 스크롤되는 것 — N-249, 스크롤 상자 안에서 Ctrl+Page 가 상자를 가로로 움직이는 것)은 수정 전후가 같다.

**달력 판정 수정(N-253 의 관문 k11 에서 나옴)**: `calendar_validation` 의 머리글 왼쪽 판정이 두 단계에서 `cpTitleMonth` → `cpTitle` 로 바뀌었다. 원인: N-253 뒤로 달력(`TabStop=False`)이 첫 포커스를 받지 않고, 그 상태에서 날짜를 바꾸면 그 자리의 pick 이 달 이름 레이블이 아니라 그것을 담은 GtkStack 을 준다 — `HitTest` 는 GtkLabel 만 달/연으로 보았다. 머리글의 GtkStack 은 달 이름 하나뿐이라(`gtk-4.6.9/gtk/gtkcalendar.c:584`) GtkStack 이면 `cpTitleMonth` 로 답한다(`gtk4wscalendar.pp:152`). 수정 후 로그는 N-253 전(k10)과 같다.

#### N-252 — 창 관리자 아래 폼의 크기: 코드로 줄이기, 최대화·전체 화면의 크기 보고

하네스 `scratch/dp/n252/fwm.lpr`(500x400 폼과 오른쪽에 앵커된 편집란; 단계마다 LCL 크기·클라이언트·`WindowState`·`GetWindowRect`·`OnResize`/상태 변경 횟수·편집란 폭과 X 창의 크기·`_NET_WM_STATE` 를 찍는다), `run.sh`(격리한 gnome-shell, Xvfb :98). 수정 전 실행 파일 `fwm_gtk4pre`.

수정 전 측정:

| 단계 | gtk4 수정 전 | qt5·gtk2 |
|---|---|---|
| `Width:=400`(600 에서) | X 창 600 그대로, LCL `Width` 400, 클라이언트 600 | 400 |
| `SetBounds(…,300,200)` | X 700x200(폭 유지) | 300x200 |
| `ClientWidth:=350` | LCL `Width` 가 **1** 이 된다(낡은 클라이언트 폭으로 계산) | 350 |
| `WindowState:=wsMaximized` | X 창은 1600x931 로 최대화되고 상태도 maximized 인데 **LCL 크기·클라이언트가 600x350 그대로**, `OnResize` 없음, 앵커된 편집란 250 그대로 | 1600x931, 편집란 1250 |
| 창 관리자로 최대화 | 같다 | 〃 |
| 창 관리자로 복원 | LCL 크기가 그때 1600x931 이 되고 X 는 600x350 — 다음 크기 변경까지 틀린 채 | 600x350 |
| `wsFullScreen` | LCL 크기 그대로 | 1600x1000 |

원인 둘:

1. `TGtk4Window.SetBounds` 에 "실현된 창은 폭을 줄이지 않는다"는 블록이 있었다(초기 세션에서 IDE 메인 바의 높이 진동을 막으려고 넣은 것, 커밋 `ae41ff1`).
2. 폼의 크기·클라이언트를 창의 **기본 크기**에서 읽는데, GTK 는 최대화·전체 화면·타일 상태에서는 기본 크기를 갱신하지 않는다(`gtk-4.6.9/gtk/gtkwindow.c:4249` `should_remember_size`, `:4710`). 상태 통지(`Gtk4WindowStateNotifyCB`)는 LCL 상태가 이미 같으면 그냥 나간다. 이 부분은 앞의 한계 **N-85·N-193·N-194** 와 같은 뿌리다.

수정(`gtk4widgets.pas`):

| 무엇 | 어디 |
|---|---|
| 폭 유지 블록을 뺐다 — 작은 폭도 그대로 적용한다 | `gtk4widgets.pas:20696` |
| `TGtk4Window.StateSize`: 창이 매핑되어 있고 최대화·전체 화면·타일이면 **할당된 크기**를 준다(그 밖에는 False = 기본 크기) | `gtk4widgets.pas:19435` |
| `getClientRect`·`getClientBounds` 가 그 크기를 쓴다 | `gtk4widgets.pas:20574`, `gtk4widgets.pas:20626` |
| `SetBounds`: 그 상태에서는 `set_default_size` 를 하지 않는다(기본 크기 = 돌아갈 크기), 적용하지 않은 메뉴 오버헤드도 기록하지 않는다. 끝의 크기 보고는 기본 크기 대신 검사를 예약한다 | `gtk4widgets.pas:20706`, `gtk4widgets.pas:20709`, `gtk4widgets.pas:20754` |
| `Gtk4WindowNotifyDefaultSizeCB`: 그 상태에서는 기본 크기를 폼에 보고하지 않는다 | `gtk4widgets.pas:20096` |
| GdkSurface `layout` 신호 → 유휴 검사 `CheckStateSize`: 창의 실제 크기가 폼의 크기와 다르면 `LM_SIZE`(최대화/전체 화면/복원 종류, 높이에서 메뉴 오버헤드를 뺀 값)를 보낸다. 폼과 GTK 의 상태가 아직 다르면 손대지 않는다(상태 통지의 몫). 숨은 창·디자인 중인 폼·최소화는 제외. 유휴 소스는 `DetachEvents`·`Destroy` 에서 지운다 | `gtk4widgets.pas:19472`, `gtk4widgets.pas:19488`, `gtk4widgets.pas:19803` |
| 상태 통지에서도 검사를 예약한다 | `gtk4widgets.pas:18934` |

수정 후 측정(gnome-shell; 로그 `scratch/dp/n252/out/`):

| 실행 | 결과 |
|---|---|
| a(`W600 W400 H250 W700 SB300 CW350 MAX NORMAL WMMAX WMRESTORE WMSIZE`) | 400 / 300x200 / 350 이 X 창과 LCL 양쪽에 그대로 적용된다. 최대화 1600x931·편집란 1250, 복원하면 350x200 |
| b(앵커; `MAX NORMAL WMMAX WMRESTORE FULL NORMAL WMSIZE WMMIN WMACT`) | 최대화·창 관리자 최대화 1600x931, 전체 화면 1600x1000, 복원은 매번 600x350, `OnResize` 는 단계마다 한 번 |
| c(최대화 중 `Width:=700`·`Height:=250`) | 최대화 크기 그대로, 복원하면 500x400 — gtk2 와 같다(qt5 는 이 순서에서 상태가 normal 로 어긋난다) |
| d(`startmax`, 최소화, 숨김/표시) | 최대화로 시작하면 1600x931. 최대화한 폼을 숨겼다 보이면 1600x931 로 돌아온다(수정 전에는 1x1 로 남았다). 숨어 있는 동안의 1x1 은 그대로 — N-259 |
| IDE(`tools/parity/idewm.sh`, 그리고 메인 바를 1200·700 폭으로 줄이고 옮긴 뒤 재시작하는 `scratch/dp/n252/idewm2.sh`) | 메인 바 `0,69 1600x90` 그대로(k10 출력과 같다). 1200x90, 700x117(줄바꿈)로 줄인 크기가 유지되고 재시작 뒤 같은 자리·크기로 온다 — 폭 유지 블록이 막던 진동은 나오지 않았다 |
| 창 관리자 모드 17개(`scratch/dp/n252/wmreg.sh`: `p10-*` 15개, `p12iw`, `p12j`; 수정 전 로그 `scratch/dp/n252/wmref/`, 수정 후 `wmnew/`) | 모두 종료 0. 11개는 같다. 달라진 것: `p10-full`·`p10-minsize`·`p10-startmax`(LCL 크기가 실제 크기 — N-85 의 크기 부분 해소), `p10-resize`("250x150 으로 줄임"·"숨기고 360x200" 이 세 테두리 종류(두 번씩) 모두 그대로 적용; 고정 크기 테두리의 최소·최대 힌트도 그 값), `p12j`(최대화한 폼의 클라이언트 1600x907/1600x931 — N-193 해소; 단추 클릭 두 줄은 옛 기준 로그가 단추 마우스 패치 전 것이라 달랐다 — k10 의 `p12j` 는 이미 같다), `p10-startmin`(X 정보 한 토막이 더 찍힌 것뿐, LCL 값 같음) |

#### N-253 — 표시할 때의 첫 포커스(`ActiveControl`, 탭 순서)

하네스 `scratch/dp/n253/fac.lpr`(편집란·스핀·단추·메모·콤보·패널 안 편집란; 표시 뒤의 `Screen.ActiveControl`/폼의 `ActiveControl`, `OnEnter` 순서, F5 를 받은 컨트롤), `run.sh`·`run2.sh`·`run3.sh`(Xvfb), `runwm.sh`(gnome-shell).

수정 전: gtk4 는 만들 때·`OnShow` 에서 준 `ActiveControl` 을 무시하고 늘 첫 컨트롤(편집란)에 포커스를 줬다. **`TabOrder`·`TabStop=False` 도 무시했다**(qt5·gtk2 는 스핀, gtk4 는 편집란) — 처음 기록(N-253)보다 넓다.

원인: 포커스 위젯이 없는 창을 보이면 GTK 가 첫 포커스 가능 위젯을 고른다(`gtk-4.6.9/gtk/gtkwindow.c:3880`). 그 통지가 "이 컨트롤이 포커스를 가졌다"로 LCL 에 가서(`gtk4widgets.pas:3610`) 폼이 원한 컨트롤을 덮어썼다.

**(2026-12-27 재수정: 창을 보이기 전이 아니라 창의 `map` 뒤에 준다 — 보이기 전에 주면 입력기가 끊긴다. 다음 절 "N-253 재수정".)** 수정(`gtk4wsforms.pp:448`): `TGtk4WSCustomForm.ShowHide` 가 창을 보이기 전에, 창에 포커스 위젯이 없을 때(= GTK 가 고를 바로 그 경우)만, 폼의 `ActiveControl`(없으면 탭 순서의 첫 컨트롤 — `TCustomForm.FindDefaultForActiveControl` 과 같은 `FindNextControl(nil, True, True, False)`)에 포커스를 준다. 디자인 중인 폼·부모가 있는 폼은 제외.

수정 후 측정: 22개 시나리오(지정 없음, 만들 때 6종, `OnShow` 2종, `OnShow` 의 `SetFocus`, 표시 뒤 지정 2종, `TabOrder`, `TabStop`, 숨김/표시 3종, 두 번째 폼·모달 폼 각 2종, 포커스 받을 컨트롤이 없는 폼)가 **gtk4 = qt5 = gtk2**(Xvfb). gnome-shell 아래 11개 시나리오도 셋이 같다. 로그 `scratch/dp/n253/out/`.

#### 관문

| 관문 | 상태 | 결과 |
|---|---|---|
| k11 | N-252 + N-253(교차 검토 수정 포함, `scratch/dp/gtk4widgets_s23.pas`) | bigide 오류 0; msgmatrix 전 모드 종료 코드 0(`p12e` 의 창 660x480 → 620x480 은 qt5·gtk2 와 같아진 것 — 의도; `input`·`p12a` 는 관성 스크롤 표본 값); mousematrix 실패 0; valsuite 39/40(전과 같다), 로그 차이: `autosize_repro`·`constraints_validation`(폼이 이제 줄어든다 — 의도), **`calendar_validation`(위 달력 판정 — 고침)**, `toolbar_validation` 그리기 횟수 18 → 12(따로 2회씩 다시 돌려 수정 전후 모두 18 — 관문 중에 다른 측정을 돌린 내 탓의 부하 변동), 나머지는 포인터 값·알려진 흔들림; IDE 창 4개, 창 관리자 아래 메인 바 `0,69 1600x90` ×2 |
| k12 | 위 + 달력 판정 + N-251(교차 검토 수정 포함, `scratch/dp/gtk4widgets_s26.pas`) | bigide 오류 0; msgmatrix 전 모드 종료 코드 0, k11 과의 로그 차이는 `p12a`·`input` 의 관성 스크롤 표본 값뿐(`keys`·`p12c`·`p12d`·`p7` 차이 0줄); mousematrix 실패 0; valsuite 39/40, `calendar_validation` 이 k10 과 다시 같다, `toolbar_validation` 은 기준과 12줄 차이 그대로(k11 과는 같다), `treeview_validation` 은 기준 로그와 같아졌다(k10·k11 은 `OnChange node=nil` 한 줄이 없었다 — 흔들리는 단계); IDE 창 4개, 메인 바 `0,69 1600x90` ×2, Alt+F4 로 닫힘 |

결과물: `scratch/dp/gate_k11/`·`scratch/dp/gate_k12/`. 창 관리자 모드(`scratch/dp/n252/wmreg.sh`)는 N-252 뒤에 돌렸고, N-251 은 폼 크기 코드를 건드리지 않아 다시 돌리지 않았다.

#### 남긴 한계 (N-251·N-252·N-253)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-251 | 위 수정으로 qt5 의 규칙을 따른다(편집란·단추류·메모의 Alt+화살표·스크롤 상자). 남은 차이는 N-264 | 해소(일부 N-264) |
| N-252, N-253 | 위 수정으로 해소. N-85 의 크기 부분과 N-193 도 같이 해소(측정; 위치는 N-260). N-194(창 관리자 최대화 때의 `LM_SIZE` 가 메뉴 높이를 포함)는 뒤따르는 유휴 검사가 메뉴 오버헤드를 뺀 값으로 다시 보낸다 — 메뉴 폼을 `WindowState` 로 최대화한 값은 `p12j` 로 쟀고(1600x907), 메뉴 폼을 창 관리자로 최대화하는 조합은 재지 않았다 | 해소 |
| N-259 | 최대화한 폼을 숨기면 숨어 있는 동안 LCL 크기가 1x1 이다(수정 전부터; qt5·gtk2 는 1600x931 유지). 다시 보이면 이제 맞는 크기로 돌아온다 | 기존 — 원인 조사하지 않음 → **2026-12-27 해소**(다음 절) |
| N-260 | 최대화·전체 화면 중의 LCL `Left/Top` 은 정상 상태 값 그대로다(100,100; qt5·gtk2 는 0,32) | 범위 밖(위치 보고) — 기록 → **2026-12-27 해소**(최대화; 전체 화면은 qt5 도 그대로 — 다음 절) |
| N-261 | (코드로 확인) 상태가 바뀌는 순간 `Gtk4WindowStateNotifyCB` 가 먼저 보내는 `LM_SIZE` 는 그 순간의 할당(전 상태의 크기일 수 있고 메뉴 높이 포함)이다 — `OnWindowStateChange` 처리기가 새 상태 + 전 크기를 볼 수 있다. 곧바로 유휴 검사가 맞춘다(측정에서 `OnResize` 는 단계마다 한 번). 표시 직후의 `Gtk4PostShowResizeCB`(`gtk4wsforms.pp:331`)도 기본 크기를 복원 종류로 보낸다 — 최대화로 시작한 폼의 최종 상태·크기는 맞다(측정 d, `p10-startmax`) | 기록 |
| N-262 | (코드로 확인, 재지 못함) GTK 가 제목 표시줄을 스스로 그리는 환경(Wayland 의 클라이언트 쪽 장식)에서는 창의 할당에 제목 표시줄이 들어 있다. 기본 크기도 같으므로(`gtk-4.6.9/gtk/gtkwindow.c:3571` 은 그림자만 뺀다) 수정 전 경로와 같은 성질이다. X11 + gnome-shell 은 서버 쪽 장식(`_GTK_FRAME_EXTENTS` 없음) | 미확인 |
| N-264 | (N-251) qt5 와 남은 차이: ① 라디오 단추의 Ctrl/Alt/Shift+화살표, 탭 컨트롤 탭의 Down/Up, 리스트 뷰의 Down·Left/Right, 목록 상자·목록형 콤보의 Left/Right 는 qt5 에서 ±8 스크롤하지만 gtk4 는 하지 않는다 — gtk4 에서는 그 키를 GTK 위젯이 쓰거나(목록·탭·GtkTextView 의 Ctrl+Down/Up) LCL 이 포커스 이동에 쓴다(단추류의 화살표). ② 목록 상자의 Alt+Down: qt5 +23, gtk4 +8; Alt+Up: qt5 0, gtk4 −8. ③ 한 쪽의 크기가 1px 다르다(286 / 285, 상자 84 / 85). ④ 스크롤 상자 안 편집란의 Ctrl+Page 는 gtk4 에서 상자를 가로로 움직인다(GtkScrolledWindow 의 바인딩 — 수정 전부터; qt5 는 무동작) | 기록 — 따르지 않음 → **2026-12-27 ④ 해소**, ①②③ 은 그대로(§5 "수정 후보 — N-264·N-268·N-269") |
| N-265 | (N-251, 코드로 확인, 재지 않음) 사이에 낀 스스로 스크롤하는 부모(막대가 보이는 `TCustomControl` 안의 컨트롤)는 전처럼 그 부모의 GtkScrolledWindow 가 Page 키를 받게 남겼다 — 그 조합은 만들지 못해 재지 않았다. `OnScroll` 류 처리기가 스크롤 도중 스크롤 대상을 `Free` 하면 위험한 것은 막대를 끄는 경로와 같다(LCL 의 `TControlScrollBar.SetPosition` 이 `ScrollBy` 뒤에 자신을 다시 읽는다) | 기록 |
| N-263 | (N-253, 코드로 확인) 첫 포커스를 창이 매핑되기 전에 준다 — 전 창의 컨트롤이 받는 `OnExit`/`OnEditingDone` 이 새 창이 화면에 나오기 직전에 온다(전에는 같은 `ShowHide` 안에서 매핑 직후). 그 처리기가 보이는 중인 폼을 `Free` 하면 위험한 것은 바로 위의 메뉴 블록·기존 경로와 같다 | 기록 → **2026-12-27 재수정으로 바뀜(다음 절의 N-263 줄)** |

### 수정 후보 — N-256·N-259·N-260 + N-253 재수정 (2026-12-27, 사용자 지시: "N-256 N-259 N-260 을 신중하게 진행")

대상은 TODO J 절에 적혀 있던 범위다: N-256 = ① 선택 위에서 처리기가 지운 키가 선택을 지움 ② gtk4 편집란이 Shift+Insert 붙여넣기를 타이핑으로 보고, N-259 = 최대화한 폼을 숨긴 동안 LCL 크기 1x1, N-260 = 최대화 중 `Left/Top`. N-256 줄에 같이 적혀 있던 작은 차이(빈 스핀의 Return/Tab·Up, `CharCase` 콤보)는 손대지 않았다(N-269). 작업 중 **N-253(첫 포커스) 수정이 입력기를 끊는 회귀**를 찾아 같이 고쳤다(아래 "N-253 재수정").

#### N-256 — 선택 위에 친 글자 (편집란·스핀·편집 가능한 콤보)

**수정 전 측정**(`scratch/dp/n256/`: `spk.lpr`, `scen1.sh`, `cmp.py`; "abc" 전체 선택 뒤 `OnKeyPress` 가 지우는 x):

| | qt5 | gtk2 | gtk4 수정 전 |
|---|---|---|---|
| 지운 키 뒤 글·선택 | "abc"[0+3] | "abc"[0+3] | ""[0+0], 빈 글의 `OnChange` 한 번 |
| 처리기가 보는 글 | "abc"[0+3] | "abc"[0+3] | ""[0+0] |
| 받은 키(7)로 바꾸기의 `OnChange` | "7" 한 번 | "", "7" 두 번(편집란) | "", "7" 두 번 |
| Shift+Insert 를 누른 채(편집란·스핀) | 문자 이벤트 없음 | 없음 | 붙여넣은 글자마다 `OnUTF8KeyPress`·`OnKeyPress` |

**원인**: GtkText 는 글자를 넣기 전에 선택을 먼저 지우고(`gtk-4.6.9/gtk/gtktext.c:4363`, `gtk_text_enter_text`) 그 다음에 `insert-text` 를 낸다. LCL 의 문자 이벤트는 그 `insert-text` 훅에서 나가므로 처리기가 볼 때는 이미 지워져 있었다. Shift+Insert 는 편집란의 키 기록(`FDelegateKeyPending`)이 "글자를 낼 수 있는 키"로 세었다(콤보는 원래 세지 않았다).

**수정**(`gtk4widgets.pas`, 패치 `scratch/patches/n256_n259_n260_gtk4widgets.diff`):

- 레코드 `TGtk4SelHold`(`gtk4widgets.pas:304`)와 루틴 `Gtk4SelHold*` — 편집란(`TGtk4Entry`, 스핀 포함)과 콤보(`TGtk4ComboBox`)가 같이 쓴다.
  - 키 누름(위임 GtkText 의 CAPTURE 컨트롤러): 제 글자가 있는 키이고 조합 중이 아니며 선택이 있으면 무장한다(`Gtk4SelHoldKeyPress`, `gtk4widgets.pas:7939`).
  - 위임의 `delete-text`: 무장 뒤 첫 변경이 정확히 그 선택의 삭제이면 방출을 멈추고 범위·캐럿 쪽·글의 해시·전체 길이를 적는다(`Gtk4SelHoldDelete`, `gtk4widgets.pas:7956`). 글의 사본은 두지 않는다(암호 편집란).
  - `insert-text` 훅: 삽입이 진행되는 모든 출구에서 미뤄 둔 삭제를 먼저 한다(`OnChange` 는 삽입이 한 번만 낸다) — 처리기가 글·선택을 바꿨으면 지우지 않고 글자는 현재 캐럿에 넣는다. 글자가 거부되면(처리기가 지움, `NumbersOnly`) 선택이 그대로 있을 때만 다시 선택을 예약한다(`Gtk4SelHoldKeep`, `gtk4widgets.pas:8014`).
  - 높은 우선순위 유휴(`Gtk4SelHoldEnd`, `gtk4widgets.pas:8032`): 삽입이 뒤따르지 않은 삭제는 그때 한다. 거부된 경우 GtkText 가 방출 뒤 선택을 접으므로(`gtk_text_enter_text` 끝의 `gtk_text_set_selection_bounds`) 원래 캐럿 쪽을 지켜 다시 선택한다.
  - X11 의 PRIMARY 선택 경합: 선택을 접으며 내놓은 소유권의 통지가 새 선택의 소유 주장보다 늦게 오면 GTK 가 선택을 한 번 더 접는다(`gtk-4.6.9/gtk/gtktext.c:658`, 측정: 대부분의 실행). 0.5초·3회 한도로 `notify::selection-bound`/`notify::cursor-position` 에서 다시 선택한다(`Gtk4SelHoldNotify`, `gtk4widgets.pas:8079`).
- 콤보는 삭제 쪽 `changed` 를 `FSelSkipChanged` 로 건너뛴다(`gtk4widgets.pas:16422`); 편집란은 기존 `FSuppressChanged`.
- Shift+Insert(KP 포함)는 조합 중이 아니면 타이핑으로 세지 않는다(`gtk4widgets.pas:8202`).
- `TGtk4Entry.DetachEvents` 가 유휴를 지우고 위임에 건 처리기를 끊는다(`gtk4widgets.pas:8997`); 콤보도 유휴를 지운다.

**수정 후 측정**(`scratch/dp/n256/out/`; `LOOSE=1 python3 cmp.py qt5 gtk4`): 시나리오 s1–s12 × 편집란·콤보·스핀 36개 가운데 31개가 qt5 와 같다. 다른 5개는 이 수정과 무관한 기존 차이다 — s12(qt5 만 Delete 에 `OnKeyPress #127`), spin s9(스핀에 Shift+Insert: gtk4 "555"→100, qt5 "55" — 수정 전과 같음, 원인 조사하지 않음), spin s11(`ClearSelection` 의 `OnChange`). 지운 키 뒤 글·선택·처리기가 보는 글이 세 컨트롤 모두 qt5 와 같고("abc"[0+3], 뒤쪽 선택 [2+1] 포함), 바꾸기의 `OnChange` 는 한 번, Shift+Insert 는 문자 이벤트가 없다. 반복: `rep.sh` 콤보 8+5회·편집란 8+5회·스핀 4회 모두 같은 결과. N-244 시나리오(`scratch/dp/n244/scen.sh`·`scen2.sh`, N-244 때의 로그 대비)는 선택 위 입력의 빈 글 `OnChange` 가 없어진 것, 지운 키 뒤 글이 남는 것(r2·r3), 시작 때의 포커스 줄(`ACTIVE0`, N-253)만 달라졌다. 따로 띄운 fcitx5(한글 활성): 조합·커밋 결과가 N-244 때의 바이너리와 같다.

처리기가 글·선택을 바꾸는 경우(`cx.sh`; 교차 검토에서 나온 것):

| 시나리오 | qt5 | gtk2 | gtk4 수정 전 | gtk4 |
|---|---|---|---|---|
| cx1 전체 선택, x 에 `Text:='abcd'` 하고 지움 | "abcd"[4+0] | "abcd"[0+0] | ""[0+0] | "abcd"[3+0] |
| cx2 전체 선택, 7 에 `Text:='vwxyz'` 하고 받음 | "vwxyz7" | "7vwxyz" | "7" | "7vwxyz" |
| cx4 전체 선택, z 에 `Text:='P'` 하고 받음 | "Pz" | "zP" | "zP" | "zP" |
| cx5 전체 선택, x 에 `SelLength:=0` 하고 지움 | "abc"[0+0] | "abc"[0+0] | — | "abc"[3+0] |

qt5 와 남은 차이는 `Text:=` 뒤 캐럿 위치(qt5 끝, gtk4·gtk2 처음)에서 온다 — N-268.

메모(`TMemo`, `spm.lpr`): 선택 위에서 지운 키가 선택을 지우지 않는다(수정 전부터; 메모는 키를 GTK 보다 먼저 LCL 에 준다). 바꾸기의 `OnChange` 가 두 번인 것은 gtk2 와 같고 qt5 와 다르다(N-269).

#### N-259 — 최대화한 폼을 숨기면 1x1

**수정 전 측정**(`scratch/dp/n259/`: `fwm.lpr`, `run.sh`; 따로 띄운 gnome-shell): 최대화 → `Hide` 에서 LCL 크기 1x1, `Show` 뒤 `RestoredWidth/Height` 가 1x1(qt5·gtk2 는 1600x931 유지, 복원 크기 500x400). 추적(`trace`): 숨길 때 `Gtk4WindowStateNotifyCB` 가 `SIZE_RESTORED` 0x0 을 보낸다 — 숨은 창은 GTK 가 "최대화 아님"으로 답하고 할당이 없다.

**수정**: `Gtk4WindowStateNotifyCB` 는 매핑되지 않은 창의 상태 통지로 폼에 알리지 않는다(`gtk4widgets.pas:18949`); 할당이 아직 없으면(0 이하) 폼이 가진 크기로 상태만 알린다.

**수정 후**: 최대화 → `Hide` 1600x931@0,32 유지, `Show` 뒤 그대로(`OnResize` 추가 없음), 복원 크기 500x400@100,100. 숨긴 동안 상태를 바꾼 경우(`HIDE MAX SHOW`, 최대화 뒤 `HIDE NORMAL SHOW`)는 모든 단계가 gtk2 와 같다(qt5 는 숨긴 동안의 `wsNormal` 을 무시하고 최대화로 남는다 — 따르지 않음, N-271).

#### N-260 — 최대화 중 `Left/Top`

**수정 전**: 최대화해도 `Left/Top` 이 100,100(qt5·gtk2 는 창이 놓인 0,32). 전체 화면은 qt5 도 그대로 둔다.

**수정**:

- `TGtk4Window.CheckSendLMMove`(`gtk4widgets.pas:21400`): GTK 가 최대화이고(최소화·전체 화면 아님) 폼도 `wsMaximized` 이면 위치를 보고한다(`MaxPlace`, `gtk4widgets.pas:21429`). 돌아갈 자리는 LCL 이 그 상태에서 건드리지 않는 `RestoredLeft/Top` 이다.
- 코드가 정상 상태를 요청해 돌아올 때(`FPlacePending`+`FNormalAsked`)는 `RestoredLeft/Top` 에 놓고(`gtk4widgets.pas:21448`) 그 좌표를 `LM_MOVE` 로 알린다.
- 최대화 중 `SetBounds` 로 준 위치는 적용하지 않고 창이 있는 자리를 다시 알린다(`TGtk4Window.PlaceFrame`, `gtk4widgets.pas:19569`).
- 최대화한 창의 위치 보고는 위치만 알린다: `TWinControl.WMMove` 는 크기를 `GetWindowSize` 에서 가져오는데(`lazarus/lcl/include/wincontrol.inc:6984`) 폼의 `GetWindowSize` 는 GTK 기본 크기 = 최대화 중에는 돌아갈 크기다. 그 전달 동안 한 번만 폼의 LCL 크기를 답한다(`FMovePlaceOnly`, `gtk4widgets.pas:21490`; `gtk4winapi.inc:4385`, 패치 `scratch/patches/n260_getwindowsize_place_only.diff`).

**수정 후 측정**(`scratch/dp/n259/out/gtk4_w1.log`·`w2`·`v1`–`v4`, qt5·gtk2 같이):

| 단계 | qt5 | gtk2 | gtk4 |
|---|---|---|---|
| `WindowState:=wsMaximized` / 창 관리자 최대화 | 1600x931@0,32 | 같음 | 같음 |
| 정상으로(코드 / 창 관리자) | 500x400@100,100 | 같음 | 같음(X 위치도 같음) |
| 최대화 중 `Left:=50` | 0,32 유지, 크기 변화 없음 | 같음 | 같음 |
| 최대화 중 `SetBounds(300…)` 뒤 정상 | 상태만 정상이 되고 1600x931@0,32 에 남는다 | 1200x689@200,112 | 1200x689@100,100 |
| 최대화로 시작(`startmax`) → 정상 | (위 qt5 문제와 같음) | 500x400@100,100 | 500x400@100,100 |
| 전체 화면 | `Left/Top` 유지 | 0,0 | 유지(= qt5) |

창 관리자 회귀(`scratch/dp/n259/wmreg2.sh`, msgmatrix 17모드, N-252 뒤 로그 대비): 14모드 차이 0줄, `p10-full`·`p10-minsize`·`p10-startmax` 는 최대화 줄의 `lcl=(…)` 위치가 (0,32) 로 바뀐 것뿐이고 qt5 로그의 값과 같다(`wmdiff.sh`). 최종 소스로 두 번 돌려 같은 결과.

#### N-253 재수정 — 첫 포커스는 창이 매핑된 뒤에

**찾은 경위**: N-256 을 fcitx5 로 확인하다가 새 빌드에서 한글이 켜지지 않았다(영문이 그대로 들어감). 스냅샷으로 이분: `gtk4widgets_s21`(N-253 전) 정상, `s23`(N-253 뒤)부터 끊김 — 관문 k11·k12 를 통과한 상태다(관문에 입력기 측정이 없다).

**원인**: N-253 은 창을 보이기 **전에** 첫 컨트롤에 포커스를 주었다. 그때는 자식 위젯이 실현(realize)되지 않아 GtkText 의 입력기 컨텍스트에 창이 없다(`gtk_text_realize` 가 `set_client_widget` 을 한다). GTK 자신은 창을 매핑한 **뒤에** 첫 포커스를 고른다(`gtk-4.6.9/gtk/gtkwindow.c:3881`). 측정: 폼의 첫 편집란·콤보에서 fcitx5 가 켜지지 않는다(2/2, 3/3 회).

**수정**(`gtk4wsforms.pp`, 패치 `scratch/patches/n253b_first_focus_at_map.diff`): 같은 조건에서 창의 `map` 신호에 뒤(after) 처리기를 한 번 걸고(`gtk4wsforms.pp:469`), 그 처리기가 폼의 첫 컨트롤에 포커스를 준다(`Gtk4FormFirstFocusMapCB`, `gtk4wsforms.pp:163`) — GTK 가 고르는 바로 그 자리이고, 창에 포커스 위젯이 생겼으므로 GTK 는 고르지 않는다. `ShowHide` 는 표시 뒤 래퍼가 살아 있고 핸들이 그대로인지 본다(`gtk4wsforms.pp:475`).

**수정 후**: fcitx5 가 켜지고 조합된다(N-244 때 바이너리와 같은 결과). N-253 시나리오 22개(`scratch/dp/n253/run.sh`·`run2.sh`·`run3.sh`)와 창 관리자 아래 11개(`runwm.sh`)가 수정 전·qt5 와 차이 0줄.

#### 회귀 관문 (k13, k14)

| 관문 | 상태 | 결과 |
|---|---|---|
| k13 | 교차 검토 1회차 수정까지(`scratch/dp/gtk4widgets_s31.pas`) | bigide 오류 0; msgmatrix 전 모드 종료 코드 0, k12 와의 차이는 `input` 의 관성 스크롤 표본뿐; mousematrix 실패 0; valsuite 39/40(k12 와 같음 — `wsdialogs_validation` 은 Escape 재전송 횟수 줄 하나, 실행마다 6–9 로 다르다; `wsdesigner_validation` 은 핸들 값); IDE 창 4개; 창 관리자 아래 IDE 두 번 `0,69 1600x90`, Alt+F4 로 닫힘 |
| k14 | 최종(교차 검토 2회차 수정 포함, `scratch/dp/gtk4widgets_s32.pas`·`gtk4wsforms_s32.pp`) | bigide 오류 0; msgmatrix 전 모드 종료 코드 0, k13 과의 로그 차이는 `input`·`p12a` 의 관성 스크롤 표본 값뿐(`keys`·`p12c`·`p12d`·`p7` 차이 0줄); mousematrix 실패 0; valsuite 39/40(`toolbar_validation` 은 그리기 횟수 `paints=` 12/18 만 다르다 — k12 에도 있던 변동; `wsdialogs_validation` 은 Escape 재전송 줄); IDE 창 4개; 창 관리자 아래 IDE 두 번 `0,69 1600x90`, Alt+F4 로 닫힘 |

결과물: `scratch/dp/gate_k13/`·`scratch/dp/gate_k14/`. 창 관리자 모드는 관문에 없어 `wmreg2.sh` 로 따로 돌렸다(위).

#### 남긴 한계 (N-256·N-259·N-260)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-256 | 위 수정으로 해소(선택 위에서 지운 키, Shift+Insert). 같이 적혀 있던 작은 차이는 N-269 | 해소(일부 N-269) |
| N-259, N-260 | 위 수정으로 해소. 남은 차이는 N-270·N-271 | 해소 |
| N-266 | (N-256) 입력기 조합(한글 등)을 선택 위에서 시작하면 GTK 가 조합 시작 때 선택을 지운다(`gtk-4.6.9/gtk/gtktext.c:4266`) — 뒤에 커밋된 글자를 처리기가 지워도 선택은 돌아오지 않는다. 미뤄 두는 것은 제 글자가 있는 키가 그 자리에서 넣는 글자뿐이다. 측정(fcitx5): 조합 시작에 빈 글의 `OnChange`. qt5 는 재지 않았다 | 기록 |
| N-267 | (N-256, 코드로 확인) 글자가 거부된 뒤 0.5초 안에, 키 누름이 아닌 방법으로(옛 선택의 끝을 정확히 누른 마우스, 타이머의 코드) 선택을 접으면 PRIMARY 경합 보정이 다시 선택할 수 있다(최대 3회). 키 누름은 보정을 끝낸다(**2026-12-27**: 코드가 `SelStart`·`SelLength` 를 정해도 끝낸다 — 타이머의 경우는 해소). 처리기가 `MaxLength` 를 줄이는 것처럼 신호 없이 글이 바뀌는 경우는 전체 길이로 걸러낸다(길이가 같으면 거르지 못한다) | 기록 |
| N-268 | (N-256) 처리기가 글을 바꾸고 키를 받으면 글자는 캐럿 자리에 들어간다. gtk4 는 `Text:=` 뒤 캐럿이 처음(gtk2 와 같음), qt5 는 끝이라 결과가 다르다("7vwxyz" / "vwxyz7"). 거부된 뒤의 캐럿도 다르다(gtk4 는 원래 캐럿, qt5 는 처리기가 둔 자리). 선택이 없을 때 처리기가 캐럿을 옮겨도 전 위치에 들어가는 것(N-244 E-6)은 그대로다 | 기록 — `Text:=` 뒤 캐럿 위치는 따로 볼 주제 → **2026-12-27 해소**(다음 절) |
| N-269 | (N-256 줄의 나머지, 손대지 않음) 빈 스핀에서 Return/Tab 으로 값이 돌아올 때 `OnChange`(qt5 없음, gtk2 는 Tab 에 있음); 빈 스핀의 Up 은 5 → 6(qt5 무동작, gtk2 1); `CharCase` 콤보의 `OnKeyPress`; qt5 만 Delete 에 `OnKeyPress #127`; 메모에서 선택을 바꿔 치면 `OnChange` 두 번(= gtk2); 스핀에 Shift+Insert 한 결과(위 s9) | 범위 밖 — 기록 → **2026-12-27 일부 해소**(다음 절, 나머지 N-274) |
| N-270 | (N-260) 최대화할 때 `OnChangeBounds` 가 qt5 보다 한 번 많다(위치 +1, 크기 +1 이 따로 온다). 테두리 없는 폼(`bsNone`)은 최대화 중 `SetBounds` 의 위치를 다시 알리지 않는다(코드로 확인: `PlaceFrame` 이 그 전에 나간다; 재지 않음). 최대화 중 `SetBounds` 뒤 정상으로 돌아오면 gtk4 는 `RestoredLeft/Top`, gtk2 는 창 관리자가 고른 자리, qt5 는 최대화 크기에 남는다(따르지 않음). 위치는 X11 에서만 안다(Wayland 는 전과 같이 보고 없음). 한 번짜리 표시는 `LM_MOVE` 를 가로챈 `WindowProc` 훅이 먼저 `GetWindowSize` 를 부르면 그 호출이 쓴다(코드로 확인) | 기록 |
| N-271 | (N-259) 숨긴 동안 `WindowState` 를 바꾼 결과는 gtk2 와 같고 qt5 와 다르다(qt5 는 숨긴 최대화 폼의 `wsNormal` 을 버린다; 숨긴 폼의 `Top` 도 제목 표시줄만큼 움직인다). 따르지 않았다 | 기록 |
| N-263 | (N-253 재수정으로 바뀜) 첫 포커스는 이제 GTK 가 고르던 자리(창을 매핑한 직후, 같은 `ShowHide` 안)에서 준다 — 전 창의 `OnExit`/`OnEditingDone` 이 오는 때가 N-253 전과 같아졌다. 그 처리기가 보이는 중인 폼을 `Free` 하면 `ShowHide` 는 래퍼가 없어진 것을 보고 나간다(LCL 쪽 호출자는 전과 같이 위험하다) | 기록 |

### 수정 후보 — N-264·N-268·N-269 (2026-12-27, 사용자 지시: "N-264 N-268 N-269 작업을 신중하게 진행")

기준은 qt5 다(2026-12-26 결정). 패치: `scratch/patches/n264_n268_n269_gtk4widgets.diff`(`scratch/dp/gtk4widgets_s32.pas` 대비), `scratch/patches/n268_memo_caret_gtk4private.diff`. 고친 파일은 `gtk4widgets.pas`·`gtk4private.pas` 둘이다. 최종 소스 사본: `scratch/dp/gtk4widgets_s36.pas`·`scratch/dp/gtk4private_s35.pas`.

#### N-268 — `Text:=` 뒤의 캐럿, 처리기가 옮긴 캐럿 (편집란·편집 가능한 콤보·메모)

**수정 전 측정**(`scratch/dp/n268/`: `cap.lpr`, `run.sh`, `cmp.py`; `scratch/dp/n256/cx.sh`):

| | qt5 | gtk2 | gtk4 수정 전 |
|---|---|---|---|
| 포커스가 있는 편집란·콤보에 `Text:=` 뒤 캐럿 | 끝 | 처음 | 처음 |
| 편집란보다 긴 글을 `Text:=` 로 넣은 화면 | 글의 끝이 보인다 | 앞이 보인다 | 앞이 보인다 |
| 메모에 `Text:=`/`Lines.Text:=` 뒤 캐럿 | 처음 | 처음 | **끝** |
| 처리기가 `Text:='vwxyz'` 하고 받은 7 | "vwxyz7" | "7vwxyz" | "7vwxyz" |
| 처리기가 캐럿만 처음으로 옮기고 받은 x(선택 없음) | "xabc" | "xabc" | "abcx" |
| **`TMaskEdit` 에 글자 입력** | 자리마다 들어간다 | 같다 | **캐럿이 제자리에 묶여 마스크대로 들어가지 않는다**(k14 까지의 빌드 모두) |

**원인**: (1) `TGtk4Entry.setText`·`TGtk4ComboBox.setText` 는 지우고 넣은 뒤 캐럿을 두지 않았다(GTK 는 삽입 뒤 캐럿을 옮기지 않는다). (2) 메모의 `gtk_text_buffer_set_text` 는 캐럿을 끝에 둔다. (3) GtkText 는 `insert-text` 방출이 끝나면 캐럿을 제가 넘긴 자리로 다시 놓는다(`gtk-4.6.9/gtk/gtktext.c:4376`, `gtk_text_enter_text` 의 `tmp_pos`) — 처리기가 그 안에서 옮긴 캐럿(`TMaskEdit` 가 하는 일)은 버려졌다.

**수정**:

- `TGtk4Entry.setText`(`gtk4widgets.pas:8833`): 삽입 뒤 캐럿을 글 뒤에 둔다. 스핀은 제외(글이 값의 표시다). 삽입의 `changed` 는 캐럿을 둔 뒤에 LCL 에 알린다 — `OnChange` 처리기가 글을 다시 쓰거나 `SelStart` 를 정하면 그것이 남는다(교차 검토 A-3). `TGtk4ComboBox.setText`(`gtk4widgets.pas:17093`)도 캐럿을 끝에 둔다.
- `TGtk4MemoStrings.SetTextStr`(`gtk4private.pas:1437`): 글을 쓴 뒤 커서를 처음에 둔다(qt5·gtk2 와 같게).
- 두 `insert-text` 훅의 `HandlersMoved`·`AtHandlersCaret`(`gtk4widgets.pas:8548`, `gtk4widgets.pas:8566`; 콤보 `gtk4widgets.pas:17341`): 처리기들이 글을 바꿨거나 캐럿·선택을 옮겼으면(변경 횟수와 양 끝 위치 비교; 미뤄 둔 `SelStart` 를 먼저 적용 — 교차 검토 A-1) 받은 글자를 처리기가 둔 캐럿에 넣는다. 처리기가 만든 선택은 그 글자로 바뀐다.
- 글자가 거부된 경우: `Gtk4SelHoldLeave`(`gtk4widgets.pas:8111`)가 처리기가 둔 캐럿·선택을 적어 두고 높은 우선순위 유휴(`Gtk4SelHoldEnd` 의 `Recaret` 갈래, `gtk4widgets.pas:8124`)가 그대로 되돌린다 — GtkText 가 방출 뒤 놓은 자리를 덮는다. 그 사이 글이 바뀌었으면 하지 않는다.
- LCL 이 캐럿·선택을 정하면(`SelStart`·`SelLength`·`CaretPos`) PRIMARY 경합 보정(N-256)을 끝낸다(`TGtk4Entry.SelSetByCode`, `gtk4widgets.pas:7931`; 콤보는 `SetEntrySelStart`·`SetEntrySelLength`) — 프로그램이 일부러 접은 선택이 되살아나지 않는다(교차 검토 A-2; N-267 의 "타이머의 코드" 경우가 해소된다).

**수정 후 측정**:

- `cap`(포커스 있는 편집란·콤보·메모의 `Text:=`·`Clear`·`SelText` 뒤 캐럿과 그 뒤에 친 글자): 포커스 구획이 qt5 와 같다. 긴 글은 끝이 보인다(화면 `scratch/dp/n268/out/all.png`). `OnChange` 처리기가 보는 캐럿도 끝이다(qt5 는 그 시점에 [0+3] 처럼 옛 선택을 답한다 — 다르지만 따르지 않음).
- `cx.sh` cx1–cx11(처리기가 글·캐럿·선택을 바꾸고 키를 받거나 지움) — 편집란·콤보 22개 모두 qt5 와 같다: cx1 "abcd"[4+0], cx2·cx3 "vwxyz7", cx4 "Pz", cx5 [0+0], cx6 "xabc", cx7 [0+0], cx8 [1+1], cx9 "axc", cx10 "vwxyz71", cx11 "x1abc". 스핀의 cx2·cx3·cx10 은 gtk2 와 같다("798"; qt5 78/97/98 — 스핀의 캐럿은 손대지 않았다, N-273).
- `TMaskEdit`(`mk.lpr`, 마스크 `00-00-0000`): 입력한 글이 단계마다 qt5·gtk2 와 같다. 선택 길이만 실행마다 2–4줄 다르다(N-275).
- 교차 검토에서 추가한 것(`rv.sh`): 처리기가 `OnUTF8KeyPress` 에서 `SelStart:=0` 하고 글자를 바꿈(rv8) — 수정분 적용 전 "abcW", 후 "Wabc"(= qt5); 처리기가 `Text:='uvwxyz'; SelStart:=1` 하고 지움(rv2) — 전 [6+0], 후 [1+0](= qt5); `OnChange` 안에서 다시 `Text:=`/`SelStart:=`(rv3) — 전 "nested-long"[3+0]·"two"[3+0]·"three"[5+0], 후 [11+0]·[2+0]·[0+0](= qt5); 거부 뒤 150ms 타이머가 옛 선택의 끝점으로 `SelStart`(rv9, `SPK_COL=2`·`1`, 30/150/350ms) — 전 [1+0] 또는 [1+1](선택이 되살아남), 후 [2+0]·[1+0](= qt5).
- N-256 시나리오(`scen1.sh` 외 47개 로그): 교차 검토 수정 전후 차이 1줄(다른 편집란의 `OnChange` 시점 캐럿 — 의도한 변화). 그 전 단계(s32 대비)는 36개 모두 같고 포커스 없는 콤보의 캐럿 보고만 3 으로 바뀌었다(N-273).

#### N-269 — 스핀·콤보·메모의 작은 이벤트 차이

| 항목 | qt5 | gtk2 | gtk4 수정 전 | gtk4 |
|---|---|---|---|---|
| 빈 스핀에서 Return/Tab(값이 돌아옴) | `OnChange` 없음 | Tab 에 있음 | 있음 | **없음** |
| 7 을 치고 비운 뒤 Return | 7 | 7 | **5**(GTK 가 치기 전 값을 답함) | 7 |
| 빈 스핀에서 Up/Down·화살표 단추 | 값만 돌아옴 | 1 | 6(낡은 값에서) + `OnChange` 두 번 | LCL 값에서 한 단계(5→6, 7→8), `OnChange` 한 번 |
| `CharCase` 콤보·`OnUTF8KeyPress` 가 바꾼 글자의 `OnKeyPress` | 없음 | 있음 | 있음 | **없음** |
| 메모에서 선택(2글자 이상) 위에 글자·Return | `OnChange` 한 번 | 두 번 | 두 번 | **한 번** |

**수정**:

- 스핀: `Gtk4SpinInputCB`(`gtk4widgets.pas:9309`)가 빈 글에 LCL 이 가진 값(`TCustomFloatSpinEdit.Value` — 빈 글이면 마지막 값을 답한다)을 돌려준다. 전에는 GTK 조정값(치기 전 값)이었다. 그 값을 다시 쓰는 `changed` 는 `FRestoring`(`gtk4widgets.pas:421`)으로 알리지 않는다 — 쓴 글이 LCL 값과 다른 수일 때는 알린다(`Gtk4SpinTextIsValue`, `gtk4widgets.pas:7832`; 소수 자리로 반올림된 경우 — 교차 검토 B-1).
- 두 `insert-text` 훅: `OnUTF8KeyPress` 단계가 글자를 바꿨으면 `CN_CHAR`/`LM_CHAR` 를 보내지 않는다(`gtk4widgets.pas:8723`, `gtk4widgets.pas:17492`) — qt5 의 `TQtWidget.SlotKey`(`lazarus/lcl/interfaces/qt5/qtwidgets.pas:3614`)와 같다.
- 메모: GtkTextView 는 2글자 이상의 선택 위에 친 글자를 사용자 동작 둘(삭제, 삽입)로 낸다(`gtk-4.6.9/gtk/gtktextview.c:8483`, `gtk_text_view_commit_text`). 버퍼의 `delete-range`(`Gtk4MemoBufferDeleteCB`, `gtk4widgets.pas:12585`)가 "글을 넣는 키(글자·Return·Tab)가 처리 중이고 지워지는 범위가 선택 그대로"임을 보면 첫 동작의 보고를 붙잡고(`FReplaceHold`), 둘째 동작의 끝이 한 번 알린다. 삽입이 오지 않으면 유휴(`Gtk4MemoReplaceIdleCB`, `gtk4widgets.pas:12534`)가 알린다. `TGtk4Memo.DetachEvents` 가 유휴를 지운다.

**수정 후 측정**(`scratch/dp/n256/n269.sh` a–x, `n269cmp.py`; 결과 `n269_after2.txt`): a·b·g·h·v·w·x 는 qt5 와 줄 단위로 같다. d·i·m·o·p·q·r 은 `OnChange` 시점의 선택 보고만 다르다(N-273). 나머지(c·c2·f·j·k·e·n·s·t·u)는 따르지 않은 차이다(N-274). 부동소수 스핀(rv4: 최대 1.234, 소수 2자리, 2 를 치고 비운 뒤 Return): 값이 1.234 → 1.23 으로 바뀌며 `OnChange` 한 번(gtk2 는 Tab 에만; qt5 는 범위 밖의 2 를 받지 않아 비교 불가). 메모에서 선택 위 Return(rv6): 전 두 번, 후 한 번(= qt5).

#### N-264 — 키 스크롤에서 qt5 와 남은 차이

| 항목 | 처리 |
|---|---|
| ④ 스크롤 상자 안 편집란의 Ctrl+Page 가 상자를 가로로 움직임 | **고침** — `TGtk4ScrollingWinControl.CreateWidget` 이 GtkScrolledWindow 의 `scroll-child` 를 `Gtk4WindowScrollChildCB`(`gtk4widgets.pas:19198`)로 막는다(폼은 이미 그렇게 한다). 측정 `fsk2` `boxedit`: Ctrl+Next 166 → 0, Ctrl+Prior −100 → 0(= qt5), 나머지 키와 `paneledit`·`edit`·`boxedit_nobfar` 는 차이 0줄 |
| 포커스를 가진 스크롤 상자 자신의 Page 키 | **고침**(교차 검토 B-4) — ④ 뒤에는 LCL 쪽 키 스크롤이 상자의 부모(폼)를 움직였다(측정: Next 에 폼 +285, Prior −200; qt5 는 아무것도 움직이지 않음). `gtk4widgets.pas:2700` 에서 스크롤 컨트롤 자신이 포커스면 하지 않는다. 수정 후 12개 키 모두 0(= qt5) |
| ① 목록 상자·목록형 콤보·리스트 뷰의 Left/Right 등 | 따르지 않음 — GtkListView 가 그 키를 쓴다(`gtk-4.6.9/gtk/gtklistbase.c:1051` 에서 처리했다고 답한다). 메모의 Ctrl+Up/Down(GtkTextView 의 문단 이동), 탭의 Down/Up(GtkNotebook)도 같다. 라디오 단추의 Ctrl/Alt/Shift+화살표는 qt5 안에서도 단추와 라디오가 다르게 동작해 특례가 된다 |
| ② 목록 상자의 Alt+Down +23 / Alt+Up 0, ③ 한 쪽 크기 1px | 따르지 않음(N-276) |

**회귀 측정**(최종 소스, `scratch/dp/n268/verify3.sh`): N-244 시나리오 28개 중 5개가 다르고 모두 의도한 N-269 변화다(a7 `OnKeyPress` 없음, c1–c4 `OnChange` 한 번 적음). N-251 `fsk2` 26개 중 실제 차이는 `boxedit` 4줄(위 ④)뿐이다(`button_eat`·`memo_eat` 는 재실행 스크립트가 기본 키 목록을 쓴 탓). N-253(`run`·`run2`·`run3`) 지난 결과·qt5 대비 0줄. N-259 w1·w2 0줄. fcitx5(편집란·콤보 포커스) `state=2`, 전과 같다. `cx.sh`·`n269.sh` 는 교차 검토 수정 전후 0줄.

**관문 k15**(최종 소스 `scratch/dp/gtk4widgets_s36.pas`, 결과 `scratch/dp/gate_k15/`): bigide 오류 0; msgmatrix 전 모드 종료 코드 0 — k14 로그와의 차이는 `p12a`·`input` 의 관성 스크롤 표본 값과 `p12d` 한 줄(`MaxLength 3, Text := abcd` 뒤 `SelStart` 0 → 3, 의도한 변화)뿐이고 `keys`·`mouse`·`p12c`·`p12e`·`p7`·`g2`·`p12k`·`p12j` 는 0줄; mousematrix 실패 0; valsuite 39/40 — k14 와 다른 로그는 핸들·포인터 값(숫자를 지우고 비교하면 `menu`·`trackbar`·`wscontrols`·`wsdesigner` 0줄)과 전부터 흔들리던 `toolbar_validation` 의 그리기 횟수·`wsdialogs_validation` 의 줄 순서; IDE 창 4개; 창 관리자 아래 IDE 두 번 `0,69 1600x90`, Alt+F4 로 닫힘. 입력기(fcitx5)는 관문에 없어 `verify3.sh` 로 따로 쟀다(위).

#### 남긴 한계 (N-264·N-268·N-269)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-264 | ④ 와 스크롤 상자 자신의 Page 키는 해소. ①②③ 은 따르지 않음(위 표, N-276) | 일부 해소 |
| N-268 | 위 수정으로 해소(편집란·콤보·메모). 스핀은 N-273 | 해소 |
| N-269 | 빈 스핀의 Return/Tab, 바뀐 글자의 `OnKeyPress`, 메모의 바꾸기는 해소. 나머지는 N-274 | 해소(일부 N-274) |
| N-272 | (측정) `AutoSelect=False` 인 편집란이 포커스를 받으면 gtk4 는 전체를 선택한다([0+5]; qt5 [5+0], gtk2 [0+0]). 이번에 손대지 않았다 → **2026-12-27 수정**(아래 "수정 후보 — N-272·N-273·N-275") | 해소 |
| N-273 | (측정) ① 포커스가 없는 편집란·콤보는 `Text:=` 뒤 `SelStart` 가 끝이다 — qt5 는 포커스가 없으면 캐시한 옛 값을 답한다(실제 커서는 qt5 도 끝). ② 스핀은 `Text:=`·`Value:=` 뒤 캐럿이 처음이다(= gtk2; qt5 는 자리를 지키고 단계 뒤에는 전체 선택). ③ 글자를 넣는 `OnChange` 안에서 보는 캐럿은 아직 넣기 전 자리다([0+0]; qt5 [1+0]) — GtkText 는 `changed` 뒤에 캐럿을 옮긴다 → **2026-12-27 ②③ 수정**, ① 은 따르지 않음 | 해소(① 기록) |
| N-274 | (측정, 따르지 않음) 빈 스핀의 Up/Down 은 한 단계 간다(qt5 는 값만 돌아옴, gtk2 는 1). 확정하지 않은 글이 있는 스핀의 휠은 치기 전 값에서 간다(= gtk2; qt5 무동작). 스핀에 최대값을 넘는 글을 붙여넣으면 최대값이 된다(= gtk2; qt5 는 붙여넣기를 받지 않는다). qt5 만 Delete 에 `OnKeyPress #127` | 기록 |
| N-275 | (측정) `TMaskEdit`: BackSpace·Home·Right·Delete 뒤 선택 길이가 실행마다 2–4줄 [n+0] 으로 읽힌다(qt5·gtk2 [n+1]). 교차 검토 수정 전 소스로도 같다(4회씩). 원인은 조사하지 않았다. 하네스의 `TDateEdit` 구획은 Tab 이 포커스를 옮기지 못해 재지 못했다 → **2026-12-27 수정**(원인: PRIMARY 선택의 늦은 통지) | 해소 |
| N-276 | (N-264 의 나머지) 목록·탭·메모·라디오의 화살표 조합, 목록 상자의 Alt+Down/Up, 한 쪽 크기 1px. (측정, 이번에 본 것) 스크롤 상자 안 단추에서 화살표로 포커스가 상자 안 다른 컨트롤로 가면 gtk4 는 상자·폼을 그 컨트롤이 보이게 움직인다(폼 −25,−115, 상자 −95,−95; qt5·gtk2 0) | 기록 |
| N-277 | (교차 검토에서 따르지 않은 것, 코드로 확인) 변경 횟수는 길이 0 의 삽입 시도도 센다 — 입력기 커밋의 뒤처리 안에서 처리기가 그런 삽입을 하면 글자가 커밋 앞에 들어갈 수 있다. 메모: 키를 뗀 뒤에 오는 입력기 커밋이 선택을 바꾸면 `OnChange` 두 번, `WantTabs` 의 Tab 은 재지 않았다. 처리기가 핸들을 다시 만들고 같은 주소가 재사용되는 경우는 가려내지 못한다(전부터) | 기록 |

### 수정 후보 — N-272·N-273·N-275 (2026-12-27, 사용자 지시: "N-272 N-273 N-275 를 진행합니다")

기준은 qt5 다. 패치: `scratch/patches/n272_n273_n275_gtk4widgets.diff`(`scratch/dp/gtk4widgets_s36.pas` 대비). 고친 파일은 `gtk4widgets.pas` 하나다. 최종 소스 사본: `scratch/dp/gtk4widgets_s37.pas`(`gtk4private.pas` 는 s35 그대로).

#### N-272 — `AutoSelect=False` 편집란의 포커스

**수정 전 측정**(`scratch/dp/n268/cap.lpr` 의 `CAP_FOCUS=extra2`; 글 "hello"):

| | qt5 | gtk2 | gtk4 수정 전 | gtk4 |
|---|---|---|---|---|
| `AutoSelect=False` 편집란에 Tab·`SetFocus` (캐럿 끝) | [5+0] | [0+0] | [0+5] | **[5+0]** |
| 캐럿을 2 에 두고 나갔다 들어옴 | [2+0] | [2+0] | [0+5] | **[2+0]** |
| [1+2] 를 선택하고 나갔다 들어옴 | [1+2] | [1+2] | [0+5] | **[1+2]** |
| `AutoSelect=True` 편집란 | [0+5] | [0+5] | [0+5] | [0+5] |
| `AutoSelect=False` 스핀 | [0+3] | [0+0] | [0+3] | [0+3] (그대로) |
| `AutoSelect=False` 편집형 콤보 | [0+5] | [0+0] | [0+5] | [0+5] (그대로) |

**원인**: `gtk_widget_grab_focus` 는 GtkText 에서 `gtk-entry-select-on-focus` 설정(기본 켜짐)에 따라 전체를 선택한다(`gtktext.c:3316`). LCL 은 `AutoSelect` 를 스스로 처리한다(`TCustomEdit.DoEnter`). gtk2 위젯셋은 그 설정을 끈다.

**수정**: `TGtk4Entry.SetFocus` 를 새로 두어 편집란(스핀 제외)은 `gtk_entry_grab_focus_without_selecting` 으로 포커스를 준다. 스핀과 콤보는 qt5 도 늘 전체를 선택하므로 손대지 않았다. 설정을 전역으로 끄지 않은 것도 그 때문이다.

**함께 바뀐 것 — 묶음 편집란의 `SetFocus`**: `TDateEdit` 같은 묶음 편집란(안쪽 `TEbEdit`)은 gtk4 에서 코드의 `SetFocus` 가 **아무 일도 하지 않았다**(측정 `mk.lpr` 의 `MK_PRE=1`: `OnExit`/`OnEnter` 없음, 친 글자가 앞 컨트롤로 감). 조상 가운데 `can-focus` 가 꺼진 위젯이 있으면 `gtk_widget_grab_focus` 가 거절하기 때문이다(`gtkwidget.c:4893`). 새 경로는 그 검사를 거치지 않아 qt5·gtk2 와 같아졌다(같은 측정이 qt5 와 0줄 차이: `OnExit` mask, `OnEnter` date, 친 "5" 가 날짜 칸에; 마스크가 덜 찬 `TMaskEdit` 에서 나가면 qt5·gtk2 처럼 `EDBEditError` 가 나고 포커스가 돌아온다). 편집란 자신의 `can-focus` 와 감응 상태는 그대로 본다.

#### N-273 — 스핀의 캐럿, `OnChange` 안의 캐럿

**측정**(`CAP_FOCUS=extra`·`extra3`·`extra6`·`extra8`):

| | qt5 | gtk2 | gtk4 수정 전 | gtk4 |
|---|---|---|---|---|
| ② 스핀: End 뒤 `Value := 678` | [3+0] | [0+0] | [0+0] | **[3+0]** |
| ② 그 뒤 7 을 침 | "6787" | "7678" | "7678" | **"6787"** |
| ② 스핀: Down·Page Down·화살표 단추 뒤 | 전체 선택 [0+n] | [0+0] | [0+0] | **[0+n]** |
| ② 단계 뒤 7 을 침 | "7" | "749" | "749" | **"7"** |
| ② 3 을 치고 Return | [0+3] | [0+3] | [0+3] | [0+3] |
| ② `OnChange` 가 선택을 정하는 `Value :=` | 처리기의 선택 | — | 처리기의 선택 | 처리기의 선택 |
| ② 숫자가 아닌 `Text := '-'` (캐럿 처음) | [1+0] | [0+0] | [0+0] | **[1+0]** |
| ③ 글자를 치는 `OnChange` 안의 캐럿(편집란·콤보, "xy" 끝에 7) | [3+0] | (7 이 앞에 들어가 비교 안 됨) | [2+0] | **[3+0]** |
| ① 포커스 없는 편집란의 `Text:=` 뒤 `SelStart` | 캐시한 옛 값 | 처음 | 끝 | 끝 (따르지 않음) |

**수정**:
- ② 값 쓰기: `TGtk4SpinEdit.SetValue` 가 쓰기 전 캐럿·선택을 적어 두었다가 새 글 길이 안으로 되돌린다(`Gtk4SpinKeepCaret`). `OnChange` 가 그 사이 캐럿·선택을 정했으면(`FSelCodeSeq`) 건드리지 않는다. 포커스가 없으면 선택은 되돌리지 않고 캐럿만 둔다(되돌린 선택이 6회 중 4회 다시 사라졌다). 숫자로 읽히는 `Text:=` 는 LCL 이 `Value:=` 로 보낸다(`TCustomFloatSpinEdit.RealSetText`); 숫자가 아닌 글은 `TGtk4Entry.setText` 가 캐럿을 끝에 둔다(선택이 있었으면 그 자리).
- ② 단계: GtkSpinButton 의 `output` 가운데 LCL 이 쓴 것(`FCodeWrite`)도, 글을 읽은 뒤의 것(`input` 이 앞선 것, `FFromText`)도, 실체화 때의 것(매핑 전)도 아닌 것이 단계다. 그 뒤 유휴에서 전체를 선택한다(`Gtk4SpinOutputIdleCB`; 포커스가 있을 때만).
- ③ 친 글자의 `OnChange`: GtkText 는 `changed` 를 낸 뒤에 캐럿을 옮긴다. 삽입 훅이 친 글자의 자리와 그때 글 길이를 적어 두고(`MarkTyped`), `changed` 처리기가 LCL 에 알리기 전에 캐럿을 넣은 글자 뒤로 옮긴다(`Gtk4TypedCaret`; 길이가 늘었고 선택이 없고 캐럿이 그 자리일 때만). 편집란과 편집형 콤보.
- ① 은 따르지 않았다: qt5 의 답은 포커스가 없는 동안 캐시한 값이고(`TQtLineEdit.getSelectionStart`) 실제 커서는 qt5 도 끝이다.

#### N-275 — `TMaskEdit` 의 선택 길이

**원인(측정)**: X11 에서 GtkText 는 선택이 없어지면 PRIMARY 선택을 내놓고, 다시 선택하면 다시 잡는다. 내놓았다는 통지가 다시 잡은 뒤에 도착하면 GTK 는 새 선택을 잃은 것으로 보고 접는다(`gtk_text_content_detach`, `gtktext.c:658` — 선택의 시작 쪽으로 접힌다). `TMaskEdit` 는 키마다 글을 다시 쓰고 한 칸을 선택하므로 매번 이 순서다. 복구를 끈 빌드는 실행마다 2–3줄이 [n+0], 켠 빌드는 0줄.

**수정**: N-256 에서 만든 "접힌 선택 복구"(`Gtk4SelHoldNotify`)를 LCL 이 포커스가 있는 편집란·스핀에 선택을 정한 직후에도 건다(`Gtk4SelHoldGuard`, 0.2초, 3회까지). 조건: 그 칸이 방금까지 선택을 갖고 있었거나 0.1초 안에 잃었을 것(늦은 통지가 올 상황), 같은 범위를 다시 정한 것이 아닐 것. 끝내는 것: 키 누름, 마우스 누름, LCL 이 캐럿·선택을 다시 정함, 포커스가 떠남, **프로그램이 다른 편집란·스핀·콤보에 선택을 정함**(`Gtk4SelClaimSeq`).

**수정 후 측정**: `mk.lpr`(마스크 `00-00-0000`, `MK_TRACE=1`) 16회 모두 선택 줄이 qt5 와 0줄 차이(그 전 2–4줄). `TDateEdit` 구획도 이제 잰다(위 "묶음 편집란").

#### 회귀 측정 (최종 소스)

- `scratch/dp/n268/reg37.sh`(결과 `reg37.txt`): `cap` 9개 모드에서 qt5 와 다른 줄은 아래 "남긴 한계" 의 것뿐이다. `cx.sh` 33개 중 31개가 qt5 와 같다(스핀 cx3·cx10 은 N-281; cx2 는 이번에 같아졌다). `n269.sh`: d·i·m·o·p·q·r 이 "선택 보고만 다름" 에서 qt5 와 같음으로, t·u 가 다름에서 "선택 보고만 다름" 으로 바뀌었고 나빠진 것은 없다. N-256 시나리오 36개는 `OnChange` 시점 캐럿 줄(③ — 의도한 변화)만 다르다. `rv.sh` 는 `OnChange` 시점 캐럿 3줄.
- `verify3.sh`: N-244 5개(전과 같은 의도한 차이), N-251 `boxedit` 4줄(전과 같음; `button_eat`·`memo_eat` 은 기준 로그의 키 목록이 짧아서 생긴 줄 수 차이이고 겹치는 줄은 같다; `combol` 4줄은 한 번 나왔고 다시 3회는 0), N-253 0/0(창 관리자 포함), N-259 0, 격리 fcitx 한글 입력 `state=2` 로 전과 같음.

**관문 k16**(`bash scratch/dp_gates.sh k16`, 결과 `scratch/dp/gate_k16/`): bigide 오류 0; msgmatrix 40개 모드 모두 exit 0, k15 로그와 다른 것은 `input`·`p12a` 의 관성 스크롤 표본뿐; mousematrix 실패 0(실행 목록 차이 0); valsuite 39/40(k15 와 같음); IDE 스모크·창 관리자 2회 정상. valsuite 로그에서 k15 와 다른 것: `spinedit_validation` 3줄(코드로 값을 쓴 뒤 선택 `0/0` → `0/2` — 선택을 지키는 이번 변화), `wscontrols`(핸들 값)·`toolbar`(그리기 횟수)·`wsdialogs`(Escape 횟수 — 관문마다 6–11), `calendar_validation` 1줄(주 번호를 켠 뒤 `body-left` 가 `cpWeekNumber`). 달력 줄은 따로 다시 돌렸다(`scratch/dp/n268/calrep.sh`): 수정 전 소스(s36) 48회 중 3회, 최종 소스 48회 중 8회가 k15 와 1줄 다르다 — 표시 옵션을 바꾼 직후의 판정이 실행마다 갈리는, 전부터 있던 흔들림이다(달력에는 이번에 고친 편집란 코드가 없다).

#### 남긴 한계 (N-272·N-273·N-275)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-272 | 위 수정으로 해소(편집란). 스핀·콤보는 qt5 도 전체 선택 | 해소 |
| N-273 | ②③ 해소. ① 은 따르지 않음(qt5 의 캐시 값) | 해소(① 기록) |
| N-275 | 위 수정으로 해소(16회 0줄) | 해소 |
| N-278 | (측정, 따르지 않음) 스핀에 선택이 있을 때 `Value:=`: gtk4 는 선택을 그 자리에 둔다([1+2] → [1+2]). qt5 는 선택을 옛 끝 뒤로 옮긴다([1+2] → [3+2], [0+1] → [1+1], 전체 선택 → 선택 없음 [5+0]) — QSpinBox 의 동작으로 보이며 따르지 않았다. 스핀의 `OnChange` 시점 캐럿은 [0+0](qt5 는 끝). 단계의 `OnChange` 안에서 `Value:=` 를 하면 처리기가 읽는 글은 아직 옛 값이다(끝 결과는 qt5 와 같다). 휠 단계는 Xvfb 의 qt5 가 움직이지 않아 비교하지 못했다(gtk4 는 단계 뒤 전체 선택) | 기록 |
| N-279 | (바뀐 동작) 조상에 `can-focus` 가 꺼진 위젯이 있어도 편집란은 코드로 포커스를 받는다(묶음 편집란). 그런 컨테이너 안의 편집란 아닌 컨트롤은 재지 않았다(전과 같은 경로) | 기록 |
| N-280 | (선택 복구의 한계) ① X11 의 PRIMARY 는 하나라서 프로그램이 한 칸에 선택을 정하면 다른 칸의 선택은 없어진다(= gtk2; qt5 는 둘 다 남는다). 전체 선택된 칸이 그렇게 접히면 캐럿은 처음이다(qt5 끝). ② 다른 창·다른 프로그램이 0.2초 안에 PRIMARY 를 가져가면 한 번 되찾을 수 있다(`is_focus` 는 창 안의 포커스다; 재지 않음). ③ 콤보에는 걸지 않았다. ④ GTK 가 스스로 하는 선택(포커스의 전체 선택)에는 걸리지 않는다 — `OnShow` 에서 스핀에 `SetFocus` 와 `SelStart:=` 를 함께 하면 표시 뒤 [0+2]/[0+0] 이 실행마다 갈린다(8회 중 3–5회; 수정 전 소스도 8회 중 3회; qt5·gtk2 [0+2]) | 기록 — ④ 는 **2026-12-27 수정**(아래) |
| N-281 | (전부터, 측정) 스핀의 키 처리기 안에서 `Value:=` 를 하면 쓴 숫자마다 `OnUTF8KeyPress`/`OnKeyPress` 가 온다(삽입 훅이 키 처리 중의 쓰기를 친 글자로 본다). `cx.sh` 의 스핀 cx3("78"; qt5 "97")·cx10("9718"; qt5 "98") 이 그래서 다르다 → **2026-12-27 수정**(문자 이벤트; 아래) | 해소 |
| N-282 | (측정) `Application.Navigation` 에서 `anoTabToSelectNext` 를 뺀 프로그램: Tab 이 qt5 에서도 gtk4 에서도 포커스를 옮기지 않아 GTK 고유의 Tab 이동이 전체를 선택하는지는 재지 못했다. 스핀에 숫자가 아닌 `Text:=` 를 하면 gtk4·gtk2 는 `OnChange` 가 오고 qt5 는 오지 않는다 | 기록 |

### 수정 후보 — N-240·N-280 ④·N-281 (2026-12-27, 사용자 지시: "수정 후보 (손대지 않음) 을 작업 진행")

기준은 qt5 다. 패치: `scratch/patches/n240_n280_n281_gtk4widgets.diff`(`scratch/dp/gtk4widgets_s37.pas` 대비). 고친 파일은 `gtk4widgets.pas` 하나다. 최종 소스 사본: `scratch/dp/gtk4widgets_s38.pas`. N-240 은 참조끼리 달라 미뤄 둔 것이었는데, "다르면 qt5" 결정(2026-12-26)에 따라 qt5 쪽으로 고쳤다.

#### N-240 — Ctrl+Tab

**수정 전 측정**(`scratch/dp/n229/ctab.sh`: 컨트롤 15종 × 폼 위·패널 안·스크롤 상자 안 패널, Ctrl+Tab 뒤 Ctrl+Shift+Tab; `scratch/dp/n268/pc.lpr`: 탭 컨트롤·메모):

| | qt5 | gtk2 | gtk4 수정 전 | gtk4 |
|---|---|---|---|---|
| 편집란·스핀·콤보·단추·체크·라디오·슬라이더·트리 뷰에서 Ctrl+Tab | 그대로 | 다음 컨트롤로 | 다음 컨트롤로(폼 위·패널 안 모두) | **그대로** |
| 메모에서 Ctrl+Tab (`WantTabs` 포함) | 그대로 | 다음 컨트롤로 | 다음 컨트롤로 | **그대로** |
| 그리드에서 Ctrl+Tab | 그대로 | 다음 컨트롤로 | 다음 컨트롤로(다른 길을 막은 중간 빌드에서 잼) | **그대로** |
| 탭 컨트롤 안 편집란·탭 줄에서 Ctrl+Tab | 그대로(쪽도 그대로) | 다음 컨트롤로 | 다음 컨트롤로 | **그대로** |
| `OnKeyDown`(Ctrl+Tab) | 온다 | 온다 | 온다 | 온다 |
| Tab·Shift+Tab·Alt+Tab·화살표 | | | | 수정 전과 같음(아래) |

**원인**: 포커스를 옮기던 것이 넷이었다. ① 위젯셋 자신 — `TGtk4Widget.GtkEventKey` 가 Ctrl/Alt 가 붙은 Tab 에 `SelectNext` 를 불렀다. ② GtkWindow 의 Ctrl+Tab 바인딩(move-focus). ③ GtkScrolledWindow 의 Ctrl+Tab 바인딩(move-focus-out) — 폼(N-241 뒤로 스크롤 창을 가진다), 스크롤 상자, 그리고 **자신이 스크롤 창인 사용자 그리기 컨트롤**(그리드·트리 뷰). ④ GtkTextView 의 Ctrl+Tab 바인딩.

**수정**(`Gtk4KeyIsCtrlTab`): ① `SelectNext` 는 Alt 가 붙은 Tab 에만 남긴다. ②③④ LCL 이 쓰지 않고 남긴 Ctrl+Tab 은 GTK 로 넘기지 않는다 — 키를 받은 컨트롤의 컨트롤러가 끝에서 삼키고(`Gtk4KeyPressedCB`), 자식이 받은 키의 사본을 보는 부모·폼 컨테이너·창의 컨트롤러도 삼킨다(편집란은 위임 위젯이 먼저 전달하고 사본이 올라오므로 이 길로 막힌다). 디자이너는 그대로다.

**수정 후 측정**: `ctab.sh` 45개 로그가 qt5 와 줄 단위로 같다(qt5 만 Ctrl+Tab 에 `OnKeyPress #9` 를 낸다 — 따르지 않음). `pc.lpr`: Ctrl+Tab 줄이 모두 qt5 와 같다; 폼의 `OnKeyDown` 이 키를 지우는 경우(`PC_EAT=1`)도 같다. 다른 키: `scratch/dp/n229/kmall.sh`(기본 키 20개 × 폼 위·패널 안, 화살표·Alt+Tab·Ctrl+Alt+Tab, `wanttabs`; 15종 × 4 = 60개 로그)가 수정 전 소스로 빌드한 실행 파일(`keymatrix_gtk4s37`)과 0줄 차이.

#### N-280 ④ — GTK 가 스스로 한 선택의 PRIMARY 경합

**측정**(`cap.lpr` 의 `CAP_FOCUS=extra6 CAP_SHOWSPIN=1`: `OnShow` 에서 스핀에 `SetFocus` 와 `SelStart := 1`): 표시 뒤 qt5·gtk2 는 전체 선택 [0+2]. gtk4 는 수정 전 [0+2]/[0+0] 이 갈렸다(8회 중 3–5회 [0+0]). 추적(임시 출력, 제거함): LCL 의 전체 선택 → 미뤄 둔 `SelStart` 적용(선택 접힘, PRIMARY 내놓음) → GTK 의 포커스 전체 선택(다시 잡음) → 늦게 온 "잃음" 통지가 그 선택을 접는다. N-275 의 복구는 LCL 이 정한 선택에만 걸려 있었다.

**수정**: LCL 이 캐럿·선택을 정한 때를 적어 두고(`CodeAt`; 미뤄 둔 `SelStart` 를 적용할 때도 — `ApplyPendingSelStart` 가 `SelSetByCode` 를 부른다), 그 뒤 0.1초 안에 포커스 있는 칸에 선택이 생기면 같은 복구를 건다(`Gtk4SelHoldNotify`). 키·마우스 누름은 그 표시도 지운다.

**수정 후 측정**: 12회 모두 [0+2](두 번, 24회).

#### N-281 — 스핀의 키 처리기 안에서 `Value:=`

**측정**(`scratch/dp/n256/cx.sh` 의 스핀 cx3·cx10: `OnKeyPress` 가 7 에 `Value := 98`): 수정 전 gtk4 는 쓴 숫자마다 `OnUTF8KeyPress`/`OnKeyPress` 가 왔다("9", "8" — 한 번 칠 때 세 번). qt5 는 친 글자 한 번.

**원인**: 스핀의 값 쓰기는 GtkSpinButton 이 글을 쓰는 것이라 `setText` 의 "코드로 쓰는 중" 표시를 거치지 않는다. 키가 눌려 있는 동안의 삽입이어서 삽입 훅이 친 글자로 보았다.

**수정**: LCL 이 값을 쓰는 동안의 `output` 이 한 번짜리 표시(`FCodeInsert`)를 세우고, 삽입 훅은 그 삽입 하나만 건너뛴다. 쓰기가 끝나면 표시를 지운다(글이 같아 삽입이 없던 경우).

**수정 후 측정**: 문자 이벤트 수가 qt5 와 같다(cx3 1번, cx10 2번). 끝 글은 전과 같고 qt5 와 다르다(cx3 "78"/qt5 "97" — N-278 의 선택 자리, cx10 "9718"/qt5 "98" — N-274 의 범위 넘는 글).

#### 회귀 측정·관문

- `scratch/dp/n268/reg37.sh`(결과 `reg38.txt`): N-272·N-273·N-275 때의 결과(`reg37_s37.txt`)와 같다(한 번 나왔던 `combol` 4줄만 없다). 교차 검토 수정 뒤 `cap` `extra`·`extra3`·`extra6`·`extra7`(4회), `mk` 8회(0줄), `cx`·`n269` 를 다시 재어 같았다.
- **관문 k17**(`scratch/dp/gate_k17/`): bigide 오류 0; msgmatrix 40개 모두 exit 0(k16 과의 차이는 `input`·`p12a` 의 관성 스크롤 위치 표본뿐); mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. valsuite 의 k16 대비 차이: 핸들 값(menu·trackbar·wsdesigner), `calendar_validation` 1줄(알려진 흔들림), `wscontrols_validation` 의 step10 1줄(`alloc=(0,0)`↔`(180,54)` — k1·k10·k16 이 앞의 값, k11–k15·k17 이 뒤의 값으로 전부터 갈린다).

#### 남긴 한계 (N-240·N-280·N-281)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-240 | 위 수정으로 해소 | 해소 |
| N-280 ④ | 위 수정으로 해소. ①②③ 은 그대로 | 해소(④) |
| N-281 | 문자 이벤트는 해소. 끝 글의 차이는 N-278·N-274 | 해소 |
| N-283 | (전부터, 측정) 편집형 콤보의 목록이 열려 있는 동안에는 키 이벤트가 LCL 에 오지 않는다(F9 로 연 뒤 Ctrl+Tab·Ctrl+Shift+Tab: gtk4 는 `OnKeyDown`/`OnKeyUp` 없음, 수정 전 소스도 같음; qt5 는 온다) — 목록은 따로 된 GtkPopover 안에 있다 → **2026-12-27 수정**(아래 "수정 후보 — N-283·N-284") | 해소 |
| N-284 | (측정 `pc.lpr`) 포커스가 탭 줄에 있을 때 Right 가 쪽을 바꾸지 않고(qt5 는 다음 쪽으로 가고 포커스가 그 쪽의 첫 컨트롤로), Tab 이 쪽 안의 컨트롤로 간다(qt5 는 탭 컨트롤 다음 컨트롤로). 이번 변경이 건드리는 키가 아니다(수정 전 소스로는 그 단계에 포커스가 이미 옮겨 가 있어 재지 못했다). N-276 의 탭 화살표와 같은 계열 → **2026-12-27 수정**(Left/Right; Tab 은 차이가 아니었다 — 아래 "수정 후보 — N-283·N-284"의 정정) | 해소 |
| N-285 | (따르지 않음·재지 않음) qt5 는 Ctrl+Tab 에 `OnUTF8KeyPress`/`OnKeyPress #9` 를 낸다. 자식에 포커스가 없는 폼 자신의 Ctrl+Tab 은 재지 않았다. 메모는 이제 Ctrl+Tab 으로 나갈 수 없다(GTK 의 관례였다; qt5 와 같음) — `WantTabs` 메모는 키보드로 나가는 길이 qt5 처럼 없다. 프로그램이 GTK 함수를 직접 불러 스핀을 다시 쓰게 하는 경우(`gtk_spin_button_update`)의 삽입은 여전히 친 글자로 온다 | 기록 |

### 수정 후보 — N-283·N-284 (2026-12-27, 사용자 지시: "수정 후보 (손대지 않음) 을 신중하게 진행합니다. N-284 도 이후에 진행합니다")

기준은 qt5 다. 패치: `scratch/patches/n283_n284_gtk4widgets.diff`(`scratch/dp/gtk4widgets_s38.pas` 대비). 고친 파일은 `gtk4widgets.pas` 하나다. 최종 소스 사본: `scratch/dp/gtk4widgets_s39.pas`.

#### N-283 — 열린 콤보 목록의 키

**수정 전 측정**(`scratch/dp/n268/cb.lpr` + `cbset.sh`: 편집형(`csDropDown`)·목록형(`csDropDownList`) 콤보 × 18 시나리오; `scratch/dp/n229/pop.sh`): 목록이 열려 있는 동안 gtk4 는 **어떤 키도** LCL 에 오지 않았다 — 콤보의 `OnKeyDown`/`OnKeyUp`/`OnKeyPress`/`OnUTF8KeyPress`, 폼의 `KeyPreview` 모두(F2·F9 같은 기능 키도). 두 종류 콤보가 같다. gtk2 도 같다. qt5 는 모두 콤보의 키로 온다.

| 목록이 열린 채 | qt5 | gtk2 | gtk4 수정 전 | gtk4 |
|---|---|---|---|---|
| Down·Up·Home·End·Page·글자·기능 키 | 콤보·폼에 키 이벤트 | 없음 | 없음 | **qt5 와 같음** |
| `OnKeyDown` 이 지운 Down | 목록이 움직이지 않음 | (해당 없음) | (해당 없음) | **움직이지 않음** |
| Return | 고른 뒤 키 이벤트; 폼에 기본 단추가 있으면 **그 단추도 눌림** | 고르기만 | 고르기만 | **qt5 와 같음** |
| Escape | 닫힌 뒤 키 이벤트; 취소 단추가 있으면 **그 단추도 눌림** | 닫기만 | 닫기만 | **qt5 와 같음** |
| Tab · Shift+Tab | 목록이 닫히고 포커스가 옮겨 감 | 그대로 | 그대로(열린 채) | **qt5 와 같음** |
| Ctrl+Tab | 목록이 닫힘, 포커스 그대로 | 그대로 | 그대로 | **qt5 와 같음** |
| 폼의 `OnKeyDown` 이 `DroppedDown := False` (F9) | 닫힘 | 키가 오지 않음 | 키가 오지 않음 | **닫힘** |

**원인**: 목록은 GtkPopover 안에 있고 팝오버는 따로 된 네이티브다. 키 컨트롤러는 자기 네이티브의 키만 보므로(전파 한계) 콤보 위젯·폼 창의 컨트롤러에 키가 닿지 않는다.

**수정**: 팝오버에 CAPTURE 단계 키 컨트롤러를 단다(`PopupKeyAttach`; 편집형은 자신의 팝오버, 목록형은 GtkDropDown 안의 팝오버). 누름은 콤보의 키로 LCL 에 준다(`Gtk4PopupKeyPressedCB` → `GtkEventKey`) — 목록보다 먼저. LCL 이 쓴 키와 LCL 이 목록을 닫게 한 키(Tab: `TCustomComboBox.KeyDown`)는 목록에 넘기지 않는다. 뗌도 같은 길로 준다. **Return·Escape 는 목록이 먼저** 처리하고 그 직후에 LCL 에 준다(qt5 의 순서 — 측정: 닫힘·고름 보고 뒤에 key-down): LCL 은 둘 중 어느 것이든 받자마자 목록을 닫으므로 먼저 주면 Return 의 고름이 취소된다. "직후"는 다음 이벤트보다 먼저 도는 소스(`g_idle_add_full(G_PRIORITY_HIGH)`)다 — 뗌보다 앞선다. 문자 이벤트는 키 값에서 만든다(팝오버 안에는 글을 받는 것이 없다).

**정정(2026-12-29)**: 위 표와 아래 결정의 "qt5 도 기본·취소 단추를 누른다"는 **틀렸다.** 하네스가 메인 스레드에서 xdotool 을 기다려 누름과 뗌이 한꺼번에 처리된 탓이다. 보통 프로그램에서 qt5 는 고르기·닫기만 한다(`TQtComboBox.EventFilter` 의 `FKeyEnterFix` 가 뗌을 버린다). `PLAN_GTK4_TEST_MATRIX.md` §6 의 H1.

**결정(2026-12-27, 사용자 "권장안으로")**: Return·Escape 가 기본·취소 단추까지 누르는 것은 그대로 둔다(qt5 와 같음). 근거 — 누르는 것은 위젯셋이 아니라 LCL 공통 코드다: 키를 받은 컨트롤의 key-up 에서 `TApplication.ControlKeyUp` 이 `DoReturnKey`/`DoEscapeKey` 를 부른다. win32 위젯셋도 소스로 보면 같은 길이다(실행해 재지는 못했다): 콤보의 창 프로시저(`ComboBoxWindowProc`)와 `TWin32WSCustomComboBox` 에 열린 목록의 Return·Escape 를 LCL 에서 가리는 코드가 없고, 포커스는 콤보의 편집 창에 남으므로 키가 LCL 로 간다. 즉 키를 LCL 에 주는 위젯셋에서는 모두 눌리고, gtk2 만 키가 오지 않아 눌리지 않았다.

**수정 후 측정**: `cbset.sh` 36개 시나리오 중 19개가 qt5 와 줄 단위로 같다(콤보 자신의 `OnChange` 류 이벤트 줄은 빼고 비교 — 그 횟수는 전부터 다르다). 나머지 17개에서 다른 줄은 모두 전부터 있던 것이다: 출발 줄(N-286), F4·Alt 뗌의 Shift 상태·Delete 의 `#127`·Shift+Tab 뒤의 뗌(N-287), Ctrl+Tab 의 `#9`(N-285). 수정 전과의 상태 차이는 위 표의 굵은 칸뿐이다(`cbset_gtk4_s38.txt` 대비: 04·08·09·10·11·16 과 지운 키 표시). `keymatrix` 기본 키 세트(`kmall.sh` 60개 로그): 목록형 콤보 3개만 달라졌다 — Space 로 목록이 열린 뒤의 `a`·Ctrl+A·Tab·Shift+Tab 이 이제 오고 Tab 이 나간다(qt5 와 같은 줄). N-251 의 스크롤 하네스도 같은 까닭으로 콤보 2개가 달라졌다(Alt+Down 뒤의 키가 `kd=[form combo]` — qt5 와 같음).

#### N-284 — 탭 줄의 Left·Right

**수정 전 측정**(`scratch/dp/n268/pc2.lpr` + `pcset.sh` 25 시나리오): 포커스가 탭 줄에 있을 때 qt5·gtk2 는 Left/Right 로 앞·뒤 쪽으로 간다(`OnChanging`·`OnChange`, 포커스는 새 쪽의 첫 컨트롤). gtk4 는 아무 일도 없었다. qt5 는 탭이 어느 쪽에 있든(위·아래·왼쪽·오른쪽) Left/Right 이고 Up/Down 은 아무것도 안 하며, Ctrl·Shift·Alt 가 붙어도 넘긴다. 끝 쪽에서는 멈추고, 보이지 않는 탭은 건너뛰며, `OnChanging` 이 거절하면 그대로다.

**이전 기록의 정정**: N-284 에 "Tab 이 쪽 안의 컨트롤로 간다(qt5 는 탭 컨트롤 다음 컨트롤로)"라고 적은 것은 틀렸다 — 그 측정에서 qt5 는 앞 단계의 Right 로 포커스가 이미 쪽 안에 있었다. 탭 줄에서 Tab 은 qt5·gtk2·gtk4 모두 쪽의 첫 컨트롤로 간다(시나리오 03, 수정 전부터 같음).

**원인**: GtkNotebook 은 화살표의 쪽 넘김을 자신의 포커스 처리기에서 하고, 그것은 GtkWindow 의 move-focus 바인딩이 부른다. LCL 이 쓰지 않은 화살표는 위젯셋이 그 바인딩에 넘기지 않는다(`GtkEventKey`).

**수정**: `TGtk4NoteBook.KeyLeftByLCL` — 노트북 위젯이 포커스 위젯일 때(탭 줄) LCL 이 남긴 Left/Right 를 `prev_page`/`next_page` 로 바꾼다. 쪽 바꿈은 탭 클릭과 같은 길('switch-page')로 LCL 에 간다.

**수정 후 측정**: 25개 중 21개가 qt5 와 줄 단위로 같다. 다른 4개는 이 항목의 키가 아니다(End/Home, Ctrl+Page — N-287; Space·글자의 `OnKeyDown` — N-288). `pc.lpr`(N-240 의 하네스)는 이제 qt5 와 0줄 차이다(전에는 Right 줄에서 갈렸다).

#### 회귀 측정·관문

- `reg37.sh`(결과 `reg39.txt`, N-283 뒤): 직전(`reg38.txt`)과의 차이는 위의 N-251 콤보 2개뿐. `ctab.sh`: qt5 와 0줄. N-284 뒤 `cbset.sh`·`pcset.sh`·`pc.lpr` 다시 측정.
- **관문 k18**(`scratch/dp/gate_k18/`): bigide 오류 0; msgmatrix 40개 모두 exit 0(k17 과의 차이는 `input`·`p12a` 의 관성 스크롤 위치 표본뿐); mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. valsuite 의 k17 대비 차이(핸들 값 제외) 3개: `treeview_validation` 의 `OnChange` 한 줄의 순서(k4·k5 에서도 같은 쪽으로 나온 흔들림), `wscontrols_validation` step10(알려진 흔들림), `wsdialogs_validation` 의 Escape 재시도 횟수 1줄.

#### 남긴 한계 (N-283·N-284)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-283 | 위 수정으로 해소 | 해소 |
| N-284 | Left/Right 는 위 수정으로 해소. Tab 은 차이가 아니었다(정정) | 해소 |
| N-286 | (전부터, 측정 `cbset.sh`) 목록을 열었을 때 키보드의 출발 줄이 현재 항목이 아니라 첫 줄이다 — 목록형: "two" 에서 열고 Down·Down·Return → gtk4 "three", qt5 "four"; 편집형: "two" 에서 Alt+Down·Down·Return → gtk4 "two", qt5 "three" → **2026-12-27 수정**(아래 "수정 후보 — N-286·N-288") | 해소 |
| N-287 | (전부터, 측정) ① F4 가 목록을 열고 닫지 않는다(qt5 는 한다). ② 탭 줄에서 End/Home 이 끝·첫 쪽으로 간다(gtk2 도; qt5 는 아무 일 없음). ③ Ctrl+PageDown/PageUp 이 쪽을 넘긴다 — 쪽 안의 컨트롤에서도(gtk2 도; qt5 는 아무 일 없음), 넘긴 뒤 포커스가 쪽의 둘째 컨트롤에 간다(gtk2 는 첫째). ④ Alt 를 뗄 때의 Shift 상태(gtk4 `[ssAlt]`, qt5 빈 값), qt5 의 Delete `#127` 문자, Shift+Tab 뒤 qt5 는 뗌이 옛 컨트롤에 간다 | 기록 — ① 은 해소(2026-12-29) |
| N-288 | (전부터, 측정 `pcset.sh` 17) 포커스가 탭 줄에 있을 때 Space 와 글자 키의 `OnKeyDown`·`KeyPreview` 가 오지 않는다(뗌만 온다; qt5·gtk2 는 온다) → **2026-12-27 수정**(아래 "수정 후보 — N-286·N-288") | 해소 |
| N-289 | (N-283 의 경계) ① `OnCloseUp` 이 메시지를 돌리면(`ProcessMessages`) 미뤄 둔 Return·Escape 의 key-down 이 그 처리기 안에서, `OnSelect` 보다 먼저 온다(측정 `cbx.sh` 4·6; qt5 는 `OnSelect` 뒤). ② `OnSelect` 가 핸들을 다시 만들면(`Style` 변경) 그 key-down 은 버려진다(재지 않음). ③ 목록이 열린 동안의 글자는 키 값에서 만든다 — 입력기 조합은 없다. ④ `OnKeyPress` 가 지운 Space 는 목록에도 간다(측정: 눈에 보이는 차이 없음) | 기록 |

### 수정 후보 — N-286·N-288 (2026-12-27, 사용자 지시: "수정 후보 (손대지 않음) 을 신중하게 진행합니다. 새 버그가 생기지 않도록 주의하세요")

기준은 qt5 다. 패치: `scratch/patches/n286_n288_gtk4widgets.diff`(`scratch/dp/gtk4widgets_s39.pas` 대비). 고친 파일은 `gtk4widgets.pas` 하나다. 최종 소스 사본: `scratch/dp/gtk4widgets_s40.pas`.

#### N-286 — 열린 콤보 목록의 키보드 출발 줄

**수정 전 측정**(`scratch/dp/n268/cbstart.sh`, 두 종류 콤보 × 18 시나리오, 수정 전 결과 `cbstart_gtk4_s39.txt`): 36개 중 20개가 qt5 와 달랐다. qt5 는 목록을 열면 현재 항목에서 출발한다(Down 은 다음 항목, Return 만 누르면 현재 항목 그대로). gtk4 는 첫 줄에서 출발했고, 목록도 맨 위를 보여 주었다(40개 중 25번째가 현재 항목이어도 0~7번이 보인다). gtk2 는 목록형만 qt5 와 같다.

**원인**: GtkPopover 는 map 될 때 첫 포커스 가능한 자식(목록의 첫 줄)에 포커스를 준다. 목록의 선택(현재 항목)과 포커스 줄은 따로다.

**수정**: 새 `Gtk4ListFocusRow(목록, 위치)` — ① 이미 선택된 그 위치에 `list.select-item` 액션을 보내 그 줄의 위젯이 만들어지게 하고(보이는 범위 밖의 줄은 위젯이 없다; 같은 위치라 선택은 바뀌지 않는다), ② SELECTED 상태인 줄에 포커스를 주고, ③ 틱 콜백(`Gtk4ListShowRowTick`)이 목록과 그 부모가 크기를 얻은 뒤 `list.scroll-to-item` 을 한 번 보낸다(방금 map 된 팝오버의 목록은 크기가 없어 그 자리에서는 스크롤되지 않는다 — 화면으로 확인). 편집형은 `Gtk4ECB_PopoverNotifyVisible`, 목록형은 `Gtk4DropDownButtonToggled` 에서, 둘 다 `OnDropDown` 을 보낸 **뒤**에 부른다(qt5 는 `OnDropDown` 이 바꾼 `ItemIndex` 에서 출발한다 — 측정). `OnDropDown` 은 사용자 코드라 그 뒤로는 파스칼 객체를 건드리지 않고, 부르기 전에 참조를 잡아 둔 GTK 객체(목록, 선택 모델 / GtkDropDown)만 쓴다.

**수정 후 측정**: `cbstart.sh` 36개 중 34개가 qt5 와 같다. 남은 2개는 목록형의 PageDown/PageUp 이동 폭이다(N-290 ①). `cbset.sh`(N-283 의 36 시나리오): qt5 와 같은 것이 19 → 24개, 새로 달라진 것 없음(남은 12개는 F4 — N-287 ①). `cbx.sh`: 4 → 8개(12개 중). 경계 사례 `cbedge.sh` 20개를 수정 전 바이너리와 나란히 비교: 달라진 것은 출발 줄뿐이고, 오너드로(고정)·정렬·1개짜리 목록·`DropDownCount` 보다 적은 목록·`OnDropDown` 이 `ItemIndex` 를 바꾸는 경우·콤보를 없애는 경우가 qt5 와 같다. 마우스로 연 경우(`CB_CLICKOPEN`)도 qt5 와 같다. 화면(`import`): 열 때와 다른 항목을 고른 뒤 다시 열 때 모두 현재 항목이 보인다. 미리보기 뒤 Escape, 다시 열고 Return 은 이제 현재 항목 그대로다(수정 전에는 미리보기 줄 다음 것이 골라졌다 — 측정: "two" 에서 Down·Down·Escape·F9·Return → 수정 전 "three", qt5·수정 후 "two").

#### N-288 — 탭 줄에서 글자 키의 OnKeyDown

**수정 전 측정**(`pcset.sh` 17·26·27·28): 포커스가 탭 줄에 있을 때 Space·글자·숫자·기호 키의 `OnKeyDown` 과 폼의 `KeyPreview` 가 오지 않았다(`OnKeyPress`·`OnUTF8KeyPress`·뗌은 온다). 그래서 `OnKeyDown` 에서 키를 지워도 문자가 왔다(27: qt5·gtk2 는 지워진다). Ctrl·Alt 조합과 기능 키는 왔다.

**원인**: 노트북의 키 컨트롤러에 입력기 컨텍스트가 붙어 있어 문자 키를 입력기가 먼저 가져갔다(단추에서 G2 로 고친 것과 같은 원인).

**수정**: `TGtk4NoteBook.KeyControllerUsesIM` 이 False 를 돌려준다 — 단추·리스트 상자·트랙바와 같은 길이다(문자는 키 값에서 만든다; LCL 이 쓰지 않은 문자 키는 노트북에서 끝난다).

**수정 후 측정**: `pcset.sh` 32개 중 24개가 qt5 와 같다(수정 전 21개; 17·27·28 이 같아졌다). 26 은 Delete 의 `#127`(N-287) 한 줄만 남았다. 달라진 것은 17·26·27·28·31·32 의 탭 줄 키 줄뿐이다. 남은 것: 07·08·10(End/Home, Ctrl+Page — N-287), 29·30·32(편집란의 글자 키에 `OnKeyDown` 이 없다 — 전의 결정, N-224·N-244), 31(Alt+글자로 탭을 고르지 못한다 — N-291 ①). 탭 줄에서 글자 키가 다른 컨트롤의 `&` 단축 문자를 실행하는 것(31 의 `g` → 단추 클릭)은 세 위젯셋이 같다.

#### 회귀 측정·관문

- keymatrix 60개(`kmall.sh`): 직전과 0줄(프로세스 번호가 든 GLib 경고 줄 제외). `ctab.sh`: 직전과 0줄, qt5 와 0줄.
- `reg37.sh`(결과 `reg40.txt`): 직전(`reg39.txt`)과의 차이는 N-251 의 `page_more.log` 6줄 — Space 한 줄은 N-288 의 의도한 변화이고, Home·Ctrl+Left 두 줄은 **N-284 의 결과**다(앞선 Right 가 이제 둘째 쪽으로 넘기므로 뒤의 Home 이 첫 쪽으로 돌아오며 포커스가 쪽 안으로 간다 — Home 만 누르면 그대로, End 뒤의 Home 이면 옮겨 간다는 것을 따로 재서 확인; Home/End 의 쪽 넘김은 N-287 ②, Ctrl+Left 는 qt5 도 같다). `reg39.txt` 는 N-284 를 넣기 전에 돌린 것이었다 — N-284 뒤에 이 묶음을 다시 돌리지 않은 것은 지난 회의 누락이다.
- **관문 k19**(`scratch/dp/gate_k19/`): bigide 오류 0; msgmatrix 40개 모두 exit 0; mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. k18 과의 차이: msgmatrix `p12c` 4줄 — 오너드로 콤보의 목록이 열려 있을 때 그리기 상태의 Focused 가 첫 줄에서 현재 항목의 줄로 옮겨 갔다(N-286 의 결과; qt5 의 그리기 상태와는 비교하지 않았다); `input`·`p12a` 는 관성 스크롤 위치 표본뿐. valsuite 의 차이(핸들 값 제외)는 흔들림 4개다: `toolbar_validation` 의 그리기 횟수(12↔18, k13·k15 에서도 12), `treeview_validation`·`wsdialogs_validation`(k18 에서 났던 것이 돌아옴), `calendar_validation` 1줄(알려진 것).

#### 남긴 한계 (N-286·N-288)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-286 | 위 수정으로 해소 | 해소 |
| N-288 | 위 수정으로 해소 | 해소 |
| N-290 | (콤보 목록, 전부터·측정) ① 열린 목록의 PageDown/PageUp 이동 폭이 다르다(목록형 40개·5번에서 PageDown: qt5 39, gtk4 14; 편집형은 같다). ② 열린 목록에서 글자 키로 항목을 찾지 않는다(`t` → qt5 "two", gtk4·gtk2 그대로). ③ `OnDropDown` 이 `DroppedDown := False` 를 하면 gtk4·gtk2 는 닫히고 qt5 는 열린 채다. ④ `OnDropDown` 이 `Style` 을 바꾸면 목록이 열리지 않고 목록형에서 GLib 경고 2줄이 난다(수정 전에도 같다; qt5 는 열린다). ⑤ 편집란의 글을 고친 뒤 열면 열린 동안의 `ItemIndex` 가 전의 값이다(qt5 는 -1; 고른 결과는 같다). ⑥ (재현하지 않음) 열고 첫 프레임 사이에 프로그램이 항목을 끼워 넣으면 스크롤이 전의 위치로 간다. ⑦ (재현하지 않음) 가변 높이 오너드로의 `OnMeasureItem` 이 목록을 닫으면 포커스 주기를 그만둔다 | 기록 |
| N-291 | (탭 줄) ① Alt+글자로 탭(`&` 가 든 캡션)을 고르지 못한다(전부터·측정 `pcset.sh` 31; qt5·gtk2 는 고른다). ② (재지 않음) 탭 줄에 포커스가 있을 때 죽은 키·Compose 조합이 문자가 되지 않는다(단추와 같은 규칙; 전에는 입력기가 조합했다) | 해소(2026-12-28, "수정 후보 — N-290·N-291": ① 구현, ② 는 재 보니 qt5 와 같다) |

### 수정 후보 — N-290·N-291 (2026-12-28, 사용자 지시: "N-290 N-291 작업을 신중하게 진행합니다.")

기준은 qt5 다. 패치: `scratch/patches/n290_n291_gtk4widgets.diff`(`scratch/dp/gtk4widgets_s40.pas` 대비), `scratch/patches/n290_gtk4wsstdctrls.diff`(`scratch/dp/gtk4wsstdctrls_s40.pp` 대비). 고친 파일은 `gtk4widgets.pas`, `gtk4wsstdctrls.pp` 둘이다. 최종 소스 사본: `scratch/dp/gtk4widgets_s41.pas`, `scratch/dp/gtk4wsstdctrls_s41.pp`.

#### N-290 — 콤보 목록 (항목별)

측정은 `scratch/dp/n268/cbta.sh`(72 시나리오, 결과 `cbta_<위젯셋>.txt`; 수정 전 gtk4 는 앞의 28개만 `cbta_gtk4_s40.txt`). qt5 와 같은 것: 수정 전 28개 중 7개 → 수정 후 72개 중 63개.

| 항목 | qt5 측정 | 처리 |
|---|---|---|
| ② 글자 키로 항목 찾기 | 닫힌 목록형: `t` 가 "two" 를 고른다(OnChange·OnSelect). 열린 목록(두 종류): 그 줄로 가고 Return 이 고른다, Escape 는 그대로. 400 ms 안의 글자는 이어 붙는다(`t`,`h` → "three"; 800 ms 띄우면 따로). 대소문자 무시, 현재 항목 다음부터 돌아가며 찾는다. 못 찾으면 그대로(`t`,`t` 는 "tt"). `OnKeyDown` 이 키를 지우거나 `OnKeyPress`·`OnUTF8KeyPress` 가 문자를 지우면 찾지 않는다. Ctrl·Alt 조합은 찾지 않는다. 오너드로·정렬된 목록도 찾는다 | **구현** — `TGtk4Widget.TypeAheadFind`(규칙) + `TypeAheadKey`(`TGtk4DropDown`: 닫힘·열림, `TGtk4ComboBox`: 열림). 열린 목록은 N-286 의 `Gtk4ListFocusRow` 로 그 줄에 간다(목록 안의 선택은 미리보기라 LCL 에 통지되지 않는다). 닫힌 목록형은 Up/Down 과 같은 "사용자가 고름" 길 |
| (더함) 닫힌 콤보의 PageDown/PageUp/Home/End | PageDown/PageUp 은 한 항목씩(두 종류), Home/End 는 첫·끝 항목(목록형만; 편집형의 Home/End 는 캐럿). gtk2 는 PageDown 이 끝 항목 | **구현** — 두 `KeyLeftByLCL`. 편집형은 수식 키 없는 PageUp/PageDown 을 CAPTURE 에서 먼저 보내지 않는다(`WantsKeyAtCapture`; Up/Down 과 같은 길). 이벤트 순서까지 qt5 와 같다(25·26·29–32) |
| ① 열린 목록의 PageDown/PageUp 폭 | 목록형의 팝업이 40개를 **전부** 보여 준다(화면 확인) — 그래서 PageDown 이 끝 항목으로 간다 | **따르지 않음** — 쪽 넘김은 "보이는 만큼"이고 qt5 도 같다; 다른 것은 팝업 크기(스타일)다. gtk4 는 `DropDownCount` 만큼 보이고 그만큼 넘긴다 |
| ③ `OnDropDown` 안의 `DroppedDown := False` | qt5 만 열린 채 | **따르지 않음** — 프로그램이 닫으라 한 것을 닫는 쪽이 맞고 gtk2 도 닫는다 |
| ④ `OnDropDown` 안의 `Style` 변경 | qt5 는 열린다 | **경고만 해소** — GLib 경고 2줄의 원인: `gtk_toggle_button_set_active` 는 'toggled'(= `OnDropDown`) 를 낸 **뒤** 그 단추에 'active' 통지를 보내는데, 처리기가 핸들을 다시 만들면 단추가 그 사이에 없어진다. `TGtk4DropDown.SetDroppedDown` 이 호출 동안 단추의 참조를 쥔다. 다시 만든 콤보의 목록이 열리지 않는 것은 그대로다(기록) |
| ⑤ 글을 고친 뒤 연 동안의 `ItemIndex` | −1 | **구현** — `TGtk4WSCustomComboBox.GetItemIndex` 의 "목록에 없는 글이면 −1" 검사에서 "닫혀 있을 때만" 조건을 뺐다(열린 동안의 줄 이동은 미리보기라 글을 바꾸지 않고, 고르기는 글을 쓴 뒤에 통지한다). `cbedge.sh` 06·07 이 qt5 와 같아졌다 |
| ⑥⑦ | — | 재현하지 않음(기록 그대로) |

**수정 후 측정**: `cbta.sh` 72개 중 63개가 qt5 와 같다. 남은 9개: 21·22·23(①), 50(닫힌 콤보의 Shift/Ctrl+PageDown — qt5 는 옮긴다), 51·52·55(키로 고른 뒤의 캐럿 — N-292 ①), 53·56(N-292 ②). 기존 묶음: `cbset.sh` 36·`cbx.sh` 12·`cbstart.sh` 36 은 직전 결과와 원본 그대로 0줄. `cbedge.sh` 20개는 14(`t`,Return → "two")와 06·07(⑤)만 달라졌고 stderr 가 비었다(20 의 경고 2줄 포함). 마우스로 열고 `Style` 을 바꾸는 경우도 경고 없음.

#### N-291 — 탭 줄

측정은 `pcset.sh`(32 → 56 시나리오). qt5 와 같은 것: 수정 전 31개 → 수정 후 39개(56개 중).

**① Alt+글자로 탭 고르기 — 구현.** 측정(33–37·40): qt5·gtk2 는 포커스가 어디에 있든(쪽 안, 쪽 밖의 컨트롤, 탭 줄) `&` 가 든 캡션의 쪽으로 간다. qt5 는 포커스가 쪽 안이나 탭 줄에 있었으면 새 쪽의 첫 컨트롤로, 노트북 밖에 있었으면 그대로 둔다(gtk2 는 탭 줄로 옮긴다). Alt+Shift+글자·Alt+Ctrl+글자는 가지 않는다(52·56). `OnChanging` 이 막으면 가지 않는다(37). 탭이 안 보이는 쪽(`TabVisible=False`)·탭 줄이 숨겨진 노트북·꺼진 노트북·안 보이는 노트북은 가지 않고, 꺼진 **쪽**은 간다.
**원인**: 탭 레이블은 'mnemonic-activate' 를 내지만 GtkLabel 의 기본 처리기는 부모가 노트북일 때만 노트북에 넘기는데(`gtk-4.6.9/gtk/gtklabel.c` `gtk_label_mnemonic_activate`), 우리 탭은 상자(그림+레이블)이고 GTK 4 에서 탭 위젯의 부모는 노트북이 아니다. 노트북은 자기 처리기를 탭 위젯(상자)에 걸어 두지만 레이블에서 거기로 가는 길이 없다.
**수정**: `Gtk4PageMnemonicCB`(레이블의 'mnemonic-activate') — 수식 키가 Alt 뿐일 때 `gtk_notebook_set_current_page`. 쪽 바꿈은 탭 클릭과 같은 길('switch-page')이라 `OnChanging`/`OnChange` 가 그대로 온다. 처리기는 `TGtk4Page.DestroyWidget` 에서 뗀다.

**(더함) 쪽이 바뀔 때의 포커스 — 구현.** ① 을 넣고 재니 쪽 안에서 Alt+글자로 넘기면 새 쪽의 **둘째** 컨트롤에 포커스가 갔다(qt5 는 첫째). Ctrl+PageDown 의 같은 증상(N-287 ③ 에 적어 둔 것)과 원인이 같다: 포커스가 떠나는 쪽 안에 있으면 GTK 가 두 번 옮긴다(GtkStack 이 새 쪽 안으로, 이어서 `gtk_notebook_real_switch_page` 가 한 칸 더). `GtkNotebookSwitchPage`('switch-page', GTK 의 처리기보다 먼저)가 그 경우 포커스를 먼저 탭 줄에 둔다 — 그러면 GTK 는 옮기지 않고 LCL 이 첫 컨트롤을 고른다(`TCustomTabControl.ShowCurrentPage`). 08·10(Ctrl+PageDown/PageUp)도 첫 컨트롤이 되었다(gtk2 와 같다; qt5 는 이 키로 넘기지 않는다 — N-287 ③ 의 앞부분은 그대로).
처음에는 "`TGtk4Page.SetFocus` 가 이미 포커스를 가진 쪽에서 다음 자식으로 넘긴다"고 보고 그것을 막았으나 측정으로 틀렸다(변화 없음) — 그 코드는 넣지 않았다.

**(더함) 쪽 바꿈 도중에 대상 쪽이 없어지는 경우.** 교차 검토 1번을 재현하다 찾았다: `OnChanging`(전부터) 또는 위의 포커스 옮김이 부르는 `OnExit`(새로) 안에서 대상 쪽을 `TabVisible := False`/`Free` 하면 프로그램이 **멈췄다**(GTK 의 처리기가 없어진 쪽을 찾는다; `OnChanging` 경로는 수정 전에도 멈춘다; gtk2 도 끝나지 않는다). `GtkNotebookSwitchPage` 가 사용자 코드 뒤에 대상 쪽이 아직 노트북에 있는지 보고(`page_num`), 없으면 그 'switch-page' 를 멈춘다. 측정(Alt+글자·탭 클릭·Ctrl+PageDown × 세 경우): 멈춤 없음, 쪽은 그대로(qt5 는 이웃 쪽으로 간다). 탭 **클릭** 경로는 GTK 가 없어진 쪽을 한 번 더 읽어 `gtk_widget_child_focus` 경고 1줄이 남는다(N-293 ④).

**② 죽은 키·Compose — 고칠 것 없음.** 측정(38·39): 탭 줄과 단추에서 `dead_acute`,`e` → qt5·gtk4 모두 `e` 가 그대로 온다(조합되지 않는다). gtk2 는 죽은 키의 KeyDown(255)이 더 온다.

**수정 후 측정**: `pcset.sh` 56개 중 39개가 qt5 와 같고, 수정 전에 같던 것 중 달라진 것은 없다. 남은 17개: 07·08·10(N-287), 26·29·30·31·32(전의 결정: Delete 의 `#127`, 편집란 글자 키의 `OnKeyDown`), 41·42·43·47(탭을 마우스로 누른 뒤의 포커스 — N-293 ①), 44(코드로 쪽을 바꿀 때 — N-293 ②), 46·50(`OnChanging` 과 OnExit 의 순서만 다르다 — N-293 ⑤), 53·54(단추의 Alt+Ctrl+글자 — N-293 ③).

#### 회귀 측정·관문

- keymatrix 60개(`kmall.sh`, 비교 `scratch/dp/n229/cmpuv.py`): 직전과 달라진 것은 콤보 6개뿐 — 목록형 3개는 Home/End/PageUp/PageDown 이 항목을 고르는 줄(qt5 로그와 같아졌다), 편집형 3개는 PageDown 이 고르는 줄과 그 뒤의 글(N-292 ①). 나머지 54개는 0줄. 교차 검토 수정 뒤 다시 돌려 0줄.
- `ctab.sh`: s40 과 0줄. `reg37.sh`: 교차 검토 수정 전(`reg41.txt`)은 직전(`reg40.txt`)과 0줄(컴파일 시간 줄 제외), 최종 소스(`reg41b.txt`)는 N-244 묶음의 `a4.log` 하나가 달랐다 — 자동완성 콤보에 `a`,`l` 을 치는 시나리오가 "alpha" 대신 "allpha" 로 끝났다. 같은 시나리오를 따로 24번씩 돌리니 **수정 전(s40) 바이너리도 6번, 지금 것도 6번** 그렇게 끝난다(qt5 는 6번 중 0번): 이번 변경과 무관한, 전부터 있던 간헐 증상이다(N-294). 앞의 세 번(`reg39`·`reg40`·`reg41`)은 우연히 나지 않았다.
- **관문 k20**(`scratch/dp/gate_k20/`): bigide 오류 0; msgmatrix 40개 모두 exit 0; mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. k19 와의 차이: msgmatrix `input`·`p12a` 는 관성 스크롤 위치 표본뿐; `p12j` 1줄 — 캐럿 깜박임 표본 다섯 중 마지막 하나(검정 → 흰색)인데, 같은 바이너리로 네 번 다시 돌리니 네 번 모두 전과 같았다(한 번의 표본 시점 차이). valsuite 의 차이(핸들 값 제외)는 흔들림이다: `toolbar_validation` 의 그리기 횟수(12↔18), `wscontrols_validation` step10, `calendar_validation`·`wsdialogs_validation`(k19 에서 났던 것이 돌아옴).

#### 남긴 한계 (N-290·N-291)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-290 | ②⑤ 와 ④ 의 경고는 위 수정으로 해소. ①③ 은 따르지 않음(위 표). ④ 의 "다시 만든 콤보의 목록이 열리지 않는다", ⑥⑦ 은 그대로 | 일부 해소 |
| N-291 | ① 해소. ② 는 qt5 와 같다(측정) | 해소 |
| N-292 | **①③ 은 아래 "N-292·N-293·N-294" 절에서 수정, ② 는 따르지 않음.** (콤보, 측정 `cbta.sh`) ① 닫힌 편집형에서 키(Up/Down/PageUp/PageDown)로 고른 뒤 캐럿이 맨 앞이다(qt5 는 맨 뒤; gtk2 는 gtk4 와 같다; 전부터 — Up/Down 도 같다; 51·52·55). ② 고른 뒤 글을 지우면 qt5 는 `ItemIndex` 를 그대로 둔다(53·56; gtk4·gtk2 는 −1). ③ 닫힌 콤보의 Shift/Ctrl+PageDown 을 qt5 는 PageDown 처럼 쓴다(50; gtk4·gtk2 는 아무 일 없음 — Up/Down 의 규칙과 같게 두었다). ④ 글자 찾기의 대소문자 무시는 `UTF8LowerCase` 비교다 — 그리스어 끝 시그마처럼 소문자가 둘인 글자는 qt5 와 다를 수 있다(재지 않음). ⑤ 유니코드 키심(`$01xxxxxx`)의 글자 찾기는 Xvfb 에서 그 키를 넣지 못해 재지 못했다(qt5 쪽도 키가 오지 않았다; 코드는 `gdk_keyval_to_unicode` 가 주는 대로 받는다). ⑥ 이어 붙는 시간 400 ms 는 Qt 의 기본값(`keyboardInputInterval`)을 적은 것이다 — 측정으로 확인한 것은 100·350 ms 간격은 이어 붙고 800 ms 는 따로라는 것뿐이고, 시스템 설정을 따르지 않는다. ⑦ `AutoDropDown` 이면 PageDown·글자 키가 목록을 열 뿐 고르지 않는다(qt5 와 같다 — 측정 67–70) | 기록 |
| N-294 | **아래 절에서 수정(원인: 선택 보호 누락).** (편집형 콤보의 자동완성, 전부터·간헐, 측정 `scratch/dp/n244/run.sh … a4 "ctrl+a a l" autocomplete`) `AutoComplete` 가 켜진 콤보에 `a`,`l` 을 350 ms 간격으로 치면 4번에 1번쯤 "alpha" 대신 "allpha" 가 된다(자동완성이 선택해 둔 뒷부분을 둘째 글자가 덮지 못한다; s40·s41 각각 24번 중 6번, qt5 6번 중 0번). 원인은 보지 않았다 | 기록 |
| N-293 | **①③ 은 아래 절에서 수정, ② 는 일부, ⑤ 는 따르지 않음.** (탭, 측정 `pcset.sh`) ① 탭을 마우스로 누르면 포커스가 탭 줄에 남는다(qt5 는 새 쪽의 첫 컨트롤 — 쪽 밖에 포커스가 있었어도; gtk2 는 경우에 따라 다르다; 전부터; 41·42·43·47). ② 코드로 쪽을 바꾸면(포커스가 쪽 안일 때) gtk4·gtk2 는 새 쪽 안으로, qt5 는 쪽 밖으로 간다; gtk4 는 그때 둘째 컨트롤의 Enter/Exit 가 한 번 더 지나간다(44; 전부터). ③ 단추의 단축 문자: gtk4 는 Alt+Ctrl+글자로도 눌린다(qt5·gtk2 는 아니다; 53), Alt+Shift+글자는 qt5 도 눌린다. ④ 쪽 바꿈 도중 `OnChanging`/`OnExit` 가 대상 쪽을 없애면 gtk4 는 바꿈을 그만둔다(qt5 는 이웃 쪽으로); 탭 클릭이면 GTK 경고 1줄. ⑤ Alt+글자로 넘길 때 `OnChanging` 이 떠나는 컨트롤의 OnExit 보다 먼저 온다(qt5 는 뒤; 46·50) | 기록 |

### 수정 후보 — N-292·N-293·N-294 (2026-12-28, 사용자 지시 "N-292 N-293 N-294 을 진행합니다")

측정 하네스는 `scratch/dp/n268/` 의 `cb.lpr`·`pc2.lpr`(이번에 `PC_COMBO`·`PC_CHK` 추가), 시나리오 `cbmod.sh`(40)·`cbmod2.sh`(30)·`pcx.sh`(32), 비교 `cmp3.py`(전체 줄)·`cmps.py`(키마다의 상태 줄만)·`show.py`. 결과 파일은 `<스크립트>_<위젯셋>.txt`(수정 전 gtk4 = `_gtk4.txt`, 수정 후 = `_gtk4b.txt`).

#### 항목별 처리

| 번호 | 내용 | 처리 |
|---|---|---|
| N-294 | 자동완성 콤보에 `a`,`l` → 가끔 "allpha" | **수정.** 원인: 글자를 치면 GtkText 가 PRIMARY 선택을 내놓고, 곧이어 LCL 이 자동완성한 뒷부분을 선택하면 다시 잡는다 — 내놓았다는 늦은 통지가 새 선택을 지운다(`TGtk4Entry` 에서 이미 알려진 현상, `Gtk4SelHoldGuard`). 콤보의 `SetEntrySelLength` 만 그 보호를 부르지 않았다. 같은 보호를 부르게 했다. 측정: 수정 전 24번 중 6번 → 수정 후 30번 중 0번(두 차례) |
| N-292 ① | 닫힌 편집형에서 키로 고른 뒤 캐럿이 맨 앞 | **수정.** 목록이 닫힌 채 고르면(`CommitSelection`) 글을 넣은 뒤 캐럿을 끝에 둔다(qt5: Down, x → "i6x"). 목록에서 Return 으로 고른 경우(전체 선택)는 전과 같다 |
| N-292 ③ | 닫힌 콤보의 Shift/Ctrl+PageDown | **수정, 범위를 넓혀 측정.** qt5 의 규칙(`cbmod.sh` 01–25, `cbmod2.sh`): Up 은 Ctrl 이 없을 때(Shift·Alt 는 됨), Down 은 Ctrl·Alt 가 없을 때(Alt+Down 은 목록 열기), PageUp/PageDown 은 어떤 조합이든, Home/End(목록형만)도 어떤 조합이든. 두 콤보의 `KeyLeftByLCL` 과 `WantsKeyAtCapture` 를 그 규칙으로 |
| N-292 ② | 고른 뒤 글을 지우면 qt5 는 `ItemIndex` 유지 | **따르지 않음.** 다시 보니 qt5 의 규칙은 "글이 어떤 항목의 **앞부분**이면 현재 색인"이다 — `TQtWSCustomComboBox.GetItemIndex` 가 `findText`(`QtMatchStartsWith`)로 본다. 그래서 "fou" 도 "" 도 색인이 남는다(`cbta.sh` 51·52·53·56). 글이 항목과 다르면 −1 인 쪽(gtk4·gtk2)이 뜻이 분명하다 |
| N-292 ④–⑦ | 끝 시그마, 유니코드 키심, 400 ms, AutoDropDown | 변경 없음(④⑤ 는 재지 못함, ⑥ 은 값의 출처 기록, ⑦ 은 qt5 와 같음) |
| N-293 ① | 탭을 마우스로 누른 뒤 포커스가 탭 줄에 남음 | **수정.** qt5 의 규칙(`pcx.sh` 10–22): 쪽이 **바뀌면** 새 쪽의 첫 컨트롤(전에 포커스가 어디 있었든), 그 쪽에 포커스 받을 것이 없으면 탭 줄, **현재 탭**을 누르면 탭 줄. 원인: GTK 가 'switch-page' 뒤에 포커스를 탭 줄로 가져가고(`gtk_notebook_gesture_pressed`), 우리 클릭 포커스 단계가 노트북에 한 번 더 주었다. 클릭 포커스 단계에서, 마지막 누름의 대상이 노트북이고 누를 때와 쪽이 달라졌으면 `TCustomTabControl.MaybeSelectFirstControlOnPage` 와 같은 일을 한다(`TGtk4NoteBook.FocusFirstOfPage`) |
| N-293 ② | 코드로 쪽을 바꿀 때 둘째 컨트롤의 Enter/Exit | **일부 수정.** 둘째 컨트롤을 거치는 것은 없앴다(`SetPageIndex` 가 N-291 의 'switch-page' 와 같은 앞 단계를 밟는다 — 그 처리기는 코드가 바꿀 때는 돌지 않는다). 최종 포커스는 전과 같이 새 쪽의 첫 컨트롤(gtk2 와 같음). qt5 는 포커스가 탭 컨트롤 **밖**으로 나가 돌아오지 않는데(`pcx.sh` 30·32–36) 따르지 않았다 — Qt 가 숨겨지는 위젯에서 포커스를 빼는 결과이고, LCL 공통 코드(`ShowCurrentPage`·`MaybeSelectFirstControlOnPage`)의 뜻은 새 쪽이다 |
| N-293 ③ | 단추가 Alt+Ctrl+글자로도 눌림 | **수정.** 원인은 GTK 의 단축 문자가 아니라 우리 키 이벤트였다: Ctrl 을 누르면 문자를 제어 문자로 바꾸는데 Alt 가 같이 눌리면 바꾸지 않아, 글자가 시스템 문자로 LCL 에 가고 `DialogChar` 가 단추·체크 상자를 눌렀다. Alt 가 있어도 바꾼다(gtk2 도 #7 을 준다). `OnKeyPress`/`OnUTF8KeyPress` 는 전과 같다(단추·편집란·메모에서 로그 0줄 차이) |
| N-293 ④ | 쪽 바꿈 도중 대상 쪽이 없어지는 경우 | 변경 없음(가장자리 경우) |
| N-293 ⑤ | `OnChanging` 이 OnExit 보다 먼저 | **따르지 않음.** qt5 는 떠나는 컨트롤의 OnExit 를 먼저 낸다 — 거절(`AllowChange := False`)해도 포커스는 이미 탭 줄로 가 있다(`pcx.sh` 15). 순서를 맞추려면 허락 여부를 알기 전에 포커스를 옮겨야 하고, 결과(쪽·포커스)는 지금도 같다 |

#### 측정 결과 (수정 전 → 후, qt5 와 같은 것)

- `cbmod.sh` 40: 상태 줄 기준 12 → 38. 남은 둘(23·25)은 편집형 콤보의 Ctrl+Home/Ctrl+End — GtkText 는 캐럿을 옮기고 QLineEdit 는 아무 일도 하지 않는다(편집란 자체의 차이).
- `cbmod2.sh` 30: 10 → 30.
- `pcx.sh` 32: 상태 줄 기준 11 → 25. 남은 것: 30·32–36(코드로 바꿀 때 qt5 는 밖으로), 40(아래 N-295 ①).
- `cbta.sh` 72: 전체 줄 기준 63 → 65(50·55 해소; 남은 21·22·23 은 N-290 ①, 51·52·53·56 은 N-292 ②). `pcset.sh` 56: 상태 줄 기준 52(남은 07·08·10 은 N-287, 44 는 N-293 ②), 전체 줄 기준은 39 그대로(41·42·43·47 은 최종 포커스는 같아졌고 이벤트 줄이 다르다 — N-295 ③).
- 탭이 든 쪽 안의 콤보에서 Ctrl+PageDown: qt5 는 **콤보의 다음 항목**으로 가고 쪽은 그대로다(`pcx.sh` 01·02). gtk4 도 이제 그렇다(전에는 쪽이 넘어갔다) — ③ 의 결과.

#### 회귀 확인

- 수정 전(s41)과의 차이: `pcset.sh` 56 중 6개(41·42·43·44·47·53 — 모두 의도한 것), `cbta.sh` 72 중 4개(50·51·52·55 — 의도한 것).
- `cbset.sh` 36·`cbx.sh` 12·`cbstart.sh` 36·`cbedge.sh` 20: 직전 결과와 0줄.
- 키 매트릭스 60개 로그(`scratch/dp/n229/kmall.sh`, 비교 `cmpuv.py gtk4 x gtk4 y`): 3개만 다르다(`comboedit` 의 폼·패널·wanttabs) — Down 으로 고른 뒤 캐럿이 끝에 있어 Delete/BackSpace 의 결과가 달라진 것(①). `ctab.sh`: 0줄.
- `reg37.sh`(`reg42.txt`): 직전(`reg41b.txt`)과의 차이는 N-244 묶음의 `a4.log` 가 다시 같아진 것뿐(N-294 수정) — 그 전(`reg40.txt`)과 같다.
- stderr: 위 측정 전부 0줄.
- **관문 k21**(`scratch/dp/gate_k21/`): bigide 오류 0; msgmatrix 40개 모두 exit 0; mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. k20 과의 차이: msgmatrix `input`·`p12a` 는 관성 스크롤 위치 표본뿐, `p12j` 는 캐럿 깜박임 표본이 k19 까지의 값으로 돌아온 것; mousematrix 는 이동 횟수 표본 3줄(결과 같음); valsuite 는 `toolbar_validation`(그리기 횟수)·`wsdialogs_validation`(알려진 흔들림)과 **`treeview_validation` 3줄** — `MakeVisible` 단계의 `OnChange node=nil` 한 번이 빠졌다(`changes=2` → `1`; k14–k20 은 모두 2). 따로 재 보니 흔들림이다: 같은 예제를 수정 전(s41) LCL 로 만들어 16번 돌리면 7번이 1, 지금(s42) 것은 16번 중 5번이 1(`scratch/dp/tvrun.sh`) — 이번 변경과 무관하다.

#### 남긴 한계 (N-292·N-293·N-294)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-295 | (이번 측정에서 본 것) ① Alt+글자로 체크 상자를 누르면 qt5·gtk2 는 포커스도 체크 상자로 옮긴다, gtk4 는 포커스가 그대로다(`pcx.sh` 40; 단추는 셋 다 포커스가 그대로). ② Alt+Shift+글자로 단추·체크 상자가 눌릴 때 gtk4 는 그 글자의 `OnKeyDown` 이 오지 않는다(qt5·gtk2 는 온다; `pcset.sh` 53·54, `pcx.sh` 40·44) — 둘 다 GTK 가 단축 문자를 LCL 보다 먼저 처리하기 때문이다. ③ 탭을 눌러 쪽을 바꾸면 최종 포커스는 qt5 와 같지만, 새 쪽 첫 컨트롤의 OnEnter 뒤에 OnExit·OnEnter 가 한 번 더 지나간다(GTK 가 포커스를 탭 줄로 가져갔다가 돌아온다). ④ `ShowTabs = False` 인 탭 컨트롤에서 코드로 쪽을 바꾸면 둘째 컨트롤의 Enter/Exit 가 여전히 지나간다(`pcx.sh` 33 — 탭 줄이 없어 앞 단계가 포커스를 받지 못한다). ⑤ 탭 줄의 넘김 화살표를 눌러 쪽이 바뀌어도 새 쪽의 첫 컨트롤로 간다(탭 누름과 같은 규칙; qt5 의 화살표는 쪽을 바꾸지 않는다). ⑥ 편집형 콤보의 글에서 Ctrl+Home/Ctrl+End(위). ⑦ 코드로 쪽을 바꾸는 도중 OnExit 가 탭 컨트롤의 핸들을 다시 만들면(`RecreateWnd`) 그 뒤가 안전하지 않다(교차 검토 1번 — 전부터 같은 경로) | 기록 → **2026-12-28 처리**(아래 "수정 후보 — N-295": ①②③④⑦ 수정, ⑤⑥ 따르지 않음) |

### 수정 후보 — N-295 (2026-12-28, 사용자 지시 "N-295 를 신중하게 처리해주세요")

측정 하네스는 `scratch/dp/n268/pc2.lpr`(이번에 라디오·토글 단추, `PC_DUP`·`PC_MENU`·`PC_TABORD`·`PC_EXITRECREATE`·`PC_EXITRECCHK`·`PC_EXITDIS`·`PC_EXITHIDECHK`·`PC_CHGINGREC` 추가)와 시나리오 `pcy.sh`(54개). 결과 파일은 `pcy_<위젯셋>.txt`(수정 전 gtk4 = `pcy_gtk4.txt`, 수정 후 = `pcy_gtk4e.txt`).

#### 항목별 처리

| 번호 | 내용 | 처리 |
|---|---|---|
| ① | Alt+글자로 체크 상자·라디오 단추를 누를 때 포커스가 안 옮겨 감 | **수정.** GTK 는 토글 단추만 스스로 포커스를 가져간다(`gtk_toggle_button_mnemonic_activate`) — 그래서 토글 상자는 전부터 옮겨 갔다. 체크 상자·라디오 단추의 'mnemonic-activate' 에서 같은 일을 한 뒤 GTK 가 누르게 둔다(`Gtk4ButtonMnemonicCB`). qt5 와 같은 순서(떠나는 컨트롤의 OnExit → 클릭; `pcy.sh` 01·02·09·10·39). 단추는 셋 다 포커스가 그대로라 손대지 않았다 |
| ② | Alt+Shift+글자로 단추가 눌릴 때 그 글자의 `OnKeyDown` 이 없음 | **수정.** GTK 는 단축 문자를 창에서, 어떤 컨트롤보다 먼저 처리하고 Shift 를 "소비된 조합 키"로 쳐서 Alt+Shift+글자도 받는다. 그 경우에는 GTK 가 누르지 않게 하고, 그 키를 포커스 컨트롤의 키로 LCL 에 전달한다 — `OnKeyDown`·`KeyPreview` 가 보고(지우면 눌리지 않는다), 누르는 것은 `TWinControl.DialogChar` 다(qt5 와 같은 줄: 04–07·11·15·16·43–45). **재다가 본 실제 결함**: 메뉴 단축키가 Alt+Shift+G 이고 같은 폼에 `&G` 단추가 있으면 gtk4 는 메뉴 대신 단추를 눌렀다(qt5 는 메뉴; `pcy.sh` 42) — 이 수정으로 메뉴가 받는다. Alt+글자(Shift 없음)는 GTK 그대로다(qt5 도 그 글자의 키 내림이 없다). 한 바이트 문자의 단축 문자만(LM_SYSCHAR 는 한 바이트라 `IsAccel` 이 다른 글자를 맞추지 못한다 — 그런 것은 GTK 그대로) |
| ③ | 탭을 눌러 쪽이 바뀔 때 새 쪽 첫 컨트롤의 OnExit·OnEnter 가 한 번 더 지나감 | **수정.** GTK 가 'switch-page' 뒤에 포커스를 탭 줄로 가져가고, 탭 줄에 포커스가 없었으면 다시 쪽 안으로 보낸다(`gtk_notebook_gesture_pressed`) — LCL 은 'switch-page' 에서 이미 첫 컨트롤을 골랐으므로 그 둘을 그대로 전하면 Exit/Enter 가 한 번 더 난다. 쪽을 바꾼 탭 누름이 클릭 포커스 단계를 기다리는 동안 노트북 안에서 GTK 가 스스로 옮긴 포커스는 LCL 에 전하지 않고, 그 단계가 끝에 GTK 와 LCL 의 포커스를 맞춘다(`Gtk4TabPressHoldsFocus`·`Gtk4TabFocusResync`). 이벤트 줄이 gtk2 와 같아졌다(`pcset.sh` 41·42·43·47; qt5 와는 `OnChanging` 의 자리만 다르다 — N-293 ⑤). 첫 컨트롤을 탭 순서로 고르는 LCL 과 위치로 고르는 GTK 가 다른 쪽에서도(`PC_TABORD`, 49·50·51) 여분의 줄이 없다 — 전에는 두 컨트롤을 오갔다 |
| ④ | `ShowTabs = False` 에서 코드로 쪽을 바꾸면 둘째 컨트롤의 Enter/Exit | **수정.** 원인을 다시 쟀다: 탭 줄이 없는 노트북은 포커스를 받지 못하고, LCL 은 떠나는 쪽에서 이미 포커스를 뺀 상태라(폼의 `ActiveControl` 이 없다) 쪽을 바꾼 뒤 아무것도 고르지 않는다 — GTK 가 포커스를 두 번 옮기고 LCL 이 그것을 따라갔다. GTK 의 포커스를 (LCL 에 알리지 않고) 비운 뒤 쪽을 바꾸고, LCL 이 골랐을 컨트롤에 포커스를 준다(`TGtk4NoteBook.SetPageIndex`). gtk2 와 같은 줄이 됐다(`pcx.sh` 33, `pcy.sh` 35·55). 새 쪽에 포커스 받을 것이 없으면 전과 같다 |
| ⑤ | 탭 넘김 화살표를 눌러 쪽이 바뀌어도 새 쪽 첫 컨트롤로 감 | **따르지 않음(그대로).** qt5 의 화살표는 탭 줄만 밀고 쪽을 바꾸지 않는다 — GTK 의 화살표는 쪽을 바꾼다(`gtk_notebook_do_arrow`). 쪽이 바뀐 뒤의 규칙은 탭 누름과 같게 두는 쪽이 일관된다 |
| ⑥ | 편집형 콤보의 글에서 Ctrl+Home/Ctrl+End | **따르지 않음.** qt5 는 그 키에 아무 일도 하지 않아 전체 선택이 남고 다음 글자가 글 전체를 덮는다(`cbmod.sh` 23·25: "i5" → "x"). gtk4·gtk2 는 캐럿을 옮긴다("xi5"/"i5x") — 편집란의 보통 동작이다. 편집란(`TEdit`)에서는 세 위젯셋이 같다(`pcy.sh` 20·21·22 의 차이는 글자 키의 `OnKeyDown` 뿐 — 전의 결정) |
| ⑦ | 쪽을 바꾸는 도중 처리기가 탭 컨트롤의 핸들을 다시 만드는 경우 | **수정(잰 범위).** 둘이다. (가) 부른 쪽(`TGtk4WSCustomTabControl.SetPageIndex`)이 `finally` 에서 없어진 래퍼의 `EndUpdate` 를 불렀다 — 래퍼가 그대로일 때만 부른다. (나) 탭 누름·Ctrl+PageDown·Alt+글자로 쪽을 바꿀 때 `OnExit` 또는 `OnChanging` 이 핸들을 다시 만들면 GTK 의 'switch-page' 처리기가 창을 떠난 노트북에서 돌아 `Gtk-CRITICAL gtk_root_get_focus` 를 냈다(수정 전 측정: `pcy.sh` 31·32·33·57·58·59 가 stderr 1줄씩) — 처리기 도중 창을 떠났으면 방출을 멈춘다(stderr 0줄, 결과는 전과 같다). 코드로 바꾸는 길(`pg2`, 30·54)은 수정 전에도 stderr 가 없었다 |

#### 측정 결과 (수정 전 → 후, qt5 와 같은 것)

- `pcy.sh` 54(마지막 하나는 3차 검토 뒤에 더했다 — 그것을 뺀 53개 기준): 전체 줄 기준 8 → 30, 상태 줄 기준 22 → 42. 상태 줄이 남은 것: 30·32–35·38·54·55(코드로 쪽을 바꾸거나 OnExit 가 핸들을 다시 만드는 경우 — qt5 는 포커스가 탭 컨트롤 밖으로 나간다, N-293 ②), 40·41(같은 단축 문자가 둘 — N-296 ①), 60·61(N-296 ⑤).
- `pcset.sh` 56: 전체 줄 기준 39 → 41(53·54), 상태 줄 기준 52 그대로. `pcx.sh` 32: 전체 줄 기준 14 → 16(40·44), 상태 줄 기준 25 → 26(40).

#### 회귀 확인

- 수정 전(s42)과의 차이: `pcset.sh` 56 중 6개(41·42·43·47·53·54), `pcx.sh` 32 중 10개(13·14·18–22·33·40·44) — 모두 의도한 것이고, 키마다의 상태 줄은 `pcset.sh` 0개·`pcx.sh` 1개(40: 체크 상자 포커스)만 다르다.
- 콤보: `cbmod.sh` 40·`cbmod2.sh` 30·`cbset.sh`·`cbx.sh`·`cbstart.sh`·`cbedge.sh` 20 은 0줄. `cbta.sh` 72 는 0줄이되 **실행마다 1–4개가 흔들린다**(글자 찾기의 400 ms 창에 걸리는 시나리오; 이 기계의 부하가 높을 때 — 부하 평균 24–31). 수정 전(s42) LCL 로도 4번 중 1번이 4개 달랐고, 지금 것은 마지막 4번이 모두 72개 같았다 — 이번 변경과 무관하다.
- 키 매트릭스 60개 로그(`kmall.sh gtk4 z`, `cmpuv.py gtk4 y gtk4 z`): 0개. `ctab.sh`: 0줄. stderr: 위 측정 전부 0줄.
- `reg37.sh`(`reg43c.txt`, 최종 코드): 직전(`reg42.txt`)과 0줄. 그 전에 한 번(`reg43b.txt`) 한 줄이 달랐다 — `AutoSelect` 편집란에 코드로 포커스를 줄 때 전체 선택이 빠졌다. 따로 재 보니 전부터 있는 흔들림이다(N-296 ④).
- **관문 k22**(`scratch/dp/gate_k22/`, 최종 코드 = `gtk4widgets_s43.pas`): bigide 오류 0; msgmatrix 40개 모두 exit 0; mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. k21 과의 차이(주소·핸들 값을 가리고 비교): msgmatrix `input`·`p12a` 는 관성 스크롤 위치 표본뿐; mousematrix 는 이동 횟수 표본 3줄과 `vtrough` 줄의 스크롤 위치 표본(k18 과 같은 값); valsuite 는 `wscontrols_validation` 의 `step10`(숨겨진 패널의 `PaintTo` — `alloc=(0,0)`; k16·k18·k19 도 같은 값이었던 알려진 흔들림)뿐이고 `menu`·`trackbar`·`wsdesigner`·`treeview`·`toolbar`·`wsdialogs` 는 0줄; IDE 로그는 경로·시각뿐. 관문은 세 번 시작했다 — 첫 번은 내 회귀(위 교차 검토 절의 첫 항목)를 찾아 멈췄고, 둘째는 3차 검토의 두 건을 반영하려고 멈췄다.

#### 남긴 한계 (N-295)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-296 | ① 같은 단축 문자를 가진 단추가 둘이면 gtk4 는 GTK 방식 그대로다: 누르지 않고 포커스만 번갈아 가며(qt5 도 Alt+글자는 그렇다 — 다만 먼저 가는 쪽이 반대다), Alt+Shift+글자도 같다(qt5 는 첫 단추를 누른다; `pcy.sh` 40·41). ② (전부터, 교차 검토에서) 탭을 누르는 도중 `OnExit`·`OnChanging`·`OnChange` 가 **누른 쪽을 없애면** GTK 의 누름 처리기(`gtk_notebook_gesture_pressed`)가 그 쪽의 기록을 계속 읽는다 — 방출을 멈춰도 막지 못한다. `OnChange` 가 쪽을 없애거나 핸들을 다시 만드는 경우는 GTK 기본 처리기도 같다(재지 못함). ③ (전부터, 교차 검토에서) `OnChanging` 이 거절하면서 탭 컨트롤을 없애거나 핸들을 다시 만들면 `BackNoteBookSignal`(idle)이 없어진 위젯 포인터를 본다(재지 못함). ④ (전부터, 이번 회귀 측정에서 봄) `AutoSelect` 편집란에 코드로 포커스를 주면 전체 선택이 가끔 빠진다 — 8개를 한꺼번에 돌릴 때 수정 전(s42) 96번 중 17번, 수정 후 48번 중 5번(`x4rep.sh`); 원인은 조사하지 않았다. ⑤ Alt+글자로 체크 상자로 가는 도중 `OnExit` 가 그 체크 상자를 비활성화하거나 숨기면 gtk4 는 누르지 않는다(qt5·gtk2 는 누른다; 60·61) — 일부러 택한 차이다. ⑥ `OnExit` 안에서 탭 컨트롤의 핸들을 다시 만드는 경우의 Tab 키는 세 위젯셋이 모두 다르다(34). ⑦ 한 바이트가 아닌 단축 문자(`&É` 등)의 Alt+Shift 는 GTK 그대로다(그 글자의 키 내림 없이 눌린다; 재지 못함). ⑧ 그룹 상자·`TStaticText` 의 단축 문자는 이번에 재지 않았다. ⑨ (교차 검토에서, 재지 못함) 탭 누름의 포커스 보류는 마우스 처리 단계가 도는 중에는 꺼진다 — 미룬 마우스 처리기 안에서 연 모달 폼의 탭을 누르거나 `OnChanging` 안에서 `Application.ProcessMessages` 를 부르면 수정 전처럼 여분의 Exit/Enter 가 나거나 GTK 가 고른 컨트롤에 남을 수 있다 | **처리함** — 아래 "수정 후보 — N-296"(⑥ 만 그대로) |

### 수정 후보 — N-296 (2026-12-28, 사용자 지시 "N-296 작업을 진행합니다. 신중하게 진행하세요. 새로운 버그가 생기면 안됩니다.")

측정 하네스는 `scratch/dp/n268/pc2.lpr` 와 시나리오 `pcz.sh`(75개), 선택 보호는 `psel.lpr`, 메모리는 `vg.sh`(valgrind). 바뀐 gtk4 소스는 `gtk4widgets.pas` 하나다.

#### 항목별 처리

| 번호 | 내용 | 처리 |
|---|---|---|
| ① | 같은 단축 문자를 가진 단추 둘 | **수정(qt5 방식).** Alt+글자는 LCL 컨트롤 순서로 첫 단추부터 돌아간다(`Gtk4NextOfMnemonicGroup`; GTK 는 마지막에 쓴 것의 다음부터라 둘째가 먼저였다). Alt+Shift+글자는 하나일 때와 같이 LCL 로 간다 — `OnKeyDown` 이 오고 `DialogChar` 가 첫 단추를 누르며 메뉴 단축키가 먼저다(`pcz.sh` 01–06, `pcy.sh` 40·41). 단추 둘에 탭이나 정적 글이 같은 글자로 섞여도 qt5 와 같다(87·88) |
| ② | 탭을 누르는 도중 처리기가 그 쪽(또는 탭 컨트롤)을 없애거나 핸들을 다시 만듦 | **수정.** 수정 전 측정: `OnChange` 가 누른 쪽을 없애거나 숨기면 **프로그램이 멈췄고**(12·13·15·16), 숨겼다 다시 보이면 **액세스 위반**이 났다(81·82). `OnExit`·`OnChanging` 이 없애면 해제된 쪽 기록을 읽었다(valgrind, 10·14). 이제 쪽 기록(`GtkNotebookPage`)의 참조를 누름이 끝날 때까지 쥐고(`Gtk4ReleaseNoteBookPage`), `OnChange` 뒤에도 쪽이 없어졌거나 노트북이 창을 떠났으면 'switch-page' 방출을 멈춘다. **함께 고친 실제 결함 셋**: `OnChange` 가 또 다른 쪽으로 가면 LCL 의 `PageIndex` 와 GTK 가 보이는 쪽이 달랐다(29); 그때 포커스가 보이지 않는 쪽에 남아 키가 프로그램에 오지 않았다(`SetPageIndex` 의 조건); `OnChanging` 이 앞쪽 쪽을 없애면 `PageIndex` 가 하나 어긋났다(72) |
| ③ | 거절 뒤의 idle(`BackNoteBookSignal`)이 참조 없는 포인터를 봄 | **없앰.** valgrind 로 확인했다(21 — 해제된 위젯을 읽음). 그 idle 이 하던 일(표시를 지움)은 읽는 곳이 없었다 |
| ④ | `AutoSelect` 편집란의 전체 선택이 가끔 빠짐 | **수정.** 원인: 바로 전에 **다른** 편집란이 PRIMARY 선택을 내놓으면 그 늦은 통지가 새 선택을 지운다. 보호(`Gtk4SelHoldGuard`)가 같은 편집란의 것만 봤다. 수정 전 32번 중 3번 → 후 0(최종 코드 64번, 그 전 단계 352번). 프로그램의 다른 곳(메모, 프로그램이 직접 넣은 PRIMARY)이 이미 선택을 가졌으면 되찾지 않는다(`Gtk4PrimaryTakenFrom`) |
| ⑤ | `OnExit` 가 비활성화·숨긴 체크 상자 | **qt5·gtk2 를 따르게 바꿈**(누른다; `pcy.sh` 60·61). 전 회차에 일부러 다르게 둔 것이지만 "qt5 가 기준"이라는 결정과 맞지 않는다. 없어졌거나 핸들이 바뀐 경우는 여전히 누르지 않는다 |
| ⑥ | `OnExit` 가 핸들을 다시 만들 때의 Tab | **그대로.** 세 위젯셋이 모두 다르고(50) qt5 는 활성 컨트롤이 없는 상태로 끝난다 — 따를 만한 기준이 없다 |
| ⑦ | 한 바이트가 아닌 단축 문자의 Alt+Shift | **수정.** qt5·gtk2 는 키 내림만 오고 누르지 않는다(60–62, 독일어 자판의 Ö·Ä) — gtk4 는 눌렀다. 같게 했다 |
| ⑧ | 그룹 상자·`TStaticText` 의 단축 문자 | **수정.** 정적 글의 `FocusControl` 이 gtk4(와 gtk2)에서 동작하지 않았고 `OnKeyDown` 도 없었다(42·43·67·68·74·75) — GTK 의 레이블이 키를 먹었다. 이제 LCL 로 간다(`Gtk4CaptionMnemonicCB`). 그룹 상자는 Alt+글자가 세 위젯셋에서 이미 같았고, Alt+Shift+글자의 `OnKeyDown` 만 없었다(41) |
| ⑨ | 처리기 안의 메시지 루프·대화상자·모달 폼 | **수정.** 누름이 끝나기 전에 그 누름이 배달돼 여분의 Exit/Enter 가 났고, 처리기가 띄운 확인 대화상자가 포커스를 뒤의 폼에 뺏겼다(30–38·52–55). 그 노트북의 누름은 처리기가 끝날 때까지 큐에서 기다린다(`Gtk4DeferredEventWaits`). 처리기가 연 폼에서 또 탭을 누르는 경우까지(85·86). 큐 항목은 위젯의 참조를 쥔다 — 전에는 핸들을 다시 만들면 해제된 위젯을 읽었다(17·21, valgrind) |

#### 측정 결과 (수정 전 → 후)

- `pcz.sh` 75: 끝나지 못한 시나리오(멈춤·액세스 위반) 6(12·13·15·16·81·82) → 0. 키마다의 상태 줄이 qt5 와 같은 것 21 → 43. stderr 가 있는 것 11 → 1(10 의 GTK 경고 "unexpected blinking selection" 한 줄 — 수정 전에도 매번 나온다; 함께 나오던 `Gtk-CRITICAL` 은 없어졌다). 남은 차이의 대부분은 이미 적은 것이다: 쪽을 없애거나 숨길 때 qt5 는 포커스가 탭 컨트롤 밖으로 나간다(N-293 ②), qt5 는 편집란에서 Ctrl+PageDown 으로 쪽을 넘기지 않는다, `OnChanging` 과 OnExit 의 순서(N-293 ⑤).
- valgrind 15 시나리오: LCL·GTK 쪽 오류 0(남는 것은 동적 로더 `dl-load.c` 의 것뿐이고 수정 전에도 있다). 2차 검토를 반영한 뒤에는 그중 8개를 다시 돌려 0.

#### 회귀 확인

- 수정 전(s43)과: `pcset.sh` 56·`pcx.sh` 32 는 0개, `pcy.sh` 54 는 의도한 40·41·60·61 뿐. 콤보(`cbta`·`cbmod`·`cbmod2`·`cbset`·`cbx`·`cbstart`·`cbedge`) 0줄, 키 매트릭스 60개 로그 0개, `ctab.sh` 0줄.
- 선택 보호(`psel.lpr`, 네 경우를 6번씩): 메모와 프로그램이 넣은 PRIMARY 가 수정 전과 같이 남는다. 고르자마자 바로 넘기는 두 경우에 PRIMARY 가 가끔 비는 것(12번 중 1–3번)은 수정 전에도 같다.
- `reg37.sh`(마스크 편집·캐럿·스크롤·입력기, 최종 코드 `reg44_37b.txt`): 직전(`reg43c.txt`)과 0줄.
- **관문 k23**(`scratch/dp/gate_k23/`, 최종 코드 = `gtk4widgets_s44.pas`): bigide 오류 0; msgmatrix 40개 모두 exit 0; mousematrix 실패 0; valsuite 39/40(전과 같음); IDE 기동·종료 정상. k22 와의 차이(주소·핸들 값을 가리고 비교): msgmatrix `input`·`p12a` 는 관성 스크롤 위치 표본뿐; mousematrix 0줄; valsuite 는 `toolbar`·`treeview` 가 이번에 기준(g2)과 같아졌고 `wscontrols` 는 `step10`(알려진 흔들림), `wsdesigner` 는 핸들 값, stderr 는 프로세스 번호·시각뿐. 관문은 두 번 시작했다(첫 번은 2차 검토를 반영하려고 멈췄다).

#### 남긴 한계 (N-296)

| 번호 | 내용 | 처리 |
|---|---|---|
| N-297 | ① `OnExit` 가 탭 컨트롤의 핸들을 다시 만들 때의 Tab(위 ⑥). ② `OnChanging` 이 누른 쪽을 숨겼다 바로 다시 보이면 gtk4 는 쪽을 바꾸지 않는다(qt5 는 바꾼다; 80·81) — 쪽의 핸들이 새로 만들어져 GTK 가 바꾸려던 쪽이 없다. ③ (LCL 공통, 읽기만) 처리기가 탭 컨트롤을 직접 `Free` 하면 `TCustomTabControl.CNNotify`(`customnotebook.inc`)가 돌아온 뒤 자기 필드를 읽는다 — 어느 위젯셋이나 같다. `Application.ReleaseComponent` 는 괜찮다(22·23·25). ④ (전부터, 읽기만) 글자가 거절된 뒤 처리기가 바꾼 선택을 되돌리는 길(`Gtk4SelHoldEnd` 의 `Recaret`)은 메모가 그 사이 PRIMARY 를 가졌는지 보지 않는다. ⑤ `xdotool` 로 보낸 Alt+É 에서 gtk4 만 포커스가 옮겨 간다(45·46; 그 단추가 없어도 같고 수정 전에도 같다). 독일어 자판의 같은 종류 키(63)는 그렇지 않아 시험 도구가 자판을 바꾸는 탓으로 보이나 확인하지 못했다 | 기록 — 처리하지 않고 닫음(2026-12-28 사용자 승인) |

### 콤보의 F4 · 실행 취소(N-298) · N-222 (2026-12-28~29, 사용자 지시 "\"콤보의 F4\" 와 \"새로 찾은 문제(B등급)\" 작업을 신중하게 진행합니다." · "작업이 끝나면 \"N-222\" 도 진행하세요.")

`PLAN_GTK4_TEST_MATRIX.md` 의 시험 측정에서 나온 두 가지와 목록 상자의 남은 한계 하나다. 표(시험 도구)는 만들지 않았다.

**① 콤보의 F4 (N-287 ①) — qt5 방식.** 닫힌 콤보는 조합 키 없는 F4 로, 항목이 있을 때만 열린다. 열린 목록은 F4 로(조합 키가 있어도) 닫힌다. 두 종류의 콤보가 같다(`Gtk4ComboF4`). qt5 와 다르게 둔 것 둘: 닫힌 콤보의 F4 도 `OnKeyDown`·`KeyPreview`·메뉴 단축키가 먼저 받고 **아무도 쓰지 않았을 때만** 연다(qt5 는 닫힌 콤보의 F4 를 `OnKeyDown` 에 전하지 않는다). 그래서 처리기가 지운 F4 는 열린 목록을 닫지 않는다(qt5 는 닫는다).

- 측정(`f4.sh`): qt5 와 상태가 같은 시나리오 10/54 → 51/64(뒤에 10개를 더했다). 남은 13개: 위의 의도한 차이(처리기가 F4 를 지움) 4, 처리기가 `OnDropDown` 안에서 목록을 닫거나 `Style` 을 바꾸는 경우 4(gtk4 는 닫힌 채; `Style` 은 수정 전의 Alt+Down 도 그렇다), 빈 콤보의 Alt+Down 2(gtk4 는 빈 목록을 연다; 전부터), 콤보를 없앤 뒤의 활성 컨트롤 2, 항목에 없는 글일 때 다시 연 목록의 출발 줄 1.
- 메뉴 단축키가 F4 인 폼(`f4menu.lpr`): 두 위젯셋 모두 메뉴가 매번 눌린다. 목록이 열려 있으면 qt5 는 목록도 닫고 gtk4 는 열어 둔다.

**② 실행 취소 (N-298, B 등급).** 코드가 콤보에 넣은 글도 실행 취소 기록에 들어가, 글자 하나를 치고 Ctrl+Z 를 누르면 프로그램이 넣은 글까지 지워졌다("abc" → 빈 글; qt5 는 "abc"). 편집란에서 전에 고친 것(C-DD-10)과 같은 방식으로 코드가 쓸 때 기록을 비운다.

- 그 과정에서 **편집란의 기존 코드가 해제된 메모리를 읽는 것**을 찾았다: Ctrl+Z 도중의 `OnChange` 에서 `Text` 를 쓰면 GtkText 가 쓰고 있는 기록을 비운다(valgrind: 잘못된 읽기 2건). 편집란과 콤보 모두 GtkText 가 신호를 내는 중이면 비우기를 신호가 끝난 뒤로 미룬다(`Gtk4UndoWriteBegin`/`End`·`Gtk4UndoClearCB`). 고친 뒤 valgrind 0건.
- 측정(`cu.sh` 44개): 상태가 qt5 와 같은 것 11 → 31. 남은 13개: 바꿔 친 선택의 취소가 두 번 걸리는 것 4(N-124), 코드의 `ItemIndex :=` 뒤 캐럿이 글 앞에 있는 것 4(qt5 는 끝; 전부터), `OnChange` 가 글을 덧붙일 때의 캐럿 2, 코드 붙여넣기의 취소 1(gtk4 는 되돌린다), `Style` 을 바꾼 뒤의 캐럿과 `Items.Clear` 뒤의 취소 2(i11·i14).

**③ 목록 상자의 출발 줄 (N-222).** 코드로 `ItemIndex` 를 바꾼 뒤의 첫 키가 GTK 의 포커스 줄이 아니라 고른 줄에서 출발한다. GTK 4.6 에 포커스 줄을 옮기는 함수는 없지만, 키가 올 때 `list.scroll-to-item` 으로 그 줄의 위젯을 만들고 포커스를 주면 GTK 의 키 동작이 거기서 이어진다(`TGtk4ListBox.KeyboardRow`). LCL 이 키를 쓰지 않았을 때만, 키 하나마다가 아니라 코드가 줄을 바꾼 뒤 한 번만 한다(`FKeyRowValid`) — 그래야 Ctrl+Down 으로 포커스만 옮기는 동작이 남는다. 고른 줄이 없으면 이동 키는 첫 줄을 고른다(qt5·gtk2; 전에는 둘째 줄). Space 는 이미 옛 줄로 가는 중이라 고른 줄에 대해 직접 한다.

- 측정(`lb.sh`, qt5 와 상태가 모두 같은 시나리오, 수정 전 → 후): 목록 상자 2 → 26/28, 확장 선택 3 → 22/28, 체크 목록 2 → 19/28, 소유자 그리기 2 → 26/28. 확장 선택이 아닌 다중 선택은 0/28 그대로(이동 키가 선택도 옮긴다 — gtk2 와 같고 qt5 는 줄만 옮긴다; 출발 줄은 이제 맞다). 여러 열(`Columns`)은 1 → 3/28 — Down 이 아래 칸으로 간다(qt5·gtk2 는 다음 항목; 전부터).
- 목록 뷰(`TListView`)에도 같은 증상이 있다(gtk2 도 같다). 이번 범위가 아니어서 손대지 않았다.

| 번호 | 내용 | 처리 |
|---|---|---|
| N-299 | 이번에 보고 적기만 한 것: 콤보의 코드 `ItemIndex :=` 뒤 캐럿이 글 앞에 있다(qt5 는 끝) · 빈 콤보의 Alt+Down 이 빈 목록을 연다 · 목록 뷰의 첫 화살표도 코드가 고른 줄에서 출발하지 않고, `OnKeyDown` 에서 지운 Down 도 줄을 옮긴다 · 목록 상자의 End 는 고른 줄이 없을 때 끝으로 간다(gtk2 도; qt5 는 첫 줄) · 다중 선택에서 Space 가 고른 줄을 푼다(qt5·gtk2 의 확장 선택은 그대로 둔다) · `OnMeasureItem` 안에서 항목을 다시 채우면 비정상 종료(전부터; 수정 전 코드에서도 같다) · `OnSelectionChange` 안에서 목록을 `Free` 하면 예외(LCL 공통, 세 위젯셋이 같다) · `OnChange` 가 글을 쓰고 같은 처리기에서 메시지 루프를 돌리면, 그 직후 0.05초 안에 친 글자는 취소 기록에 남지 않을 수 있다(읽기만) | 기록 |

회귀: 콤보 묶음 `cbx`·`cbta`·`cbmod`·`cbmod2`·`cbedge`·`cbstart` 0줄, `cbset` 은 F4 가 든 시나리오만. `reg43.sh`·`reg37.sh`: `cbset`(F4)과 폼 스크롤의 `listbox.log` 10줄(출발 줄이 바뀐 결과) 말고는 전과 같다. 키 로그 하나(`fspin`)는 Xvfb 가 뜨지 않아 비었던 것이고 다시 재니 0줄이다. 관문 k24 통과: IDE 빌드 오류 0, 메시지 모드 종료 상태 모두 0, 마우스 67구역 실패 0, IDE 두 번 기동. k23 과 다른 것은 스크롤 애니메이션의 표본 값과, 앞선 관문에서도 두 값이 번갈아 나온 두 줄(`wscontrols` 의 숨긴 패널 `PaintTo`, `wsdialogs` 의 Escape 횟수)뿐이다.

## 6. 교차 검토 판정표

### P1 구현 교차 검토 (codex 1회차, 2026-12-23) — 11건

"내 확인"은 이 세션에서 직접 연 줄·직접 돌린 시험이다.

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | 드롭다운 DropDown/CloseUp 을 동기 배달하므로 처리기가 콤보를 없애면 LCL·GTK 가 죽은 객체를 계속 쓴다 | 시험 J12(OnCloseUp 안에서 `Style` 변경 = 네이티브 닫기 도중 핸들 재생성), J7(OnSelect 안에서 재생성): 종료 0, stderr 없음. 자기 처리기 안에서 컨트롤을 `Free` 하는 것은 어느 위젯셋에서도 지원되지 않는다 | ⚖️ 사실관계 일부 — 재생성 경로는 실측으로 안전, 변경 없음 |
| 2 | 코드 선택 통지 중 처리기가 그 항목을 지우면 LCL `CNNotify` 가 해제된 `TListItem` 을 쓴다 | `include/customlistview.inc:698-707`(`DoSelectItem` 이 `AItem.Selected` 를 쓴 뒤 처리기 호출) — LCL 공통 코드이고 qt5·gtk2 도 같은 통지를 동기로 보낸다 | ⚖️ 사실이나 위젯셋 밖(LCL 공통) — 변경 없음 |
| 3 | 다중 선택에서 `FSelShadow` 가 GTK 의 살아 있는 비트셋을 가리켜 변화가 보이지 않는다 | `gtk-4.6.9/gtk/gtkmultiselection.c:106-113`(`gtk_bitset_ref(self->selected)` 반환). 단일 선택은 `gtkselectionmodel.c:94-110` 에서 새 비트셋 | ✅ 채택 — `gtk4_bitset_copy` 바인딩 추가, 사본 보관. J9 로 다중 선택 통지 확인 |
| 4 | `ItemSetChecked` 의 행 rebind 가 bind 안(사용자 그리기 처리기)에서 불리면 팩토리에 재진입한다. `TListItem.SetChecked` 는 같은 값에도 WS 를 부른다 | `include/listitem.inc:676-685`(동등 비교 없음), `Gtk4CV_FactoryBind` 가 `IntfCustomDraw` 호출 | ✅ 채택 — 모델 교체를 버리고, 묶인 행의 체크 버튼을 찾아 직접 맞춘다(`Gtk4CV_FindCheckButton`). J11(그리기 처리기가 `Checked` 를 씀) 정상 |
| 5 | 선택 통지 중 처리기가 행을 지워 색인이 밀리면 뒤 행의 통지가 빠진다 / `EndUpdate` 뒤 생존 확인이 없다 | 앞: 코드상 사실. 수정 전에는 해제 통지가 아예 없었고 밀린 색인으로 그대로 통지했다. J4(처리기가 행 삭제)는 qt5 와 같은 순서. 뒤: `TGtk4ListView.EndUpdate` 가 지연 rebind 를 돌림 | ⚖️ 뒤쪽만 채택(`EndUpdate` 뒤 `Gtk4IsLiveWidgetPointer`). 앞쪽은 한계로 기록 |
| 6 | 체크 통지 중 `ItemGetChecked` 덮어쓰기가 처리기의 쓰기를 가린다 | `include/customlistview.inc:683-696`: `DoItemChecked` 가 처리기 호출 **전** `AItem.Checked := B` 로 WS `ItemSetChecked` 를 부른다 | ✅ 채택 — 그 첫 쓰기에서 덮어쓰기를 끝낸다(`CheckNotifyIndex := -1`). J3: 처리기가 False 로 되돌리면 최종 False, 다음 클릭은 다시 True 통지. 예외 대비 `finally` 는 불필요(11번) |
| 7 | 체크 목록 상태가 `Put`/`Move`/`Exchange`/`Sort` 에서 사라진다. 정렬된 컨트롤은 핸들 재생성 때도 잃는다 | `Put` 이 항목을 새로 만드는 것은 확인(`gtk4private.pas` `TGtkStringListStrings.Put`). 정렬+재생성 경로는 ⚠️ 미확인 | ✅ 사실(앞부분) — `Put`/`Sort` 를 고치는 P2 에서 상태 이전을 함께 구현하고 그때 재생성 경로를 시험 |
| 8 | 체크 버튼이 `GtkListItem` 보다 오래 살면 `lcl-listitem` 이 죽은 포인터다 | `gtk-4.6.9/gtk/gtksignallistitemfactory.c:135-145`: unbind 신호 → 부모 teardown(자식 분리) → teardown 신호 순서. **teardown 신호 때는 자식이 이미 없다**(처음 넣은 teardown 처리기는 무효였다 — 내 오류) | ✅ 채택 — 포인터를 bind 에서 적고 `unbind` 에서 지운다 |
| 9 | `OnGetItems` 가 목록을 닫으면 CloseUp 뒤에 DropDown 이 간다 / 선택 항목 글자 교체 때 `LM_CHANGED` 가 사라진다 | 앞: `Gtk4DropDownButtonToggled` 코드. 뒤: probe2 에서 qt5·gtk2 는 `Items[1]:=` 에 Change 0회 | ⚖️ 앞 채택(`IntfGetItems` 뒤 버튼 상태 재확인). 뒤 기각 — 코드로 바꾼 글자는 통지 대상이 아니다 |
| 10 | 핸들 재생성 때 복원되는 선택이 다시 통지된다 | J10(선택 행이 있는 상태에서 `ViewStyle`·`MultiSelect` 변경): gtk4 통지 0건(qt5 는 5건, gtk2 1건) | ❌ 기각 — 실측으로 재현되지 않음 |
| 11 | `Gtk4CV_SelectionChanged` 에서 `try/finally` 를 뺐으므로 예외가 새면 비트셋 누수·갱신 잠금 | `gtk4widgets.pas` `TGtk4Widget.DeliverMessage`(5396-5411): `try … except Application.HandleException` — 예외가 밖으로 나오지 않는다 | ❌ 기각 |

내 오류(먼저): 3번(살아 있는 비트셋 공유 — 다중 선택 통지가 전부 빠졌을 것), 4번(bind 재진입), 8번의 1차 대응(teardown 신호 시점 오해).

### P2 구현 교차 검토 (codex 1회차, 2026-12-23) — 10건

판정은 모두 이 세션에서 소스를 열거나 3개 위젯셋에서 실측한 뒤 내렸다. 측정은 `msgmatrix input3`(K1–K9), 수정 전 값은 P2 1차 구현 상태의 gtk4.

내 쪽 오류였던 것: 1·2·3·4·5·7·9 (7건).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 선택 없는 드롭다운 목록에서 Return 이 고르지 못함 | `gtk-4.6.9/gtk/gtkdropdown.c` `row_activated` 가 `position` 을 쓰지 않고 `popup_selection` 의 선택을 확정하는 것 확인. K1: gtk4 idx −1·통지 0, qt5·gtk2 idx 0·Change+Select | ✅ 채택 — N-13. 수정 뒤 K1 = qt5 |
| 2 | 이름 변경·재배열 뒤 보이는 체크 상자가 틀림 | `gtklistitemmanager.c:713` items-changed 안에서 `ensure_items`(동기 bind), `Gtk4CLB_FactoryBind` 가 bind 때 상태를 읽음. SyncRow 를 뺀 빌드와 넣은 빌드의 스크린샷 비교: 뺀 쪽은 체크 표시 없음. (K2 의 클릭 시험은 두 빌드에서 같은 값이라 판별력이 없었다) | ✅ 채택 — N-14 |
| 3 | Style 변경 재생성 뒤 Sorted 가 사라짐 | `customcombobox.inc` `InitializeWnd` 가 `NewStrings is TStringList` 일 때만 Sorted 를 넘김. K3: 수정 전 `Add(a)=2`(핸들 전 Sorted), 재생성 뒤 `Add(c)=3`; qt5·gtk2 0 / 2. 재생성뿐 아니라 핸들 전 Sorted 전체가 해당 | ✅ 채택(범위는 지적보다 넓음) — W-20 보강 |
| 4 | 펼쳐진 편집 콤보에 정렬 삽입이 일어나면 확정 색인이 어긋남; Put/Reorder 가 미리보기를 확정 행으로 바꿈; 같은 글자 대입도 편집란을 다시 씀 | K4: 수정 전 펼친 상태 idx 2(qt5·gtk2 3), Escape 뒤 idx 2 인데 글자는 d. Put·Reorder 는 코드로 확인(`SelectItemNoNotify` → `SetModelIndex` 가 확정 색인을 덮어씀) | ✅ 채택 — N-15. 펼친 상태의 Put/Reorder 는 코드 수정만, 실측 없음 ⚠️ |
| 5 | 재배열 중 소유자 그리기 콤보의 `OnMeasureItem` 이 `Objects = nil` 을 봄; 핸들러가 Style 을 바꾸면 파괴 | K5: nil 7회(qt5·gtk2 0) → 수정 뒤 0. 핸들러가 재배열 도중 핸들을 다시 만드는 경우는 고치지 않았다(다른 목록 조작에도 같은 전제) | ⚖️ 앞부분 채택 — N-16, 뒷부분 미처리 |
| 6 | 편집 콤보: 없는 글자를 친 뒤 `ItemIndex := -1` 이 네이티브 확정 색인을 지우지 않음; qt5 는 앞부분 일치로 판단 | `TCustomComboBox.SetItemIndex` 의 `if Val = GetItemIndex then exit`, `qtwsstdctrls.pp` `GetItemIndex`(findText = −1 이면 −1, currentIndex 는 그대로), `qtwidgets.pas` `findText` 의 `QtMatchStartsWith` 확인. 앞의 것은 qt5 도 같은 구조. 뒤의 것은 사실 — gtk4 는 "목록에 같은 글자가 있는가"로 판단 | ⚖️ 변경 없음. 차이로 기록(목록 항목의 앞부분만 친 상태에서 qt5 는 색인 유지, gtk4 는 −1; gtk2 는 미측정 ⚠️) |
| 7 | 보이지 않는 항목의 Move/Exchange 가 스크롤을 맨 위로 | K7: TopIndex 100 → 0(qt5·gtk2 100). `gtklistitemmanager.c` 의 tracker 갱신(구간 뒤 = 이동량만 보정, 구간 안 = 비례 위치) 확인 | ✅ 채택 — N-16. 수정 뒤 4가지 조작 모두 100 |
| 8 | 정렬된 목록에 Insert/Put/Move 하면 이진 탐색 전제가 깨짐 | 코드상 사실(위치 지정 편집은 `FSorted` 를 건드리지 않음). qt5 는 정렬 목록 Insert 에 `EStringListError`, gtk2 는 허용(probe3 1차 실행에서 측정). `AddHistoryItem` 의 `InsertObject(0, …)` 확인 | ⚖️ 변경 없음 — gtk2 와 같은 동작. 예외를 던지면 `AddHistoryItem` 이 깨진다 |
| 9 | 다중 선택 ItemIndex 가 현재 행이 아니라 첫 선택 행 | K9(2번 클릭, Ctrl+5번 클릭): gtk4 2, qt5·gtk2 5. `qtwsstdctrls.pp` `GetItemIndex` = `currentRow` 확인 | ✅ 채택 — N-07 보강. 수정 뒤 5 |
| 10 | 행 높이가 다르면 한 행의 높이로 계산한 사각형·색인이 틀림 | 코드상 사실. 예전 추정(전체 높이 ÷ 항목 수)도 같은 전제였다. 높이가 다른 목록은 측정하지 않음 ⚠️ | ⚖️ 변경 없음 — 한계로 기록 |


### P3 구현 교차 검토 (codex 1회차, 2026-12-23) — 6건

내 쪽 오류였던 것: 1·3·4, 그리고 6(W-22 를 고치면서 `SetSelLength` 의 기준점을 맞추지 않음).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 시한으로 끝난 붙여넣기가 선택된 글자를 지운다 | `clipbrd.inc` `GetAsText`(읽기 실패 → `''`), WS `Paste` 의 `SelText := AsText` 확인. clipmatrix S17(소유자가 형식을 알린 뒤 SIGSTOP): 1차 구현 `PASTE text=[] time=lt8s`. 소유자를 응용 시작 전에 멈추면 형식을 몰라 재현되지 않았다 | ✅ 채택 — 빈 글자는 붙이지 않음. 수정 뒤 `text=[keep]` |
| 2 | X11 읽기는 시한 뒤에도 GDK 안에 남고 다음 읽기에 섞일 수 있다; 취소 오류가 다음 대상 요청을 일으킨다 | `gdkselectioninputstream-x11.c` 에 취소 연결·시한 없음(`g_task_new(…, cancellable, …)` 뿐), `gdkclipboard-x11.c` `gdk_x11_clipboard_read_got_stream` 이 오류 때 다음 대상을 요청하는 것 확인. 섞임과 종료 시 충돌 가능성은 확인하지 못함 ⚠️ | ⚖️ 사실 부분은 한계로 기록, 코드 변경 없음(GDK 내부) |
| 3 | 빈 text/plain 제공자를 만들면 나중에 데이터를 주는 소유자(SynEdit 의 PRIMARY)가 빈 텍스트로 선택을 차지한다 | `clipbrd.inc` `SetSupportedFormats`(빈 스트림으로 `GetOwnerShip`), `synedit.pp` `AquirePrimarySelection`(`SetSupportedFormats` 뒤에 `OnRequest` 대입) 확인 | ✅ 채택 — 빈 제공자 방식을 버리고 "내 이전 스냅숏만 내린다"로 바꿈. S3 = 대상 목록 NONE |
| 4 | 호출자 스트림의 `Write` 예외가 힙 레코드를 새게 한다 | 코드상 사실 | ✅ 채택 — try/finally(입력 스트림 닫기 포함) |
| 5 | 스트림을 받은 뒤의 동기 읽기는 여전히 멈출 수 있다(기존) | `gdkselectioninputstream-x11.c` `fill_buffer` 의 블로킹 pop 확인. 실측 없음 ⚠️ | ⚖️ 사실, P3 범위 밖 — N-18 로 이월 |
| 6 | 메모 `SetSelLength` 가 여전히 캐럿을 기준점으로 쓴다 | M1: 앞방향 선택 뒤 `SelLength := 1` → 1차 구현 4/`e`, qt5 1/`b`, gtk2 4/`e`. `qtwsstdctrls.pp` `SetSelLength` 가 선택 시작을 쓰는 것 확인 | ✅ 채택 — 선택 시작 기준. 수정 뒤 1/`b` |

부수 확인: 읽기 전용 주석("qt5·gtk2 의 네이티브 위젯이 거부")이 부정확하다는 지적 — M2 실측(qt5 TEdit 는 바뀜)과 일치, 주석을 고쳤다.


### P4 구현 교차 검토 (codex 1회차, 2026-12-24) — 11건

내 쪽 오류였던 것: 1·2·3·4(버튼 상태를 수식 마스크로 기억함), 6(US 표를 자판과 무관하게 적용), 8(데드키가 pre-dispatch 대상이 됨), 9(디자이너 판정을 같이 고치지 않음), 그리고 주석 하나(Pause 등이 제어 문자를 낸다고 적었으나 `gdk_keyval_to_unicode` 는 0).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | Wayland 에서 오른쪽·가운데 버튼 상태가 뒤바뀌고 뗀 뒤에도 남는다 | `gtk-4.6.9/gdk/wayland/gdkdevice-wayland.c` `pointer_handle_button`: 버튼 번호는 SECONDARY=3 인데 수식 비트는 `GDK_BUTTON1_MASK << (button - BUTTON_BASE - 1)`. Wayland 실행은 못 함 ⚠️ | ✅ 채택 — 마스크 대신 버튼 번호 집합 |
| 2 | 뒤로/앞으로 버튼은 8/9 인데 4/5 로 읽는다 | `gdkdevicemanager-xi2.c`: 4–7 press 는 스크롤로 바꾸고 release 는 버림. Wayland `gdk_button = button - BUTTON_BASE + 4` | ✅ 채택 — `VK_XBUTTON1/2` = 8/9. 마우스 메시지 쪽은 N-27 |
| 3 | 지연 배달이 더 새로운 버튼 상태를 덮어쓴다(죽은 위젯 항목 포함) | 1차 구현이 큐 항목마다 전역 상태를 썼음을 코드로 확인 | ✅ 채택 — 배달 중인 버튼만 임시로 답하고 전역 상태는 원시 이벤트만 바꾼다 |
| 4 | 그랩이 release 를 가져가면 눌림이 남는다 | 1차 구현은 motion 때 상태 전체를 갱신했으나 enter/leave 는 보지 않았다. X11 끌어놓기가 release 를 가로채는지는 열어 보지 않음 ⚠️ | ⚖️ 부분 채택 — 버튼 없는 motion 이 1..3 을 지운다(enter/leave 분기는 넣었다가 P5a 에서 죽은 코드임을 확인하고 뺐다). 포인터가 우리 위젯 위로 돌아와 움직이기 전까지는 남을 수 있다 |
| 5 | 메모에서 Ctrl+/ 가 메뉴 단축키와 GTK 전체 선택을 함께 실행한다 | `GtkEventKey`: 처리된 CN_KEYDOWN 에 entry/memo 는 `exit(false)`. `gtktextview.c`: `GDK_KEY_slash`+Ctrl → `select-all`. 실측 없음 ⚠️ | ⚖️ 사실이나 P4 가 만든 구조가 아님(모든 메모 단축키 공통) — N-20 으로 이월 |
| 6 | AZERTY 에서 `&` 가 `VK_7` 이 된다 | `keysfr` 실측: 수정 전 1차 구현은 US 표 값, gtk2 는 49 | ✅ 채택 — 숫자 키 규칙. 수정 뒤 49/50/55/48(gtk2 와 같음). pressed-shadow 가 원시 keysym 을 쓴다는 부분은 확인하지 않음 ⚠️ |
| 7 | 키맵 대체가 못 찾는 경우(ru 단독, entry 의 유니코드 keysym+Ctrl, Wayland 상위 레벨) | `gdkkeys-wayland.c` 의 레벨 인자 0 고정 확인. entry: 1차 구현이 0xFFFF 초과를 먼저 돌려보냈음 | ⚖️ entry 는 채택(Ctrl/Alt 가 있으면 조회), 나머지는 한계 N-22·N-24 |
| 8 | 데드키가 pre-dispatch 대상이 되어 조합이 시작되지 않을 수 있다 | 1차 구현의 `Gtk4EntryWantsPreDispatch` 가 수식키 없이도 키맵 대체를 썼음. `keysintl` 실측(수정 뒤): 에디트·메모에서 `é è ë` 입력됨 | ✅ 채택 — 수식키 없으면 키맵을 보지 않음(P4 이전과 같은 판정) |
| 9 | 디자이너 Ctrl+Z/Y 판정이 원시 keysym 만 본다 | `Gtk4IsUndoRedoShortcut` 확인 | ✅ 채택 — 같은 VK 함수 사용. 디자이너 실측 없음 ⚠️ |
| 10 | Break·SysRq 값이 gtk2 와 다르다; `VK_RMENU`·Super 조회 불일치 | `gtk2proc.inc`: `GDK_KEY_Sys_Req → VK_SNAPSHOT`. gtk2 디렉터리 전수 grep 에 `GDK_KEY_Break` 없음. `qtwidgets.pas`: Print→`VK_PRINT`, SysReq→`VK_UNKNOWN` | ❌ 값 변경 없음. SysRq 를 `VK_SNAPSHOT` 으로 바꿔 재 보니 KD 44 / KU 42 로 어긋났고 gtk2 실측은 KD 42 / KU 42(`out/gtk2_keys.log`)여서 `VK_PRINT` 로 되돌렸다 — 소스 표와 실측이 달랐다. "gtk2 는 Break 를 VK_CANCEL 로 보낸다"는 근거 없음. `VK_RMENU`·Super 는 기록만 |
| 11 | Latin-1 값이 IDE 단축키와 겹친다(`à`→0xC0=`VK_OEM_3`); `FLastKeyVal` 은 잘린 값을 비교한다 | `keysfr` 실측: 숫자 키 규칙 뒤 `à` 는 48. 그 밖의 Latin-1 은 qt5 와 같은 값(독일 ü 220, ß 223). `FLastKeyVal` 은 확인하지 않음 ⚠️ | ⚖️ 숫자열은 해결, 나머지는 qt5 와 같은 동작이라 유지 |

맞다고 한 것 가운데 확인한 것: `gdk_display_map_keycode` 결과 해제(코드), 단일 선택 `set_selected` 가 `can_unselect` 를 보지 않음(`gtksingleselection.c`). 수정 뒤 회귀는 §5 P4 의 표.

### P5a 구현 교차 검토 (codex 1회차, 2026-12-24) — 15건

내 쪽 오류였던 것: 1·2(배달 시각으로 시간 판정, 이력 끊기 순서), 3(좌표), 8(컨텍스트 메시지 구조를 그대로 둔 채 부모까지 확대).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 지연 배달 때문에 클릭 간격이 배달 시각으로 재진다 | `controls.pp` `LastClickInTime` = `GetTickCount64 - LastMouse.Time`. U14·U15 로 재현: qt5·gtk2 는 멈춤 뒤 가짜 더블/느린 핸들러 때 더블 놓침 | ✅ 채택 — 이벤트 시각으로 판정. 수정 뒤 U14 단일, U15 Double |
| 2 | 스크롤바·버튼 누름의 이력 초기화가 순서를 벗어난다 | 1차 구현은 콜백 시점에 `WinHandle := 0`, 분류는 나중. 코드상 사실. 실측 없음 ⚠️ | ✅ 채택 — 끊는 누름의 시각을 기억해 순서대로 적용. 모르는 버튼도 이력을 끊는다 |
| 3 | `AMousePos` 에 클라이언트 좌표를 넘겨 다른 컨트롤의 스타일을 본다 | `controls.pp`: `AWinControl.ControlAtPos(AWinControl.ScreenToClient(AMousePos), [])`. qt5(`LazPos`)·gtk2(`EventXY`)도 클라이언트 좌표. U2b·U2c 실측: qt5·gtk2 는 스타일과 반대 결과 | ✅ 채택 — 화면 좌표. qt5·gtk2 와 달라지는 것을 문서에 명시 |
| 4 | 3px 규칙으로 4px 떨어진 더블클릭이 사라진다; 컨트롤이 움직이면 떨어진 곳도 더블 | `DblClickThreshold = 3` 확인. 뒤쪽은 화면 좌표로 해소 | ⚖️ 3px 는 공통 규칙(qt5·gtk2 와 같음)이라 유지 |
| 5 | Wayland 오른쪽/가운데 놓임 상태가 틀리다 | P4 #1 과 같은 근거(`gdkdevice-wayland.c`). 실측 없음 ⚠️ | ⚖️ 사실, 기존 결함 — N-32, 사용자 실기 |
| 6 | 부모에게 넘긴 메시지가 겹친 그래픽 형제에게 간다 | `wincontrol.inc` `TWinControl.WMContextMenu` 가 `ControlAtPos` 로 자식에게 먼저 `Perform` | ⚖️ 사실, LCL 공통 동작 — N-29 |
| 7 | 자식 핸들러가 직접 메뉴를 띄우면 부모 메뉴가 또 뜬다 | 코드상 사실. gtk2 `DeliverContextMenuMessage` 도 결과 0 이면 계속 올라감 | ⚖️ 기준 위젯셋과 같은 조건 — N-30 |
| 8 | 컨텍스트 메시지가 마우스 메시지 복사본이라 hWnd 가 Keys 값이다 | `lmessages.pp`: `TLMMouse.Keys` 와 `TLMContextMenu.hWnd` 가 같은 자리 | ✅ 채택 — `TLMContextMenu` 로 새로 만들고 단계마다 hWnd 설정(키보드 경로와 같은 형태) |
| 9 | 확장 버튼의 암묵 그랩이 남는다 | `gtkmain.c` 의 해제 조건(버튼 비트 1개), U13 실측 | ⏭️ P5b(E-IN-14) 대상 |
| 10 | 확장 버튼의 눌림 상태가 백엔드마다 다르다; Wayland 의 BACK/FORWARD 는 10·11 | `gdkdevice-wayland.c` `button - BUTTON_BASE + 4` 확인(BTN_SIDE=8, BTN_EXTRA=9). 10·11 을 내는 장치는 확인 못 함 ⚠️ | ⚖️ 기록(N-27 에 추가) |
| 11 | 핸들 재생성 뒤 주소가 재사용되면 이력이 이어진다 | 공통 함수는 포인터 값만 비교 | ✅ 채택 — 래퍼 등록 해제 때 이력 삭제 |
| 12 | 핸들러가 컨트롤을 해제하고 Handled 를 두지 않으면 LCL 공통 코드에서 해제된 객체를 쓴다 | `control.inc` `WMContextMenu` 가 `DoContextPopup` 뒤 `GetPopupMenu` 호출 | ⚖️ LCL 공통(모든 위젯셋 동일), 변경 없음 |
| 13 | 키보드 컨텍스트 메뉴는 폼까지 가지 않는다 | `GtkEventKey` 의 해당 블록 확인. 실측 없음 ⚠️ | ⚖️ P5a 범위 밖 — N-28 |
| 14 | 놓임마다 `LM_CLICKED` 가 간다 | 코드 확인(기존) | ⚖️ 기록 — N-31 |
| 15 | 휠: 대각 입력의 가로 손실, 200스텝 제한이 SmallInt 보다 좁다 | 코드 확인 | ⚖️ 제한을 273(SmallInt)으로 고침, 대각은 기존 — N-33 |

맞다고 한 것 가운데 확인한 것: 디자인 모드는 더블까지만(`CheckMouseButtonDownUp` 의 design 분기), 버튼 4–7 은 X11 에서 스크롤, 휠 부호(위쪽이 양수 — U6 실측).

### P5b 구현 교차 검토 (codex 1회차, 2026-12-24) — 7건

내 쪽 오류였던 것: 3(버린 누름에 클릭 이력 끊기를 넣어, 조상이 실제로 배달한 클릭의 더블클릭을 막았다).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 그랩 위젯이 숨겨져 GTK 그랩은 없는데 플래그가 남고, 3D 변환된 컨트롤에서는 GTK 의 pick 과 우리 pick 이 달라 정상 클릭이 버려진다 | 플래그 잔류는 사실(`gtkwidget.c` unmap → `gtk_window_update_pointer_focus_on_state_change`). gtk4 인터페이스에 위젯 변환을 거는 코드가 없다: `grep gtk_fixed_set_child_transform|gsk_transform_rotate|gsk_transform_perspective` 0건 | ❌ 해당 구성이 존재하지 않음. 플래그 잔류는 N-39 |
| 2 | 플래그가 남은 채 모달 창이 뜨면, 막힌 창을 누른 이벤트가 모달 창으로 재지정되어 오는데 그것을 버린다 | `gtkmain.c` 의 그랩 위젯 재지정 확인(`gtk_window_group_get_current_grab`). 컨트롤러의 same-native 필터는 대상 기준이라 걸러지지 않음(`gtkeventcontroller.c` `same_native`). 실제로 GDK 가 그 이벤트를 주는지는 미확인 ⚠️ | ⚖️ 경로는 있음. 버려지는 것은 모달 폼이 받던 "다른 창 좌표의 클릭" 이라 손실이 아님 — 변경 없음 |
| 3 | 자식 A 에 그랩이 남은 채 빈 폼을 더블클릭하면 폼이 첫 클릭을 받는데, A 가 같은 시각으로 이력을 끊어 더블이 안 된다 | `GtkEventMouse` 의 끊기 비교가 `<=` 라 같은 시각의 배달된 누름도 끊긴다. U13e 로 확인 | ✅ 채택 — 이력 끊기 제거(확장 버튼 누름이 이미 이력을 끊는다). 수정 뒤 U13e = qt5·gtk2 |
| 4 | 버려진 두 버튼(왼쪽+9) 중 왼쪽을 놓으면 래치가 풀려 9 의 놓임이 누름 없이 배달된다. 9 만 눌린 이동은 hover 분기로 간다 | 래치 해제 조건이 마스크만 봄(8·9 는 X11 에서 마스크 없음) — 코드 확인 | ⚖️ 래치 해제에 버튼 번호 조건 추가. U13f 에서는 GTK 가 그랩을 풀며 대상을 바꿔 `mb` 에 놓임이 가는 것이 남음(N-37). hover 는 N-35 |
| 5 | Wayland 에서 BTN_FORWARD(버튼 10) 뒤 오른쪽 클릭이면 마스크 순서 차이로 래치가 마지막 놓임 뒤에도 남는다 | `gdkdevice-wayland.c`: 추가 버튼 = `button - BUTTON_BASE + 4`, 마스크는 evdev 순서(N-21). 다음 누름에서 재분류되어 잠기지 않음 — 코드 확인. 실측 없음 ⚠️ | ⚖️ 자가 복구, 기록(N-21) |
| 6 | 플래그가 장치를 구분하지 않는다(펜 놓임이 마우스 그랩의 플래그를 지움) | GTK 의 포커스는 장치·시퀀스별(`gtkwindow.c`) | ⚖️ 이 경우 동작은 수정 전과 같음 — N-39 |
| 7 | LCL 배달을 막아도 대상 위젯의 GTK 동작은 일어난다 | `gtktext.c` 클릭 제스처의 컨텍스트 메뉴 분기 확인. 실측 없음 ⚠️ | ⚖️ 사실, GTK 쪽 — N-38 |

### P6 구현 교차 검토 (codex 1회차, 2026-12-24) — 14건

내 쪽 오류였던 것: 2(크기 0 blit — 비트맵 blit 을 `drawSurface` 로 돌리면서 가드를 잃었다), 6(새 `fillRegion` 이 빈 브러시로 칠하고 브러시 0 을 받았다), 7(타원 정규화를 배타 경계를 뺀 뒤에 했고, 내 측정이 상자를 재지 않았다), 12(메모리 DC 분기가 화면 DC 를 1×1 로 만들었다).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 겹치는 자기 복사가 이미 쓴 픽셀을 읽는다. 종전 pixbuf 경로는 사본이라 안전했다 | `c-rev` selfcopy: 수정 전 0 0 0 0 0 0. **P6 이전 상태로 되돌려 측정: 이전에도 0 0 0 0 0 0, 겹치지 않는 복사도 0** — "종전은 안전" 은 틀림 | ⚖️ 결함은 사실(기존). 사본에서 읽도록 수정 → 0 0 40 80 120 160 = qt5·gtk2 |
| 2 | 원본 크기 0 이면 특이 행렬로 컨텍스트가 오류 상태가 된다. `pmNop` 선 뒤 `SRCCOPY` 가 복사하지 않을 수 있다 | zero-src-extent 뒤 `FillRect`: P6 이전 그려짐, P6 초안 안 그려짐. `pmNop` 뒤 그리기는 `FF0000` = gtk2 | ✅ 크기 0 가드 채택. ❌ 연산자 누출은 재현되지 않음 |
| 3 | 비트맵 저장 형식이 균일하지 않아 새 경로가 색을 뒤집는다. RGB 3채널 pixbuf 는 stride 가 맞지 않는다 | 캔버스로 그린 비트맵·불러온 32bpp·알파 비트맵 모두 `Draw`/패턴이 qt5·gtk2 와 같음(`c-pattern`). `TGtk4Image.Create` 호출처 전수: `gtk4lclintf.inc:454, 530`, `gtk4winapi.inc:732, 735, 903, 945`, `gtk4objects.pas:1847` — 945(아이콘 핸들 복제)만 pixbuf 를 그대로 받음. 3채널 stride 는 `SetImage` 의 기존 방식과 같음, 미측정 ⚠️ | ⚖️ 측정한 경로는 옳음. 945 경로와 3채널은 미확인으로 남김 |
| 4 | `RestoreDC` 가 새 DC 필드를 되돌리지 않는다. gtk2 는 둘 다 복사 | `c-rev` restoredc: gtk4 빨강·20,20, gtk2 흰색·4,4, qt5 흰색·20,20. P6 이전도 같음(기존) | ✅ 채택 — 상태 스택 |
| 5 | `ExtTextOut`: 빈 사각형이 칠해짐, 1px 에 틈, 빈 브러시가 글자 배경을 막음, nil 사각형을 qt5·gtk2 는 글자 사각형으로 채움. 첫 `SetBkColor` 전에는 브러시를 따름 | 빈 사각형 n=20(0 이어야), 1px n=9, 점선 펜 n=7, nil 사각형 0(qt5 13·gtk2 12), 빈 브러시 0(12). P6 이전도 같음 — `fillRect` 자체가 같은 결함 | ✅ 전부 채택(`fillRect` 포함). 브러시 추종은 2회차 8 에서 제거 |
| 6 | `FillRgn`: 빈 브러시가 칠함, 브러시 0 을 받음, 핸들 검사 없음. `pmNop` 뒤 안 그려질 수 있음 | 빈 브러시 `000000`(P6 이전 `FFFFFF`), 브러시 0 True(gtk2 False, qt5 접근 위반). `pmNop` 뒤는 라임 = gtk2 | ✅ 채택(빈 브러시·0·형 검사). ❌ `pmNop` 은 재현되지 않음 |
| 7 | 타원 정규화가 배타 경계를 뺀 뒤라 뒤집힌 좌표가 1px 크고, 같은 x 가 그려진다 | 뒤집힘 상자 9..20(정순 10..19), 같은 x n=38(0 이어야) | ✅ 채택 |
| 8 | 분수 좌표 클립이면 `RectVisible` 이 경계 상자로 답한다. 그때 `GetClipRGN` 은 0 이라 `IntersectClipRect` 가 빈 클립을 건다 | 폴백은 코드상 사실(`gtk4winapi.inc:4637`). gtk4 인터페이스의 지속 변환은 정수 이동뿐: `grep cairo_scale\|cairo_translate` 결과가 전부 도형 내부 save/restore 이거나 정수 인자 | ⚖️ 도달 경로 없음 — N-45 |
| 9 | `SetWindowOrgEx` 가 배율 있는 행렬에서 틀리고 분수 기준 이동을 정수로 깎는다 | 같은 grep: DC 에 남는 `cairo_scale` 없음. 기준 이동은 `fncOrigin`(생성 시 행렬의 반올림) + 정수 스크롤 값 | ❌ 해당 구성이 없음 |
| 10 | 열거가 살아나면서, 이름을 준 조회가 걸러진 목록의 색인으로 전체 `Faces` 를 읽는다 | `gtk4winapi.inc:1942` 확인. 실측: Mono 가 Bold Italic/Italic/Regular 로 보고됨, `fc-list` 는 Bold Oblique/Book/Oblique | ✅ 채택 — 이름으로 찾음 |
| 11 | `RoundRect` 반지름 하나가 0 이면 대각선, 장치 오프셋이 두 번 더해짐, 펜·브러시가 모두 없으면 경로가 남음 | rx=0 ry=8: n=232, 모서리 하나 흰색(qt5·gtk2 256). 오프셋·경로는 미측정 ⚠️ | ✅ 0 반지름 채택. 나머지는 기록 |
| 12 | `GetDeviceCaps(GetDC(0))` 가 1×1 이 됐다. 공개 `GetDeviceSize` 는 클립 크기, 캡처 호출처는 비트맵 DC 에서 실패 | 실측 1/1(P6 이전 0/0, qt5·gtk2 1200/900). `GetDC(0)` = `Gtk4ScreenContext`(`gtk4winapi.inc` `GetDC`) | ✅ 화면·기본 컨텍스트는 화면 크기. 나머지 N-49 |
| 13 | blit 이 원본 창 원점을 무시한다. 마스크 분기는 여전히 pixbuf 로 읽는다 | 마스크 분기 코드 확인, 실측 파랑 → `0000FF` | ✅ 마스크 분기 채택(`FF0000`). 창 원점은 N-46 |
| 14 | 해치 버퍼가 저장된 cairo 상태보다 먼저 해제될 수 있다 | 코드상 가능, 재현 없음 ⚠️ | ⏭️ 기존 구조 — N-44 |

호출처 점검(codex "의존하는 호출 없음")은 내 grep 과 일치: `fillRect` 의 위젯 쪽 호출 2곳은 브러시 색을 직접 지정, 6인자 영역 생성자·`CreateEllipse` 는 WinAPI 래퍼만, `drawImage1` 호출 0.

### P6 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 11건

내 쪽 오류였던 것: 1(사본 실패 미검사), 4(비트맵 교체 뒤 낡은 저장 상태), 5(잘못된 `RestoreDC` 값에 되돌림), 6·7(nil 사각형 경로), 8(배경색이 브러시를 따르게 둔 채 글자 배경 조건을 풀어 `DrawText` 가 검정 배경을 그림).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 아주 큰 자기 복사는 사본 할당이 실패하고 그 오류가 대상 컨텍스트로 옮는다 | `cairo_surface_create_similar` 반환을 검사하지 않았음 — 코드 확인. 실측 없음 ⚠️ | ✅ 상태 검사, 실패 시 직접 사용 |
| 2 | 원본 사각형만 잘라낸 사본은 확대 시 가장자리 표본이 달라진다 | 2→4열 확대: 자기 복사 `FF4040`, 다른 비트맵 `BF003F` | ✅ 여백 1px — 둘이 같아짐(`BF003F`). 보간 자체는 N-41 |
| 3 | 마스크 자기 blit 이 쓴 픽셀을 다시 읽는다 | 마스크 분기가 표면을 직접 씀 — 코드 확인. 실측 없음 ⚠️ | ✅ 같은 사본 함수 사용 |
| 4 | `SaveDC` 뒤 다른 비트맵을 선택하면 cairo 컨텍스트가 바뀌어 `RestoreDC` 가 짝 없는 `cairo_restore` 를 하고 낡은 필드를 되돌린다 | `SetImage` 가 `cairo_destroy(pcr)` 후 새로 만듦(`gtk4objects.pas:2984`) | ✅ `SetImage` 에서 저장 단계 초기화(짝 없는 restore 도 사라짐) |
| 5 | `RestoreDC(0)`·`(-2)` 가 한 단계를 꺼내고, `(2)` 는 아무것도 안 하며 True | 실측 gtk4 전부 True, qt5 전부 False, gtk2 접근 위반 | ✅ 저장 단계가 아니면 실패·무변경 |
| 6 | nil 사각형 경로의 `GetTextExtentPoint` 가 `StrPas` 로 `Count` 너머를 읽는다 | `gtk4winapi.inc:3844` 확인(기존 함수의 동작) | ✅ 레이아웃을 `Count` 로 직접 측정. 함수 자체는 N-48 |
| 7 | `Dx` 로 배치할 때 합성 사각형이 글자를 덮지 못한다 | 코드 확인 | ✅ `Dx` 합을 폭으로 |
| 8 | `DrawText` 는 글자 주위에 빈 브러시를 선택한다. `OPAQUE`·배경색 미설정이면 그 브러시의 검정이 배경이 된다 | `gtk4winapi.inc` `DrawLineRaw`/`DrawLine` 확인. 실측: 검정(qt5·gtk2 흰색). 배경색을 설정한 경우는 세 위젯셋 모두 12픽셀 | ✅ 배경색 기본값을 흰색으로(브러시 추종 제거) → 흰색 |
| 9 | 반지름 0 `RoundRect` 의 오른쪽·아래 획이 `Rectangle` 보다 반 픽셀 밖 | 실측 n=256, 상자 2..17, 모서리 4개 검정 = qt5·gtk2(18열·행에 픽셀 없음) | ❌ 측정과 다름 |
| 10 | 원본 표면에 분수 장치 오프셋이 있으면 사본 경유가 번진다 | `SetOffset` 은 정수만 받음(`gtk4objects.pas` `SetOffset`) | ❌ 해당 구성이 없음 |
| 11 | `SaveDC` 가 `cairo_save` 뒤 배열을 늘린다 — 메모리 부족 예외 시 짝이 어긋남 | 순서는 사실 | ⏭️ 메모리 부족 경로, 변경 없음 |

### P7 구현 교차 검토 (codex 1회차, 2026-12-24) — 5건+부수 4건

내 쪽 오류였던 것: 3(새 `GetActiveWindow` 에서도 `Widget` 접근자를 그대로 썼다 — 파괴된 네이티브 위젯을 다시 만든다), 5(`≤ 1` 만으로 표시 여부를 판단했다), 그리고 내 프로브가 창 관리자 없는 gtk4 에서 둘째 창을 좌표로 눌러 "수정이 듣지 않는다" 로 잘못 읽을 뻔했다(추적 출력으로 창 활성 상태를 직접 확인해 바로잡음).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 전체 화면 요청이 반영되기 전에 Normal/Maximize 를 주면 가드가 해제를 건너뛴다 | `gtkwindow.c:5492-5512`: mapped 창의 `gtk_window_fullscreen` 은 `priv->fullscreen` 을 바꾸지 않고 배치만 보냄. `gtkwindow.c:1310-1316`: 접근자는 그 필드를 반환. (codex 가 적은 줄번호 1293 은 틀림 — 1310 이다) | ⚖️ 사실. 가드를 유지 — N-54(가드를 빼면 모든 `SW_SHOWNORMAL` 에 요청이 하나 더 나간다) |
| 2 | 전체 화면 → 최대화에서 `fullscreened` 알림이 먼저 와 `SIZE_RESTORED` 가 잠깐 보고되고 메인 폼은 `IntfAppRestore` 가 불린다. 알림 중 폼이 해제되면 `ShowState` 가 죽은 `Self` 를 쓸 수 있다(추정) | `gtkwindow.c:4670-4682` 순서 확인. `gtk4widgets.pas:15103` 콜백이 그때의 두 값으로 판정하고 `SIZE_RESTORED` 면 `IntfAppRestore`. 실행 측정 불가 ⚠️ | ⚖️ 순서는 사실, 증상은 미측정 — N-55. 해제 추정은 ⏭️ |
| 3 | `HandleAllocated` 만으로는 네이티브 위젯이 살아 있는지 모른다. `.Widget` 은 없으면 다시 만든다. 범위가 TForm 아닌 창·힌트까지 넓어졌다. 모달 복귀의 `IsWindow` 는 해제된 핸들을 읽는다 | `gtk4widgets.pas:4945` `GetWidget` 이 `InitializeWidget` 호출. `IsValidHandle`(`gtk4widgets.pas:4046`)은 `FWidget` 만 봄 | ✅ `IsValidHandle` 확인 뒤에만 읽음, 힌트 창 제외. `IsWindow` 는 기존 — N-58 |
| 4 | 숨은 막대의 두께가 `ClientSizeWithoutBar` 를 부풀려 99px 내용이 98px 클라이언트에 맞는 것으로 계산된다. IDE 팔레트도 이 값을 쓴다 | 100×100 스크롤 상자·내용 99px 로 전후 측정: `withoutbar=100,100`, Range/Page 전부 동일. gtk4 는 LCL 클라이언트 크기가 컨트롤 크기라 `Min(ControlSize, …)` 가 같은 값을 낸다 | ❌ 전후 동일(실측). 밑에 있는 클라이언트 크기 결함은 N-52 |
| 5 | `≤ 1` 은 불완전 — child 숨김은 옛 할당을 남기므로 테마가 바뀌면 낡은 값을 준다. qt5 는 mapped 가 아니면 항상 sizeHint. 숨긴 단독 막대는 0 | `qtwinapi.inc` `GetScrollBarSize` 의 `QtWA_Mapped` 분기 확인. 숨긴 단독 막대 실측 0(gtk2 0, qt5 14) | ✅ mapped 가 아니면 측정값 사용(측정값 0 이면 할당 유지) |
| 부수 | `Gtk4IsWidget` 은 `PGtkOrientable` 캐스트보다 약한 검사 | 코드 확인 | ✅ `g_type_check_instance_is_a(…, gtk_orientable_get_type)` |
| 부수 | 힌트 창이 포커스를 받으면 활성 창으로 반환될 수 있다(추정) | 힌트를 띄워 측정: 세 위젯셋 모두 메인 폼 | ✅ `wtHintWindow` 는 건너뜀(종전에도 대상이 아니었다) |
| 부수 | `gtk_widget_measure` 는 child-visible 이 거짓인 막대에도 유효 | `gtksizerequest.c:503` 은 `visible` 만 검사. 실측 15(막대가 보일 때의 할당과 같음) | ✅ 사실 |
| 부수 | qt5 `EnableWindow` 는 유효 상태를 묻는다. `Application.Title` 로 제목을 바꾸던 코드는 이제 폼 캡션을 써야 한다 | 앞은 미확인 ⚠️, 뒤는 qt5·gtk2 가 같은 동작(실측) | ⏭️ N-57 |

### P8a 구현 교차 검토 (codex 1회차, 2026-12-24) — 6건

내 쪽 오류였던 것: 6(정적 텍스트 `getText` 를 니모닉 역변환으로 바꾸면서 끝의 `&` 가 `&&` 로 되읽히게 만들었다), 4(`odFocused` 를 "선택된 행"으로 근사했다), 3(RTL 배치를 생각하지 않았다). 검토 도중 valsuite 가 스크래치패드 디스크 부족으로 한 번 실패했다(내가 쌓아 둔 이전 실행 바이너리 27 GB — 지우고 다시 돌림. 위젯셋과 무관).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | `Checkboxes` 를 bind/그리기 처리기 안에서 바꾸면 모델을 그 안에서 다시 넣는다. 콜백이 뷰를 파괴하면 해제된 상태를 건드릴 수 있다 | `gtk4widgets.pas:13082` 설정부와 `gtk4widgets.pas:12586` `RebindAllRows` 를 열어 구조 확인. 같은 구조가 `ItemSetText`(`gtk4widgets.pas:12744`)에 이미 있다. `customlistview.inc:1841` 이 같은 값의 재설정을 막는다. 실행 재현은 하지 않음 ⚠️ | ⚖️ 구조는 사실, 기존 경로와 같은 급 — N-67. bind 진행 표시를 새로 두는 것은 범위 밖 |
| 2 | 사용자 그리기 행에서 그림을 지우면 옛 그림이 남는다 | `gtk4widgets.pas:12838` 본문: 비트맵이 없고 사용자 그리기가 있으면 GtkImage 를 건드리지 않는다. 수정 전에도 다시 그리기 요청뿐이라 같은 결과 | ⚖️ 사실이나 종전과 같음 — N-66 |
| 3 | RTL 배치에서 라벨 사각형이 체크 상자·그림까지 덮는다. 빈 캡션은 폭 0 이라 행 사각형으로 떨어진다 | `gtk4wscomctrls.pp:790` 의 내 코드가 오른쪽으로만 넓혔고 폭 ≥ 1 을 요구했다 | ✅ RTL 이면 왼쪽으로 넓히고, 넓힌 뒤의 폭으로 판단. RTL 은 실행 측정 없음 ⚠️ |
| 4 | `odFocused` 가 선택을 따라가 다중 선택 행 전부에 붙고, 선택 안 된 포커스 행에는 안 붙는다. 포커스만 바뀌면 다시 그려지지 않을 수 있다(추정) | qt5 실측: 포커스 행에만 붙음. 셀의 조상 중 `has_focus` 인 위젯을 찾는 방식으로 바꿔 실측 — 클릭한 행에 `odSelected odFocused`. Ctrl+↓ 뒤 그리기 0회 | ✅ 포커스 행 기준으로 변경(`gtk4widgets.pas:11287`). 다시 그리지 않는 점은 사실 — N-69 |
| 5 | 글꼴 장식이 나중에 만들어지는 행과 탭 캡션에 빠진다 | `gtkcssstylepropertyimpl.c:914-916`(상속 플래그 없음), `gtk4widgets.pas:4665`, `gtk4wscomctrls.pp:2210` 확인. 버튼·체크 상자 등은 내 측정에서 이미 같은 결과 | ⚖️ 사실, 이미 알던 한계 — N-62 |
| 6 | 정적 텍스트 캡션 `&` 가 `&&` 로 되읽히고 `ShowAccelChar` 를 끄면 두 개로 보인다. 그룹 상자의 `&_Name` 과 `_&Name` 은 같은 GTK 글자가 된다 | `gtk4objects.pas:3047` 변환 함수의 끝 글자 분기 확인. 실측(수정 전 그룹 상자): `&` → `&&`, `a&` → `a&&`, `&_N` → `_&N` | ✅ 두 컨트롤은 위젯에서 되읽지 않게 함. 수정 뒤 6개 캡션 모두 세 위젯셋에서 같은 값 |

문제 없다고 한 항목(3, 4, 5, 7, 10, 11 과 나머지 경로)은 내 측정 결과와 어긋나지 않는다 — codex 의 "문제 없음"은 근거로 쓰지 않았다.

### P8b 구현 교차 검토 (codex 1회차, 2026-12-24) — 3건

내 쪽 오류였던 것: 2(삽입을 갱신 괄호로 감싸면서, 첫 네이티브 쪽이 LCL 의 `PageIndex` 와 다른 경우의 통지까지 막았다).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 쪽 하나를 `RecreateWnd` 하면 탭이 영구히 사라진다 | `p8-tabs2` 로 이미 측정: gtk4 = gtk2(탭 사라짐, 컨트롤을 다시 만들면 복귀), qt5 는 유지. `controls.pp:3098`, `custompage.inc:204` 확인. "영구"는 아님(컨트롤 재생성 때 돌아옴 — 6단계) | ⚖️ 사실, gtk2 와 같음 — N-73 |
| 2 | 살아 있는 빈 컨트롤에 숨은 A, 보이는 B 를 넣으면 GTK 는 B 를 고르는데 LCL 은 A 를 활성으로 둔다 | `p8-tabs3` 실측: 수정 뒤 gtk4 `pi=0`·보이는 쪽 B, gtk2 `pi=1 chg(1)`, 수정 전 gtk4 `pi=1 chging(0) chg(1)`. 같은 프로브에서 수정 전·뒤 모두 exit 134 중단도 발견 | ✅ 통지 1회 추가(`gtk4wscomctrls.pp:1867`) → gtk2 와 같은 8단계. 중단은 `gtk4wscontrols.pp:784` 로 수정 |
| 3 | `remove_page` 도중의 동기 콜백이 재진입할 수 있다(`page-removed` 구독자, 포커스 처리기) | 위젯셋 안에 `page-removed`·`page-added`·`page-reordered` 구독 없음(grep 0건). 포커스 경로는 실행 재현 없음 ⚠️. gtk2 도 제거 중 같은 통지 구조 | ⚖️ 구조상 가능, 종전·gtk2 와 같은 급 — N-75 |

"문제 없음"이라 한 부분(일반 제거·해체 경로, 2·3번 설계, `MovePage`)은 근거로 쓰지 않았다. 그중 `Application.Terminate` 뒤의 잔류 탭은 사실이며 의도한 절충이다(N-78).

### P8b 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — A 3건, B 1건

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| A1 | 새 통지의 `OnChange` 안에서 방금 넣은 쪽을 해제하면 LCL 이 해제된 쪽에 쓴다 | 수정 전 gtk4 는 같은 자리에서 `chging(0) chg(1)` 를 동기로 냈다(`p8-tabs3` 수정 전 행). gtk2 도 삽입 중 통지. 실행 재현 없음 ⚠️ | ⚖️ 새 위험이 아님 — N-75 |
| A2 | `A.Hide`(탭은 유지) 뒤 B 를 붙이면 GTK 가 B 로 넘어가고 LCL 은 A 로 남는다 | `p8-tabs5` 실측: gtk4 수정 뒤 = 수정 전 = gtk2 — `pi=0`, 보이는 쪽 A(빨강) 그대로. 넘어가지 않는다 | ❌ 재현되지 않음 |
| A3 | 핸들 생성 전에 숨은 A·보이는 B, `PageIndex=0` 이면 생성 뒤 GTK 는 B, LCL 은 A | `p8-tabs4` 실측: 사실. 다만 gtk2(빈 쪽)·qt5(A 표시)도 제각각이고 수정 전 gtk4 도 같은 값. `customnotebook.inc:1122` 가 생성 중 통지를 버린다 | ⚖️ 사실, 종전과 같음 — N-76 |
| B | 확정된 회귀 없음. realize 전 크기 조회가 달라질 수 있는지는 미확정 | `gtkwidget.c:2392`(창은 생성 때부터 자기 자신이 루트) 확인. 회귀 세트(msgmatrix·valsuite·mousematrix·IDE) 차이 없음. 개별 측정은 없음 ⚠️ | ⏭️ 변경 없음 — N-77 |

### P9 구현 교차 검토 (codex 1회차, 2026-12-24) — 회귀 2건, 기존 결함 2건

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | URI 만 든 이동 전용 드롭이 이제 수락되어 원본에 삭제 지시가 간다 | `p8-drop move:remote:form` 실측: gtk4 = qt5 = gtk2 — 셋 다 move / delete=True / 2개 | ⚖️ 사실이나 두 참조 위젯셋과 같음 — N-79 |
| 2 | URI 문자열이 로컬 파일 이름만 기대하는 처리기에 간다. qt5 는 `toLocalFile` 이라 빈 문자열일 것 | qt5 실측은 빈 문자열이 아니라 `sftp://example.invalid/dir/r.txt` 그대로(gtk2 도 같음). 처리기 쪽 주장(IDE·FPReport)은 열어 보지 않음 ⚠️ | ⚖️ 전달 사실은 맞고 qt5 에 대한 추정은 실측과 다름 — N-80 |
| 3 (기존) | 대기 중인 드롭이 폼보다 오래 살 수 있다 | `gtk4wsforms.pp:499` 가 `Data` 를 검사 없이 폼으로 쓴다. 타이밍 재현 없음 ⚠️ | ⚖️ 구조는 사실, 이번 범위 밖 — N-81 |
| 4 (기존) | 드롭마다 목록 노드가 샌다 | `gdkcontentformats.c:862` `g_slist_copy` 확인 | ✅ `g_slist_free` 추가(`gtk4wsforms.pp:495`), 수정 뒤 3개 경우 재측정 동일 |

열거형·ABI·문자열 소유에 대한 "문제 없음"은 근거로 쓰지 않았다(집합 크기는 열거형의 최대값 31 을 그대로 두어 4바이트 — `lazgdk4.pas:2908` 의 선언으로 확인).

### P10 구현 교차 검토 (codex 1회차, 2026-12-24) — 8건

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 최소화 중 크기 변경이 `SIZE_RESTORED` 를 보내 응용이 복원된다. 초기 `wsMinimized`/`wsMaximized` 도 덮인다 | 경로는 사실(`scrollingwincontrol.inc:184` 가 그 외 값을 `wsNormal` 로, `customform.inc:1152` 가 `Application.Restore`). 그러나 `p10-minsize` 실측: 최소화 중 `SetBounds` 뒤에도 최소화 유지, 이벤트 없음 — gtk2·qt5 와 같다. `p10-startmin`: 수정 전후 같음 | ❌ 주 시나리오는 재현되지 않음. 초기 상태 부분은 기존 동작 — N-91 |
| (1 을 재다 찾음) | — | `p10-startmax`: **내 P10c 회귀**. 최대화로 시작하면 GTK 가 상태를 알기 전에 위치 보고가 나가 LCL 좌표가 (0,32) 로 덮이고 복원 위치가 달라졌다 | ✅ `IsNormalState`(LCL 상태 + 요청해 둔 상태), 보류 배치 추가(`gtk4widgets.pas:15707`, `gtk4widgets.pas:15763`). 수정 뒤 gtk2 와 같음(실제 창 위치 포함) |
| 2 | 두 상태 콜백이 한 전환에 `OnRestore` 를 두 번 낼 수 있다. 프로그램의 `wsMinimized` 에도 `OnMinimize` 가 온다 | `p10-minsize` 의 최대화 → WM 최소화 → WM 복원: `appRestore` 한 번, 상태 maximized(gtk2·qt5 와 같음). 뒤쪽은 `p10-min` 실측으로 qt5 와 같음. 최소화와 최대화가 한 번에 풀리는 경우는 만들지 못함 ⚠️ | ⚖️ 측정한 경우는 중복 없음 — N-92 |
| 3 | 표면이 바뀌면(다른 디스플레이로 이동) 상태·이동 보고가 끊기고 옛 처리기가 남는다 | gtk4 인터페이스에 창의 디스플레이를 바꾸는 호출 없음(바인딩 밖 전수 grep 0건). 숨김은 표면을 감추기만 한다(`gtkwindow.c:4000` `gdk_surface_hide`; 파괴는 unrealize 의 `gtkwindow.c:4482`). 매 표시마다 재연결된다(`gtk4wsforms.pp:480`) | ⚖️ 도달 경로 없음. 콜백에 "지금 표면인가" 검사만 추가(`gtk4widgets.pas:15904`) — N-96 |
| 4 | 중첩 모달이 닫힐 때 바깥 모달이 열린 채로 항상 위가 복원된다 | LCL 이 단계마다 해제·복원을 부른다(`application.inc:375`, `application.inc:384`). `p10-nest` 실측: gtk2 가 실제로 그렇게 동작(중첩이 닫히면 above) | ✅ 해제 횟수 계수 추가(`gtk4object.inc:686`, `gtk4object.inc:724`), 보류 중 표시되는 폼은 ABOVE 를 미룸(`gtk4widgets.pas:15809`). 수정 뒤 실측: 모두 닫힐 때만 복원 |
| 5 | A → B → A 요청이 창 관리자 응답 전에 오면 마지막 요청이 "이미 그 자리"로 버려진다 | 비교 기준이 마지막으로 **읽은** 위치였다(코드 확인). 재현 측정은 하지 않음 ⚠️ | ✅ 기준을 마지막으로 **요청한** 위치로 바꿈(`gtk4widgets.pas:15777`) |
| 6 | `GDK_SCALE=2` 에서 장치 픽셀과 LCL 좌표가 섞인다. `_NET_FRAME_EXTENTS` 가 없는 창 관리자에서는 제목 표시줄만큼 틀린다 | gtk4 인터페이스의 X11 좌표 코드에 배율 처리가 원래 없다(grep `scale_factor`: `gtk4winapi.inc:3032`, `gtk4winapi.inc:3147` 의 모니터 DPI·정보 두 곳뿐). 둘 다 측정 환경 없음 ⚠️ | ⚖️ 기존 가정과 같음 — N-89 |
| 7 | X11 판정이 기본 디스플레이 기준이고, 기존 호출부는 판정 없이 `gdk_x11_*` 를 부른다 | `CheckSendLMMove` 에 판정 전 호출이 남아 있었다(내 변경 뒤 쓰이지 않는 코드) | ✅ 그 호출들을 지우고 판정을 거치는 도우미만 쓰게 함(`gtk4widgets.pas:17169`). 판정·신호 연결을 창의 디스플레이로(`gtk4widgets.pas:15969`) |
| 8 (기존) | 기본 크기 콜백이 `LM_SIZE` 뒤 해제된 래퍼를 쓸 수 있다 | 호출 순서 확인(`gtk4widgets.pas:16114`). 이번 변경이 만든 경로가 아님, 재현 없음 ⚠️ | ⚖️ 범위 밖 — N-96 |

"문제 없음"으로 온 항목(Xlib 레코드 배치, 추적 목록 해제, 팝업·힌트·설계 폼, 아이콘 소유권)은 근거로 쓰지 않았다. 레코드 배치는 실행 결과(ABOVE 설정, ConfigureNotify 수신, 프레임 좌표 일치)로 확인했다.

### P10 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 6개 영역

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| a | 창 관리자가 상태 요청을 거부하면 "요청해 둔 상태" 표시가 남아 위치 보고·배치가 영영 막힌다 | `gtkwindow.c:5417`: 맵된 창의 `gtk_window_maximize` 는 배치만 보내고 속성은 창 관리자 응답 때 바뀐다 → 응답이 없으면 지울 계기가 없다 | ✅ 표시를 시각(단조 시계)으로 바꾸고 3초 뒤 무효(`gtk4widgets.pas:16185`, `gtk4widgets.pas:15723`) |
| b | 보류 배치가 사용자·창 관리자의 이동을 덮을 수 있다(최대화로 시작한 창을 끌어 되돌릴 때) | 코드상 사실(첫 정상 상태 검사에서 무조건 폼 좌표로 이동) | ✅ 프로그램이 정상 상태를 요청했을 때만 옮김(`gtk4widgets.pas:17195`). `p10-startmax` 재측정 동일 — N-90 |
| c | 요청 위치를 기준으로 삼으면 창 관리자가 무시하고 통지도 없을 때 LCL 이 가지 않은 좌표를 갖는다. 합성 ConfigureNotify 는 필터를 통과한다 | `p10-modal` 실측: mutter 가 이동을 무시한 모달 창의 LCL 좌표가 실제 값(220,180)으로 돌아옴 → 합성 통지 경로 동작 | ⚖️ mutter 에서는 문제 없음 — N-95 |
| d | `OnException` 처리기가 예외를 내면 계수가 남는다. `RemoveStayOnTop(False)` 가 시스템 항상 위의 새 표시도 막는다 | `application.inc:1268` 과 `application.inc:1289` 사이가 finally 가 아님(열어 확인). 정상 경로의 짝은 맞음(모달은 finally). 재현 없음 ⚠️ | ⚖️ LCL 공통 코드의 구조 — N-93 |
| e | idle 수명 | (문제 없음으로 옴) 해제 경로 둘 다 소스 제거·목록 제거 확인(`gtk4widgets.pas:16786`) | — |
| f | 추적하지 않는 폼(설계 폼 등)이 새 상태 판정 때문에 `LM_MOVE` 를 잃는다. 기본 디스플레이에 신호를 건다 | 코드상 사실(LCL 상태 검사가 추적 여부와 무관했다) | ✅ LCL 상태·요청 검사는 추적 중인 폼에만(`gtk4widgets.pas:15707`), 신호는 창의 디스플레이에(`gtk4widgets.pas:15969`) |

2회차 수정 뒤 WM 프로브(pos·min·full·resize·minsize·startmax)는 직전과 같고, msgmatrix·valsuite·mousematrix 관문·`make bigide`·IDE(WM 유무) 를 다시 통과했다.

### P12-a 구현 교차 검토 (codex 1회차, 2026-12-24) — 13건

내 쪽이 틀렸던 것부터: idle 에서 LCL 의 `ClientRect` 와 먼저 비교한 것(5), 부분 `SetScrollInfo` 에서 두 단위를 섞은 것(1), 위치를 반올림한 것(4)은 codex 가 맞았다.

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 페이지만/범위만 주는 `SetScrollInfo` 가 GTK 쪽 값(내용 크기·뷰포트)과 LCL 값을 섞는다 | `p12a` C 에 부분 호출을 추가해 실측: 범위 0..1000·페이지 800 뒤 페이지만 500 → gtk4 page=286(gtk2 500) | ✅ 기억한 값에서 시작(`gtk4winapi.inc:5471`). 수정 뒤 500 |
| 2 | 네이티브 범위가 LCL 범위보다 길면, LCL 끝에서 더 나간 뷰포트를 `Position` 이 따라가지 못하고 되돌리지도 못한다 | `controlscrollbar.inc:70` 이 `controlscrollbar.inc:84` 의 확인보다 앞이다(열어 확인). 수정 전 상태는 재지 않음 ⚠️ | ✅ 되돌림 추가(`gtk4widgets.pas:9767`). `p12a` A7: 800 유지(gtk2 823 유지) |
| 3 | `NativeScrollAxis` 가 통지 내내 서 있어 처리기의 다른 `ScrollBy` 까지 버린다 | 코드상 사실. LCL 기본 경로는 `SetPosition` 의 한 번뿐(`controlscrollbar.inc:79`, `scrollingwincontrol.inc:276`) — 재현하지 않음 ⚠️ | ✅ 첫 호출에서 내림(`gtk4wscontrols.pp:817`; 2회차 4 에서 다시 좁힘) |
| 4 | 끌기는 소수 값을 남기는데 반올림하면 TLabel 이 그려진 곳과 1 어긋난다 | `gtkviewport.c:545` (int 대입 = 버림), `gtkrange.c:535` (반올림 없음) 열어 확인 | ✅ 통지와 `GetScrollInfo` 를 버림으로(`gtk4widgets.pas:9733`, `gtk4winapi.inc:3673`) |
| 5 | idle 이 비교하려고 `ClientRect` 를 읽으면 캐시가 갱신돼 변화가 가려질 수 있다 | `wincontrol.inc:3773`: 스스로 캐시를 비우고 `wincontrol.inc:3783` 로 비교한다(열어 확인) | ✅ 비교 없이 직접 호출(`gtk4widgets.pas:9624`). A4·A5 재측정 같음 |
| 6 | `OnResize` 에서 막대를 켰다 껐다 하는 응용은 idle 사이에서 끝없이 돈다 | 응용이 만드는 진동이고 고정 정책에서는 수렴한다는 것이 codex 의 결론. 관문 전체에서 멈춤 없음 | ⚖️ 변경 없음 |
| 7 | `bsSingle` 상자는 CSS 테두리만큼 뷰포트가 작아, idle 이 2 큰 내용 크기를 굳힌다 | 임시 추적으로 실측: 모든 상태(LCL 의 두 `BorderStyle`, 막대 하나/둘, 크기 변경)에서 계산한 뷰포트 = adjustment 의 `page_size`. 테두리는 애초에 적용되지 않는다(N-102) | ❌ 재현되지 않음(추적 코드는 제거, 소스가 관문 통과본과 같음을 `cmp` 로 확인) |
| 8 | `SW_SCROLLCHILDREN` 이 사각형 밖 자식도 옮긴다. 처리기가 목록을 바꾸면 한 자식이 두 번 움직인다 | 앞쪽은 qt5 와 같다(`qtwinapi.inc:5652` — 전체 스크롤). 뒤쪽은 코드상 사실, 재현하지 않음 ⚠️ | ⚖️ 앞쪽 변경 없음(N-103) / ✅ 목록을 먼저 뜬다(`gtk4winapi.inc:4978`) |
| 9 | 큰 범위에서 idle 의 합이 정수 범위를 넘는다 | 코드상 사실(Integer 합이었다) | ✅ Int64, gint 초과 축은 건너뜀(`gtk4widgets.pas:9599`) |
| 10 | (문제 없음) idle 수명 | 해체 때 소스 제거(`gtk4widgets.pas:9806`), 콜백이 살아 있는 래퍼임을 확인한 직후 id 를 지움 — 내 코드를 다시 열어 확인 | — |
| 11 | (문제 없음) 위젯셋 `ClientToScreen`/`ScreenToClient` 를 핸들로 부르는 gtk4 내부 호출 | grep 전수: 호출 둘(`gtk4widgets.pas:4595` 은 LCL 메서드라 보정이 상쇄, `gtk4wsmenus.pp:1096` 는 창 래퍼 메서드라 무관)과 API 본체 둘뿐 | ✅ 사실 |
| 12 | (문제 없음) `GetScrollInfo` 의 뷰포트 값에 기대는 호출 | gtk4 인터페이스 안 grep: 정의(`gtk4winapi.inc:3587`)와 선언뿐. codex 가 든 그리드·VirtualTrees 줄은 열지 않았고 옮기지 않는다 | ✅ 인터페이스 안은 사실 / ⏭️ 나머지 |
| 13 | (문제 없음) 겹침 스크롤이면 `child_visible` 판정이 틀리지만 래퍼가 끈다 | `set_overlay_scrolling(False)` 5곳(grep; 예: `gtk4widgets.pas:15249`), `gtkscrolledwindow.c:1763` | ✅ 사실 |

### P12-a 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 8건

내 쪽이 틀렸던 것: 1회차 2 의 되돌림 조건이 넓었다(2). 2회차 5 를 받아 넣은 수정은 측정으로 틀린 것이 드러나 되돌렸다.

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 자식의 처리기가 핸들을 없애면 반복문은 멈추지만 그 아래 다시 그리기가 죽은 핸들을 쓴다 | `gtk4winapi.inc:4278`: 0 이 아닌지만 보고 래퍼를 쓴다(열어 확인). 재현하지 않음 ⚠️ | ✅ 반복 뒤 핸들이 없으면 나감(`gtk4winapi.inc:4990`) |
| 2 | 되돌림이 처리기가 inherited 뒤에 부른 `ScrollBy` 를 지운다 | 코드상 사실(위치가 바뀐 경우에도 되돌리고 있었다). 바뀐 경우는 LCL 이 스스로 확인한다(`controlscrollbar.inc:84`) | ✅ 위치가 **바뀌지 않았을 때만** 되돌림(`gtk4widgets.pas:9767`). A7 재측정 같음 |
| 3 | 범위 끝에서 통지를 무시하는 처리기도 되돌려진다. `Range < Page` 에서 끝 판정이 LCL 과 다르다. 끌기·관성 중에 서로 값을 쓴다 | 둘째: LCL 의 처리기는 `FRange` 에서 자른다(`controlscrollbar.inc:317`) — 결과가 같다. 셋째: A7 에서 끝 너머로 휠 세 칸·끌기 → 800 유지, 멈춤 없음 | ⚖️ 첫째는 N-103 / ❌ 셋째는 재현되지 않음 |
| 4 | 다른 축만 움직이는 `ScrollBy` 가 표시를 내려, 뒤따르는 통지 축 호출이 두 번 적용된다 | 코드상 사실 | ✅ 통지 축의 변화량이 있을 때만 내림(`gtk4wscontrols.pp:817`) |
| 5 | 범위만 줄이면 기억한 페이지가 범위보다 크게 남는다 | 실측: gtk2 max 60·page 500, qt5 page 500 — 둘 다 페이지를 그대로 둔다. 줄이도록 고쳐 보니 page 61 이 범위를 되돌린 뒤에도 남아 둘과 달라졌다 | ❌ 되돌림(현재 gtk4 = gtk2) |
| 6 | 떠 둔 목록의 주소가 재사용되면 새 컨트롤이 움직인다 | `wincontrol.inc:5339` — 포인터 비교일 뿐(열어 확인) | ⚖️ 변경 없음(N-103) |
| 7 | (문제 없음) 버림의 일관성. `SetScrollInfo` 의 반환값은 반올림 | `GetScrollPos` 는 `GetScrollInfo` 를 거친다(`winapi.inc:1270`) | ✅ 사실. 반환값은 두지 않음 |
| 8 | (문제 없음) idle 의 크기 조정 반복. `SetScrollInfo` 즉시 변환의 gint 한계 | `wincontrol.inc:3783` 가 같은 사각형에서 멈춘다 | ⚖️ 뒤쪽은 기존(N-103) |

2회차 수정 뒤 `p12a`(80줄 동일), msgmatrix, mousematrix 관문, allocmatrix 관문(0행 차이), valsuite, `make bigide`, IDE 스모크, `idewm.sh` 를 다시 통과했다.

### P12-b 구현 교차 검토 (codex 1회차, 2026-12-24) — 9건

codex 는 처음 두 번 요청을 자체 보안 필터로 거부했고(문구 오탐), 짧은 중립 문구로 세 번째에 회신했다. 내 쪽이 틀렸던 것: 검증 중에 codex 가 짚지 않은 내 결함을 하나 찾았다 — `DestroyHandle` 에서 메뉴 핸들(`TGtk4MenuShell`)을 항목으로 보고 `FSubAction` 을 읽었다(그 객체 크기 밖의 메모리; 이어서 `ActionName + '-sub'` 가 포인터를 문자열로 읽는다). 실행은 통과했지만 우연이다 → 형을 구분하게 고쳤다. `Checked` 처리를 핸들 재생성으로 한 1차 설계도 3·4 에서 틀린 것으로 드러났다.

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 재구성 대기열이 맨 `TMenu` 포인터를 담고 메뉴 해제 때 빼지 않는다 | 대기열을 쓰는 곳을 전수 grep: 추가·꺼내기뿐, 해제 경로 없음(수정 전부터) | ✅채택 — 메뉴 핸들 해제 때 뺀다(`gtk4wsmenus.pp:1008`) |
| 2 | 팝업(슬라이딩)에서 다시 채우면 GtkStack 쪽이 남아 중복 | 3단 팝업으로 실측: `duplicate child name in GtkStack: PDeep` 5줄(다시 채우기 포함) | ⚖️부분 — 다시 채우기가 더한 것은 1줄, 나머지는 수정 전부터 나는 재구성 경고(수정 전 소스 2줄 실측). 하위 메뉴를 가진 하위 메뉴는 팝업에서 다시 채우지 않게 함(`gtk4wsmenus.pp:721`), N-106 |
| 3 | 열리는 부모의 `OnClick` 이 자신을 `Checked` 로 만들면 핸들 재생성으로 다시 채우기가 빠진다 | `TMenuItem.DestroyHandle` 이 자식 핸들부터 없앤다(`menuitem.inc:901`) — 사실 | ✅채택 — 핸들 재생성을 없애고 같은 이름의 액션으로 교체 |
| 4 | 메뉴가 열린 동안 `Checked := True` 가 되면 옛 액션이 사라져 행이 꺼진다 | GtkMenuTrackerItem 이 액션 제거/추가를 따라가는 것을 소스로 확인(`gtkmenutrackeritem.c:294`); 교체 뒤 실측: 열린 메뉴의 픽셀 4488 → 4512, 그 행 클릭 `miOpen` | ✅채택(같은 수정) |
| 5 | 비활성인 최상위 제목·상태 가진 부모는 여전히 열린다 | 실측(X5): 열리고 `OnClick` 은 없음 | ⚖️사실, 수정 전부터의 GTK 한계 — N-104 |
| 6 | 자식 없는 부모는 열 때 채울 수 없다 / `OnClick` 이 모두 지우면 빈 제목 | 앞: 자식 없는 항목은 어느 위젯셋에서나 잎이다(하위 메뉴가 아님) — 차이 아님. 뒤: `P12BCLEAR=1` 실측, 빈 드롭다운 | ⚖️뒤만 사실 — N-108 |
| 7 | `Menu := nil` 전에 밀린 재구성이 `Parent` 가 nil 이라 나가 버려 옛 제목이 남는다 | 수정 전 소스 실측: `Menu := nil` 뒤 띠의 픽셀 1699 → 1699 — 재구성과 무관하게 **원래** 남았다. gtk2·qt5 는 사라짐 | ✅채택(범위는 더 넓음) — 메뉴 핸들 해제 때 모델을 비운다(`gtk4wsmenus.pp:1056`). gtk2 의 `ParentForm.Menu <> AMenu` 확인도 넣음(`gtk4wsmenus.pp:263`) |
| 8 | File 의 `OnClick` 이 Edit 의 항목을 바꾸고 곧장 Edit 로 가면 옛 내용 | 실측(X8) 뒤 수정: 밀린 재구성이 있으면 열리는 하위 메뉴를 다시 채움 → Edit 가 Copy2 | ✅채택(`gtk4wsmenus.pp:794`) |
| 9 | 최상위 제목의 그림 없음 / 바의 다른 모션 컨트롤러에도 "leave" / 빠른 재열림에 qt5 는 가드 | 첫째: 수정 전과 같음. 둘째: 힌트 컨트롤러는 바가 아니라 행에 붙는다(`gtk4wsmenus.pp:627` 의 `Child`). 셋째: qt5 쪽 줄은 열어 보지 않았다 ⚠️ | ⏭️ — 셋째의 현상은 N-107 로 기록 |

### P12-b 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 7건

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 액션 교체의 제거 통지가 동기적으로 응용 코드에 닿을 수 있고, 그 뒤 `SetCheck` 가 래퍼를 다시 쓴다 | 통지가 동기적이라는 것은 X4 실측(열린 행이 즉시 바뀜)과 부합. 항목을 없애는 처리기는 재현하지 않음 | ⚖️부분 — 새 액션을 최종 상태로 만들고 교체를 마지막으로 옮겨, 교체 뒤에는 래퍼를 쓰지 않는다(`gtk4widgets.pas:9464`, `gtk4wsmenus.pp:1269`). 남는 부분은 N-110 |
| 2 | 드롭다운이 열린 채 메뉴가 떼어지면 모델 비우기를 건너뛰고 끝 | GTK 는 `activate` 뒤에 팝오버를 숨긴다(`gtkmenusectionbox.c:200`) → 메뉴 항목 처리기에서 `Menu := nil` 이면 정확히 이 경우 | ✅채택 — 표시 + 타이머(`gtk4wsmenus.pp:1084`, `gtk4wsmenus.pp:1029`); 실측 X9: 바가 사라짐(6240), X9b: 둘째 메뉴로 교체됨 |
| 3 | `Parent` 만 보고 다른 메뉴의 바를 비울 수 있다 / 대화상자 폼에 빈 바를 만든다 | 뒤: `GetMenuModel` 이 `EnsureMenuBar` 를 부른다(`gtk4widgets.pas:17152`) — 사실 | ✅채택 — `Form.Menu = AMenu` 확인, 바가 있는지 먼저 봄 |
| 4 | 재시도 묶음(떼어 낸 목록)은 대기열 정리가 닿지 않는다 / `Items.HandleNeeded` 로 루트가 항목 핸들을 가지면 정리를 건너뛴다 | `TMenuItem.CreateHandle` 은 루트를 가리지 않는다(`menuitem.inc:137`) — 가능 | ✅채택 — 묶음도 정리(`gtk4wsmenus.pp:960`), 루트면 항목 가지에서도 처리(`gtk4wsmenus.pp:1141`) |
| 5 | 팝업의 중첩 가지는 열린 채 갱신되지 않는다(한 단뿐이어도) | 의도한 절충. 한 단뿐일 때 안전한지는 재지 않았다 ⚠️ | ⏭️ N-106 |
| 6 | 열린 팝업에서 하위 메뉴를 다른 가지로 옮기면 쪽 이름 중복 | 재현하지 않음. 수정 전의 재구성 경고와 같은 종류 | ⏭️ N-106 |
| 7 | 떨어져 있는 동안 라디오가 된 항목은 상태 없는 채 남는다 | `TMenuItem.SetRadioItem` 이 같은 그룹 항목의 필드를 직접 바꾼다(`menuitem.inc:1424`) — 위젯셋이 모르는 라디오 항목이 실제로 생긴다 | ✅채택 — 라디오면 핸들 재생성(`gtk4wsmenus.pp:1264` 앞 줄) |

### P12-b 구현 교차 검토 (codex 3회차 — 2회차 수정분, 2026-12-24) — 8건

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 남아 있는 행의 힌트 컨트롤러가 해제된 루트 항목을 쓴다 | 컨트롤러 데이터가 루트 항목 포인터다(`gtk4wsmenus.pp:627`); 수정 전에는 메뉴를 해제해도 행이 계속 남았으므로 더 넓게 있던 문제 | ✅채택 — 보이는 메뉴의 루트인지 포인터 비교(`gtk4wsmenus.pp:553`) |
| 2 | 교체의 제거 통지에서 항목이 없어지면 옛 이름의 액션이 그룹에 남는다 | 순서상 가능. 재현하지 않음 | ⏭️ N-110 |
| 3 | 라디오 재생성 가지가 형제 동기화를 건너뛴다 | `TurnSiblingsOff` 는 필드만 지운다(`menuitem.inc:1734`); 형제 동기화는 `TGtk4MenuItem.SetCheck` 에 있다 | ✅채택 — 재생성 뒤 그것을 부른다; 실측 X7: 점이 RA 하나에만 |
| 4 | 루트가 항목 핸들일 때 바를 비우지 않는다 | 2회차 4 의 수정이 대기열만 정리했다 | ✅채택(`gtk4wsmenus.pp:1141`) |
| 5 | 중첩 메인 루프에서 둘째 재시도가 묶음 변수를 덮는다 | 변수가 하나였다 — 사실 | ✅채택 — 실행 중인 묶음의 목록으로 |
| 6 | 표시·타이머의 참조 수 | 표시가 모델 1, 타이머가 바 1 을 쥔다 — 맞다고 함 | 변경 없음 |
| 7 | 타이머가 표시를 읽은 뒤 낸 "leave" 에서 재구성이 일어나면 새 모델을 비운다 | 재구성은 idle 로 미뤄지므로 기본 경로에는 없다 | ✅채택(순서만) — "leave" 를 먼저 내고 표시를 그 뒤에 읽는다 |
| 8 | `Form.Menu = AMenu` 조건은 `SetMenu`·`UpdateMenu`·파괴 경로에서 문제없음 | 내 확인과 같음: `DestroyHandle` 이 `Parent := nil` 앞(`customform.inc:1723`), 새 메뉴는 `FMenu` 대입 뒤 `Parent`(`customform.inc:1735`) | 변경 없음 |

### P12-c 구현 교차 검토 (codex 1회차, 2026-12-24) — 11건

내 쪽이 틀렸던 것: (1) bind 안에서 곧바로 측정을 보내 `Objects` 가 어긋난 항목을 처리기가 보게 했다(1번, 측정으로 재현), (2) 체크 목록의 `odDisabled`·`odFocused` 를 잘못된 위젯에서 읽었다(7번, 측정으로 재현), (3) 고정↔가변 전환과 `ItemHeight` 변경이 있는 행에 닿지 않았다(4번, 측정으로 재현: 30 을 주었는데 16/24/32 그대로).

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | `OnMeasureItem` 이 GTK 의 목록 갱신 안에서 실행된다; `Items.Add` 는 GTK 에 먼저 넣고 `FObjects` 를 나중에 맞춘다 | `gtk4private.pas` 의 `Add`(append 뒤 `FObjects.Add`)·`Delete`(remove 뒤 `FObjects.Delete`) 를 열어 확인. 하네스 M 단계를 새로 만들어 측정: `InsertObject(0)` → `nil@0`, `Delete(1)` → 5개 행이 앞 항목의 객체, 정렬 목록 `AddObject` → `nil@0`; qt5·gtk2 는 0 | ✅ 채택 — `InUpdate` 중의 bind 는 측정을 idle 로 미룬다. 뒤 측정 전부 0. 처리기가 목록을 해제·비우는 경우는 N-119 |
| 2 | 그리기 처리기가 컨트롤을 해제하거나 패널을 지우면 GTK 스냅숏과 LCL 캔버스가 죽은 것을 쓴다 | LCL 이 처리기 뒤에 컨트롤을 쓰는 것은 공통 코드라 세 위젯셋이 같다(`LMDrawListItem`·`LMDrawItem` 을 이 세션에서 열어 봄). GTK 쪽 주장(그리기 중 위젯 변경 금지)은 따로 재현하지 않았다 | ⚖️ 부분 — 고치지 않는다(N-119). GTK 쪽 세부는 ⚠️ 미확인 |
| 3 | 영역이 래퍼보다 오래 살고 같은 주소에 새 래퍼가 생기면 다른 컨트롤로 간다 | `Gtk4IsLiveWidgetPointer` 가 주소만 본다는 것을 열어 확인(`gtk4widgets.pas` 의 등록부) | ✅ 채택 — 두 그리기 함수에 `gtk_widget_is_ancestor` 확인 추가 |
| 4 | 고정→가변 전환과 `ItemHeight` 변경이 이미 묶인 행에 닿지 않는다; CSS 공급자는 바깥 위젯에만 붙어 팝업 행에 안 닿는다 | 측정: 가변(16/24/32) 뒤 고정 + `ItemHeight := 30` → 16/24/32 그대로(qt5 30) | ✅ 채택 — 가변 여부가 바뀌면 재생성, `ItemHeight` 는 재측정. 뒤 30/30/30 |
| 5 | 콤보 `Invalidate` 가 팝업 영역에 닿지 않는다 | `TGtk4ComboBox` 에 `Update` 재정의가 없었음을 확인(목록 상자에는 넣어 두었다) | ✅ 채택 — `Update` 재정의 |
| 6 | 팝업 높이가 `DropDownCount × 24` 고정 | `SetDropDownCount` 와 생성부를 열어 확인(전부터 있던 식) | ✅ 채택(좁게) — 고정 높이 소유자 그리기일 때만 `ItemHeight` 를 쓴다. 표준 콤보는 그대로 |
| 7 | 체크 목록: `ItemEnabled` 는 체크 버튼만 비활성 → `odDisabled` 없음; 포커스는 체크 버튼이 받아 행은 FOCUS_WITHIN 만 | 측정: `ItemEnabled[1] := False` → 상태에 `Disabled` 없음(qt5 있음). `gtkenums.h` 에서 FOCUS_WITHIN = `1 << 14`, `gtklistitemwidget.c` 의 `gtk_list_item_widget_focus` 주석(자식이 포커스를 받을 수 있으면 행은 받지 않는다)을 열어 확인 | ✅ 채택 — 모델에서 `odDisabled`, 비트 14 로 `odFocused`. 뒤 `Disabled` 확인 |
| 8 | 격자는 한 줄의 최고 높이를 쓴다; 체크 표시의 최소 높이; 격자 칸 box 의 12px 여백 | `_common.scss` 의 `gridview > child box { margin: 12px }` 를 열어 확인. 측정: 2열 체크 목록 칸 폭 23 | ⚖️ 부분 — 여백만 없앤다(뒤 47). 나머지는 N-117 |
| 9 | 가변 높이에서 화면 밖 항목의 `ItemRect`·`TopIndex` 는 균일 추정; 행 여백이 있으면 사각형이 어긋난다 | 내가 이미 한계로 적어 둔 것과 같다(`gtk4wsstdctrls.pp:668` 의 대체 경로) | ⏭️ N-116 |
| 10 | 굴릴 때 캐시된 그림이 옛 사각형으로 재사용된다 | 측정하지 않았다(사각형 위치로 그림을 바꾸는 처리기만 해당) | ⚠️ 미확인 — N-118 로 적는다 |
| 11 | 선호 높이 25 미만 → 0 이 텍스트 바에도 적용된다 | 내 변경 그대로다. 전 동작(패널이 생긴 뒤 재계산에서 글자 높이)은 다시 재지 않았다 | ⚖️ 부분 — 그대로 둔다(N-120): 지금까지 보이던 25 를 유지하는 쪽이다 |

codex 가 "문제 없음"으로 본 것(팩토리 소유권, 4.6.9 의 재묶기, cairo 좌표, 패널 배열 관리, 표준 경로)은 내 측정(`p12c` 전 단계와 회귀 게이트)과 어긋나지 않는다.

### P12-c 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 3건

1회차 수정 직후 내 쪽에서 먼저 찾은 것: 미뤄 둔 행이 측정 전에 높이 0 으로 한 번 더 그려졌다(첫 그리기 기록에 `148x0` 줄) → 측정 대기 중인 영역은 그리지 않는다.

| # | 지적 | 내 검증 | 판정 |
| --- | --- | --- | --- |
| 1 | 측정 처리기가 목록을 굴리면 그 행이 다른 항목에 다시 묶이고, 바깥 호출이 옛 항목의 높이를 덮어쓴다 | `Gtk4OD_MeasureArea` 가 처리기 앞에서 읽은 위치로 뒤에 높이를 쓰는 것을 확인(내 코드). 재현은 하지 않았다 | ✅ 채택 — 처리기 뒤에 같은 GtkListItem·같은 위치일 때만 쓴다 |
| 2 | 편집형 소유자 그리기 콤보에서 `ItemHeight := 0` 은 `AItemHeight <= 0` 에서 먼저 나가 재측정이 안 된다 | WS `SetItemHeight` 의 순서와 `customcombobox.inc` 의 `SetItemHeight`(0 도 그대로 넘긴다)·`LMMeasureItem` 을 열어 확인 | ✅ 채택 — 소유자 그리기 분기를 앞에 둔다. 측정: 열린 목록에서 30 → 19 |
| 3 | 모델 통지 안에서 중첩 메시지 루프가 돌면 idle 이 `Objects` 보다 먼저 실행된다 | `Delete` 의 순서는 확인. LCL 안에는 그 지점에서 루프를 돌리는 코드가 없다. idle 을 `InUpdate` 동안 되돌리는 것은 균형이 깨진 `BeginUpdate` 에서 무한 반복이 되어 넣지 않았다 | ⚖️ 부분 — N-121 |

codex 가 확인했다고 한 것 가운데 내가 직접 연 것: FOCUS_WITHIN 비트(`gtkenums.h`), `GTK_PRIORITY_RESIZE` = HIGH_IDLE+10(`gtkmain.h`), `GDK_PRIORITY_REDRAW` = 120(`gdkevents.h`), 여덟 변경 연산의 `BeginUpdate` 보호(M 단계 측정으로). 나머지(태그 수명 등)는 측정 결과(전 단계 정상, stderr 0)로만 뒷받침된다.

### P12-d 구현 교차 검토 (codex 1회차, 2026-12-24) — 12건

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | `OnChange` 가 핸들을 다시 만들면 setter 가 옛 위젯·옛 래퍼를 계속 쓴다 | 재현하지 않았다. `changed` 가 호출 안에서 바로 전달되는 것은 `Gtk4EntryChanged` 로 확인 | ⚖️ 방어적으로 채택 — 위젯 참조를 잡고, 처리기가 돌 수 있는 호출마다 래퍼·위젯을 다시 확인 |
| 2 | 가려진 입력란에서 실행 취소가 다시 켜진다 | `gtk-4.6.9/gtk/gtktext.c:5609` 를 열어 확인(가려지면 기록 끔). 후 측정: 암호 모드 CanUndo False, 입력 뒤 Ctrl+Z 무동작 | ✅ 채택 |
| 3 | 누를 때 뜬 팝업이 놓음을 가로채고, 우버튼 드래그가 끝나지 않을 수 있다 | 측정에서는 `Down1 OnPopup Up1` 로 놓음이 온다. 드래그 경우는 재지 않음 | ⚠️ 미확인 — N-126 |
| 4 | 연속 우클릭이 쌓이면 표시 한 개를 다른 이벤트가 쓴다 | 큐 레코드(`gtk4widgets.pas:1511`)를 열어 표시가 래퍼에만 있던 것을 확인. 재현은 하지 않음 | ⚖️ 채택 — 표시를 레코드에 실음 |
| 5 | 삽입이 거부되면 선택만 지워지고 통지가 없다 | `NumbersOnly` 로 재현(`13`). 수정 뒤 통지 1회 | ✅ 채택(통지) — 결과 글자가 qt5·gtk2 와 다른 것은 N-129 |
| 6 | `MaxLength` 로 잘리면 CanUndo 가 True 가 된다 | 수정 뒤 측정 CanUndo False. 통지 2회는 qt5·gtk2 도 2회 | ✅ 채택(기준 텍스트) |
| 7 | 바꿔 쓰기의 실행 취소가 두 단계, 같은 글자로 바꿔도 변경이 된다 | 두 단계는 측정으로 확인. 같은 글자는 qt5 가 통지 0회 | ⚖️ 같은 글자 = 채택, 두 단계 = N-124 |
| 8 | 콤보 화살표 우클릭도 가로채고, 포커스 때 전체 선택이 될 수 있다 | 재지 않음 | ⚠️ 미확인 — N-126 |
| 9 | 대체 메뉴가 캐럿 자리에 뜬다 | 화면 갈무리로 확인 | ✅ 사실, 변경 없음 — N-125 |
| 10 | 좌버튼을 누른 채의 우버튼 누름도 메뉴를 연다 | `gtk-4.6.9/gdk/gdkevents.c:993` 를 열어 GTK 의 조건 확인 | ✅ 채택 |
| 11 | 옛 디스플레이의 통지가 새 소유를 무효화한다 | 재현 수단 없음. 기억해 둔 클립보드와 다르면 무시하게 함 | ⚖️ 방어적으로 채택 |
| 12 | 네이티브 `changed` 처리기가 내용 올리는 도중에 바꾸면 LCL 이 소유했다고 착각한다 | 응용이 네이티브 처리기를 달아야 한다. 재지 않음 | ⚠️ 미확인, 변경 없음 — N-132 |

내 쪽 오류였던 것: 2(실행 취소를 무조건 다시 켬), 5(삭제 쪽 통지를 숨긴 뒤 삽입 실패를 보지 않음), 10(버튼 번호만 봄).

### P12-d 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 9건

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | `MaxLength` 로 잘린 `SelText` 뒤 Undo 가 원래 글자를 지운다 | 재현(`aWXbc` → `a`). 키보드 Ctrl+V 도 같아 GTK 자체 결함 | ✅ 채택(`SelText` 는 들어갈 만큼만 넘김; 수정 뒤 Undo → `abc`) — 네이티브 경로는 N-130 |
| 2 | `OnChange` 에서 편집란을 `Free` 하면 LCL 공통 코드가 해제된 컨트롤을 쓴다 | 열어 보지 않았다. 위젯셋 밖의 일 | ⚠️ 미확인, 변경 없음 — N-132 |
| 3 | 잘림·거부·중첩 쓰기 때 통지가 더 온다 | 잘림 2회는 세 위젯셋 공통(측정). 중첩 쓰기의 중복은 코드로 확인 | ⚖️ 중첩 = 채택(전달된 `changed` 를 세어, 하나도 없을 때만 대신 알림) |
| 4 | `SetSelText` 가 `OnChange` 가 정한 캐럿을 덮어쓴다 | `gtk-4.6.9/gtk/gtktext.c:3622` 를 열어 삽입이 같은 자리의 캐럿을 옮기지 않음을 확인 | ✅ 채택 — 캐럿이 그대로이고 선택이 없을 때만 옮김 |
| 5 | 네이티브 통지 처리기가 수명 검사 밖에서 끼어든다 | 위젯셋은 `notify::cursor-position` 처리기를 달지 않는다(grep 0건) | ⚠️ 변경 없음 — N-132 |
| 6 | 예외가 GTK 호출을 빠져나오면 통지 동결이 풀리지 않는다 | 코드로 확인 | ✅ 채택 — 해제를 `finally` 로, 숨김 표시도 함께 지움 |
| 7 | 버퍼의 바이트 한계에서 0자 삽입도 `changed` 를 낸다 | 재지 않음. 3번의 세기로 중복은 생기지 않는다 | ⚖️ 3번 수정으로 해소 |
| 8 | 좌버튼을 누른 채 우버튼을 놓으면 놓음 경로가 메뉴를 연다 | 재지 않음. 놓음 경로는 이번 변경 밖 | ⚠️ 미확인 — N-126 |
| 9 | 디스플레이 전환 + 재진입 소유에서 정당한 통지가 막힌다 | 재현 수단 없음 | ⚠️ 미확인, 변경 없음 — N-132 |

### P12-e 구현 교차 검토 (codex 1회차, 2026-12-24) — 14건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 재진입한 대기열 처리가 모달 폼 뒤의 폼으로 대기 중인 클릭을 보낸다 | 실측(`p12e` H, 모달 규칙 없이 `Down:pb` 2/2) | ✅ 채택 — 모달 규칙(`gtk4widgets.pas:1581`) |
| 2 | 안쪽 전달이 바깥 우클릭의 표시를 덮어쓴다 | 표시를 `DeliverMessage` 뒤에 읽던 코드를 열어 확인(재현은 하지 않음) | ✅ 채택 — 처리기 전에 지역 변수로(`gtk4widgets.pas:4790`) |
| 3 | 대기 중인 이동이 숨은 컨트롤이나 다시 쓰인 래퍼로 간다 | 숨은 컨트롤: 코드에 검사가 없었음. 주소 재사용: 재현 수단 없음 | ⚖️ 부분 — 누름·이동은 화면에 있을 때만 전달. 주소 재사용은 N-138 |
| 4 | 포커스 처리와 `OnEnter` 안의 메시지 루프 | 막는 가드를 넣었다가 2회차 1번(가드가 `OnEnter` 의 모달 폼을 멈춘다)을 보고 뺐다. 어느 쪽도 재지 않음 | ⚠️ 변경 없음 — N-137 |
| 5 | 늦게 전달된 이동과 실제 버튼 상태 | 재지 않음. 이동은 버튼 이벤트가 기다릴 때만 줄을 선다 | ⚠️ 미확인, 변경 없음 |
| 6 | 들어옴/나감/휠이 대기 중인 이동을 앞지른다 | 줄 세우기를 넣었다가 뺐다(2회차 5번). 원래 순서 그대로 | ⚠️ 변경 없음 — N-137 |
| 7 | `WindowFromPoint`: Wayland 변환, 팝오버 | Wayland 세션 없음. 팝오버는 최상위 목록에 없으면 우선 경로를 쓰지 않게 했다 | ⚠️ 미확인 — N-142 |
| 8 | 호출마다 포인터를 두 번 묻는다 | 내 코드 확인 | ✅ 채택 — 한 번의 질의(`gtk4winapi.inc:6298`) |
| 9 | 전역 커서 포인터를 참조 없이 들고 있다 | 내 코드 확인 | ✅ 채택 — 참조 보유(`gtk4procs.pas:1530`) |
| 10 | 덮는 동안 생긴 위젯·팝오버는 덮이지 않는다 | 재지 않음 | ⚠️ 미확인 — N-136 |
| 11 | 커서를 바꿀 때마다 전 트리를 돈다 | 재지 않음 | ⏭️ 변경 없음 |
| 12 | 해제된 위젯을 가리키는 캡처 포인터 | `TGtk4Widget.Destroy` 를 열어 포인터를 지우지 않음을 확인 | ✅ 채택 — 해제 때 지운다(`gtk4widgets.pas:5517`) |
| 13 | 숨겨서 풀 때 `LM_CAPTURECHANGED` 가 없다 | `ReleaseCapture` 는 포인터만 지운다(`gtk4winapi.inc:4845`); 통지는 `SetCapture` 에서만(`gtk4winapi.inc:5128`) | ⚖️ 사실, 원래 구조 — N-140 |
| 14 | 캡처 단계 드롭 대상이 섞인 드롭을 가져가고 처리기가 없어도 성공 | 섞인 드롭: 실측(F, qt5 와 같음). 성공 반환: 콜백을 열어 확인(`gtk4wsforms.pp:580` 다음 줄) | ⚖️ 사실, 의도한 결과 — N-141 |

### P12-e 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 11건

내가 틀린 것 먼저: 1회차 4번에 넣은 포커스 가드는 `OnEnter` 에서 연 모달 폼을 멈출 수 있었고, 1회차 1번에 처음 넣은 "비활성 위젯이면 버림" 은 gtk4 의 `ShowModal` 이 폼을 비활성으로 만들지 않아(`customform.inc:3022`) 효과가 없었다. 6번에 넣은 들어옴/나감 줄 세우기는 그 이벤트가 이 경로로 오지 않아 쓸모가 없었다.

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 포커스 가드가 `OnEnter` 에서 연 모달 폼의 마우스를 막는다 | 재지 않음. 가드가 재진입 전체를 막는 것은 내 코드에서 확인 | ⚖️ 가드를 뺐다(1회차 4번 이전 상태) |
| 2 | 비활성 검사로는 모달을 막지 못한다 | `customform.inc` 의 위 줄과 GTK 의 모달 판정(`gtkmain.c:1603`)을 열고, H 로 실측 | ✅ 채택 — 모달 폼과 그에 딸린 창만 통과 |
| 3 | `Gtk4X11GetWindowOrigin` 이 Wayland 디스플레이에 X11 호출을 한다 | 도우미에 백엔드 확인이 없음을 열어 확인. GTK 쪽은 일반 디스플레이 검사만 한다(`gdkdisplay-x11.c:1862`). 구조체 오프셋 주장은 확인하지 않음 | ✅ 채택 — 확인 한 줄 |
| 4 | 비활성이 된 폼의 놓음이 버려진다 | 내 코드 확인 | ⚖️ 부분 — 화면에 없어도 놓음은 전달. 모달 뒤의 놓음은 GTK 처럼 가지 않는다 |
| 5 | 들어옴/나감은 이 대기열로 오지 않는다 | GTK 는 그 이벤트를 집기 단계에서 처리한다(`gtkmain.c:1680`) | ✅ 사실 — 줄 세우기를 뺐다 |
| 6 | 대기 중인 새 누름이 숨은 컨트롤로 간다 | 내 코드 확인 | ✅ 채택 — 놓음이 아니면 화면에 있을 때만 |
| 7 | 같은 주소에 새로 생긴 래퍼 | 재현 수단 없음 | ⚠️ 미확인 — N-138 |
| 8 | 휠·키·포커스가 마우스 대기열을 앞지른다 | 원래 구조(네이티브 이벤트를 먼저 처리한 뒤 대기열) | ⚠️ 변경 없음 — N-137 |
| 9 | 우클릭 표시의 재진입 틈 두 가지 | 재현 수단 없음 | ⚠️ 미확인 — N-139 |
| 10 | Wayland 에서 원점 질의가 실패할 때의 좌표 | Wayland 세션 없음 | ⚠️ 미확인 — N-142 |
| 11 | 종료 때 전역 커서 참조가 남는다 | 내 코드 확인(다음 `SetGlobalCursor` 에서만 놓는다) | ⚖️ 사실, 변경 없음 — N-136 |

### P12-f 구현 교차 검토 (codex 1회차, 2026-12-24) — 17건

내가 틀린 것 먼저: 32비트 설명만 고친 중간 상태는 위젯으로 넘기는 아이콘의 색을 뒤집었다(codex 가 아니라 회귀 게이트 `p8-lv` 가 잡았다 — 위 표의 "위 수정이 드러낸 것"). 뷰포트 원점은 저장한다고 적어 놓고 쓰지 않는 필드를 저장했고(3번), 비트맵을 바꾸면 맵 모드의 비가 사라졌고(12번), `DrawEdge` 에 넣은 선 끝 모양은 한 줄짜리 사각형 밖을 칠했다(16번).

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 해치 무늬를 다시 만들 때 픽셀 버퍼를 해제하는데 저장된 cairo 상태가 옛 무늬를 쥐고 있을 수 있다 | `TGtk4Brush.UpdatePattern` 을 열어 해제 순서 확인. 재현은 하지 않음 | ✅ 채택 — 버퍼를 표면이 소유하게 함(`gtk4objects.pas:1568`) |
| 2 | 저장 목록 순회가 다른 스레드의 저장·복원과 겹칠 수 있다 | 잠금 범위를 코드에서 확인 | ⏭️ N-155 |
| 3 | `RestoreDC` 가 뷰포트 원점을 되돌리지 않는다 | `R3` 실측: gtk4 20,10 / qt5·gtk2 0,0 | ✅ 채택 — 고친 뒤 0,0 |
| 4 | 전부 투명한 마스크가 불투명으로 읽힌다 | 내가 일부러 둔 규칙임을 코드에서 확인 | ⚖️ N-151 |
| 5 | 폭이 4의 배수가 아닌 마스크는 만들어지지 않는다 | `R5` 실측: 폭 5 비트맵 전체가 보이지 않음 | ✅ 채택 — 고친 뒤 qt5·gtk2 와 같음 |
| 6 | `CreateBitmap` 에 준 픽셀의 빨강·파랑이 바뀐다 | `R6` 실측: gtk4 파랑, qt5 빨강 | ✅ 채택 |
| 7 | 반투명 픽셀이 알파가 곱해진 채 나간다 | 재지 않음(이미 아는 구조) | ⏭️ N-148 |
| 8 | `pmXor` 두 번이 지우지 못할 수 있고 네 모드는 복사다 | 차 연산을 손으로 따져 대상 채널이 펜보다 클 때 성립함을 확인 | ⚖️ N-144 |
| 9 | `NOTSRCCOPY` 가장자리에 번짐이 생긴다 | `R9` 실측: 안팎 경계 픽셀이 정확(qt5·gtk2 와 같은 값) | ❌ 기각. 같이 적은 `SRCERASE` 의 자기 복사 순서는 2회차 10번에서 채택 |
| 10 | 마스크가 있는 그림에는 새 연산이 적용되지 않는다 | 마스크 분기가 먼저 끝나는 것을 코드에서 확인 | ⏭️ N-145 |
| 11 | `CopyRect` + `cmPatCopy` 가 옛 붓을 쓴다 | `canvas.inc:116` 을 열어 공용 코드가 붓을 갱신하지 않음을 확인(위젯셋 공통) | ⏭️ 바꾸지 않음 |
| 12 | 비트맵을 선택하면 맵 모드의 비가 사라진다 | `R12` 실측: gtk4 는 1배로 그림, gtk2 는 유지 | ✅ 채택 |
| 13 | 원본 쪽 좌표와 픽셀 읽기에 비가 적용되지 않는다 | `R12` 실측: gtk2 도 장치 좌표로 읽는다 | ❌ 기각(N-149 에 기록) |
| 14 | 등방 모드에서 `GetViewPortExtEx` 가 조정 전 값을 준다 | `R14` 실측: gtk4 20,30 / qt5·gtk2 20,20 | ✅ 채택 |
| 15 | 화면 크기(mm)가 배율에 따라 달라진다 | `GDK_SCALE=2` 로 실측: `LOGPIXELSX` 192, `HORZRES` 600 | ⚖️ 나누는 값을 96 으로(N-152) |
| 16 | 한 줄짜리 사각형에서 `DrawEdge` 가 밖을 칠한다 | `R16` 실측: gtk4 2행까지, qt5·gtk2 1행만 | ✅ 채택 |
| 17 | 뒤쪽 삼각형의 번호가 틀리면 앞쪽만 그려진다 | 반복문을 코드에서 확인 | ✅ 채택 — 먼저 모두 검사 |

### P12-f 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 12건

내가 틀린 것 먼저: 1회차 14번에서 등방 모드의 뷰포트 범위를 적용할 때마다 다시 써서, 반올림된 값으로 비가 또 달라졌다(5번). `DrawEdge` 는 1픽셀 길이의 가장자리를 여전히 그리지 못했고 빈 사각형의 가운데 채움이 밖으로 나갔다(9번). GTK 로 넘길 때의 순서 바꿈을 알파 없는 그림에도 적용했다(3번).

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 픽셀이 없는 비트맵을 선택하면 해제된 컨텍스트가 남는다 | `SetImage` 의 순서를 코드에서 확인(해제 뒤에 확인). 재현은 하지 않음 | ✅ 채택 — 확인을 먼저(`gtk4objects.pas:3291`) |
| 2 | 그리기 DC 에 비트맵을 선택하면 빌린 컨텍스트를 해제한다 | `CreateFromCairo` 가 소유 표시를 끄는 것과 `SetImage` 가 그것을 보지 않는 것을 확인 | ✅ 채택 |
| 3 | 알파 없는 픽스버프는 이미 빨강 먼저다 | `gdkpixbuf-drawable.c:176` 을 열어 알파 유무가 표면 내용에서 온다는 것을 확인 | ✅ 채택 — 4채널만 바꾼다 |
| 4 | 전부 투명한 마스크(1회차 4번과 같음) | — | ⚖️ N-151 |
| 5 | 비트맵을 선택하면 등방 모드의 비가 달라진다 | `R5b` 실측: 첫 비트맵 19까지, 둘째 14까지 | ✅ 채택 — 범위가 바뀔 때 한 번만 맞춘다. 고친 뒤 두 비트맵과 gtk2 가 같음 |
| 6 | 비트맵 선택이 두 원점을 버리고 `LPtoDP` 가 뷰포트 원점을 빼먹는다 | 재지 않음(원래 구조) | ⏭️ N-149 |
| 7 | 직사각형 그러데이션의 색 방향 | `R7` 실측: 세 위젯셋이 같은 값 | ❌ 기각(N-156) |
| 8 | 맞닿은 삼각형 사이에 틈이 보인다 | `R8` 실측: 흰 삼각형 둘의 안쪽 400픽셀이 모두 흰색 | ❌ 기각 |
| 9 | 1×1 사각형의 `DrawEdge` | `R9b` 실측: 가운데 채움이 3×3 으로 번짐(qt5 는 1픽셀) | ✅ 채택 — 가장자리를 사각형 채움으로. 고친 뒤 qt5 와 같음 |
| 10 | 자기 자신에 `MERGEPAINT`·`SRCERASE` | `R10` 실측: gtk4 검정, gtk2 흰색 | ✅ 채택 — 원본을 먼저 떠 둔다 |
| 11 | 모니터가 알려 주는 mm 를 써야 한다 | `HORZRES` 가 가상 화면 전체 폭임을 코드에서 확인 | ⚖️ 바꾸지 않음(N-152) |
| 12 | 버퍼 넘기기가 실패하면 샌다 | 반환값을 보지 않던 것을 확인 | ✅ 채택 — 실패하면 무늬 없이 버퍼를 해제 |

### P12-g 구현 교차 검토 (codex 1회차, 2026-12-24) — 9건

첫 호출은 codex 서비스의 내용 필터에 걸려 회신이 없었다(래퍼는 사용량 한도로 표시했다). 문구를 평범한 코드 검토 요청으로 바꿔 다시 보냈다.

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 앞 열을 지우거나 끼우면 팩토리의 열 번호가 어긋난다 | 실측: `Columns.Delete(0)` 뒤 gtk4 첫 열이 하위 항목 글자·이미지 없음, qt5 는 캡션·빨강(`scratch/p12g/b9_gtk4_original.txt` 의 `P12G col` 줄) | ✅ 채택 — 번호 다시 매김 |
| 2 | `vsList` 캡션 열의 생성자 참조가 소멸 때 남는다 | 소멸자를 읽음: 놓는 곳이 없었다 | ✅ 채택 |
| 3 | 첫 열을 숨기면 `vsList` 가 빈다 | qt5 `ColumnSetVisible` 은 아이콘·목록 보기에서 바로 끝난다(읽음). 수정 뒤 실측: 캡션 보임 | ✅ 채택 |
| 4 | 숨긴 열의 고정 폭이 배치에 들어간다 | `gtk-4.6.9/gtk/gtkcolumnview.c:1605` 의 합산을 읽음. valsuite 의 항목 폭이 835 → 675 로 줄었던 것과 맞음 | ✅ 채택 — `vsList` 에서는 고정 폭 없음 |
| 5 | `WrapText` 가 `vsSmallIcon` 에서도 전체를 다시 바인드, 자연 폭 정책은 스크롤 때 다시 배치 | 코드 읽음 | ✅ 채택 — `vsIcon` 만, 정책 변경은 빼고 글자 수 폭으로 |
| 6 | 재사용된 사용자 그리기 칸이 앞 행의 픽셀 크기를 물려받는다 | `gtkiconhelper.c` 의 `pixel_size` 필드가 유지됨을 읽음 | ✅ 채택 — -1 로 되돌림 |
| 7 | 해상도 핸들 해제 중의 `SetImageList(nil)`, 콜백에서 페이지 수가 바뀜 | `lazarus/lcl/include/customnotebook.inc:1254` 를 읽음: `Images` 가 남은 채 nil 로 부른 뒤 다시 보낸다 | ✅ 채택 |
| 8 | `TTabControl.ImagesWidth` 가 안쪽 노트북으로 가지 않는다 | `tabcontrol.inc` 를 읽음: `Images` 만 넘긴다 | ⚖️ 사실 — 공통 코드라 한계(N-158) |
| 9 | 탭 크기는 최소 크기일 뿐, 탭 위치를 바꾸면 여백이 달라진다 | 코드 읽음 | ⚖️ 위치 변경 때 다시 적용, 최소 크기는 한계(N-157) |

### P12-g 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-24) — 7건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 다시 바인드가 열 편집이 끝나기 전에 응용 코드를 부른다 | `ColumnInsert`/`ColumnDelete` 의 순서를 읽음 | ✅ 채택 — 목록을 다 고친 뒤에 번호 매김·다시 바인드 |
| 2 | 정렬 중인 열을 지우면 삭제 도중에 `OnColumnClick` 이 온다 | `gtk_column_view_sorter_remove_column` 이 신호를 내는 것을 읽음. 확인하려고 머리글 누름을 쟀더니 **gtk4 는 누름 자체가 한 번도 오지 않았다**(수정 전 소스도 같음) — 지적이 전제한 동작이 없었다 | ⚖️ 누름 보고를 고치고(§5), 삭제 중에는 보고하지 않게 함. 실측: 삭제 중 이벤트 없음 |
| 3 | 머리글 누름이 만든 때의 번호를 쓴다, 펼침 열이 둘이 되거나 없어진다 | 코드 읽음 | ✅ 채택 — 열 객체로 식별, 첫 열만 펼침 |
| 4 | `MinWidth` 가 `vsList` 에서도 고정 폭을 준다 | `SetColumnMinWidth` 를 읽음 | ✅ 채택 |
| 5 | 실제 열의 생성자 참조가 남는다 | `gtk_column_view_column_new` 가 소유 참조를 돌려주고 보기가 따로 잡는 것을 읽음. 놓은 뒤 `G_DEBUG=fatal-criticals` 로 끝까지 동작 | ✅ 채택(원래 있던 누수) |
| 6 | `OnGetImageIndex` 핸들러가 페이지를 지우면 위험 | `UpdateTabImage` 는 이 묶음 전부터 같은 순서다 | ⏭️ 바꾸지 않음(원래 구조) |
| 7 | 가로 정책을 되돌려 `vsSmallIcon` 캡션이 눌린다 | 수정 전 소스(`scratch/p12g_pre/`)에는 그 정책이 없다 — 중간 상태와의 비교였다. 실측도 수정 전과 같음 | ❌ 회귀 아님(N-159) |

### P12-g 구현 교차 검토 (codex 3회차 — 2회차 수정분, 2026-12-24) — 5건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 열 정렬기의 생성자 참조가 남고, 그 정렬기가 풀린 열을 가리킨다 | `gtk_column_view_column_set_sorter` 가 `g_set_object` 로 잡는 것을 읽음 | ✅ 채택 — 건넨 직후 놓음 |
| 2 | `OnColumnClick` 안에서 열을 지우면 GTK 가 그 열을 계속 쓴다 | 머리글 위젯이 열 참조를 쥐고 있음을 읽음(`gtkcolumnviewtitle.c`). 실측: 핸들러에서 눌린 열을 지워도 세 위젯셋 모두 끝까지 동작 | ❌ 문제 없음(측정) |
| 3 | 다른 정렬기가 달려 있으면 탐침이 틀린다 | `column_set_sorter` 호출은 한 곳뿐(전수 grep) | ⏭️ 해당 없음(N-162) |
| 4 | 세 번째 누름은 정렬을 지우지 않는다(오름·내림만 오간다) | `gtk-4.6.9/gtk/gtkcolumnviewsorter.c:184` 를 읽음 — **내 주석과 "이전 열" 처리가 틀렸다** | ✅ 채택 — 그 처리를 뺌 |
| 5 | 억제 깃발이 겹쳐 불리면 바깥 것을 끈다 | 코드 읽음 | ✅ 채택 — 저장했다가 되돌림 |

### P12-g 구현 교차 검토 (codex 4회차 — 탭 클라이언트 크기, 2026-12-25) — 4건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 클라이언트 크기에 노트북의 테두리가 들어 있다 | 실측: 500 으로 읽히고 보이는 폭 498(qt5 는 496 = 496). 수정 전에도 같다 | ⚖️ 사실 — 바꾸지 않음(N-164) |
| 2 | 왼쪽 탭에서 클라이언트 원점이 그대로다 | `gtk4widgets.pas:9275` 를 읽음: 위쪽 탭만 다룬다(원래 그랬다) | ⚖️ 사실 — 한계(N-165) |
| 3 | 페이지 이미지·캡션·페이지 추가로 탭 바가 달라져도 다시 읽지 않는다 | 호출 경로를 읽음. valsuite 에서 첫 페이지 전의 값이 270(탭 바 숨김)으로 읽힌 것도 확인 | ✅ 채택 — 페이지 이미지·페이지 추가에 넣고, 페이지가 없는 동안은 37 유지. 캡션·제거는 한계(N-166) |
| 4 | 유휴 콜백이 래퍼 주소에 묶여 있고 여러 번 쌓인다 | 코드 읽음 | ✅ 채택 — 노트북이 소스 번호를 쥐고 하나만 두며, 떼어낼 때 지운다 |

### P12-h 구현 교차 검토 (codex 1회차, 2026-12-25) — 17건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 스타일 위젯이 `ReleaseAllStyles` 에서 놓이지 않는다 | `FreeStyleObject` 를 읽음: `Owner` 만 놓고 `Owner` 는 언제나 nil. 기존 스타일 위젯도 같다. 호출은 `gtk4object.inc:444` 한 곳(위젯셋 소멸) | ⚖️ 사실 — 원래 구조라 바꾸지 않음(N-174) |
| 2 | `DrawScroll` 이 공유 스크롤바 문맥에 상태를 남기고, 종류를 거르기 전에 상태를 바꾼다 | 코드 읽음(상태 지정 뒤 `case … else exit`) | ✅ 채택 — 종류 확인을 앞으로, `Gtk4RenderStyleNode` 로 그림(`gtk4objects.pas:3042`) |
| 3 | DC 판 `DrawText` 가 예외 때 바탕 모드를 되돌리지 않는다 | 코드 읽음 | ✅ 채택 — `try … finally` |
| 4 | `ETS_FOCUSED` 가 편집란 테두리를 바꾸지 못한다(테마는 `:focus-within`) | `gtk-4.6.9/gtk/theme/Default/_common.scss` 의 entry 규칙에서 `&:focus-within` 확인. 바인딩의 `TGtkStateFlags` 는 `DROP_ACTIVE`(12)까지뿐 | ⚖️ 사실 — 고치지 않음(N-172) |
| 5 | 탭·트랙바의 초점 표시가 그려지지 않는다 | 바탕·테두리만 그리는 코드 그대로 | ⚖️ 사실 — 한계(N-172) |
| 6 | `SCRBS_HOVER` 가 보통으로 떨어지고, 눌린 손잡이는 `:hover:active` 가 필요하다 | scss 의 slider 규칙에서 `&:hover:active` 확인. `tmschema.pas` 에 `SCRBS_HOVER = 5` | ⚖️ 눌림은 채택(PRELIGHT + ACTIVE; 측정: 가운데 색 `82817E` → `CB6A1B`). hover 는 보통 상태로 둠(N-172) |
| 7 | 세로 진행 막대가 가로 스타일 위젯을 쓴다 | 코드 그대로 | ⚖️ 사실 — 한계(N-173) |
| 8 | 비활성(disabled) 제목 표시줄이 inactive 와 같고, 단추의 다섯째 상태(inactive)가 보통으로 떨어진다 | `themes.pas` 의 `tw…ButtonInactive`, `tmschema.pas` 의 `CS_DISABLED = 3` 확인 | ⚖️ 단추의 inactive 는 채택(BACKDROP; 측정: 가운데 색 `959592`). 제목 표시줄은 그대로(N-172) |
| 9 | 스크롤바 손잡이 무늬·크기 상자·도움말 단추가 여전히 그려지지 않는다 | 측정 0 | ⚖️ 사실 — 한계(N-170) |
| 10 | `LISS_HOTSELECTED` 가 보통으로 떨어진다 | `tmschema.pas` 에 `LISS_HOTSELECTED = 6` | ✅ 채택 |
| 11 | 그룹 상자의 disabled 상태가 사라졌다 | `GBS_DISABLED = 2` 확인 | ✅ 채택 |
| 12 | `ClipRect` 를 쓰지 않는다 | 원래 그랬다. `lcl`·`components/lazcontrols` 에서 nil 이 아닌 값을 넘기는 호출 없음(grep) | ⚖️ 사실 — 바꾸지 않음(N-175) |
| 13 | 폭 1 픽셀 사각형에서 화살표가 밖으로 나간다 | 코드 읽음(최소 반폭 1) | ✅ 채택 — 자리가 없으면 그리지 않음 |
| 14 | 3 픽셀 단추에서 기호의 선 길이가 0, 복원 기호의 크기가 음수, 13 → 14 픽셀에서 기호가 작아진다 | 코드로 계산해 확인 | ✅ 채택 — 크기 = 변 − 2(최대 9), 3 미만이면 그리지 않음 |
| 15 | 8 픽셀 이하의 스크롤바 손잡이는 보이지 않는다 | scss 의 slider 규칙(4 픽셀 투명 테두리) 확인 | ⚖️ 사실 — 한계(N-173) |
| 16 | `DrawText` 의 빠른 경로가 `DT_VCENTER`·`DT_BOTTOM` 을 무시한다 | 실측: gtk4 y 7..19, gtk2 7..19, qt5 15..27 | ⚖️ 사실이나 기존 동작이고 gtk2 와 같다 — 기록만(N-176) |
| 17 | 방향 대응·중복 case·라디오 그룹 짝의 참조는 맞다 | 빌드와 측정(네 방향 화살표)으로 확인 | ✅ 동의 |

### P12-h 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-25) — 7건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 새 스타일 위젯의 누수 | 1회차 1번과 같음 | ⚖️ 그대로(N-174) |
| 2 | 체크·라디오의 표시를 테두리 상자 전체에 그린다(GTK 는 내용 상자에) | `gtk-4.6.9/gtk/gtkbuiltinicon.c` 가 위젯의 폭·높이(내용 크기)로 그리는 것을 확인 | ✅ 채택 — 테두리와 안쪽 여백을 뺀 자리에 그림(`gtk4procs.pas:1552`) |
| 3 | 크기 계산이 여백의 반올림과 가로 측정에 기댄다 | 재현할 테마가 없음 | ⚠️ 미확인 — 그대로(N-177) |
| 4 | 세로 진행 막대 | 1회차 7번 | ⚖️ 그대로(N-173) |
| 5 | `SCRBS_HOVER` | 1회차 6번. 화살표의 hover 상태를 PRELIGHT 로 그리던 것이 이와 어긋나 있었다 | ⚖️ 둘 다 보통 상태로 맞춤(N-172) |
| 6 | disabled 제목 표시줄 | 1회차 8번 | ⚖️ 그대로(N-172) |
| 7 | 음수 좌표에서 가운데 맞춤이 1 픽셀 어긋난다(`div` 가 0 쪽으로 버림) | 코드 읽음(좌표의 합을 나눔) | ✅ 채택 — 사각형 원점에서 잰 차이를 나눔 |

### P12-h 구현 교차 검토 (codex 3회차 — 2회차 수정분, 2026-12-25) — 3건

| # | 지적 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 테마가 음수 안쪽 여백을 주면 표시가 상자 밖으로 나간다 | 재현하지 않음. 방어 비용이 한 줄 | ✅ 채택 — 0 미만은 0 으로 |
| 2 | `DFC_BUTTON` 누름 단추가 공유 단추 문맥에 상태를 남긴다(원래 그랬다) | 코드 읽음 | ✅ 채택 — `Gtk4RenderStyleNode` 로(`gtk4objects.pas:3013`). `DFC_MENU` 는 그대로(N-178) |
| 3 | 화살표·손잡이·기호 그리기가 DC 에 걸려 있던 cairo 경로를 지운다 | `gtk4objects.pas` 에 `cairo_new_path` 가 19곳이고 이 위젯셋에는 경로를 이어 가는 API(`BeginPath`)가 없다(grep) | ❌ 기각 — 다른 그리기와 같은 관례 |

### P12-i 구현 교차 검토 (codex 1회차, 2026-12-25) — 9건

내 오류 먼저: ① `OnShow` 를 넣으면서 처리기가 대화상자를 닫는 경우를 생각하지 않아 `Execute` 가 돌아오지 않게 만들었다(1번). ② 글꼴의 굵기만 맞추면 된다고 보았는데, 렌더러가 만드는 face(굵게·기울임)는 로드한 글꼴의 서술과 같은 행이 없어 아무것도 골라지지 않았다(2번). ③ 검토 기록(REVIEW)의 I-14 에 "gtk2 도 같음"이라고 적었던 것이 틀렸다 — gtk2 는 `FileName` 의 경로에서 연다(위 측정표).

| # | codex 주장 | 내 검증 방법 | 판정 |
|---|---|---|---|
| 1 | `OnShow` 처리기가 `Close` 하면 `Execute` 가 끝나지 않는다 | 하네스에 그 경우를 넣어 측정: 시간 초과로 종료(PROCEXIT 124). gtk2 는 `Execute` 거짓으로 돌아옴 | ✅ 채택 — 핸들이 없어졌으면 취소로 둔다. 재측정: gtk2 와 같음(`scratch/p12i/after_gtk4.txt`) |
| 2 | 합성된 굵게·기울임은 고른 행이 없는 채로 남는다 | 측정: `DejaVu Math TeX Gyre` 굵게+기울임에서 "선택"이 꺼진 채였고 결과가 돌아오지 않음. `pango_font_family_list_faces` 가 합성 face 도 돌려주는 것을 측정으로 확인 | ✅ 채택 — family 의 face 서술 가운데서 고른다 |
| 3 | `OnPopup` 을 직접 부르지 말고 `DoPopup` 을 거쳐야 자손의 재정의가 불린다 | `lazarus/lcl/include/popupmenu.inc` 의 `TPopupMenu.PopUp` 을 열어 `DoPopup(Self)` 를 부르는 것을 확인 | ✅ 채택 |
| 4 | 처리기 안에서 아이콘을 숨기면 서버가 해제된 뒤 libdbusmenu 가 그것을 쓴다 | 측정(`p12it` 의 "OnPopup hides the icon"): 수정 전에도 죽지는 않았다. 소스로는 신호를 내는 쪽이 서버를 쥐고 있다는 근거를 찾지 못했다 | ⚖️ 부분 채택 — 재현은 안 됐지만 처리 중에는 루트와 서버의 참조를 잡아 둔다 |
| 5 | 액션의 `OnUpdate` 가 항목을 해제하면 `InitiateActions` 가 깨진다 | `lazarus/lcl/include/menuitem.inc:521` — LCL 자신의 루프가 같은 모양(개수를 한 번 읽고 돈다) | ⏭️ 고치지 않음 — LCL 의 팝업 메뉴와 같은 조건(N-182) |
| 6 | 주소 비교는 같은 주소에 새로 만들어진 항목을 구별하지 못한다 | 코드로 확인(`gtk4wstrayicon.pas:265`). 재현은 시도하지 않았다 | ⚖️ 사실 — 한계로 기록(N-181) |
| 7 | `AboutToShow` 의 응답이 "갱신 불필요"라 호스트가 옛 배치를 보일 수 있다 | 측정: `gdbus` 로 부른 응답이 `(false,)`, 그 뒤 읽은 배치는 새 것 | ⚖️ 사실 — 호스트에 달린 일이라 한계로 기록(N-180) |
| 8 | `TSavePictureDialog` 는 새 경로를 타지 않는다 | `lazarus/lcl/extdlgs.pas:102` 를 열어 `TOpenPictureDialog` 의 자손임을 확인 | ⚖️ 사실 — 원래 그랬고 범위 밖(N-190) |
| 9 | `g_bus_get_sync` 의 참조를 놓지 않는다 | `gtk4wstrayicon.pas` 에서 `g_bus_get_sync` 뒤 unref 가 없음을 grep 으로 확인 | ⚖️ 사실 — 원래 그랬다(N-183) |

### P12-i 구현 교차 검토 (codex 2회차 — 1회차 수정분, 2026-12-25) — 7건

내 오류 먼저: 1회차에서 "`OnShow` 안에서 닫는 경우"만 막아, 열린 뒤에 닫는 경우(타이머)는 그대로 멈췄다(1번). 가장 가까운 face 를 고르지 않고 "같은 것이 없으면 그대로"로 두어 기울임 face 가 없는 family 에서 굵기까지 잃었다(5번).

| # | codex 주장 | 내 검증 방법 | 판정 |
|---|---|---|---|
| 1 | 열린 뒤 프로그램이 닫으면(`Close`) 여전히 돌아오지 않는다 | 타이머로 닫는 경우를 넣어 측정: 시간 초과(PROCEXIT 124). **수정 전 소스에서도 같다**(`scratch/p12i/before_gtk4.txt` 의 마지막 줄) | ✅ 채택 — 대기 루프 뒤에도 같은 처리. 재측정: gtk2 와 같음 |
| 2 | `OnShow` 가 예외를 내면 대화상자가 떠 있는 채 남는다 | 코드로 확인(대기 루프에 들어가지 않고 빠져나감) | ✅ 채택 — 3회차에서 핸들 정리로 바꿈 |
| 3 | 참조 해제를 처리기보다 먼저 예약하면, 처리기가 메시지를 돌릴 때 먼저 풀린다 | 코드로 확인(`g_idle_add` 가 처리기 앞에 있었다). 재현은 하지 않았다 | ✅ 채택 — 처리기 뒤 `finally` 에서 예약 |
| 4 | 재요청이 크기까지 다시 넣어 사용자가 바꾼 크기를 되돌린다 | `gtk-4.6.9/gtk/gtkfontchooserwidget.c` 의 서술 병합이 있는 필드만 옮기는 것을 읽어 확인. 재현은 하지 않았다 | ✅ 채택 — 재요청용 서술에서 크기를 뺀다 |
| 5 | 같은 face 가 없을 때 굵기를 잃는다 | 측정: `Cantarell` 굵게+기울임 → 굵지 않음으로 돌아옴. qt5·gtk2 는 굵게+기울임 | ✅ 채택 — 굵기·기울임이 가장 가까운 face. 재측정: 굵게+기울임 |
| 6 | 주소 재사용(1회차 6번과 같은 내용) | — | ⏭️ 이미 기록(N-181) |
| 7 | 재요청 사이에 사용자가 검색어로 행을 가리면 다시 골라질 수 있다 | 코드로 확인(고른 행이 없을 때만 재요청). 재현은 하지 않았다 | ⚖️ 사실 — 한계로 기록(N-185) |

### P12-i 구현 교차 검토 (codex 3회차 — 2회차 수정분, 2026-12-25) — 3건

내 오류 먼저: 글꼴을 "Pango 가 로드한 글꼴의 family"로 바꿔 넣어, `Sans`·`Monospace` 같은 일반 이름이 확인만 해도 구체적인 글꼴 이름으로 바뀌게 만들었다(3번).

| # | codex 주장 | 내 검증 방법 | 판정 |
|---|---|---|---|
| 1 | `OnShow` 의 예외 뒤 핸들이 남아, 다음 `Execute` 가 덮어써 샌다 | `lazarus/lcl/include/commondialog.inc:42` 의 `DoExecute` 가 예외를 내면 다음 줄의 `Close` 를 건너뛴다. 하네스에 경우를 넣어 측정: 수정 뒤 "handle left=False", 다음 `Execute` 정상(gtk2 는 이 경우 접근 위반으로 끝남) | ✅ 채택 — 숨기는 대신 핸들을 없앤다 |
| 2 | `OnPopup` 의 예외가 라이브러리의 호출 스택을 지나간다 | 코드로 확인(`try…finally` 뿐이었다). 재현은 하지 않았다 | ✅ 채택 — `Application.HandleException` 으로 받는다(`gtk4wstrayicon.pas:318`). 다른 트레이 콜백은 원래대로(N-182) |
| 3 | `Sans` 가 `DejaVu Sans` 로 바뀐다 | 수정 전 동작은 코드로만 확인(로드한 글꼴의 family 를 썼다). 수정 뒤 측정: `Sans` → Sans, `Monospace` 굵게 → Monospace 굵게(gtk2 와 같음; qt5 는 구체적 이름을 돌려준다) | ✅ 채택 — 먼저 준 이름의 family 에서 찾고, 없을 때만 로드한 글꼴의 family |

codex 가 "맞다"고 한 것(소유권·산술·참조 순서) 가운데 내가 따로 확인한 것은 face 배열과 서술의 해제(코드: `gtk4widgets.pas:19216` 의 함수 본문)뿐이다. 나머지는 근거로 쓰지 않는다.

### P12-j 구현 교차 검토 (codex 1~3회차, 2026-12-25) — 9건 / 11건 / 3건

내 오류 먼저: ① 바인딩의 `get_scale_factor` 가 실제 배율을 준다고 믿고 썼는데 1 을 돌려주는 빈 구현이었다(배율 2 측정에서 드러남). ② 메뉴 구성을 앞당기는 조건을 `Visible` 로 써서(보이기 전에도 참) 한 번도 타지 않았다 — `get_mapped` 로 고쳤다. ③ 그 호출을 `ShowHide` 맨 위로 옮겼다가 창 관리자 아래 첫 표시가 2번 중 2번 틀려 되돌렸다. ④ 최대화 중의 메뉴 변경을 장부 값만 고치는 것으로 처리하려다 복원 뒤 LCL 의 클라이언트 높이가 틀렸다(440, 실제 464) — idle 에서 맞추도록 바꿨다. ⑤ DPI 를 범위로 잘랐다가 뺐다. ⑥ 프레임 범위를 변마다 나눠 반올림 오차를 만들었다.

회차별 원문 대조는 그때 했고, 이 표에는 채택·기각의 결과와 그 근거가 된 측정만 남긴다(회차별로 다시 나누지 않았다).

| # | codex 주장 | 내 검증 방법 | 판정 |
|---|---|---|---|
| 1 | X11 좌표와 GTK 좌표의 배율이 섞인다(`GetWindowRect`·`GetCursorPos`·`SetCursorPos`·프레임) | `GDK_SCALE=2` 로 측정: 폼 `Left=200` 이 X 200 에, `SetCursorPos(123,77)` 뒤 읽은 값 (86,64) | ✅ 채택 — 재측정 X 400, (123,77) (`scratch/p12j/r2_scale2_gtk4.txt`) |
| 2 | 자식의 사각형이 여백 상자다(테두리 상자여야 한다) | `gtk-4.6.9/gtk/gtkwidget.c` 의 `gtk_widget_get_allocation` 설명과 `p12jc` 의 원점 차이 | ✅ 채택 — `compute_bounds` 로 바꿈 |
| 3 | 메뉴가 바뀌면 높이 제약(최소·최대)이 옛 바 높이로 남는다 | 하네스에 높이 최소=최대 200 인 폼을 넣어 측정: 메뉴를 붙여도 창 200 | ✅ 채택 — 재측정 224, 떼면 200 |
| 4 | 밀린 바 비우기·최대화 중 변경·주 모니터 번호·`ConstraintsChange` 뒤의 장부 값 | 최대화 경우는 측정(복원되지 않음 → 고친 뒤 복원됨), 나머지는 코드 확인 | ✅ 채택(주 모니터 번호는 재지 못함: N-198) |
| 5 | 글꼴 크기의 반올림과 소수 DPI | `Xft.dpi: 144` 측정: 10pt 높이 -20(참조와 같음) | ✅ 채택 — DPI 를 실수로 들고 한 번만 반올림 |
| 6 | 크기 동기화 안에서 폼의 처리기가 창을 없앨 수 있다(재진입) | 코드 확인 + "메뉴 항목의 처리기에서 메뉴를 뗌" 경우를 넣어 측정(문제 없음) | ✅ 채택 — 동기화를 마지막 문장으로, 핸들 재확인, 복원 뒤는 idle |
| 7 | 포인터를 잡고 있는 동안(메뉴·끌기 150ms 초과) 비활성으로 판정된다 | 측정: 메인 메뉴를 0.9초 열어 둠 → deactivate 0(창 관리자 유무 모두) | ❌ 기각 |
| 8 | CSS 변환 배율, 숨은 자식의 대체 경로, 포커스 타이머의 비활성, 네이티브 대화상자, 실행 중 DPI 변경, Wayland | 원래 그랬거나 쓰지 않는 경로임을 코드로 확인; 잴 수 없는 것은 한계로 | ⚖️ 사실이지만 범위 밖 — N-199~N-201 |

### P12-j 구현 교차 검토 (codex 4회차 — `GetWindowSize` 수정분, 2026-12-25) — 7건

내 오류 먼저: ① 3회차 뒤 창 관리자 아래에서 메뉴 폼의 첫 높이가 464 로 나온 것을 한 번 보고 "일회성"으로 적어 두었다 — 최종 재측정에서 2번 중 1번, 추적을 넣고 4번 중 2번 재현되는 경합이었다. ② 원인을 상태 알림 경로(`Gtk4WindowStateNotifyCB`)로 짐작해 고쳤는데 그 경로는 한 번도 타지 않았고(추적 0회) 증상도 그대로였다 — 되돌렸다. 실제 원인은 `WMMove` 가 읽는 `GetWindowSize` 였다(추적: 크기 알림에 464 가 없는데 LCL 높이가 464). ③ IDE 가 창 관리자 아래에서 뜨지 않는 것을 내 변경의 회귀로 의심했으나 IDE 를 띄우기 전부터 개요 화면이 남아 있었다(기계 부하).

| # | codex 주장 | 내 검증 방법 | 판정 |
|---|---|---|---|
| 1 | `GetWindowSize` 를 쓰는 곳은 `wincontrol.inc` 의 4곳이고 넷 다 새 값이 맞다 | `grep` 으로 4곳(`lazarus/lcl/include/wincontrol.inc:3856`, `lazarus/lcl/include/wincontrol.inc:4096`, `lazarus/lcl/include/wincontrol.inc:6984`, `lazarus/lcl/include/wincontrol.inc:8524`)과 전달 함수(`lazarus/lcl/include/winapi.inc:579`)를 확인하고 각각 열어 봄. 8524 는 디버그 정의 안이다 | ✅ 사실. 측정: 수정 뒤 창 관리자 아래 6번 모두 440 |
| 2 | 최소 크기 요청이 기본 크기보다 크면 `getClientRect` 와 값이 다르다 | `gtk4winapi.inc:4339` 의 본문에 최소 보정이 없고 `gtk4widgets.pas:18522` 쪽에는 있음을 확인. 재지 않았다 | ⚖️ 사실, 원래 그랬다 — N-195 |
| 3 | 부모가 있는 폼은 `GtkWindow` 가 아니어서 초기화되지 않은 값을 읽는다 | `gtk-4.6.9/gtk/gtkwindow.c:3698` 의 `g_return_if_fail` 과 `W, H` 가 초기화되지 않는 것을 확인. 재지 않았다 | ⚖️ 사실, 원래 그랬다 — N-195 |
| 4 | qt5 는 메인 창에 클라이언트 크기를 준다 | `lazarus/lcl/interfaces/qt5/qtwinapi.inc:4438` 을 열어 확인 | ✅ 사실(수정의 근거) |
| 5 | gtk2 는 메뉴를 포함한 할당 크기를 준다 | `lazarus/lcl/interfaces/gtk2/gtk2winapi.inc:6351` 을 열어 확인. gtk2 가 그래도 문제없는 이유(폼 높이의 규약이 다르다는 설명)는 확인하지 않았다 | ⚖️ 앞부분만 사실로 확인 |
| 6 | `Gtk4WindowStateNotifyCB` 가 메뉴를 포함한 높이를 보낸다 | `gtk4widgets.pas:17116` 를 열어 확인. 하네스에서는 타지 않는다(추적 0회) | ⚖️ 사실, 재지 못함 — N-194 |
| 7 | 최대화·전체 화면에서는 기본 크기가 화면의 크기와 다르다 | 측정: 최대화한 폼의 클라이언트가 400×300 그대로 | ⚖️ 사실, 원래 그랬다 — N-193 |

### P12-k 구현 교차 검토 (codex 1~5회차, 2026-12-25) — 7건 / 6건 / 4건+부수 / 페이지 한정 / 클라이언트 크기 한정

1~3회차의 단추·체크 상자 항목은 단추 마우스 전달(C-DD-08)에 대한 것이고 — 검토 때는 소스에서 뺀 선택 패치였고 2026-12-25 사용자 결정으로 소스에 넣었다 — 그 줄 번호는 `scratch/p12k_full/` 의 파일(지금 소스와 같다)이다. 3회차의 페이지 항목과 4·5회차가 소스에 넣은 것에 대한 검토다.

내 오류 먼저: ⓪ **계획에서 벗어났다** — 단추 종류의 마우스 누름 전달은 계획서가 "사용자 결정 대기, 착수하지 않는다"고 한 C-DD-08 인데 새 발견으로 착각해 구현했다. 문서 정리 중에 알아채 소스에서 빼고 선택 패치로 남겼으며, 뺀 소스로 관문을 전부 다시 돌렸다. ① 단추에 마우스 메시지를 보내기 시작한 첫 판은 `TButton` 이 **두 번 클릭**됐고(`csClickEvents` + GTK 의 `clicked`) `Click` 이 `OnMouseDown` 보다 먼저 왔다 — 측정에서 바로 드러나 고쳤다. ② 큐를 비우는 함수에 재진입 방지를 넣었는데, 그 탓에 마우스 처리기가 연 모달 폼 안에서는 다시 `Click` 이 먼저 왔다(1회차 지적, 측정으로 확인). ③ 2회차 뒤의 판은 라디오 묶음에서 **밀려나는 짝의 `toggled`** 에서도 큐를 비워, 눌린 단추가 아직 꺼져 있는 중간 상태에서 마우스 처리기를 돌렸다(2회차 지적). ④ N-167 의 첫 수정(크기 요청만 뺌)은 페이지 밖으로 나가는 자식이 있으면 여전히 밀렸다(3회차 지적, 측정 75..398 / 25..298). ⑤ 그 첫 수정은 줄이지 않은 탭 컨트롤에서 **오른쪽·아래 잘림을 1픽셀에서 2픽셀로 키웠다**. 관문(msgmatrix·mousematrix·검증 예제)은 전부 통과했고, IDE 화면을 P12-j 때와 픽셀로 비교하다가 찾았다 — 원인은 클라이언트 크기가 테두리를 빼지 않은 것이었다. ⑥ `p8-g` 의 "more resizes" 줄은 크기를 바꾼 뒤 화면을 다시 뜨지 않아 옛 화면을 세고 있었다(하네스 오류; 고친 뒤 실제 결함을 찾았다). ⑦ 관문이 도는 중에 소스를 고치려고 내가 띄운 관문 스크립트를 네 번 중단했다.

| 회차·# | codex 주장 | 내 검증 방법 | 판정 |
|---|---|---|---|
| 1-1, 2-2, 3-1 | `Application.OnUserInput` 처리기가 단추를 해제하면 해제된 래퍼를 쓴다 | `gtk4widgets.pas:4965` 의 통지가 `DeliverMessage` 앞에 있음을 확인. 재지 않았다 | ⚖️ 사실, 원래 있던 구조 — N-212 |
| 1-2 | 마우스 처리기가 연 모달 폼 안에서는 `Click` 이 먼저 온다 | 측정: `OPEN CLICK D U …` | ✅ 채택 — 재진입 방지를 뺌. 후 `OPEN D U CLICK D U CLICK CLOSED` (참조와 같음) |
| 1-3 | `OnMouseUp` 이 새 `Checked` 를 읽는다 | 측정: gtk4 `U{1}`, 참조 `U{0}` | ✅ 채택 — 옛 값으로 답하기와 밀린 토글의 재적용 |
| 1-4 | `OnMouseUp` 에서 `Close` 한 뒤의 `Click` 이 `ModalResult` 를 쓴다 | 코드로만 봄(참조 위젯셋도 뗌 뒤에 클릭한다) | ⚖️ 참조와 같은 구조 — 고치지 않음 |
| 1-5 | 우클릭·가운데 클릭이 포커스를 옮기는 것은 회귀다 | 측정: qt5·gtk2 도 옮긴다(`focused=True`) | ❌ 기각 |
| 1-6 | 처리기가 `ActiveControl` 을 지우면 폼에 컨텍스트 메뉴가 두 번 간다 | 재지 않았다 | ⚠️ 미확인 |
| 1-7 | 큐의 누름이 버려지면 두 번 누름 판정의 이력이 남는다 | 재지 않았다 | ⚠️ 미확인 |
| 2-1 | 처리기가 컨트롤을 없앤 뒤 `EndUpdate` 를 부른다 | `Gtk4Toggled`(`scratch/p12k_full/gtk4widgets.pas:16669`)의 해당 줄을 확인 | ✅ 채택 — 살아 있을 때만 |
| 2-3 | 라디오 짝의 `toggled` 에서 큐를 비우면 중간 상태가 보인다 | `gtk-4.6.9/gtk/gtkcheckbutton.c:811` 의 함수에서 짝을 먼저 끄는 순서를 확인 | ✅ 채택 — 자기 누름·뗌이 큐에 있을 때만 비운다(`scratch/p12k_full/gtk4widgets.pas:1791`) |
| 2-4, 3-4 | 표시 자리가 하나라 겹친 토글에서 가려진다 | 변수가 하나임을 확인(`scratch/p12k_full/gtk4widgets.pas:1382`). 재지 않았다 | ⚖️ 사실 — N-212 |
| 2-5 | 없어진 래퍼의 표시가 남는다 | 소멸자에 지우는 줄이 없었음을 확인 | ✅ 채택 — `scratch/p12k_full/gtk4widgets.pas:5690` |
| 2-6 | GTK 의 제스처가 뗌을 처리하는 도중에 메시지 루프가 돈다 | `Click` 은 전부터 그 자리에서 돌았다 | ⚖️ 원래 있던 종류 |
| 3-2 | 라디오의 `Checked` 를 쓰는 중 짝이 그 라디오를 없애면 `finally` 가 핸들을 다시 읽는다 | `scratch/p12k_full/gtk4wsstdctrls.pp:1866` 아래의 `try/finally` 를 확인. 재지 않았다 | ⚖️ 사실 — N-212 |
| 3-3 | B 의 처리기가 짝 A 를 켜면 B 의 밀린 토글이 빠진다 | 표시를 지우는 조건이 자기 핸들뿐임을 확인(`scratch/p12k_full/gtk4wsstdctrls.pp:1866`). 재지 않았다 | ⚖️ 사실 — N-212 |
| 3-부수 | 큐 판정은 단추 번호를 가리지 않아 무관한 우클릭이 남아 있어도 비운다 | 내가 쓴 함수가 그렇다(`scratch/p12k_full/gtk4widgets.pas:1791`). 결과는 순서뿐 | ⚖️ 사실, 해가 없음 |
| 3-페이지 | 자식의 최소 크기가 페이지를 여전히 민다 | 측정: 100 에서 시작하는 350 폭 패널, 탭 컨트롤 400 → 75..398(참조 102..397) | ✅ 채택 — 페이지의 GtkFixed 가 최소 0 을 알린다. 후 101..398 |
| 3-페이지 | 페이지의 `Constraints.MinWidth` 가 요청을 다시 만든다 | `gtk4wscontrols.pp:330`, `gtk4wscontrols.pp:376` 의 요청 줄만 확인. 재지 않았다 | ⚠️ 미확인 — N-213 |
| 4 | 최소 0 이 탭 컨트롤의 최소·자연 크기, 자동 크기, 탭 띠, 페이지 그리기에 미치는 영향 — 의존하는 곳을 찾지 못했다 | 회신이 든 줄들을 하나씩 열지는 않았다. 대신 측정: 검증 예제 40개 로그 차이 없음, `p8-g` 의 탭·페이지 줄, IDE 화면 | ⚠️ 읽기로는 미확인, 측정으로 회귀 없음 |
| 5-1 | `ClientRectFor` 를 부르는 곳은 둘이고 테두리를 두 번 빼는 곳은 없다 | `grep`: `gtk4widgets.pas` 의 `getClientRect` 와 `gtk4wscomctrls.pp:1815` 둘뿐 | ✅ 사실 |
| 5-2, 5-5 | 클라이언트 원점 계산은 위쪽 탭의 높이만 더한다 | `gtk4widgets.pas:9535` 를 열어 확인. 이번에 바꾸지 않았다 | ⚖️ 사실, 원래 그랬다 — N-214 |
| 5-3 | 보이기 전과 뒤의 테두리 값이 달라 옛 값이 남을 수 있다 | 재지 않았다. 하네스에서는 처음부터 498×111 | ⚠️ 미확인 — N-213 |
| 5-4 | 탭을 숨긴 탭 컨트롤에도 테두리가 있다 | `gtk-4.6.9/gtk/gtknotebook.c:1553` 의 `frame` 클래스. 측정: 탭 숨김 498×148, 왼쪽·오른쪽 탭 444×148 로 보이는 영역과 같다 | ✅ 사실(측정으로 확인) |
| 5-6 | 테마가 스택에 여백을 주거나 소수 여백을 쓰면 어긋난다 | 재지 않았다 | ⚠️ 미확인 — N-213 |

### G2(일부) 구현 교차 검토 (codex 1~2회차, 2026-12-25~26) — 6건

내 오류 먼저: ① 첫 판(입력기 컨텍스트만 뗌)은 **글자 키가 부모로 올라가 부모의 입력기가 그 글자를 부모 컨트롤에 넣었다** — 패널이나 폼에 `OnUTF8KeyPress` 가 한 번 더 왔다. 관문(msgmatrix·mousematrix·검증 예제·IDE)은 전부 통과했고 1회차 지적을 측정하다가 드러났다(지적은 `KeyPreview` 폼이었고, 재 보니 `KeyPreview` 가 꺼진 폼과 패널에서도 왔다). ② 둘째 판은 Space 를 통째로 예외로 두어 Shift+Space 가 같은 식으로 샜다(2회차 지적, 측정으로 확인). ③ 관문 스크립트의 기준 경로를 `sed` 로 바꾸다 두 번 잘못 치환해 차이 값이 무효였다 — 기준 로그와 직접 다시 비교했다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1-1 | 단추에 포커스가 있을 때 글자 키가 Alt 없이 다른 컨트롤의 단축 문자를 실행한다 | `g2` 측정: `s` → `CLICK:gsave`. qt5·gtk2 도 같다(같은 측정) | ⚖️ 사실, 회귀가 아니라 참조와 같아진 것 — N-219 |
| 1-2 | `KeyPreview` 폼이 `OnUTF8KeyPress` 를 두 번 받는다 | `g2` 측정(첫 판): `U8:gform` 두 번, 패널 안에서는 `U8:gpanel` 추가. 참조에는 없다 | ✅ 채택 — `Gtk4KeyPressedCB` 끝에서 소비(`gtk4widgets.pas:2581`), 다시 재서 없어짐 |
| 1-3 | 단추 위의 조합 입력이 없어진다 | 컨텍스트를 붙이지 않으니 구조상 그렇다. xdotool 측정으로는 참조와 차이가 드러나지 않았다 | ⚖️ 사실 — N-217 |
| 2-1 | 죽은 키·`Multi_key` 가 부모로 올라가 부모의 입력기가 조합을 시작하고, 이어지는 글자는 단추에서 끝나 조합이 떠 있게 된다 | `gdk_keyval_to_unicode` 가 0 이라 둘째 판의 조건을 빠져나감을 코드로 확인. 부모 입력기의 내부 상태는 재지 못했다(이벤트로는 차이 없음) | ⚠️ 미확인이지만 채택 — 죽은 키와 `Multi_key` 도 단추에서 끝낸다. Ctrl+Shift+U 는 N-220 |
| 2-2 | 부모에 단 GTK 단축키(맨 글자, Super+글자)가 누름을 잃는다 | `gtk-4.6.9/gtk/gtkimcontextsimple.c:906` — 입력기는 Ctrl·Alt 만 뺀다. 수정 전에도 단추의 입력기가 같은 키를 가져갔으므로 위로 가지 않았다. 위젯셋은 그런 단축키를 달지 않는다 | ❌ 기각 — 수정 전과 같다 |
| 2-3 | Shift+Space 는 GTK 바인딩에 맞지 않아 부모로 가서 넣어진다 | `g2` 연속 키 측정: `U8:gpanel=[ ]`, `U8:gform=[ ]` | ✅ 채택 — Shift 가 있으면 소비, 다시 재서 없어짐 |

그 밖에 codex 가 "문제 없음"으로 본 것 중 내가 직접 확인한 것: 뗌은 `key-released` 를 먼저 내고 나서 `pressed_keys` 를 본다(`gtk-4.6.9/gtk/gtkeventcontrollerkey.c:129`) — keymatrix 에 `KEYUP` 줄이 그대로 있다. 살아 있는지의 검사 대신 값을 미리 읽으라는 제안은 받아들였다(`gtk4widgets.pas:2569`). 수명·설계 모드·기본 단추 경로에 대한 나머지 서술은 따로 재지 않았다.

### 결정 대기 항목 구현 교차 검토 (codex 1~3회차, 2026-12-26) — 8건 / 13건 / 5건

내 오류 먼저: ① `OnKeyDown` 이 지운 Tab 이 편집란에서는 포커스를 옮기고 메모에는 탭 문자로 들어갔다 — G3 로 Tab 이 `CN_KEYDOWN` 을 타게 되면서 생긴 것으로, 1회차 지적을 재서 확인했다. ② 메모에서 고른 글자를 덮어 치면 `OnChange` 가 두 번 왔다(1회차 지적, 측정으로 확인). ③ `TCustomControl` 의 CAPTURE 전달을 `TScrollBox` 가 물려받아, **스크롤 상자 안 그리드에 친 글자의 `OnKeyDown` 이 스크롤 상자에 먼저 갔다**(2회차 지적, 측정으로 확인 — `scratch/dp/syn/n_s4_sbgrid.log`). 관문은 셋 다 통과한 상태였다. ④ G6 의 주석에 재지 않은 것("단축 문자 탐색으로 넘어갔다")을 "측정"이라 적었다 — 잰 것만 남겼다. ⑥ **2회차의 2-12 를 "정책이 ALWAYS/NEVER 면 정책으로 답한다"로 받아들였는데, 3회차 지적(3-5)을 재 보니 막대를 끈 직후의 `ClientSizeWithoutBar`/`WithBar` 가 막대 폭만큼 작았고(185/170, 맞는 값 200/185) 자동 스크롤의 가로 범위가 그 사이 95 로 계산됐다(맞는 값 110)** — 끈 쪽은 실제 표시 상태로 되돌렸다. ⑤ 변경 전 빌드의 한글 비교 첫 실행은 입력기가 켜지기 전에 자판이 나가 무효였다(상태 값이 비어 있었다) — 준비를 기다리게 고치고 다시 쟀다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1-1 | 메모의 `OnChange` 처리기가 메모를 해제하면 `RealSetText` 가 해제된 객체에 쓴다 | `lcl/include/custommemo.inc:163`–`165` 를 열어 확인. LCL 공통 코드이고 qt5 도 같은 순서로 통지한다 | ⚖️ 사실, 위젯셋 밖 — N-228. `setText` 의 풀기는 마지막 문장으로 옮겼다 |
| 1-2 | 메모의 기존 삽입 처리기들이 `changed` 뒤에 `Self` 필드를 쓴다 | `gtk4widgets.pas:11619` 앞의 `Gtk4MemoFlushDeferred`·`Gtk4MemoInsertDeferCB` 의 `finally` 를 읽어 확인. 해제는 위 1-1 과 같은 전제 | ⚖️ 사실, 같은 전제 — N-228 |
| 1-3 | 닫힌 드롭다운이 처리 안 된 Return 을 삼켜 팝업이 열리지 않는다 | keymatrix 기준선: qt5·gtk2 도 Return 은 `KD13 KP#13` 뒤 기본 단추이고 팝업을 열지 않는다(`scratch/dp/km_base_seq.json`) | ❌ 기각 — 의도한 동작이고 참조와 같다 |
| 1-4 | `OnKeyDown` 이 Tab 을 지워도 메모·편집란에서 GTK 가 처리한다 | keymatrix `eat=9`: gtk4 메모 글자 수 5(탭이 들어감), 편집란은 포커스가 취소 단추로; qt5·gtk2 는 변화 없음 | ✅ 채택 — `gtk4widgets.pas:5045`, 다시 재서 qt5 와 같음 |
| 1-5 | 고른 글자를 덮어 치면 `OnChange` 가 두 번 | 측정: gtk4 2, qt5 1, gtk2 2 | ✅ 채택 — 사용자 동작·`undo`·`redo` 동안 잠금(`gtk4widgets.pas:11697`). 한 글자 선택과 붙여넣기는 1 이 됐다. 여러 글자 선택은 2-7 |
| 1-6 | 포커스가 바뀌면 CAPTURE 의 눌림 거울이 남는다 | `gtk-4.6.9/gtk/gtkeventcontrollerkey.c:132`–`133` 과 crossing 처리(같은 파일 143행부터)를 읽음: GTK 의 표도 포커스 이동에 지워지지 않는다. 거울은 GTK 의 표와 같아야 뗌이 한 번 전달된다 | ❌ 기각 — 거울을 지우면 GTK 가 끝낸 뗌의 `KeyUp` 이 사라진다. 남는 영향은 N-231 |
| 1-7 | ListView 의 아이콘 보기에서 화살표가 막히고 Space 는 항목이 먼저 가져간다 | 재지 않았다. `vsReport` 는 측정상 참조와 같다. 화살표는 수정 전에도 같은 분기였다 | ⚠️ 미확인 — N-233 |
| 1-8 | `OnKeyDown` 이 Down 을 다른 키로 바꿔도 콤보가 항목을 옮긴다 | `gtk4widgets.pas:2778`: 원래 이벤트의 키로 판단함을 코드로 확인. 0 으로 지우면 옮기지 않는다 | ⚖️ 사실, 드문 경우 — 그대로 둠 |
| 2-1 | 스크롤 상자·프레임이 자식의 글자 키를 가로채고 `KeyPreview` 가 두 번 온다 | `scratch/dp/syn/nesttest.lpr` 로 측정: 변경 후 `KEYDOWN scrollbox key=65` 가 그리드보다 먼저 | ✅ 채택 — `gtk4widgets.pas:2857`, 다시 재서 없어짐. 탭 컨트롤은 측정상 해당 없었다(탭 안 그리드는 처음부터 한 번) |
| 2-2 | 이벤트 하나만 기억해서는 늦게 되돌아온 키를 가리지 못한다 | 따로 띄운 fcitx5 에 1 ms 간격 14타(한글·영문): `KeyDown` 14 | ⚠️ 재현 못 함 — N-230 |
| 2-3 | LCL 이 쓴 누름의 `KeyUp` 은 뗌이 같은 컨트롤러에 같은 키 값으로 올 때만 한 번 | 구조상 그렇다(1-6 과 같은 근거). Shift 를 먼저 떼는 경우는 재지 않았다 | ⚖️ 사실 — N-231 |
| 2-4 | 문자만 보내는 경로의 `KeyData` 에 반복 표시가 없고, 커밋은 `KeyData = 1` | `gtk4widgets.pas:2487` 아래에서 확인. 수정 전의 커밋 경로에는 `KeyPress` 자체가 없었다 | ⚖️ 사실, 영향 작음 — 그대로 둠 |
| 2-5 | `Gtk4IMCommitCB`: 조합 메시지 처리기가 컨트롤을 해제하면 그 뒤 `LCLObject` 를 읽는다 | `gtk4widgets.pas:2459`: 전달 뒤 검사가 없음을 확인(수정 전부터) | ✅ 채택 — 전달 뒤 살아 있는지 검사 |
| 2-6 | 한 글자 `x` 를 고르고 `x` 를 치면 글이 같아도 `OnChange` 가 온다 | 재지 않았다. 구조상 그렇다 | ⏭️ 그대로 둠 |
| 2-7 | 여러 글자를 고르고 치면 GTK 가 동작을 둘로 끊어 두 번 온다 | `gtk-4.6.9/gtk/gtktextview.c:8508`–`8511` 을 열어 확인, 측정: gtk4 2, qt5 1, gtk2 2 | ⚖️ 사실 — N-227(gtk2 와 같다) |
| 2-8 | 잠금이 버퍼에도 동작에도 묶여 있지 않다(동작 중 연결, 버퍼 교체, `undo` 방출 중단) | `set_buffer` 는 위젯셋에서 생성 때 한 번뿐(grep 1건). 나머지는 네이티브 코드가 끼어드는 경우 | ❌ 기각 — 위젯셋 안에는 그런 경로가 없다 |
| 2-9 | `setText` 에서 예외가 나면 잠금이 남고, 커서 되돌리기는 nil 반복자를 넘긴다 | `gtk4widgets.pas:11843`: 둘 다 코드로 확인(nil 은 수정 전부터) | ✅ 채택 — 풀기를 `finally` 로, 반복자는 지역 변수로 |
| 2-10 | 풀기를 마지막 문장으로 해도 `OnChange` 안의 해제는 안전하지 않다 | 1-1 과 같다 | ⚖️ N-228 |
| 2-11 | (문제 없음) 처리된 Tab 의 TRUE | `gtk4widgets.pas:5045`, 측정 1-4 | ✅ 사실 |
| 2-12 | 새로 켠 막대가 다음 배치 전까지 거짓으로 답해 `ScrollInView` 가 건너뛴다 | `gtk4winapi.inc` 의 `ShowScrollBar` 를 열어 확인: LCL 은 정책을 ALWAYS/NEVER 로 바로 바꾼다. `child-visible` 만 보면 그 사이 옛 값이다 | ⚖️ 켠 쪽만 채택(정책 ALWAYS 면 참 — `gtk4winapi.inc:3703`); 끈 쪽(NEVER 면 거짓)은 3-5 로 되돌렸다 |
| 2-13 | 클라이언트 사각형 캐시가 늦으면 Page 계산이 어긋난다 | 2회차 때는 재지 못했고, 3-5 에서 쟀다: 배치 전의 사이에만 어긋나고 배치 뒤에는 맞다 | ⚖️ 사실 — 3-5, N-232 |
| 3-1 | 스크롤 상자가 누름을 쓴 뒤 포커스가 안의 그리드로 옮겨 가면, 뗌의 `OnKeyUp` 은 스크롤 상자에 오고 그리드에는 오지 않는다 | `gtk4widgets.pas:2930` 를 읽음: 뗌은 거울에 있으면 소유 검사 없이 보낸다(누름을 받은 컨트롤이 뗌도 받는다). GTK 가 그 뗌을 거기서 끝내는 것은 1-6 과 같은 근거 | ⚖️ 사실 — 누름을 쓴 컨트롤이 뗌을 받는 쪽을 택했다. N-231 |
| 3-2 | 앞선 CAPTURE 처리기가 누름 도중 포커스를 그리드에서 스크롤 상자로 옮기면 소유 검사가 새 포커스를 읽는다 | `gtk4widgets.pas:2857`: 검사는 그 시점의 창 포커스를 읽는다(사실). 위젯셋의 CAPTURE 처리기는 소유 검사에 걸려 LCL 코드를 부르지 않고, 디자인 모드 처리기는 런타임에 없다 — 포커스를 옮길 처리기를 찾지 못했다 | ⚠️ 재현 경로 없음 — N-230 에 덧붙임 |
| 3-3 | `CN_CHAR` 처리기가 창을 다시 만들고 새 래퍼가 옛 주소를 다시 쓰면 살아 있는지 검사를 통과한다 | `gtk4widgets.pas:2487` 아래의 검사는 주소로 한다(사실). 위젯셋의 모든 콜백이 쓰는 같은 검사다 | ⚖️ 사실, 이 변경만의 문제가 아님 — 그대로 둠 |
| 3-4 | `OnChange` 가 메모를 해제하면 `RealSetText` 가 해제된 객체에 쓴다 | 1-1 과 같다(`lcl/include/custommemo.inc:165`) | ⚖️ N-228 |
| 3-5 | 숨은 세로 막대를 켠 직후 막대는 보인다고 답하는데 클라이언트 폭은 옛 값이다 | `scratch/dp/sbt/sbtest.lpr` 로 측정(`scratch/dp/sbt/out_pol.txt`): 켠 직후 `with=200`(맞는 값 185), **끈 직후 `without=185 with=170`(맞는 값 200/185), 자동 스크롤 `hrange=95`(맞는 값 110)**. 배치 뒤에는 전부 맞다. 수정 전(언제나 참)은 켠 직후만 같은 값으로 틀렸다 | ✅ 채택 — 끈 쪽은 실제 표시 상태로(위 ⑥). 다시 재서 끈 직후 200/185, `hrange=110`(`scratch/dp/sbt/out_hyb.txt`); 켠 직후의 `ScrollInView` 는 움직인다(`pos=200`, qt5 202). 켠 쪽의 어긋남은 N-232 |

### N-229 구현 교차 검토 (codex 1~2회차, 2026-12-26) — 5건 / 3건

내 오류 먼저: **첫 구현은 부모가 GTK 에 돌려주던 답을 빠뜨렸다.** 패널 안 편집란·스핀에서 Ctrl+Up/Down 이 옆 컨트롤로 포커스를 옮기게 됐다(1회차 지적, 15개 컨트롤 측정으로 확인 — 수정 전에는 패널이 화살표에 TRUE 로 답해 막고 있었다). 첫 측정 묶음(25개 키)에 Ctrl+화살표가 없어 내 측정으로는 잡지 못했다. 화살표의 답을 되살리고 다시 재서 수정 전과 같음을 확인했다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1-1 | 입력기가 같은 이벤트를 다시 넣었을 때 포커스가 다른 컨트롤로 옮겨 가 있으면 그 컨트롤이 키를 못 받는다 | `gtk4widgets.pas:2567`: 첫 구현은 이벤트와 컨트롤만 비교했다(사실). 재현은 못 했다 | ✅ 채택 — 받은 컨트롤이 묻는 컨트롤러의 위젯 안에 있을 때만 건너뛴다 |
| 1-2 | 처리기 안의 메시지 루프가 기억을 덮어쓰면 중복 전달이 되살아난다 | `gtk4widgets.pas:2542`: 기억은 하나다(사실). 결과는 수정 전 동작 | ⚖️ 사실, 회귀 아님 — N-235 |
| 1-3 | 패널 안 편집란의 Ctrl+Up 이 포커스를 옮긴다 | `scratch/dp/n229/arrset.sh`: 패널 안 편집란 — 수정 전 `edit` 가 계속 받음, 첫 구현 `spin` 으로 이동; 스핀도 같음. `gtk-4.6.9/gtk/gtkwindow.c:570` 의 Ctrl+화살표 바인딩 확인 | ✅ 채택 — `gtk4widgets.pas:2584`; 다시 재서 15개 모두 수정 전과 같음 |
| 1-4 | 패널이 `OnKeyDown` 에서 Shift+F10 을 지워도 폼의 메뉴가 뜬다 | 구조상 그렇다. gtk2·qt5 측정: 부모는 키를 받지 않고 `OnContextPopup` 만 컨트롤 → 패널 → 스크롤 상자 → 폼 순서로 온다 | ❌ 기각 — 참조와 같은 동작 |
| 1-5 | 마지막 이벤트의 참조가 종료 때 남는다 | `gtk4widgets.pas:2542`: 다음 이벤트가 올 때만 놓았다(사실) | ✅ 채택 — 기억된 컨트롤이 이벤트를 뗄 때 놓는다(`gtk4widgets.pas:6132`) |
| 2-1 | (1-2 와 같음) 중첩 전달이 기억을 덮어쓴다 | 위와 같다 | ⚖️ N-235 |
| 2-2 | 처리기가 위젯을 다른 패널로 옮기면 옛 부모가 다시 전달한다 | `gtk4widgets.pas:2567`: 조상 검사가 실패하면 전달한다(사실). 결과는 수정 전 동작 | ⚖️ 사실, 회귀 아님 — N-235 |
| 2-3 | 부모가 `FKeysToEat` 로 TRUE 를 돌려주던 Return 이 이제 GtkWindow 의 기본 위젯을 누를 수 있다 | `gtk4widgets.pas:5215`·`gtk4widgets.pas:5859`: 부모가 Return·Escape·Tab 에 TRUE 로 답하던 것은 사실. `set_default_widget` 을 부르는 곳은 위젯셋에 없다(grep 0건) — GtkWindow 에 누를 기본 위젯이 없다. 측정: 25개 키 × 15개 컨트롤과 Tab 묶음에서 달라진 것은 패널 안 메모의 Escape(취소 단추 — 참조와 같아짐) 하나 | ⚖️ 답이 바뀐 것은 사실, 지적한 결과는 일어나지 않음 — N-236 |

### 수정 후보(N-239·N-224·C-DD-07) 구현 교차 검토 (codex 1회차씩, 2026-12-26) — 2건 / 5건 / 5건

내 오류 먼저: (1) **N-239 첫 구현은 폼의 컨테이너 쪽 컨트롤러에서 답했다** — 폼의 GtkScrolledWindow 밑이라 그 Ctrl+화살표 스크롤 바인딩을 막는 자리였다(A-1). GtkWindow 쪽 컨트롤러로 옮기고 다시 쟀다. (2) **N-224 콤보 첫 구현은 Left/Right 로 캐럿이 움직이지 않았다** — 키 이벤트만 비교하고 캐럿 위치를 재지 않아 codex 검토 전에 내 측정(F7 에 선택 위치 추가)으로 잡았다. (3) **스핀의 `ArrowKeysNative` 를 처리기가 돈 뒤에 읽었다**(B-1). (4) **`AutoDropDown` 콤보를 시험하지 않았다**(B-3) — 재 보니 Ctrl+C 에 목록이 열리고 뒤의 키가 목록으로 갔다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| A-1 | (N-239) 컨테이너 컨트롤러가 TRUE 로 답하면 폼의 스크롤 창이 Ctrl+화살표를 못 받는다 | `gtk-4.6.9/gtk/gtkscrolledwindow.c:905-908` 바인딩 확인. `scratch/dp/n239/fscroll.lpr`(AutoScroll 폼)로는 세 위젯셋 모두 스크롤 위치가 변하지 않아 전제는 재현 못 함(N-241) | ⚖️ 사실관계 채택 — GtkWindow 쪽 컨트롤러에서만 답하게 바꿈(`gtk4widgets.pas:2886`), 재측정 결과 같음 |
| A-2 | (N-239) 처리기 안의 메시지 루프가 전달 기록을 덮으면 답하지 않는다 | 기록이 하나인 것은 사실. 결과는 수정 전 동작 | ⚖️ 회귀 아님 — N-235 |
| B-1 | (N-224) Up/Down 처리기가 스핀을 없애면 `Entry.ArrowKeysNative` 가 해제된 객체를 읽는다 | 첫 구현은 `GtkEventKey` 뒤, 생존 검사 앞에서 읽었다(패치 전 상태 `scratch/dp/gtk4widgets_s11.pas`) | ✅ 채택 — 전달 전에 읽는다(`gtk4widgets.pas:8243`) |
| B-2 | (N-224) `OnUTF8KeyPress` 가 #13 을 지워도 스핀이 값을 확정한다 / Shift+Return 에도 확정한다 | 앞: 문자 경로가 소비해도 `AHandled` 는 False 인 것은 사실(`gtk4widgets.pas:5311` 이후). 그러나 `AHandled` 를 세우게 바꿔 재 보니 **LCL 자신이 스핀의 #13 을 늘 지우므로**(`lazarus/lcl/include/spinedit.inc:136`) 확정이 아예 돌지 않아 빈 칸 Return 의 결과가 수정 전과 달라졌다 — 되돌렸다. 뒤: GtkText 의 `activate` 바인딩은 수식 키 없는 Return 뿐(`gtk-4.6.9/gtk/gtktext.c:1421-1426`) | ⚖️ 뒤만 채택(수식 키 없을 때만, `gtk4widgets.pas:8267`). 앞은 ❌ 기각(실측) |
| B-3 | (N-224) `AutoDropDown` 콤보에서 Ctrl+V 가 목록을 연다 | `lazarus/lcl/include/customcombobox.inc:596` 확인. 측정(`KEYMATRIX_OPT=autodrop`): Ctrl+C 에 목록이 열리고 뒤의 F7·Ctrl+V 가 편집란에 오지 않았다 | ✅ 채택 — `gtk4widgets.pas:16737`; 다시 재서 수정 전과 같음 |
| B-4 | (N-224) 누름에서 팝오버를 열면 `OnKeyUp` 이 빠지고 거울에 키가 남는다 | 빠지는 것은 수정 전 실행 파일도 같다(F9 로 연 경우 `KeyUp` 없음). 거울은 GTK 의 `pressed_keys` 와 같은 시점에 넣고 뺀다(`gtk-4.6.9/gtk/gtkeventcontrollerkey.c:125-133`, `gtk4widgets.pas:3102`) — 둘이 같이 남으므로 다음 뗌은 CAPTURE 에서 한 번 전달되고 멈춘다 | ⚖️ 사실, 중복 전달 없음 — N-247 |
| B-5 | (N-224) 콤보의 기록이 한 칸이라 입력기 재전송·중첩 루프에서 누름이 두 번 갈 수 있다 | `gtk4widgets.pas:3065`: 한 칸인 것은 사실. fcitx 측정 4회에서는 나오지 않음 | ⚖️ 사실 — N-245 |
| C-1 | (C-DD-07) 끄는 도중 목록을 해제하면 창이 남는다 / 종료 경로에 정리가 없다 | `lazarus/lcl/interfaces/qt5/qtobject.inc:1798-1805`, `lazarus/lcl/interfaces/gtk2/gtk2widgetset.inc:5429-5438`: 참조 구현도 `EndDrag` 에서만 지운다 | ⚖️ 사실, 참조와 같음 — N-248 |
| C-2 | (C-DD-07) 두 번째 목록의 끌기가 첫 목록의 창을 같이 쓴다 | 같은 파일 `qtobject.inc:1766`·`gtk2widgetset.inc:5411`: 참조도 전역 창 하나 | ⚖️ 사실, 참조와 같음 — N-248 |
| C-3 | (C-DD-07) 응용이 그 창을 파괴하면 전역 포인터가 죽은 주소가 된다 | 첫 구현은 참조 없이 주소만 들고 있었다. `gtk-4.6.9/gtk/gtkwindow.c:6723-6726`: 두 번째 `gtk_window_destroy` 는 그냥 돌아온다 | ✅ 채택 — 참조를 쥔다(`gtk4widgets.pas:21359`) |
| C-4 | (C-DD-07) 입력 모양을 못 쓰는 X 서버에서는 입력 영역 요청이 조용히 버려져 창이 포인터를 가로챈다 | `gtk-4.6.9/gdk/x11/gdksurface-x11.c:2957-2958` 확인 | ✅ 채택 — 그런 화면에서는 이미지를 만들지 않는다(`gtk4widgets.pas:21330`) |
| C-5 | (C-DD-07) 투명 픽셀에 창 배경이 보인다 | `gtk-4.6.9/gtk/gtkwindow.c:1701`(`background` 클래스). 측정: 투명 부분의 픽셀이 (246,245,244), qt5·gtk2 는 밑의 색 | ⚖️ 합성되는 화면에서만 클래스를 뗀다(`gtk4widgets.pas:21342`) — 그 경로는 재지 못함(§7). 합성기 없는 X 는 N-248 |

codex 가 결함 없다고 한 것(직접 확인한 범위): 닫힌 콤보의 Return → 기본 단추·`EditingDone`(측정 cA·cK), 스핀의 Up/Down 증감(sB), 목록 상자·드롭다운·사용자 컨트롤에 대한 화살표 예외의 영향(관문 k7 의 `keys`·`g2`·`p12c` 0줄), 드래그 이미지의 포커스·활성화(이벤트 로그 동일).

### 수정 후보(N-241·N-244) 구현 교차 검토 (codex N-241 1회차 6건, N-241 수정분+N-244 1회차 9건, N-244 2회차 4건, 2026-12-26)

내 오류 먼저: (1) **N-241 첫 구현은 수평 막대만 있을 때 막대 높이를 두 번 뺐다**(D-1; 측정 400x270, 원점 15 이동). (2) **디자인 중인 폼을 생각하지 않았다**(D-3). (3) **첫 할당 전의 1픽셀짜리 막대를 클라이언트에서 뺐다** — codex 가 아니라 관문 k9 의 valsuite 가 잡았다(다섯 곳의 1픽셀 차이). (4) **N-244 첫 구현은 Shift+Insert 를 누른 채 붙여넣은 글을 타이핑으로 보고했다**(E-4; 측정). (5) **그것을 고친 조건("키에 글자가 있거나 지금 조합 중")은 죽은 키로 끝나는 조합의 커밋을 놓친다**(F-1; 소스로 확인, 측정은 못 함). (6) LCL 처리기를 부른 뒤 생존 검사 없이 플래그를 썼다(E-1·E-2). (7) 죽은 키 측정을 처음에 xdotool 의 `dead_acute` 로 했는데 세 위젯셋 모두 아무 글자도 나오지 않는 무효 측정이었고, `setxkbmap` 도 Xvfb 에 적용되지 않았다 — 재지 못한 것으로 남겼다. (8) valsuite 를 `TMPDIR` 없이 한 번 돌려 예제 하나가 `/tmp` 에 디렉터리를 만들었다(지웠다).

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| D-1 | (N-241) 수평 막대가 ALWAYS 면 스크롤 창의 자연 높이에 막대가 들어 있어 클라이언트에서 두 번 빠진다 | 측정(`cx`): 수평 막대만일 때 400x270, 자식 원점이 15 내려감. `gtk-4.6.9/gtk/gtkscrolledwindow.c:1869` 부근의 measure 확인 | ✅ 채택 — `gtk4widgets.pas:20545`; 다시 재서 400x285 |
| D-2 | (N-241) 막대를 숨겼다 다시 보이면 범위가 0 으로 남는다 | 측정(`cx` C3·C4·C4a): 다시 보인 뒤 휠로 44 까지 스크롤 | ❌ 재현되지 않음. 다만 숨길 때 위치가 0 이 된다 — N-249 |
| D-3 | (N-241) 디자인 중인 폼에 막대가 생기면 LCL 이 스크롤을 따라가지 않는다 | `lazarus/lcl/include/controlscrollbar.inc:286` 확인 | ✅ 채택 — `gtk4winapi.inc:3714`; `FSM_DESIGN=1` 출력이 수정 전과 같음 |
| D-4 | (N-241) 폼의 고정 콜백(`Gtk4WindowVScrollPinCB`)이 보는 `get_visible` 은 정책이 NEVER 여도 참이다 | `gtk4widgets.pas:19009`: 그 검사인 것은 사실. 수정 전부터 있던 코드이고 측정에 영향이 없었다 | ⚖️ 사실, 기존 — 손대지 않음 |
| D-5 | (N-241) 클라이언트 크기는 기본 크기에서, 막대는 할당에서 온다 — 어긋나는 순간이 있다 / 최대화 때 틀린다 | 최대화의 틀린 보고는 수정 전 실행 파일도 같다(gnome-shell 측정). 어긋남은 유휴 콜백이 맞춘다(`gtk4widgets.pas:11668`), `edge` 측정에서 유휴 중 변화 0 | ⚖️ 사실, 회귀 아님 — N-252·N-255 |
| D-6 | (N-241) GTK 쪽이 먼저 파괴되면 adjustment 콜백의 데이터가 죽은 포인터다 | 콜백은 `Gtk4IsLiveWidgetPointer` 로 시작한다(`gtk4widgets.pas:11709` 이후). 스크롤 상자·기존 고정 콜백과 같은 구조 | ⚖️ 기존 구조와 같음 — 손대지 않음 |
| D-7 | (N-241 수정분) 스크롤 창으로 재면 스크롤 창 자신의 세로 CSS 여백이 비클라이언트에서 빠진다 | 코드상 사실. 기본 테마에서는 막대 유무에 따른 클라이언트 높이가 같다(S0 300 / 수정 전 300) | ⚖️ 사실, 측정값 0 — N-255 |
| D-8 | (N-241 수정분) 정책을 바꾼 직후 `GetScrollbarVisible` 과 막대 빼기가 어긋난다 | `gtk4winapi.inc:3703`(정책 ALWAYS 면 참), `gtk4widgets.pas:19043`(할당된 막대만 뺀다): 사실. `lazarus/lcl/include/controlscrollbar.inc:456` 의 계산이 그 사이에 불리면 한 번 틀릴 수 있다 | ⚖️ 사실, 유휴 콜백이 맞춤 — N-255 |
| E-1 | (N-244) 바꿔 넣는 삽입의 `changed` 에서 처리기가 콤보를 없애면 `finally` 가 해제된 객체에 쓴다 | 첫 구현(`scratch/dp/gtk4widgets_s17.pas`)이 그랬다 | ✅ 채택 — 생존 검사(`gtk4widgets.pas:17164` 아래 `finally`) |
| E-2 | (N-244) 미뤄 둔 글을 넣는 동안 처리기가 콤보·편집란을 없애면 뒤의 `set_position`·플래그 쓰기가 죽은 객체에 간다 | 같은 스냅숏: 사실. 이 경로가 이제 문자 이벤트도 부른다 | ✅ 채택 — 편집란에 참조를 쥐고 생존 검사(`gtk4widgets.pas:16889`) |
| E-3 | (N-244) 미뤄 둔 글을 넣는 동안 처리기가 `Text:=` 를 하면 그 글이 타이핑으로 다시 보고된다 | 코드 확인: 플래그가 방출 내내 서 있었다. 재현은 입력기 순서가 필요해 재지 않았다. 일반 키에서의 `Text:=`(r6)는 qt5 와 같다 | ✅ 채택(코드 근거) — 플래그를 한 번만 읽고 내린다(`gtk4widgets.pas:17055`) |
| E-4 | (N-244) 글자 없는 키를 누르고 있는 동안의 붙여넣기·끌어 놓기가 타이핑으로 보고된다 / 조합 키를 뗀 뒤의 커밋은 놓친다 | 측정(r9): Shift+Insert 를 0.4초 누르고 있으면 "abc" 세 글자의 문자 이벤트가 왔다(qt5·gtk2 없음). 바로 떼면 오지 않는다(r4). 뒤쪽(뗀 뒤의 커밋)은 편집란과 같은 기존 규칙 | ✅ 앞 채택 — `gtk4widgets.pas:17093`; 다시 재서 없음. 뒤는 ⚖️ 기존 |
| E-5 | (N-244) 커밋을 지우거나 바꾸면 미뤄 둔 글이 남는다 | 측정(격리 fcitx, `ueatn`·`urepn`): 커밋 "ㄴ" 을 지우거나 "N" 으로 바꿔도 뒤의 Space 가 곧바로 들어갔다("ㅏ ", "ㅏN ") — 조합이 끝날 때의 통지가 넣는다 | ❌ 재현되지 않음. 그때 Pango 경고가 나온다 — N-257 |
| E-6 | (N-244) 지운 키가 선택된 글을 지운다 / 처리기가 캐럿을 옮겨도 전 위치에 들어간다 | 측정(r2·r3): 콤보·편집란 모두 선택이 지워진다(qt5·gtk2 는 남는다). `gtk-4.6.9/gtk/gtktext.c:4362` | ⚖️ 사실, 편집란과 같음 — N-256 |
| E-7 | (N-244) 글이 다시 쓰이지 않은 `output` 뒤에 표시가 남아 진짜 변경을 삼킨다 | `gtk-4.6.9/gtk/gtkspinbutton.c:2098`: 같은 값의 `set_value` 도 `output` 을 낸다 — 사실. LCL API 로는 재현 못 함(r1: 두 `OnChange` 모두 옴 — LCL 이 같은 값을 위젯셋에 보내지 않는다) | ⚖️ 채택(코드 근거) — 우리 호출 뒤에는 바로 내린다(`gtk4widgets.pas:9057`). 남는 경우는 N-258 |
| F-1 | (N-244 2회차) 죽은 키로 끝나는 조합의 커밋은 키에 글자가 없고 조합 표시도 먼저 닫혀서 문자 이벤트가 빠진다 | `gtk-4.6.9/gtk/gtkimcontextsimple.c:436`(`preedit-changed`)이 `:440`(`commit`)보다 먼저다. 측정은 못 했다(자판 배열) | ✅ 채택(코드 근거) — 누를 때의 조합 상태를 같이 본다(`gtk4widgets.pas:16958`). §7 실기 |
| F-2 | (N-244 2회차) `ApplyPendingSelStart` 가 통지를 내고 그 처리기가 콤보를 없애면 뒤의 쓰기가 죽은 객체에 간다 | `gtk4widgets.pas:16884`: 그 호출과 순서는 이번 수정 전부터 있었다 | ⚖️ 기존 — 손대지 않음 |
| F-3 | (N-244 2회차) 넣는 도중 처리기의 `Text:=` 가 쓰기 보호를 내린다 | `gtk4widgets.pas:16795`: `EndEntryWrite` 가 무조건 내린다 — 사실 | ✅ 채택 — 처리기들이 돌아온 뒤 다시 세운다(`gtk4widgets.pas:17145`) |
| F-4 | (N-244 2회차) `output` 처리 중에 다시 들어온 스핀 설정이 바깥 표시를 내린다 | `output` 에 연결된 것은 우리 콜백 하나이고 LCL 을 부르지 않는다. 지움의 `changed` 는 LCL 에 가지 않고, 넣음의 `changed` 는 표시를 내린 뒤 전달한다(`gtk4widgets.pas:7814`) — 그 사이에 응용 코드가 돌 자리가 없다 | ❌ 기각 |

codex 가 결함 없다고 한 것(직접 확인한 범위): `output`·`input` 의 시그니처와 반환값(측정 b1–b7·c1–c5 가 동작), 유휴 소스의 해제(`gtk4widgets.pas:9106`), 숫자 키패드(r11 의 KP_1 에 문자 이벤트)·자동 반복(keymatrix cE 가 수정 전과 같음), 디자인 모드로 만든 폼(`FSM_DESIGN=1`).

### 수정 후보(N-252·N-253) 구현 교차 검토 (codex 1회차, 2026-12-26) — 크기 5건, 포커스 2건

내 오류 먼저: (1) **앞 절에 N-252 를 "`WindowState:=wsMaximized` 가 아무 일도 하지 않는다"고 적은 것은 틀렸다** — X 창은 최대화되고, 틀린 것은 LCL 의 크기·클라이언트 보고였다(위 표). (2) N-252 의 최대화 부분이 이미 적어 둔 N-85·N-193·N-194 와 같은 것임을 그때 연결하지 않았다. (3) **`SetBounds` 가 최대화 중에 적용하지도 않은 메뉴 오버헤드를 기록하게 만들었다**(G-4). (4) 유휴 검사에 숨은 창 검사를 빠뜨렸다(G-5). (5) N-253 을 "만들 때 준 `ActiveControl`" 로만 적었는데 `OnShow` 의 지정과 `TabOrder`·`TabStop` 도 무시되고 있었다. (6) N-253 첫 구현은 `private`/`protected` 메서드를 직접 불러 컴파일되지 않았다(접근용 클래스로 `FindNextControl` 을 부른다, `gtk4wsforms.pp:158`).

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| G-1 | (N-252) 표시 직후의 유휴 콜백이 기본 크기를 복원 종류로 무조건 보내 새 경로를 무효로 만든다 | `gtk4wsforms.pp:331`: 그렇게 보내는 것은 사실(수정 전부터). 측정: 최대화로 시작(d 의 S0, `p10-startmax`)·최대화한 폼의 숨김/표시(d) 모두 최종 상태 maximized, 1600x931 | ⚖️ 코드 사실, 측정에서 최종 값은 맞다 — 손대지 않음(N-261) |
| G-2 | (N-252) 상태 통지가 전 할당·메뉴 포함 높이를 먼저 보낸다; `StateSize` 도 새 상태의 첫 할당 전이면 전 크기를 준다 | `gtk4widgets.pas:18934` 아래의 기존 전송: 사실. 뒤따르는 `layout` 검사가 맞춘다 — 측정 a·b·c 의 최종 크기와 `OnResize` 횟수(단계마다 1)가 qt5·gtk2 와 같다 | ⚖️ 순간 값은 사실, 최종 값은 맞다 — N-261 |
| G-3 | (N-252) GTK 가 그리는 제목 표시줄이 클라이언트 높이에 들어간다 | `gtk-4.6.9/gtk/gtkwindow.c:3571`: 기본 크기에서도 그림자만 뺀다 — 수정 전 경로(기본 크기)와 같은 성질. X11 + gnome-shell 측정에는 `_GTK_FRAME_EXTENTS` 가 없다(서버 쪽 장식). Wayland 는 재지 못했다 | ⚖️ 회귀 아님, 미확인 — N-262 |
| G-4 | (N-252) `SetBounds` 가 최대화 중에 `AppliedOverhead` 만 갱신해, 그 사이 붙은 메뉴의 높이가 복원 때 반영되지 않는다 | 소스 확인: 첫 구현은 `set_default_size` 만 건너뛰고 `AppliedOverhead` 는 새 값으로 뒀다. `p12j` 의 "최대화 중 메뉴 붙이고 복원"(640x440)은 수정 전후 같아 재현되지는 않았다 | ✅ 채택(코드 근거) — `gtk4widgets.pas:20709`. 타일 상태의 `SyncNonClientOverhead` 는 기존 그대로 |
| G-5 | (N-252) 유휴 검사가 `InUpdate` 중이면 버려진다 / 숨긴 뒤에도 `LM_SIZE` 를 보낼 수 있다 / `Constraints.Max*` 보다 큰 할당이면 `layout` 마다 다시 보낸다 | 숨은 창: 소스상 사실(`StateSize` 만 매핑을 봤다). `InUpdate`·최대 제약: 재현 경로 없음(codex 도 확인 못 했다고 함); 반복은 `layout` 마다 한 번이지 스스로 도는 고리가 아니다 | ✅ 숨은 창 검사 추가(`gtk4widgets.pas:19497`). 나머지 ⚠️ 미확인 |
| H-1 | (N-253) 매핑 전의 포커스가 곧바로 전 창의 `LM_KILLFOCUS`/새 컨트롤의 `LM_SETFOCUS` 로 나간다; 그 처리기가 폼을 없애면 뒤의 검사가 죽은 객체를 본다; 팝업 폼도 이 경로를 탄다 | `gtk4widgets.pas:3610`·`gtk4widgets.pas:3498`: 통지는 동기다 — 사실. 다만 수정 전에도 GTK 가 `gtk_window_show` 안에서(`gtk-4.6.9/gtk/gtkwindow.c:3880`, 모달 그랩 `:3883` 보다 먼저) 같은 통지를 냈다: 달라진 것은 매핑 직전이냐 직후냐와 어느 컨트롤이냐뿐. 측정: 두 번째 폼·모달 폼의 `OnEnter`·활성 폼·F5 수신이 qt5·gtk2 와 같다 | ⚖️ 시점이 매핑 앞으로 온 것은 사실 — N-263. 변경 없음 |
| H-2 | (N-253) 숨은 동안 비활성화된 `ActiveControl` 은 다음 탭 정지를 찾지 않는다 / 숨은 동안 바꾼 `ActiveControl` 은 창에 전 포커스 위젯이 남아 있어 무시된다 | 측정(`run3.sh`): 단추에 포커스 → 숨김 → `ActiveControl:=메모` → 표시 = 메모, 단추 비활성화 후 표시 = 편집란. 둘 다 qt5·gtk2 와 같다 | ❌ 재현되지 않음 |

codex 가 결함 없다고 한 것(직접 확인한 범위): `layout` 연결은 표면마다 한 번이고 `DetachEvents` 가 데이터로 끊는다(`gtk4widgets.pas:19803` 부근의 `'lcl-state-notify'` 표시와 같은 함수), 유휴 소스는 두 곳에서 지운다(`FSizeIdle`), 힌트 창은 전부터 폭 유지 블록에서 빠져 있었다.

### 수정 후보(N-251) 구현 + 달력 판정 교차 검토 (codex 1회차, 2026-12-26) — 7건

내 오류 먼저: (1) **N-251 의 첫 보고가 틀렸다** — 위치가 누적인 것을 놓쳐 qt5 의 Up·Page Up 을 "무동작"으로 읽었다(앞 절의 표를 고쳤다). (2) 첫 구현은 처리기가 지운 키로도 스크롤했다(메모의 Alt+Down — 아래 I-1; `eat` 옵션을 편집란·단추에만 돌려 놓쳤다). (3) 관문 k11 도중에 qt5 측정을 같이 돌려 `toolbar_validation` 의 그리기 횟수를 흔들었다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| I-1 | LCL 이 쓴 키(메뉴 단축키, 처리기가 지운 키)가 메모에서는 GTK 로 넘어가므로 부모가 그 사본으로 또 스크롤한다 | 측정: `run2.sh gtk4s25 memo eat` — Alt+Down +8, Alt+Up −8(qt5 는 0). 메뉴 단축키 조합은 재지 않았고 같은 경로(`Handled`)다 | ✅ 채택 — `Gtk4KeyNoteHandled`(`gtk4widgets.pas:2608`, 부르는 곳 `gtk4widgets.pas:2950`·`gtk4widgets.pas:2910`). 수정 후 0 |
| I-2 | 사이에 낀 `TCustomControl`(자체 막대)의 GtkScrolledWindow 가 받던 Page 키를 바깥 폼이 가로챈다 | 소스: `TGtk4CustomControl.CreateWidget` 의 위젯은 GtkScrolledWindow 이고 LCL 컨트롤러는 안쪽 GtkFixed 에 있다 — 순서 주장은 맞다. 그 조합의 측정은 하지 않았다 | ⚠️ 채택(소스 근거) — 막대가 보이는 그런 부모를 만나면 물러난다(`gtk4widgets.pas:2711`). N-265 |
| I-3 | 스크롤 도중 처리기가 스크롤 대상을 없애면 LCL 이 해제된 객체를 읽는다; 주소만 보는 생존 검사는 같은 주소의 새 래퍼를 통과시킬 수 있다 | `lazarus/lcl/include/controlscrollbar.inc:79`: `ScrollBy` 뒤에 계속 자신을 쓴다 — 사실. 막대를 끌어 오는 `LM_VSCROLL` 과 같은 경로이고 이 변경이 만든 것이 아니다. 주소 재사용은 재현하지 않았다 | ⚖️ 기각(기존 성질) — N-265 에 기록 |
| I-4 | 가장 가까운 스크롤 부모에 그 방향 막대가 없으면 더 바깥을 찾지 않는다; 끝에 닿은 막대도 키를 가져간다 | 측정: `boxedit` + `nobfar`(넘치지 않는 상자) — qt5·gtk2·gtk4 모두 폼이 움직이지 않는다. 끝에 닿은 경우(Page Up 이 −200 에서 멈춤)도 qt5 와 같다 | ❌ 기각 — qt5 가 그렇게 한다(측정) |
| I-5 | 입력기가 같은 사건을 다시 넣으면 Page Down 이 두 번 스크롤할 수 있다(편집란은 그 키에 False 를 기억한다) | 소스: 부모 쪽 결과는 어디에도 남지 않았다 — 맞다. 실제로 다시 넣는 입력기는 확인하지 못했다(fcitx5 한글 활성에서 한 번씩 — 수정 전후 구분 안 됨) | ⚠️ 채택(소스 근거) — 사건마다 한 번(`gtk4widgets.pas:2751`) |
| I-6 | Super/Hyper/Meta 가 눌린 Page 키도 통과한다 | `gtk4widgets.pas` 의 검사는 Ctrl/Shift/Alt 만 보았다 — 맞다. 재지 않았다 | ✅ 채택(소스 근거) — `gtk4widgets.pas:2695` |
| I-7 | (달력) 오른쪽에서 왼쪽 배치에서는 달 이름 스택이 오른쪽이라, 위치로 나누면 `cpTitleYear` 가 된다 | `gtk-4.6.9/gtk/gtkcalendar.c:584`: 머리글의 GtkStack 은 달 이름 하나 — 스택이면 위치를 볼 필요가 없다. RTL 실행은 하지 않았다(레이블 분기의 위치 판정은 전부터 같은 성질) | ✅ 채택 — 스택은 바로 `cpTitleMonth`(`gtk4wscalendar.pp:152`); `valone.sh` 로 달력 예제 로그가 k10 과 같음을 관문 k12 에서 확인 |

codex 가 결함 없다고 한 것 가운데 직접 확인한 것: 한 번의 전파에서 컨트롤러가 True 를 돌려주면 더 위의 부모는 보지 않는다(측정: 패널 안·그룹 상자 안·탭 페이지 안 편집란이 한 번씩만 움직인다); Ctrl+Page 는 건드리지 않는다(측정: 탭 페이지 전환·상자의 가로 이동이 수정 전과 같다); 디자인 중인 대상은 제외(`Gtk4KeyScrollsParent` 의 `csDesigning` 검사 — 관문의 IDE 실행으로만 봤다). 나머지 "문제 없음" 항목(RTL 의 가로 부호, 키패드 키)은 확인하지 않았다.

수정분은 다시 codex 에 보내지 않았다(1회차 지적의 수정만이고 측정·관문 k12 로 확인).

### 수정 후보(N-256·N-259·N-260) 구현 교차 검토 (codex 3회, 2026-12-27) — 6건+부수 / 7건 / 5건

내 오류 먼저: (1) **N-253 수정(k11·k12 통과분)이 폼의 첫 편집란에서 입력기를 끊었다** — 창을 보이기 전에 포커스를 준 것이 원인이고, 관문에 입력기 측정이 없어 놓쳤다. 이번에 fcitx5 확인에서 찾아 고쳤다(§5 "N-253 재수정"). (2) N-260 첫 구현은 최대화 중의 위치 보고가 폼 크기를 잠깐 정상 크기로 되돌렸다(B-1, 측정으로 확인). (3) N-256 첫 구현은 처리기가 글을 바꾼 뒤에도 옛 선택을 다시 선택했고, 받은 글자를 옛 위치에 넣었다(A-1·A-3, 측정으로 확인). (4) fcitx 상태 줄을 누적된 로그의 옛 줄에서 읽어 한 번 "상태 0"으로 잘못 보았다 — 글자 이벤트 수로 다시 판정했다.

첫 요청(세 수정을 한 번에)은 codex 쪽 내용 필터에 걸려 답이 없었다. 범위를 둘로 나눠 다시 보냈다(1회차 = N-256, 2회차 = N-259/N-260 + N-253 재수정, 3회차 = 1·2회차 수정분).

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| A-1 | 처리기가 글을 다시 쓰고 키를 받으면 글자가 옛 선택의 오른쪽 끝 위치에 들어간다 | 측정 `cx.sh` cx2·cx3: "vwx7yz"(qt5 "vwxyz7", 수정 전 "7") | ✅ 채택 — 미뤄 둔 선택이 없어졌으면 현재 캐럿에 넣는다(결과 "7vwxyz" = gtk2; qt5 와의 차이는 N-268) |
| A-2 | 처리기 안의 `ProcessMessages` 로 다른 키가 끼어들면 바깥 키의 기록을 덮어쓴다 | 소스: 기록이 위젯에 하나였다 — 맞다. 재지 않았다 | ✅ 채택(소스 근거) — 훅이 제 사본(`HeldSel`)으로 판단하고, 다른 변경은 횟수(`Changes`)로 센다 |
| A-3 | 처리기가 같은 앞부분을 가진 글로 다시 쓰고 키를 지우면 유휴가 옛 범위를 다시 선택한다; 보정 시간 안의 의도된 접기도 되돌린다 | 측정 cx1: "abcd"[0+3](qt5 [4+0]) | ✅ 채택 — 다른 변경이 있었으면 다시 선택하지 않는다(cx1 → [3+0]). 보정 시간 안의 접기는 N-267 |
| A-4 | 조합(죽은 키, 한글)의 커밋을 지워도 선택은 사라진다 | `gtk-4.6.9/gtk/gtktext.c:4266` 을 열어 확인, fcitx5 측정에서 조합 시작에 빈 글 `OnChange` | ⚖️ 사실, 범위 밖 — N-266 |
| A-5 | 편집란·스핀의 `DetachEvents` 가 위임에 건 새 처리기를 끊지 않는다(콤보는 끊는다) | 소스: 맞다(키 컨트롤러만 끊었다) | ✅ 채택 — 위임에서 `Self` 로 건 처리기를 끊는다 |
| A-6 | 가려진(암호) 글의 선택 사본이 기록에 남는다 | 소스: `HText` 가 다음 기록까지 남았다 | ✅ 채택 — 해시와 길이만 둔다 |
| A-부수 | `AutoComplete` 는 키를 뗄 때 완성하므로 지운 키 뒤에도 완성될 수 있다; 조합 중 Shift+Insert | 열어 보지 않았다(LCL 공통 코드, 이 수정이 만든 동작이 아님; 뒤의 것은 codex 도 추측이라 함) | ⏭️ 미검증 |
| B-1 | 최대화 중의 `LM_MOVE` 가 `WMMove`→`GetWindowSize`(기본 크기)로 폼을 정상 크기로 되돌릴 수 있다 | 측정(`fwm` `trace`, "MAX L50"): `LM_MOVE` 0,32 뒤 `LM_SIZE` 500x400, 이어서 1600x931(qt5·gtk2 는 크기 변화 없음) | ✅ 채택 — 위치만 알리는 한 번짜리 표시. 수정 후 `OnResize` 추가 없음 |
| B-2 | 보인 뒤 최대화했다가 코드로 정상으로 돌리면 `RestoredLeft/Top` 에 명시적으로 놓지 않는다; `poDefault` 로 최대화 시작도 | 측정: 그 경로는 창 관리자가 원래 자리로 돌려놓고 그 위치가 보고된다(100,100 / 300,250, X 위치 일치) | ❌ 기각 — 결과가 맞다(측정) |
| B-3 | 표시 뒤 유휴의 `SIZE_RESTORED` 가 최대화 상태를 되돌릴 수 있다 | 측정: 최대화로 시작·최대화 중 숨김/표시 모두 상태·크기 유지(`w1`·`w2`, `p10-startmax`) | ❌ 기각(측정) |
| B-4 | 매핑 전 검사가 표시 순간의 상태 전환을 버릴 수 있다(추측이라고 함) | 측정 `v4`: `HIDE MAX SHOW`·`HIDE NORMAL SHOW` 가 gtk2 와 모든 단계 같다 | ❌ 재현 안 됨 — N-271 에 측정값 기록 |
| B-5 | 메뉴 폼의 최대화는 높이가 두 번 온다 | codex 도 이 수정 전부터라고 함; 기존 N-194·N-261 | ⏭️ 기존 한계 |
| B-6 | `bsNone` 폼은 최대화 중 `SetBounds` 의 재보고가 없다 | 소스: `PlaceFrame` 의 장식 없는 창 조기 반환이 앞에 있다 — 맞다. 재지 않았다 | ⚠️ 사실(소스) — N-270 |
| B-7 | (첫 포커스) 포커스 처리기가 폼을 없애거나 핸들을 다시 만들면 `ShowHide` 가 옛 래퍼를 계속 쓴다 | 소스: 맞다. N-253 전에도 GTK 의 첫 포커스가 같은 자리에서 같은 위험을 가졌다 | ✅ 채택 — 표시 뒤 래퍼 생존·핸들 검사 |
| C-1 | (3회차) 폼이 해제되면 그 검사가 `AWinControl` 을 먼저 읽는다 | 소스: 맞다 | ✅ 채택 — 래퍼 생존 검사를 앞에 둔다 |
| C-2 | `WindowProc` 훅이 먼저 `GetWindowSize` 를 부르면 표시를 쓴다; 예외가 빠져나가면 표시가 남는다 | 소스: 맞다 | ⚖️ 부분 채택 — `try/finally` 로 지운다. 훅의 경우는 N-270 |
| C-3 | 처리기가 `MaxLength` 를 줄이면 신호 없이 잘려 다시 선택된다 | `gtk-4.6.9/gtk/gtkentrybuffer.c:572`: 버퍼를 직접 자른다(위임의 `delete-text` 를 거치지 않음) — 맞다. 재지 않았다 | ✅ 채택(소스 근거) — 전체 길이 비교 추가(N-267) |
| C-4 | 중첩 키가 바깥 삽입의 "바뀜" 표시를 지운다 | 소스: 불린 하나를 중첩 기록이 초기화했다 — 맞다 | ✅ 채택 — 불린을 변경 횟수로 바꿈 |
| C-5 | 처리기가 선택을 일부러 접고 키를 지워도 다시 선택된다 | 측정 cx5(추가): 수정 후 "abc"[3+0], 다시 선택하지 않음 | ✅ 채택 — 거부 시점에 선택이 그대로일 때만 예약 |

3회차 수정분(C-1–C-5)은 다시 보내지 않았다 — 측정 묶음(`scratch/dp/n256/verify.sh`)과 관문 k14 로 확인.

### 수정 후보(N-264·N-268·N-269) 구현 교차 검토 (codex 2건 동시, 2026-12-27) — 캐럿 6건 / 스핀·메모·스크롤 4건+부수

내 오류 먼저: (1) N-268 첫 구현은 `OnUTF8KeyPress` 처리기가 `SelStart` 를 정하고 글자를 바꾸면 그 캐럿을 무시했다(A-1). (2) `setText` 가 `OnChange` 가 끝난 뒤에 캐럿을 놓아 처리기가 정한 캐럿·중첩 `Text:=` 의 캐럿을 덮었다(A-3). (3) 거부 뒤의 선택 복구가 프로그램이 접은 선택을 되살렸다(A-2). (4) N-269 의 `FRestoring` 이 반올림으로 값이 바뀌는 경우의 `OnChange` 까지 막았다(B-1). (5) 메모 수정이 Return 을 빠뜨렸다(B-2). (6) N-264 ④ 뒤 포커스를 가진 스크롤 상자의 Page 키가 바깥 폼을 움직였다(B-4). (7) A-2 의 첫 측정은 끝점이 아닌 위치(3)를 써서 재현되지 않았다 — 끝점(2·1)으로 다시 재서 재현했다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| A-1 | `OnUTF8KeyPress` 가 남긴 미적용 `SelStart` 를 삽입·거부 판단이 놓친다 | 측정 rv8(`uhomeq urepq`): 수정 전 소스로 빌드한 실행 파일 "abcW", qt5 "Wabc"; rv2(`usetq`): 전 [6+0], qt5 [1+0]. 수정 후 둘 다 qt5 와 같다 | ✅ 채택 — `HandlersMoved` 가 미뤄 둔 `SelStart` 를 먼저 적용 |
| A-2 | 처리기가 만든 선택을 복구한 뒤 0.5초 안에 프로그램이 접으면 다시 선택된다 | 측정 rv9: 끝점으로 접으면 수정 전 [1+0]/[1+1], qt5 [2+0]/[1+0]; 끝점이 아니면(3) 재현되지 않는다 | ✅ 채택 — `SelSetByCode` |
| A-3 | 중첩된 `Text:=` 에서 바깥 대입이 옛 길이의 위치를 캐럿으로 쓴다; `OnChange` 가 정한 캐럿을 덮는다 | 측정 rv3: 전 "nested-long"[3+0], "two"[3+0], "three"[5+0]; qt5 [11+0], [2+0], [0+0]. 수정 후 같다 | ✅ 채택 — 삽입의 `changed` 를 캐럿을 둔 뒤 알린다 |
| A-4 | `AtHandlersCaret` 의 삭제 도중 `notify::cursor-position` 처리기가 글을 다시 쓰면 낡은 위치를 쓴다 | 소스: 위임의 두 notify 는 `Gtk4EntryDelegateSelNotifyCB` 하나에 연결되고 그것은 유휴만 예약한다; 그 삭제의 `changed` 는 `FSuppressChanged`/`FSelSkipChanged` 로 LCL 에 가지 않는다 | ❌ 기각 — LCL 코드가 그 사이에 돌 길이 없다 |
| A-5 | 변경 횟수가 길이 0 삽입 시도도 세어 판단이 틀릴 수 있다 | 소스: 훅이 방출마다 센다 — 맞다. 영향은 입력기 커밋 뒤처리 안의 중첩 삽입에 한한다(재지 않음) | ⏭️ 따르지 않음 — N-277 |
| A-6 | 바꾼 글자 삽입·미룬 글자 삽입의 `finally` 가 해제된 래퍼에 쓴다; 핸들 재생성 뒤 주소가 재사용되면 가려내지 못한다 | 소스: 두 `finally` 가 살아 있는지 보지 않고 썼다 — 맞다. 재지 않았다 | ⚖️ 부분 채택 — 두 곳에 생존 검사. 주소 재사용은 N-277 |
| B-1 | 부동소수 스핀: 복구한 글이 반올림되면 `Value` 가 낡고 `OnChange` 가 없다 | 측정 rv4: `Value` 는 수정 전에도 1.23 으로 읽혔다(낡지 않음). `OnChange` 가 없던 것은 맞다(1.234 → 1.23) | ⚖️ 부분 채택 — 쓴 글이 LCL 값과 다르면 알린다 |
| B-2 | 메모: 선택 위의 Return·Tab, 키를 뗀 뒤의 입력기 커밋은 여전히 두 번 | 측정 rv6(Return): 전 두 번, qt5 한 번; 수정 후 한 번. Tab·입력기는 재지 않았다 | ✅ 채택(Return·Tab) — `FKeyReplaces`. 입력기는 N-277 |
| B-3 | 붙잡은 삭제 뒤 사용자 동작 밖의 쓰기가 오면 같은 글을 두 번 알린다 | 재현하지 못했다(LCL 코드로는 사용자 동작 묶음을 만들지 못한다). 소스: 바로 알릴 때 대기 표시를 지우지 않았다 | ⚠️ 방어 수정만 — 바로 알릴 때 대기 표시를 지운다 |
| B-4 | `scroll-child` 를 막으면 포커스를 가진 스크롤 상자의 Page 키가 바깥 컨테이너로 간다; 상자 안 단추의 End 가 없어진다 | 측정 `fsk2`(`bb`): 상자 포커스에서 Next 가 폼 +285(qt5 0) — 맞다. 단추의 Home/End 는 qt5 도 0, gtk4 도 0 | ⚖️ 부분 채택 — 앞의 것만 고침 |
| 부수 | 사용자 정의 `output` 처리기, 편집 불가 태그가 걸린 부분 삭제 | LCL 위젯셋은 둘 다 쓰지 않는다 | ⏭️ |

수정분은 다시 보내지 않았다 — 지적마다 수정 전후를 쟀고(`scratch/dp/n256/rv.sh`, `rv_before.txt`·`rv_after.txt`), 회귀 묶음과 관문 k15 로 확인했다.

### 수정 후보(N-272·N-273·N-275) 구현 교차 검토 (codex 1회, 2026-12-27) — 9건 + qt5 차이 1건

내 오류 먼저: (1) 스핀의 `Value:=`/`Text:=` 뒤 캐럿 되돌리기가 `OnChange` 처리기가 정한 선택을 덮었다(3). (2) 선택 복구가 걸린 칸이, 프로그램이 곧바로 다른 칸에 정한 선택을 빼앗았다(7). (3) 같은 범위를 두 번 정하면 복구가 풀렸다(9). (4) 이미 예약된 복구가 그 뒤 프로그램이 정한 캐럿을 덮을 수 있었다(8). (5) 콤보의 "친 글자" 표시가 GTK 가 거절한 삽입 뒤에 남았다(6). (6) 스핀의 숫자 아닌 `Text:=` 가 qt5 와 달리 캐럿을 그 자리에 두었다(10). (7) 스핀이 실체화될 때의 `output` 을 단계로 보았다(5). (8) 소스 주석에 "qt5 는 선택 [0+1] 을 그대로 둔다" 고 재지 않은 것을 적었다 — 재 보니 qt5 는 선택을 옮긴다(N-278), 주석을 고쳤다. (9) 교차 검토 전의 내 구현은 `AutoSelect` 로 선택된 칸이 다음 칸의 선택을 빼앗는 경우가 있었다(`extra4` 로 찾아 검토 전에 고침).

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | `SetFocus` 가 조상의 `can-focus=False` 를 건너뛴다 | 소스: 맞다(`gtkwidget.c:4893` 의 검사를 거치지 않는다). 측정 `MK_PRE`: 그 결과가 qt5·gtk2 와 같다(묶음 편집란) | ⚖️ 사실, 의도한 동작으로 둠 — N-279 |
| 2 | `anoTabToSelectNext` 를 끄면 GTK 의 Tab 이동이 전체를 선택한다 | 측정 `extra6` + `CAP_NONAV=1`: Tab 뒤 활성 컨트롤이 qt5 도 gtk4 도 그대로(edit2) — 이동이 없다 | ⚠️ 재현 못 함 — N-282 |
| 3 | 스핀 대입이 `OnChange` 가 정한 선택을 덮는다 | 측정 `extra6`: 수정 전 "456"[3+0]·"78"[2+0], qt5 [0+1]·[0+1]; 수정 후 qt5 와 같다 | ✅ 채택 — `FSelCodeSeq` |
| 4 | 단계의 `OnChange` 가 값·캐럿을 정해도 유휴가 전체를 선택한다 | 측정 `extra6`: qt5 도 [0+2](step+value, step+caret 둘 다) — gtk4 와 같다. `ReadOnly` 로 바꾸는 경우는 재지 않았다 | ❌ 기각 — qt5 와 같은 동작 |
| 5 | 실체화의 `output` 이 단계로 분류된다 | 추적(임시 출력, 제거함): 실체화 때 `output` 이 LCL 쓰기 밖에서 한 번 오고 유휴가 전체 선택을 했다 — 맞다. 다만 그 장면의 결과는 qt5 도 전체 선택이다 | ✅ 채택 — 매핑된 뒤의 `output` 만 단계. 남은 흔들림은 N-280 ④(전부터) |
| 6 | 콤보의 표시가 거절된 삽입 뒤에 남는다 | 소스: 편집란 훅은 들어올 때 지우고 콤보 훅은 지우지 않았다 — 맞다. 재현은 하지 않았다 | ✅ 채택 — 콤보 훅도 지운다 |
| 7 | 복구가 다른 위젯의 정당한 선택을 빼앗는다; 다른 창 | 측정 `extra7`: 수정 전 6회 모두 A [1+2]·B [0+0], gtk2 는 B 유지; 수정 후 6회 모두 B 유지. 다른 창은 재지 않았다 | ✅ 채택 — `Gtk4SelClaimSeq`. 다른 창은 N-280 ② |
| 8 | 예약된 복구가 그 뒤의 캐럿 지정을 덮는다; 포커스가 떠난 뒤 | 소스: `SelSetByCode` 가 기한만 지우고 예약 표시는 두었다 — 맞다. 재현하지 않았다 | ✅ 채택 — 표시도 지우고, 복구할 때 포커스를 본다 |
| 9 | 같은 선택을 두 번 정하면 보호가 풀린다 | 측정 `extra7`("same twice"): 수정 전 5회 중 4회 [2+0], qt5 [2+2]; 수정 후 6회 모두 [2+2] | ✅ 채택 — `GUntil` |
| 10 | 숫자 아닌 `Text:=` 뒤 캐럿이 qt5 와 다르다 | 측정 `extra6`: qt5 [1+0]·"1e"[2+0], 수정 전 [0+0]; 수정 후 같다. 숫자인 글이 `Value` 로 간다는 것은 `spinedit.inc:60` 에서 확인 | ✅ 채택 |

수정분은 다시 보내지 않았다 — 지적마다 수정 전후를 쟀고 회귀 묶음(`reg37.sh`)과 관문 k16 으로 확인했다.

### 수정 후보(N-240·N-280 ④·N-281) 구현 교차 검토 (codex 1회, 2026-12-27) — 4건

내 오류 먼저: (1) N-281 의 첫 구현은 값 쓰기 전체 동안 삽입을 건너뛰어, `OnChange` 안에서 메시지를 돌리는 프로그램이면 그 사이에 친 숫자가 키 처리기를 거치지 않을 수 있었다(2). (2) N-280 ④ 의 "코드가 정한 때" 표시를 키·마우스 누름이 지우지 않았다(4). (3) 그것을 고치면서 `if … then` 한 줄짜리에 문장을 덧붙여 조건 밖에서 캐스트가 돌게 썼다 — 빌드 전에 읽고 `begin/end` 로 고쳤다. (4) N-240 은 원인을 GtkWindow 의 바인딩 하나로 보고 시작했다가 측정으로 넷을 찾았다(위젯셋 자신의 `SelectNext`, 스크롤 창, 사용자 그리기 컨트롤, GtkTextView).

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 열린 콤보 목록에서는 Ctrl+Tab 이 LCL 에 오지 않고 GTK 바인딩으로 간다 | 측정(`keymatrix` comboedit, `F9 ctrl+Tab ctrl+shift+Tab`): gtk4 는 키 이벤트가 하나도 없다 — 수정 전 소스로 빌드한 실행 파일도 같다. qt5 는 온다 | ⚠️ 사실이나 이번 변경의 것이 아님 — N-283 |
| 2 | 값 쓰기 중 `OnChange` 가 메시지를 돌리면 진짜 숫자가 처리기를 건너뛴다 | 소스: `FCodeWrite` 는 `set_value` 전체를 감싼다 — 맞다. 재현하지 않았다 | ✅ 채택 — 한 번짜리 `FCodeInsert` |
| 3 | 처리기가 `gtk_spin_button_update` 를 직접 부르면 쓴 숫자가 친 글자로 온다 | 소스: 위젯셋의 `GetValue` 는 `update` 를 부르지 않는다(주석에 이유). LCL 코드로는 그 길이 없다 | ⏭️ 따르지 않음 — N-285 |
| 4 | 코드가 캐럿을 정한 직후 사용자가 Shift+Right 로 선택하고 다른 프로그램이 PRIMARY 를 가져가면 되찾는다 | 소스: 키 누름이 `ReselUntil` 만 지웠다 — 맞다. 재현하지 않았다 | ✅ 채택 — 키·마우스 누름이 `CodeAt` 도 지운다 |

수정분은 다시 보내지 않았다 — 수정 뒤 측정을 다시 하고 관문 k17 로 확인했다.

### 수정 후보(N-283·N-284) 구현 교차 검토 (codex 1회, 2026-12-27) — 7건

내 오류 먼저: (1) N-284 를 기록할 때 "탭 줄에서 Tab 이 qt5 와 다르다"고 적었다 — 앞 단계의 키로 포커스가 달라진 상태를 비교한 것이었다(전용 하네스로 다시 재어 정정). (2) N-284 의 첫 구현은 Shift·Alt 가 붙은 화살표를 뺐다 — qt5 를 재지 않고 정한 것이었고, 재 보니 qt5 는 넘긴다(고침). (3) `pcset.sh` 가 25개를 한꺼번에 띄워 하나가 X 서버를 못 얻었다(`PROCEXIT 1`) — 그것을 qt5 와의 차이로 읽을 뻔했다(로그를 열어 보고 다시 돌림).

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | `OnKeyPress` 가 지운 Space 가 목록에 그대로 간다 | 소스: 팝오버 콜백은 key-down 단계의 결과만 본다 — 맞다. 측정(`cbx.sh` 1·2, 두 종류 콤보): 지운 경우와 아닌 경우의 결과가 같고 qt5 와도 같다 | ⚖️ 사실이나 보이는 차이 없음 — N-289 ④ |
| 2 | `AutoDropDown` + `ArrowKeysTraverseList=False` 면 첫 Down 이 사라진다 | 측정(`cbx.sh` 3): qt5 도 첫 Down 이 사라진다(편집형: 둘 다 Down·Down·Return → "two") — LCL 공통 코드가 그 키를 지운다 | ❌ qt5 와 같음 |
| 3 | `OnCloseUp` 이 메시지를 돌리면 Return 이 고름 보고보다 먼저 온다 | 측정(`cbx.sh` 4·6): 맞다 — key-down 과 뗌이 처리기 안에서 온다. 충돌은 없다 | ⚖️ 사실 — N-289 ① |
| 4 | `OnSelect` 가 목록을 다시 열면 미뤄 둔 Return 이 그것을 닫는다 | 측정(`cbx.sh` 5): qt5 도 닫힌다(둘 다 `dropped=False`) | ❌ qt5 와 같음 |
| 5 | `OnSelect` 가 `Style` 을 바꾸면 Return 의 key-down 이 버려진다 | 소스: `DetachEvents` 가 소스를 없앤다 — 맞다. 재현하지 않았다 | ⏭️ N-289 ② |
| 6 | `OnCloseUp` 이 포커스를 옮기면 뗌이 다른 컨트롤에 가고 다음 누름이 반복으로 표시된다 | 소스: 누름과 뗌 사이에 포커스가 바뀌는 모든 경우의 일이다(Tab 도 같다) — 이번 변경의 것이 아니다 | ⏭️ 전부터 |
| 7 | `OnKeyDown` 이 `ShowTabs := False` 를 해도 Right 가 쪽을 넘긴다 | 측정(`pc2.lpr` `PC_HIDEKD=1`): qt5·gtk2 도 넘긴다(세 위젯셋의 로그가 같다) | ❌ qt5 와 같음 |

채택해서 코드를 바꾼 것은 없다.

### 수정 후보(N-286·N-288) 구현 교차 검토 (codex 1회, 2026-12-27) — 10건

내 오류 먼저: (1) `OnDropDown` 뒤에 `Gtk4IsLiveWidgetPointer` 로 다시 확인하고 콤보 객체를 쓰는 코드를 넣었다 — `OnDropDown` 이 `Style` 을 바꾸면(핸들을 다시 만들면) 같은 주소에 새 객체가 놓여 확인을 통과했고, 편집형은 멈추고 목록형은 GTK 경고가 났다. codex 에 보내기 전에 내 경계 측정(`cbedge.sh` 19·20, 수정 전 바이너리와 비교)에서 잡아, 미리 참조를 잡아 둔 GTK 객체만 쓰도록 바꿨다. (2) 틱 콜백이 닫힌 목록에서 끝나지 않았다(아래 1 — codex 가 찾았다). (3) N-284 뒤에 `reg37.sh` 를 다시 돌리지 않았다(위 "회귀 측정"). (4) 첫 구현은 그 자리에서 스크롤하려 했고(목록에 크기가 없어 안 됨), 다음은 목록의 높이만 봤다(GtkDropDown 은 부모가 0) — 화면으로 보고 고쳤다. (5) `pcset.sh` 를 30개 병렬로 돌려 3개가 X 서버를 못 얻었다 — 8개씩 묶어 돌리게 고쳤다.

| # | codex 주장 | 내 검증 | 판정 |
|---|---|---|---|
| 1 | 틱 콜백이 닫힌 팝업에서도 남는다(크기가 0 이면 계속 프레임을 요청) | 측정(임시 출력, `CB_FLASH`: 열자마자 닫기): 닫힌 뒤 약 3초 동안 unmapped 상태로 171회 불렸다 | ✅ 채택 — map 되지 않은 목록이면 콜백이 끝난다. 다시 재서 1회 |
| 2 | 틱이 올 때까지 항목이 끼어들면 저장한 위치가 낡는다 | 소스상 맞다. 재현하지 않았다(한 프레임 사이의 일) | ⏭️ N-290 ⑥ |
| 3 | 목록형을 다시 열 때 팝업 모델의 선택이 바뀌어 `selection-changed` 가 난다(미리보기 뒤 Escape) | 측정(Down·Down·Escape·F9·Return): 다시 열 때 LCL 이벤트가 더 생기지 않는다. 결과는 수정 전 "three", 수정 후 "two" = qt5 — 수정 전의 오동작이 없어진 것이다 | ❌ 문제 아님(측정) |
| 4 | 줄을 만드는 동안 `OnMeasureItem` 이 불리고, 그것이 목록을 닫을 수 있다 | 소스상 그 길이 있다. 재현하지 않았다 | ⚖️ 액션 뒤에 map 여부를 다시 본다(한 줄) — N-290 ⑦ |
| 5 | 같은 위치의 `list.select-item` 은 알림을 내지 않고, `(ubb)` 가변 인자 호출은 맞다 | 측정: 열 때 `OnChange`·`OnSelect` 가 더 오지 않는다(3 의 로그), 40개 목록의 25번째에서 Down → 26번째 | ✅ 일치 |
| 6 | GTK 검색(필터)을 켠 목록형이면 위치가 어긋난다 | `grep enable_search` — 위젯셋에 없다(0건) | ⏭️ 해당 없음 |
| 7 | 마우스로 열면 목록이 포인터 밑에서 스크롤되어 미리보기가 바뀔 수 있다 | 측정(`CB_CLICKOPEN`, 40개·25번째): Return → 25번째, Down·Return → 26번째 — qt5 와 같다 | ❌ 측정상 없음 |
| 8 | 다시 열 때는 높이가 이미 있어 새 줄의 배치 전에 스크롤할 수 있다 | 화면: 0번째를 고르고 다시 열기, 39번째를 고르고 다시 열기 — 둘 다 현재 항목이 보인다(두 종류 콤보) | ❌ 측정상 없음 |
| 9 | 탭 줄에서 죽은 키 조합이 문자가 되지 않는다 | 소스: 단추와 같은 규칙이다. 재지 않았다 | ⏭️ N-291 ② |
| 10 | 탭 줄의 Space 가 GTK 의 `select-page` 바인딩에 간다 | 측정(`pcset.sh` 26·32, 탭이 위·왼쪽): 쪽과 포커스가 qt5 와 같다 | ❌ 측정상 차이 없음 |

쪽 안의 편집란이 자기 입력기를 그대로 쓴다는 codex 의 확인은 측정과 맞다(`pcset.sh` 29: 수정 전과 같은 줄).

### 수정 후보(N-290·N-291) 구현 교차 검토 (codex 1회, 2026-12-28) — 7건

"내 확인"은 이 세션에서 직접 연 소스·직접 돌린 측정이다. 내 오류였던 것(먼저): 2번 — 그리고 그것을 가린 **내 측정 오류**: `cbta.sh` 19·46 의 `CB_EATCH=t` 는 숫자가 아니라서 하네스가 문자를 지우지 않았다. 그 결과를 "문자를 지워도 qt5 는 찾는다"로 읽고 그대로 구현했었다(`CB_EATCH=116` 으로 고쳐 다시 쟀다). 3번도 내 오류다.

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | 쪽 안의 편집란에서 Alt+글자: 새 포커스 옮김이 부른 `OnExit` 가 대상 쪽을 `TabVisible := False` 하면 GTK 의 'switch-page' 기본 처리기가 없어진 쪽을 찾는다 | `pc2` 에 `PC_EXITHIDE`·`PC_EXITFREE`·`PC_CHGHIDE` 를 넣어 측정: 세 경우 모두 프로그램이 끝나지 않았다(40초 제한에 걸림, 로그가 `CHANGE` 줄에서 끊김). `PC_CHGHIDE`(`OnChanging` 안에서 숨김)는 이번에 바꾼 줄을 지나지 않는 경로이고, 수정 전 소스(s40)로 만든 바이너리도 탭 클릭·Ctrl+PageDown 에서 똑같이 끝나지 않았다. `gtk-4.6.9/gtk/gtknotebook.c` `gtk_notebook_real_switch_page` 가 `gtk_notebook_find_child` 결과를 확인 없이 쓴다 | ✅ 채택 — 사용자 코드 뒤에 `page_num` 으로 확인하고 없으면 그 방출을 멈춘다. 다시 측정(3 경우 × Alt+글자·탭 클릭·Ctrl+PageDown): 9개 모두 정상 종료. 증상은 지적(널 참조)과 달리 멈춤이었다 |
| 2 | `OnUTF8KeyPress` 에서 `UTF8Key := ''` 로 문자를 지워도 글자 찾기가 돈다(`GtkEventKey` 는 True 를 돌려주지만 `Handled` 는 False) | `cbta.sh` 57·58(`CB_EATU8`)과 고친 19·46(`CB_EATCH=116`): qt5·gtk2 는 그대로, gtk4 는 "two" 를 골랐다. `TGtk4Widget.GtkEventKey` 의 문자 부분이 지워진 문자에 `Result := True` 로 나가는 것 확인 | ✅ 채택 — 두 호출 자리 모두 `GtkEventKey` 의 결과가 True 면 찾지 않는다. 다시 측정: 네 개 모두 qt5 와 같다 |
| 3 | `keyval > $FFFF` 에서 끊어 유니코드 키심(`$01xxxxxx`)의 글자를 찾지 못한다 | `gtk-4.6.9/gdk/gdkkeyuni.c` `gdk_keyval_to_unicode`: `(keyval & 0xff000000) == 0x01000000` 이면 아래 24비트를 돌려준다; 표에 없는 다른 값은 0. 측정은 못 했다 — Xvfb 에서 `xdotool key U1EAF`/`abreveacute` 는 qt5·gtk4 어느 쪽에도 키가 오지 않았다 | ⚠️ 채택(읽기만, 측정 없음) — 그 줄을 뺐다(0 이면 어차피 나간다) |
| 4 | "aardvark","aachen" 에서 `a`,`a`: 둘째 `a` 뒤 "aa" 가 아직 "aachen" 에 맞는데 다음 줄로 넘어가 "aardvark" 로 돌아간다 | `cbta.sh` 61·62·71: qt5 도 똑같이 "aachen" → "aardvark" 로 간다(같은 글자를 거듭 치면 다음 줄부터 — 그 규칙을 따른 것) | ❌ 기각 — 기준(qt5)과 같다 |
| 5 | 닫힌 편집형에서 끝 항목을 고르고 글을 목록에 없는 것으로 바꾼 뒤 PageDown: 공개 `ItemIndex` 는 −1 인데 옛 색인에서 더해 끝에서 멈춘다 | `cbta.sh` 63·65(끝 항목), 64·66·72(가운데): qt5 도 끝 항목에서는 아무 일 없고, 가운데에서는 옛 색인의 다음/앞 항목으로 간다. 다섯 개 모두 gtk4 = qt5 | ❌ 기각 — 기준과 같다 |
| 6 | `AutoDropDown` 이면 `TCustomComboBox.KeyDown` 이 먼저 목록을 열어 PageDown 이 항목을 옮기지 않는다 | `lcl/include/customcombobox.inc` `TCustomComboBox.KeyDown`(PageUp/PageDown/Up/Down/글자에서 `DroppedDown := True`) 확인. `cbta.sh` 67–70: qt5 도 열기만 하고 항목은 그대로 | ❌ 기각 — 사실관계는 맞으나 기준과 같다(N-292 ⑦ 에 적음) |
| 7 | 그리스어 "ΟΣ" 를 `ος` 로 찾지 못한다(소문자화가 끝 시그마를 맞추지 않는다) | 재지 않았다(그 글자를 Xvfb 에서 넣는 길을 만들지 않음) | ⏭️ 미검증 — N-292 ④ 에 적음 |

### 수정 후보(N-292·N-293·N-294) 구현 교차 검토 (codex 1회, 2026-12-28) — 5건 + 범위 메모 2건

"내 확인"은 이 세션에서 직접 연 소스·직접 돌린 측정이다. 내 오류였던 것(먼저): 2·3·4번은 내 구현의 빠진 곳이다. 그 밖에 검토 전에 스스로 잡은 내 오류 둘 — `FindNextControl` 이 protected 라 빌드가 깨졌는데 그 상태로 측정을 한 번 돌렸고(결과는 버리고 다시 쟀다), 탭 누름 처리의 첫 구현은 큐 항목이 자기 자신과 일치해 아무 일도 하지 않았다(측정에서 변화가 없어 찾았다).

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | `SetPageIndex` 안의 새 포커스 옮김이 부른 `OnExit` 가 탭 컨트롤의 핸들을 다시 만들면, 부른 쪽(`gtk4wscomctrls.pp`)이 `finally` 에서 없어진 래퍼의 `EndUpdate` 를 부른다 | `gtk4wscomctrls.pp` 의 `ANoteBook.BeginUpdate; try ANoteBook.SetPageIndex(ANative); finally ANoteBook.EndUpdate; end;` 확인 — 사실이다. 다만 수정 전에도 코드로 쪽을 바꾸는 도중 `OnExit` 가 불렸다(s41 로그 `pcset.sh` 44: `pg2` 뒤에 `EXIT e0`) — 그때 핸들을 다시 만드는 경우는 재지 않았다 | ⚖️ 사실, 이번에 생긴 경로라고 확인하지 못함 — 변경 없음, N-295 ⑦ 로 기록 |
| 2 | 미뤄 둔 마우스 **이동** 항목은 새 필드 `NbPage` 를 채우지 않는데, 뒤에서부터 훑는 루프가 종류를 보기 전에 그 값을 읽는다 | 이동을 큐에 넣는 자리가 `DoFocus`·`IsWindow`·`CtxAtPress` 만 채우는 것 확인(`New` 는 0 으로 채우지 않는다) | ✅ 채택 — 이동 항목도 `NbPage := -1`, 루프는 누름 종류의 항목만 본다 |
| 3 | 부른 쪽이 GTK 색인을 미리 구해 넘기는데, `OnExit` 가 다른 탭을 숨기면 그 색인이 다른 쪽을 가리킨다 | 부른 쪽이 `page_num` 으로 `ANative` 를 구한 뒤 넘기는 것 확인 | ✅ 채택 — 포커스를 옮기기 전에 대상 쪽 위젯을 잡아 두고, 뒤에 `page_num` 으로 다시 구한다(없으면 그만둔다). 측정(`PC_EXITHIDE`, e0 에서 `pg2`): OnExit 가 쪽 1 을 숨겨도 쪽 2 가 되고 포커스는 e2(qt5 도 쪽 2). 고치기 전 값은 재지 않았다 |
| 4 | 한 번에 처리되는 큐에 탭 누름과 그 뒤의 다른 곳 누름이 같이 있으면, 탭 쪽 처리가 뒤 누름의 포커스 대상을 지운다. 탭 넘김 화살표를 눌러도 쪽이 바뀌므로 같은 처리를 탄다 | 루프가 큐 전체에서 노트북 항목을 찾던 것 확인. 화살표: `gtk-4.6.9/gtk/gtknotebook.c` `gtk_notebook_do_arrow` 가 `gtk_notebook_change_current_page` 를 부른다 | ✅ 앞부분 채택(읽기만 — 두 누름을 한 번에 넣는 측정은 못 했다) — 큐의 **마지막 누름**의 대상이 노트북일 때만. 화살표는 그대로 두고 N-295 ⑤ 로 기록 |
| 5 | 콤보의 선택 보호가 일반 `SelLength` 대입에도 걸리는데, 마우스 누름이 보호를 끝내는 것은 `TGtk4Entry` 뿐이다 — 자동완성 직후 글 끝을 누르면 지워진 선택이 되살아날 수 있다 | 누름 처리에서 `TGtk4Entry(ACtl).FSel.ReselUntil := 0` 만 있는 것 확인. 보호 시간은 200 ms | ⚠️ 채택(읽기만 — 200 ms 안의 누름은 재지 못했다) — 콤보에 대한 누름도 보호를 끝낸다 |
| 메모 | 편집형 콤보에서 Home/End 는 여전히 글 안의 이동이다 | qt5 도 같다: `cbmod.sh` 22·24, `cbmod2.sh` 19·20·23·24 가 qt5 와 같다 | ❌ 고칠 것 없음 |
| 메모 | Ctrl+Alt 문자 변환은 공용이라, 단추의 문자 처리기가 Ctrl+Alt+A 에 #1 을 받게 된다 | 측정: 단추·편집란·메모에 포커스를 두고 Alt+Ctrl+G, Ctrl+G, Alt+G, Alt+Ctrl+Shift+G — `OnKeyPress`/`OnUTF8KeyPress` 로그가 수정 전과 0줄 차이(시스템 키는 `OnKeyPress` 를 내지 않는다; qt5 도 내지 않는다) | ❌ 측정으로 반증 |

### 수정 후보(N-295) 구현 교차 검토 (codex 3회, 2026-12-28) — 10건 + 8건 + 7건

"내 확인"은 이 세션에서 직접 연 소스·직접 돌린 측정이다. 내 오류였던 것(먼저):

- **2차 검토를 반영하다가 회귀를 만들었고 codex 가 아니라 내 측정이 잡았다**: 탭 누름 뒤 포커스를 맞추는 단계에서 "LCL 이 이미 고른 컨트롤이 있으면 그리로"의 조건을 좁히다가, 포커스가 탭 컨트롤 **밖**에 있을 때 탭을 누르면 포커스가 밖에 그대로 남았다(`pcy.sh` 47, `pcset.sh` 41·42). 그 상태로 관문을 시작했다가 수정 전(s42) 대비 "의도한 차이" 목록만 보고 넘어간 것이 잘못이었다 — 차이가 난 시나리오 번호는 같았고 내용이 달랐다. qt5 와의 상태 줄 비교를 다시 돌려 찾았고, 관문을 멈추고 고쳤다(맞출 컨트롤을 넘겨받는 방식). 그 뒤로 회귀 확인에 qt5 대비 비교를 넣었다.
- ④(탭 줄 없는 쪽 바꿈)의 구현을 두 번 틀렸다(보이는 포커스 비움 → 포커스가 숨겨진 쪽에 남음; LCL 이 고를 것이라는 가정 → LCL 은 이미 `ActiveControl` 을 비운 뒤였다). 측정으로 찾았다.
- 1차 1·2·4·5·6·7번, 2차 4·5·6·7·8번, 3차 5·7번은 내 구현의 빠진 곳이었다.
- "노트북이 창에 없으면 방출을 멈춘다"는 처음 생각은 틀렸다 — 창에 붙기 전의 노트북에 첫 쪽이 들어갈 때도 'switch-page' 가 난다. 처리기에 들어올 때 창에 있었던 경우로 좁혔다.

**1차 (첫 구현)**

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | 보류한 창 포인터를 참조 없이 들고 있다가 뒤에 쓴다 | `Gtk4IsWidget` 이 인스턴스 메모리를 읽는 것(`gtk4procs.pas`) 확인 | ✅ 채택 — `Gtk4TabFocusHeldWin` 이 참조를 쥔다 |
| 2 | `set_current_page` 뒤 `FocusFirstOfPage` 전에 래퍼가 없어질 수 있고, 부른 쪽이 `EndUpdate` 를 부른다 | 부른 쪽(`gtk4wscomctrls.pp` `SetPageIndex`)의 `try … finally ANoteBook.EndUpdate` 확인 | ✅ 채택 — 다시 확인한 뒤 진행, 부른 쪽은 래퍼가 그대로일 때만 `EndUpdate` |
| 3 | 단축 문자 처리기가 LCL 키 처리를 부른 뒤 대상이 없어질 수 있다 | 단축 문자가 아닌 Alt+Shift+X 도 같은 `GtkEventKey` 길이다(같은 위험, 새 길 아님) | ⚖️ 변경 없음 |
| 4 | 체크 상자로 포커스를 옮기는 도중 `OnExit` 가 그 체크 상자의 핸들을 다시 만들면 옛 위젯이 눌린다 | 측정(`PC_EXITRECCHK`, `pcy.sh` 52·53): 고친 뒤 qt5 와 같은 줄 | ✅ 채택 |
| 5 | 포커스 맞추기가 다른 창으로 간 LCL 포커스를 되가져올 수 있다 | `Gtk4CurrentFocusInWindow` 로 가를 수 있음을 확인 | ✅ 채택(읽기만) |
| 6 | GTK 가 고른 컨트롤(위치 순)과 LCL 이 고른 것(탭 순서)이 다르면 여분의 Enter/Exit | 측정(`PC_TABORD`, 49·50·51): 고치기 전 두 컨트롤을 오갔고 고친 뒤 없다 | ✅ 채택 — 노트북 **안**으로 가는 GTK 의 포커스도 보류 |
| 7 | 탭 줄 없는 길에서 포커스를 비운 뒤 그만두면 LCL 은 포커스가 있는 줄 안다 | 코드 경로 확인 | ✅ 채택(읽기만) — 비어 있으면 그때 알린다 |
| 8a | Alt+Shift 인데 이 창에 LCL 포커스가 없으면 GTK 방식으로 눌린다 | 의도한 것(전달할 대상이 없다) | ⚖️ 변경 없음 |
| 8b | 한 바이트가 아닌 단축 문자는 LCL 이 맞추지 못한다 | `AChar := AEventString[1]; CharMsg.CharCode := Word(AChar);`(`gtk4widgets.pas` — 첫 바이트만)와 `IsAccel`(`forms.pp`) 확인 | ✅ 채택 — 33..126 만 LCL 로(나머지는 GTK 그대로, N-296 ⑦) |
| 9 | 탭 누름 도중 누른 쪽이 없어지면 GTK 의 누름 처리기가 그 기록을 읽는다 | `gtk_notebook_gesture_pressed` 가 신호 뒤에 `page` 를 쓰는 것 확인 — 수정 전에도 같다 | ⚖️ 전부터 — N-296 ② |
| 10 | 거절한 `OnChanging` 뒤의 idle 이 참조 없는 포인터를 본다 | `g_idle_add(@BackNoteBookSignal, Widget)` 확인 — 수정 전에도 같다 | ⚖️ 전부터 — N-296 ③ |

**2차 (1차 반영 뒤)**

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | (1차 9번과 같은 것) | 위와 같음 | ⚖️ 전부터 |
| 2 | 탭 줄 없는 길의 `OnEnter` 가 탭 컨트롤을 없애면 LCL 쪽이 이어서 쓴다 | `TCustomTabControl.InternalSetPageIndex`(`customnotebook.inc`)가 `DoSendPageIndex` 뒤에 `GetActivePageComponent` 를 부르는 것 확인 — LCL 자신의 `MaybeSelectFirstControlOnPage` 도 같은 자리에서 `OnEnter` 를 부른다 | ⚖️ 같은 종류의 위험이 LCL 에 이미 있음 — 변경 없음 |
| 3 | 보류와 맞추기 사이에 다른 코드가 LCL 포커스를 읽으면 옛 값이다 | 메인 루프 한 바퀴 안이고 맞추기는 반드시 돈다 | ⚖️ 변경 없음 |
| 4 | 탭 줄 없는 길의 "알리지 않음"이 전역이라 그 사이 다른 창의 포커스 변화도 삼킨다 | `Gtk4WindowFocusWidgetCB` 확인 | ✅ 채택 — 그 창의, 포커스가 빈 통지만 |
| 5 | 맞추기에서 `SetFocus` 뒤 창을 다시 확인하지 않는다 | 코드 확인 | ✅ 채택(읽기만) |
| 6 | 보류한 창을 바꿀 때 옛 참조를 먼저 놓는다 | 코드 확인 | ✅ 채택(읽기만) — 새 것을 넣고 옛 것을 놓는다 |
| 7 | `OnChanging` 이 핸들을 다시 만들면 `OnExit` 때와 같은 `Gtk-CRITICAL` | 측정(`PC_CHGINGREC`, 57·58·59): 고치기 전 stderr 1줄씩, 고친 뒤 0 | ✅ 채택 |
| 8 | 포커스를 옮기는 도중 `OnExit` 가 체크 상자를 비활성화해도 눌린다 | 측정(`PC_EXITDIS`, 60): 고친 뒤 눌리지 않는다. **qt5·gtk2 는 누른다**(LCL 의 `DialogChar` 가 다시 확인하지 않는다) | ⚖️ 채택하되 qt5 와 다르다 — 비활성화된 컨트롤을 누르지 않는 쪽을 택했다(N-296 ⑤) |

**3차 (2차 반영과 회귀 수정 뒤)**

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | `OnChange`(나중 처리기)가 쪽을 없애거나 노트북을 창에서 떼면 GTK 기본 처리기가 그것을 쓴다; 누름 처리기의 쪽 기록 | 두 Pascal 처리기가 GTK 기본 처리기보다 먼저 도는 것, 수정 전에도 같은 것 확인 | ⚖️ 전부터 — N-296 ② 에 더함(재지 못함) |
| 2 | (1차 10번과 같은 것) — 거절 분기가 새 창 확인보다 앞이다 | `g_idle_add` 줄 확인 | ⚖️ 전부터 — N-296 ③ |
| 3 | 미룬 마우스 처리기 안에서 연 모달 폼의 탭을 누르면 보류가 꺼져 있다 | `Gtk4TabPressHoldsFocus` 가 처리 중(`Gtk4ProcessingDeferredEvents`)이면 나가는 것 확인. 그 경우는 수정 전(여분의 Exit/Enter)과 같아진다 | ⚖️ 사실 — 변경 없음, N-296 ⑨ |
| 4 | `OnChanging` 안의 `ProcessMessages` 가 누름을 먼저 비우면 보류·첫 컨트롤 고르기가 빠진다; 쪽 안에 포커스가 있을 때 노트북이 중간에 포커스 메시지를 받는다 | 앞: 큐가 비면 그 누름의 처리가 없는 것 확인(재지 못함). 뒤: N-291 의 의도한 앞 단계이고 LCL 의 OnEnter/OnExit 줄에는 나타나지 않는다(`pcy.sh` 48) | ⚖️ 앞은 N-296 ⑨, 뒤는 의도 |
| 5 | 탭 줄 없는 길이 다시 들어오면(다른 창) 안쪽이 바깥의 보류를 지운다 | 코드 확인 | ✅ 채택(읽기만) — 앞의 값을 되돌린다 |
| 6 | (2차 2번과 같은 것) | 위와 같음 | ⚖️ 변경 없음 |
| 7 | `OnExit` 가 체크 상자를 **숨기면** 숨겨진 것이 눌린다 | 측정(`PC_EXITHIDECHK`, 61): 고치기 전 `CLICK chk`, 고친 뒤 없음. **qt5·gtk2 는 누른다** | ⚖️ 채택하되 qt5 와 다르다(8번과 같은 판단, N-296 ⑤) |
| 확인 | "맞출 컨트롤(`AWanted`)은 쓰기 전에 살아 있는지 본다" | `Gtk4OwnerFocusable` 이 `Gtk4IsLiveWidgetPointer` 부터 보는 것 확인 | ✅ 사실 |
| 확인 | 참조 수·큐 항목 사용·컴파일 | 빌드 오류 0, 큐 항목(`Info`)을 루프 뒤에 쓰지 않는 것 확인. 참조 수는 읽기만 | ⚠️ 참조 수는 읽기만 |

### 수정 후보(N-296) 구현 교차 검토 (codex 2회, 2026-12-28) — 11건 + 4건

"내 확인"은 이 세션에서 직접 연 소스·직접 돌린 측정이다. 내 오류였던 것(먼저):

- **④ 의 보호를 넓히다가 회귀를 만들었고 교차 검토 전에 내 측정(`psel.lpr`)이 잡았다**: 편집란이 메모의 선택과 프로그램이 PRIMARY 에 넣은 글을 도로 빼앗았다(24번 모두; 수정 전에는 없던 일).
- 큐를 비우는 루프가 다음 항목 번호를 처리기를 부르기 **전에** 정해, 처리기가 큐를 비우면 `EListError` 가 났다(36·37). 측정으로 찾았다.
- 1차 3번·4번은 내 첫 구현이 수정 전보다 나빠진 곳이었다(83 의 여분 Exit/Enter, 86 의 포커스). 2차 1번은 1차 2번을 고치며 새로 만든 결함이었다. 2차를 반영하려고 관문을 한 번 멈추고 다시 시작했다.
- 하네스의 잘못으로 버린 측정이 두 번 있다: 빌드가 실패했는데 옛 실행 파일로 잰 것, 대화상자를 닫지 못해 중간에 끝난 53–55. 둘 다 고친 뒤 다시 쟀다.

**1차**

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | 쪽을 뺐다 다시 넣으면 옛 기록을 바로 놓는다 | LCL 은 쪽을 뺄 때 핸들(위젯)도 없앤다 — 측정 80–82: 새 위젯이라 그 순서는 생기지 않는다 | ⚖️ 그 순서는 없음. 비교를 기록으로 하는 것은 채택 |
| 2 | 기록을 놓는 idle 이 안쪽 메시지 루프에서 먼저 돌 수 있다 | idle 은 가장 가까운 루프에서 돈다(읽기). 실제로 닿는 순서는 만들지 못했다 | ✅ 채택(읽기만) — `g_main_depth` 를 본다 |
| 3 | `OnChange` 가 다른 쪽으로 간 뒤 옛 쪽을 지우면 알아채지 못한다 | 측정 83·84: 맞다, 포커스가 `pc` 로 갔다. 고친 뒤 `e3` | ✅ 채택 — LCL 의 현재 쪽과 비교(`Gtk4NoteBookWentOn`) |
| 4 | 쪽 바꿈이 겹치면 안쪽 것만 보호된다 | 측정 85·86: 맞다. 고친 뒤 모달 폼 안의 줄이 수정 없는 단독 실행과 같다 | ✅ 채택 — 모두 본다(`Gtk4PageSwitches`) |
| 5 | `OnChanging` 이 노트북을 `Free` 하면 LCL 이 해제된 객체를 읽는다 | `customnotebook.inc` 의 `TCN_SELCHANGING` 분기(`CanChangePageIndex` 뒤 `ControlState`) 확인 | ⚖️ 사실, LCL 공통 — N-297 ③ |
| 6 | 큐 항목이 같은 주소의 새 래퍼로 갈 수 있다 | 코드 확인. 같은 컨트롤의 새 래퍼로 가는 것은 괜찮다(누름의 짝인 놓음) | ✅ 채택(읽기만) — LCL 컨트롤을 함께 비교 |
| 7 | GTK 가 스스로 만든 선택은 주인을 몰라 되찾기를 막지 못한다 | `Gtk4SelHoldNotify` 의 호출 확인 — 이번에 넓힌 조건 때문에 새로 생긴 길이다 | ✅ 채택(읽기만) — 그 길에서는 넓힌 조건을 쓰지 않는다 |
| 8 | `Recaret` 길도 메모의 선택을 가져갈 수 있다 | 코드 확인 — 수정 전에도 같다 | ⚖️ 전부터 — N-297 ④ |
| 9 | 단추 둘과 탭이 섞이면 탭이 순환에서 빠진다 | 측정 87·88: qt5 도 탭·정적 글로 돌아가지 않는다. gtk4 가 qt5 와 같다 | ❌ 기각 — 기준(qt5)과 같은 동작 |
| 10 | 레이블의 신호를 끊지 않는다 | `DestroyWidget` 은 `FWidget` 만 끊는 것 확인 | ✅ 채택(읽기만) — `DetachEvents` |
| 11 | 끝날 때 큐에 남은 참조가 샌다 | `finalization` 의 `FreeAndNil` 확인 — 프로세스가 끝나는 때다 | ⏭️ 변경 없음 |

**2차 (1차 반영분만)**

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | 깊이 0 에서 건 제한 시간은 끝나지 않는다(콜백 자신이 1) | 코드 확인 — 맞다. 닿는 길은 찾지 못했다 | ✅ 채택(읽기만) — 최소 1 |
| 2 | 기다림 판정이 주소만 본다 | 코드 확인 | ✅ 채택(읽기만) — LCL 컨트롤도 비교 |
| 3 | 포커스 단계의 두 포인터가 처리기 뒤에 다시 확인되지 않는다 | `FocusTarget` 은 처리기가 돈 경우 `nil` 이 된다. `TabNB` 는 맞다 | ⚖️ `TabNB` 만 채택(읽기만) |
| 4 | 그룹 상자의 캡션을 비우면 옛 레이블의 신호가 남는다 | 레이블은 프레임만 쥔다 — 비우면 없어진다 | ❌ 변경 없음 |

### 콤보의 F4 · 실행 취소 · N-222 구현 교차 검토 (codex 1회, 2026-12-28) — 6건

"내 확인"은 이 세션에서 직접 연 소스·직접 돌린 측정이다. 내 오류였던 것(먼저):

- **1번은 이번 구현의 결함이다.** 줄을 만들 때 도는 `OnMeasureItem` 이 목록을 없애면 호출한 쪽이 없어진 래퍼를 계속 썼다.
- 시험 프로그램의 컴파일이 실패했는데 옛 실행 파일로 잰 것을 한 번 버렸다. `build.sh` 가 이제 옛 실행 파일을 지우고 실패를 알린다.

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | `KeyboardRow` 뒤에 `TypeAheadKey` 가 없어진 래퍼로 불린다 | `Gtk4KeyPressedCB` 의 `KeyLeftByLCL … or (… TypeAheadKey …)` 확인 — 맞다. valgrind 로는 드러나지 않았다(FPC 의 메모리 관리자는 valgrind 가 보지 못한다) | ✅ 채택(읽기만) — 없어졌으면 True |
| 2 | 미룬 기록 비우기가 그 사이 친 글자의 기록까지 지운다 | `Gtk4UndoClearCB` 의 재시도 확인. 처리기 안의 메시지 루프가 있어야 생긴다 | ⚖️ 사실, 변경 없음 — N-299 |
| 3 | Shift+이동이 옛 기준 줄에서부터 고른다 | 측정 `ext-20`: qt5 도 2–5 를 고른다(gtk2 는 4–5) | ❌ 기각 — 기준(qt5)과 같다 |
| 4 | 줄을 찾지 못해도 표시를 참으로 둔다 | 코드 확인 — 맞다. 실패하면 수정 전 동작이 되고, 실패하는 길은 만들지 못했다 | ⏭️ 변경 없음 |
| 5 | Super+Space 도 먹는다 | `gtklistitemwidget.c` 의 Space 바인딩은 조합 없음·Ctrl·Shift·Ctrl+Shift 뿐 — 맞다 | ✅ 채택 — Super·Hyper·Meta 제외, 측정: 선택 그대로 |
| 6 | 다중 선택 체크 목록의 Space 가 체크하면서 선택을 푼다 | 측정(`checkm`): 누른 줄에서는 수정 전에도 그렇다(`m=4 k=space`). qt5 는 풀지 않는다 | ⚖️ 전부터 — N-299 |

## 6a. 계획서 교차 검토(1회차, 2026-12-23) 판정

codex 회신 34건. "내 확인"은 직접 연 줄이다.

| # | 지적 | 내 확인 | 판정 |
| --- | --- | --- | --- |
| 1 | P1 의 콤보·ListView 는 각각 하나의 설계로 묶을 것. N-03 과 W-35 는 같은 셀 갱신 경로 | `gtk4widgets.pas:13252-13264`, `10708-10747`, `12330-12346`, `gtk4wscomctrls.pp:890-900` | 채택 — P1 설계를 콤보/ListView 두 묶음으로 쓰고 N-03 의 갱신 수단을 W-35 가 재사용 |
| 2 | E-IN-14 는 버튼 대응 수정과 분리 | `gtk-4.6.9/gtk/gtkmain.c:1444-1480`, `gdk/x11/gdkdevice-xi2.c:640-676`(등록부 §N 에서 이미 확인) | 채택 — P5b 로 분리, 격리 재현으로 우회책 증명 뒤 착수 |
| 3 | A-GDI-17, `GetWindowRect`·`GetCursorPos`·작업 영역은 별도 관문 | `gtk4winapi.inc:4576-4623`, `include/wincontrol.inc:4168-4185` | 채택 — P12-f, P12-j 로 이동 |
| 4 | W-27/W-28/E-NT-12 는 페이지 식별 문제로 한 묶음. W-05 는 액션 종류 변경. W-08 이중 배정. I-11 은 재열기 루프 고려 | `include/customnotebook.inc:726,736,1205`, `gtk4wscomctrls.pp:1844-1859`, `gtk4widgets.pas:8930-8949` | 채택 — P8b 신설, W-05/W-08 → P12-b, I-11 → P12-i. I-11 의 재열기 루프(`gtk4wsdialogs.pp:1246-1288`)는 그 묶음 착수 때 확인 |
| 5–13 | P1 항목별 원인 확인과 주의점 | 단계 설계(§5 P1)에서 항목마다 코드로 재확인 | 설계에 반영(§5) |
| 14–17 | P2 항목별 | §5 P2 에서 재확인. N-04 는 식 교체보다 크다는 지적(`SetTopIndex` 가 같은 추정 사용)은 착수 때 확인 | 설계에 반영 |
| 18–20 | P3 항목별. C-CL-03 은 콜백 상태 수명·취소가 필요 | §5 P3 에서 재확인 | 설계에 반영 |
| 21–23 | P4 항목별. 매핑 추가가 pre-dispatch 대상 판정을 바꿈 | §5 P4 에서 재확인 | 설계에 반영 |
| 24–27 | P5 항목별 | §5 P5a/P5b 에서 재확인 | 설계에 반영 |
| 28 | qt5 를 그대로 따르면 안 되는 것: E-IN-12, E-IN-09 의 X 버튼 식별, C-DD-10/12 의 IM 경로, A-GDI-05 의 기준 | `gtk4widgets.pas:5872-5885`; A-GDI-05 는 등록부 실측(qt5 도 틀림) | 채택 — A-GDI-05/06 의 목표는 qt5 값이 아니라 요청 사각형 |
| 29 | W-11 의 캡션 `&` 제거는 표시만 바꾸는 작은 수정. W-21 은 실제 결함 | `gtk4wstrayicon.pas:593-594`, `include/customcombobox.inc:430-437` | 채택 — W-11 을 P8a 로 당김(I-07 의 수명 문제는 P12-i 에 남김), W-21 은 P12-k 에 근거 추가 |
| 30 | E-NT-11 은 지원 보고만 내리면 작다. A-WIN-12 는 A-WIN-11 과 함께 | `ide/frames/editor_multiwindow_options.pas:221`(IDE 가 이 능력값으로 선택 상자를 켬) | 부분 채택 — E-NT-11 을 P8a 로 당김(능력 보고 제거). A-WIN-12 는 기존 `TODO.md` I-L 결정대로 두되 A-WIN-11 착수 때 함께 읽음 |
| 31 | C-CL-07 은 위젯셋 정책 선택일 수 있음. C-CL-02 는 보존 구현이 가능(`gdk_clipboard_store_async`) | 등록부 실측: 파이썬 GTK4 도 같은 결과, 세 위젯셋 모두 미보존 | 기각(범위) — qt5 대비 부족분이 아니다. 보존 구현은 새 기능이라 이 계획에 넣지 않는다 |
| 32 | 처리기 안 변경·행 재사용 측정 필요 | — | 채택 — 원칙 3 추가 |
| 33 | 실기 관문(조합 입력·부드러운 스크롤·창 관리자) | Xvfb 한계는 등록부 §K 에 기록됨 | 채택 — §7 실기 목록으로 |
| 34 | 클립보드 시한은 프로세스 안에서 판정, 반복 복사 자원 측정, 한 DC 를 공유하는 연속 GDI 측정, 미추적 파일 목록 | `example_gtk4_clipmatrix_validation/run.sh` 의 S13(외부 kill) | 채택 — P3·P6 측정에 추가, 원칙 7 보완 |

## 7. 사용자 실기 확인 목록

(구현했으나 Xvfb 로 확정하지 못한 항목을 단계가 끝날 때마다 올린다.)

| 단계 | 확인할 것 | 까닭 |
| --- | --- | --- |
| P1 | 드롭다운 목록 콤보를 마우스로 펼쳐 항목을 고를 때 OnDropDown → OnCloseUp → OnChange → OnSelect 가 한 번씩 오는지 | Xvfb 에서는 팝업 행 클릭이 맞지 않아 키보드로만 측정했다 |
| P2 | 창 관리자가 있는 화면에서 드롭다운 목록(선택 없음)을 펼치고 바로 Enter | 팝업 포커스는 창 관리자 유무에 따라 달라질 수 있다 |
| P2 | 체크 목록·목록 상자의 항목을 실행 중에 정렬/이동할 때 스크롤 위치와 체크 표시 | 스크린샷 1장과 TopIndex 값으로만 확인했다 |
| P3 | 다른 프로그램에서 복사한 긴 글·그림 붙여넣기, IDE 소스 편집기의 가운데 버튼 붙여넣기(PRIMARY) | 클립보드 읽기 경로를 바꿨다. Xvfb 에서는 xclip 만 상대했다 |
| P3 | 붙여넣기 도중 상대 프로그램이 응답하지 않을 때 5초 뒤 풀리는지 | SIGSTOP 으로만 재현했다 |
| P4 | 한글·러시아·프랑스·독일 등 실제 자판에서 Ctrl/Alt 단축키(IDE 포함), 구두점 단축키(Ctrl+/ Ctrl+. Ctrl+;), 데드키·한글 조합 입력 | 키 코드 표와 키맵 조회를 바꿨다. Xvfb 에서는 xdotool 과 setxkbmap 으로만 측정했다 |
| P4 | Wayland 세션에서 Alt+휠, 오른쪽·가운데 버튼을 누른 채 `GetKeyState` 를 쓰는 동작(끌기·힌트), AZERTY 숫자열 단축키 | Wayland 는 실행하지 못했다(N-21, N-22) |
| P4 | 디자이너에서 비라틴 자판 상태의 Ctrl+Z / Ctrl+Y | 판정 함수를 바꿨으나 디자이너 실측이 없다 |
| P5a | 실제 마우스로 더블/트리플 클릭(SynEdit 단어·줄 선택, 목록·트리·그리드 더블클릭, 디자이너에서 컴포넌트 더블클릭), 뒤로/앞으로 버튼, 고해상도 휠·터치패드 스크롤 | 클릭 분류를 LCL 공통 함수로 바꿨다. xdotool 은 휠을 한 스텝씩만 낸다 |
| P5a | 패널·폼에 `OnContextPopup`/`PopupMenu` 를 둔 화면에서 자식 컨트롤 우클릭 | 부모로 올리는 동작이 새로 생겼다 |
| P5b | 뒤로/앞으로 버튼이 있는 마우스로: 편집기에서 뒤로 버튼 → 다른 패널·버튼 클릭 | 첫 클릭이 무시되는 것이 남은 한계(N-34). 처리 방침 결정 필요 |
| P6 | SynEdit(IDE 소스 편집기): 선택·현재 줄·괄호 강조의 배경색, 접기 트리 선, 오른쪽 여백선, 긴 줄 가로 스크롤 뒤 잔상 | 배경색·`ETO_OPAQUE`·펜 위치·`FillRect` 를 바꿨다. 정지 스크린샷 1장으로만 비교했다 |
| P6 | 그리드·오브젝트 인스펙터·트리의 격자선과 포커스 사각형, 스크롤 상자 안의 그래픽 컨트롤(TImage·TShape·TLabel·TBevel)이 스크롤 중 빠지거나 남지 않는지 | `RectVisible`·창 원점·클립 결합을 바꿨다 |
| P6 | 글꼴 대화상자·글꼴 콤보에 글꼴이 나오는지, 굵기 미지정 글꼴의 굵기, 밑줄·취소선 글꼴 | 글꼴 열거가 0개에서 전체로 바뀌었다 |
| P6 | 비트맵에 그린 뒤 화면에 올리는 그림(더블 버퍼 컨트롤, 이미지 목록 합성, 투명색 비트맵 글리프)의 색과 투명 | 비트맵 간 그리기 경로를 바꿨다. 투명색 마스크는 남은 결함(N-40) |
| P7 | 전체 화면(`WindowState := wsFullScreen`) 에서 `wsNormal`, `wsMaximized` 로 돌아오는지. 최대화로 돌아올 때 `OnWindowStateChange` 가 두 번 불리거나 메인 폼이 잠깐 복원되는지 | Xvfb 에 창 관리자가 없어 전혀 측정하지 못했다(N-54·N-55) |
| P7 | 떠 있는 도킹 창(AnchorDocking)·TForm 이 아닌 창이 활성일 때 여는 대화상자가 그 창 위에 뜨는지 | `GetActiveWindow` 가 이제 그런 창을 반환한다 |
| P7 | `Application.Title` 을 실행 중에 바꾸는 프로그램의 메인 창 제목 | 이제 폼 캡션이 유지된다(qt5·gtk2 와 같음) |
| P8a | 정적 텍스트·그룹 상자의 단축 글자: Alt 를 눌렀을 때 밑줄이 보이는지, Alt+글자로 포커스가 옮겨지는지 | 밑줄은 Alt 를 눌러야 그려져 화면 캡처로 보지 못했다(N-63) |
| P8a | 파일 열기/저장 대화상자의 버튼 문구(번역), 포털(Flatpak·GNOME) 대화상자에서도 정상인지 | 기본 문구를 GTK 에 맡겼다. Xvfb 의 GTK 대화상자로만 확인했다 |
| P8a | 색 대화상자에서 고른 색이 그대로 쓰이는지(반투명 색을 고른 경우 포함) | 최상위 바이트를 0 으로 고정했다 |
| P8a | ListView: 실행 중 아이콘 변경, `Checkboxes` 전환, 항목 캡션 편집기(F2/느린 더블클릭)의 위치와 폭 | 편집기 위치가 행 전체에서 라벨 영역으로 바뀌었다 |
| P8a | IDE 컴포넌트 팔레트 옵션(도구 → 옵션 → 컴포넌트 팔레트)의 목록 아이콘 | `DisplayRect(drIcon)` 값이 바뀌었다(계산상 같은 위치, 실행 확인 없음) |
| P8a | 트레이 아이콘 메뉴의 캡션(`&` 가 안 보이는지, `_` 가 든 캡션) | DBusMenu 응답만 측정했다 |
| P8a | 밑줄·취소선 글꼴을 쓴 버튼·체크 상자·목록 | 생성 때는 반영되지 않는 것이 남은 한계(N-62) |
| P8b | IDE: 소스 편집기 탭을 여러 개 열고 닫기(가운데 탭, 마지막 탭, 활성 탭), 닫은 뒤 남은 탭 클릭, 탭 끌어 순서 바꾸기, 편집기 창 분리/합치기 | 닫은 탭이 남던 결함을 고쳤다. Xvfb 에서 메뉴의 "Close Page" 로만 확인했다(N-72) |
| P8b | IDE 종료, 프로젝트 닫기/열기, 옵션 대화상자(탭 많은 창) 열고 닫기에서 경고·멈춤이 없는지 | 노트북 해체 경로는 과거에 종료 멈춤 사고가 있었다. Xvfb 에서 종료 코드 0 만 확인했다 |
| P8b | `TabVisible` 로 탭을 숨겼다 보이는 프로그램, 실행 중 쪽을 만들고 없애는 프로그램 | 탭 제거가 처음으로 실제 동작한다 |
| P9 | 파일 관리자(노틸러스·네모 등)에서 폼으로 파일 끌어 놓기: 원본 파일이 남는지, 커서가 복사 표시인지. 브라우저·다른 Qt/GTK3 프로그램에서 끌어 놓기. IDE 에 소스 파일 끌어 놓기 | 수정 전에는 "이동"으로 협상되어 원본 삭제 지시가 갔다. Xvfb 에서 GTK4 원본으로만 측정했다 |
| P9 | Wayland 세션에서 같은 동작 | X11(XDND)만 측정했다 |
| P10 | 실제 데스크톱(GNOME/X11, 가능하면 KDE·Xfce)에서 IDE 창 배치: 창을 옮기고 IDE 를 다시 켰을 때 같은 자리인지, 켜 둔 채로 창이 조금씩 밀리지 않는지, 창을 끄는 동안 떨림이 없는지 | 위치 지정·추적이 처음으로 동작한다. 격리한 mutter 에서만 측정했다 |
| P10 | 모달 대화상자(옵션, 메시지 상자)가 뜬 상태에서 주 창을 눌렀을 때 대화상자가 위에 남는지, 대화상자 위치가 어색하지 않은지 | 모달 폼이 이제 활성 폼의 transient 다(창 관리자가 부모 가운데에 놓을 수 있음, N-94) |
| P10 | `bsDialog`·`bsSingle` 폼의 크기를 실행 중에 바꾸는 프로그램, `BorderIcons = []` 인 창(작업 대화상자)의 닫기 | 생성 때부터 고정 크기·닫기 없음이 된다(N-86) |
| P10 | 항상 위 창(객체 검사기 옵션 등)과 모달 대화상자, 작업 표시줄에서 최소화/복원할 때 `OnMinimize`/`OnRestore` 를 쓰는 프로그램, 트레이로 최소화하는 프로그램 | 최소화 통지와 ABOVE 가 처음으로 동작한다 |
| P10 | HiDPI(`GDK_SCALE=2`)의 X11 세션에서 창 위치, 다중 모니터에서 둘째 모니터의 창 위치 | 장치 픽셀 가정을 측정하지 못했다(N-89) |
| P10 | Wayland 세션에서 창 표시·모달·최소화에 경고나 멈춤이 없는지 | X11 전용 코드는 디스플레이 형으로 막았으나 Wayland 에서 실행해 보지 못했다 |
| P12-a | 스크롤 상자(TScrollBox·TFrame)를 휠·막대·끌기로 스크롤한 뒤: 안의 TLabel·TImage 클릭, 힌트·팝업 메뉴 위치, Tab 으로 포커스를 옮길 때 자동 스크롤, 끝까지 스크롤되는지. IDE 의 옵션 대화상자(스크롤되는 쪽)·프로젝트 옵션 | `Position` 이 처음으로 네이티브 스크롤을 따라오고 화면 좌표 계산이 바뀌었다. xdotool 로만 측정했다 |
| P12-a | 창 크기를 바꿔 스크롤 막대가 생기고 사라지는 동안 상자 안 배치(오른쪽·아래 맞춤 컨트롤)와 깜박임. 터치패드 관성 스크롤 중·직후의 동작 | 막대가 바뀌면 idle 에서 LCL 에 크기 변경을 알린다. 넘침 되돌림 중에는 프로그램의 스크롤이 덮인다(N-98) |
| P12-a | 그리드·SynEdit·VirtualTree(IDE 메시지 창, 객체 검사기)의 스크롤 범위: 끝까지 가는지, 썸 크기 | `GetScrollInfo` 가 이제 준 값을 그대로 돌려주고 내용 크기를 배치 뒤 다시 잡는다(N-99) |
| P12-b | 주 메뉴: 제목을 열 때 내용이 그때의 상태인지(IDE 의 Window 메뉴 창 목록, Edit 의 실행 취소/붙여넣기 활성 상태, 최근 파일 하위 메뉴), 하위 메뉴가 있는 항목 위에 포인터를 올리거나 눌렀을 때 | 부모 항목의 `OnClick` 이 처음으로 불리고, 열린 하위 메뉴가 그 자리에서 다시 채워진다 |
| P12-b | 드롭다운이 열린 채 ←/→ 키로 옆 메뉴로 갈 때와 중첩 하위 메뉴의 항목을 고른 뒤: 메뉴가 저절로 번갈아 열리거나 옆 메뉴가 열린 채 남지 않는지. 드롭다운의 ↑/↓/Enter, Alt+문자로 메뉴 열기 | Xvfb 에서는 옆 메뉴가 열리는 GTK 동작이 재어졌고(N-105) 키 탐색은 재지 못했다(N-112) |
| P12-b | 체크 표시가 실행 중에 생기는 메뉴 항목(보기 옵션 토글 등), 라디오 그룹, 팝업 메뉴(편집기·트리의 문맥 메뉴)의 하위 메뉴 | 표시가 처음으로 나온다; 팝업의 3단 하위 메뉴는 열린 채로는 갱신되지 않는다(N-106) |
| P12-b | 실행 중에 메뉴를 바꾸는 프로그램(`Form.Menu := 다른 메뉴 / nil`, 데이터 모듈이 가진 주 메뉴) | 메뉴를 떼면 바가 사라지고, `Owner` 가 폼이 아닌 메뉴도 보인다. 클라이언트 높이는 그대로다(N-113) |
| P12-c | 소유자 그리기 목록(`lbOwnerDrawFixed/Variable`)·체크 목록·편집형 소유자 그리기 콤보를 쓰는 프로그램: 행이 그려지는지, 선택·포인터 올림·비활성 상태, 굴리기, 항목 추가/삭제 뒤의 높이 | 처음으로 `OnDrawItem`/`OnMeasureItem` 이 불린다. 화면 밖 행도 그린다(N-114); 격자·가변 높이의 한계는 N-116·N-117 |
| P12-c | 상태 표시줄: IDE 와 응용의 바 높이·글자, 폼을 보이기 전에 패널을 꾸민 바, `psOwnerDraw` 패널 | 표시 전에 준 패널이 처음부터 보인다(전에는 첫 변경 뒤에야). 높이는 25 그대로(N-120) |
| P12-d | `PopupMenu` 나 `OnContextPopup` 이 있는 TEdit·TMemo·편집형 콤보에서 마우스 우클릭(IDE 의 검색란·객체 검사기 값 편집란 포함) | LCL 메뉴가 뜬다(전에는 GTK 의 잘라내기/복사 메뉴만 떴다). 없는 편집란은 전처럼 GTK 메뉴. 우클릭 뒤 캐럿·선택·포커스가 이상하지 않은지 |
| P12-d | 프로그램이 값을 채운 편집란에서 글자를 고치고 Ctrl+Z 를 여러 번 | 채워 준 값까지만 돌아간다(전에는 필드가 비었다). 편집란에서 복사한 뒤 LCL 쪽 붙여넣기(예: 그리드, SynEdit)가 방금 복사한 글자인지 |
| P12-e | 오래 걸리는 작업 중의 모래시계(`Screen.Cursor`): 버튼·편집란·패널 위에서도 보이는지, 끝난 뒤 각 컨트롤의 커서(편집란의 I 자, 손 모양)가 돌아오는지. IDE 의 컴파일·프로젝트 열기 | 전에는 어디에서도 바뀌지 않았다. 덮는 동안 새로 뜬 창은 빠질 수 있다(N-136) |
| P12-e | 마우스 처리기(`OnMouseDown/Up`, 툴바 버튼, 그리드 클릭)에서 여는 모달 대화상자: 버튼이 눌리는지. 대화상자를 여는 클릭 직후 빠르게 또 누른 클릭이 뒤 창에서 실행되지 않는지 | 전에는 그런 대화상자가 마우스 버튼을 받지 못했다 |
| P12-e | 파일 관리자에서 `AllowDropFiles` 폼의 편집란·메모 위로 파일을 끌어 놓기(Wayland 포함) | `OnDropFiles` 가 온다(전에는 경로가 글자로 들어갔다). 그런 폼의 편집란에는 파일이 섞인 드롭이 글자로 들어가지 않는다(N-141) |
| P12-e | 창이 겹친 상태의 도킹·끌어 놓기(IDE 의 도킹, 폼 사이 드래그): 앞에 있는 창이 대상이 되는지. 빠른 누름+끌기로 시작하는 드래그(스플리터, 그리드 열 폭, 디자이너의 컨트롤 이동) | `WindowFromPoint` 가 자식과 앞 창을 돌려준다. 누름보다 먼저 오던 이동이 없어졌다 |
| P12-f | 캔버스에 그린 비트맵을 파일로 저장(`SaveToFile` bmp/png), 클립보드로 복사, 다른 비트맵에 `Assign` | 색이 화면과 같다(전에는 빨강·파랑이 뒤바뀌었다) |
| P12-f | **IDE 툴바·컴포넌트 팔레트의 아이콘 색이 달라졌다**: 이미지 목록에 넣었다가 캔버스로 그리는 그림은 지금까지 빨강·파랑이 뒤바뀌어 보였다(주황 디스켓, 파란 폴더) | 파란 디스켓·노란 폴더 등 원본 PNG 의 색으로 보인다. 다른 위젯셋(qt5)의 IDE 와 같은 색인지 |
| P12-f | 아이콘이 있는 메뉴·ListView·탭·BitBtn·SpeedButton, 창 아이콘(작업 표시줄), 트레이 아이콘, 사용자 커서 | 색이 원본과 같다(위젯으로 넘기는 그림은 전에도 맞았다 — 그대로인지). `.ico`/`.res` 에서 온 창 아이콘은 전에 빨강·파랑이 뒤바뀌어 있었고 이제 바로 보인다. 트레이 아이콘과 사용자 커서는 재지 못했다 |
| P12-f | 투명색(`Transparent := True`)을 쓴 비트맵과 `ImageList.AddMasked` 로 넣은 그림 | 투명색 부분이 비친다(전에는 흰색으로 덮였다). 폭이 4의 배수가 아닌 그림도 보인다 |
| P12-f | `Pen.Mode := pmXor`/`pmNot` 로 그리는 고무줄 선·선택 사각형(직접 그리는 편집기, 그래프 컴포넌트) | 선이 반전되어 보이고 같은 선을 다시 그리면 지워진다(흰 펜·`pmNot`). 임의 색 펜은 근사라 흔적이 남을 수 있다(N-144) |
| P12-f | 해치 무늬 붓(`bsCross` 등)으로 채운 도형 | 무늬 사이로 바탕이 보인다(전에는 흰색) |
| P12-f | `Canvas.SaveHandleState`/`RestoreHandleState`, `SaveDC`/`RestoreDC` 를 쓰는 사용자 그리기 코드(그리드·보고서 컴포넌트) | 복원 뒤 펜·붓·글꼴·글자색이 저장 때로 돌아간다 — 전과 달라 보이는 그림이 있는지 |
| P12-g | **ListView 머리글을 눌렀을 때** `OnColumnClick` 과 `AutoSort` 정렬 | 지금까지 gtk4 에서는 누름이 전혀 전달되지 않았다. 이제 온다 — 머리글 누름으로 정렬하는 프로그램의 동작이 달라진다 |
| P12-g | 탭이 왼쪽·오른쪽이거나 탭을 숨긴(`ShowTabs := False`) 탭 컨트롤의 페이지 배치(IDE 옵션 대화상자 등) | 페이지가 실제 보이는 영역만큼 배치된다. 전에는 언제나 "높이 − 37" 이라 탭을 숨기면 아래 37 픽셀이 비었고 왼쪽·오른쪽 탭에서는 오른쪽이 잘렸다 |
| P12-g | 16 픽셀보다 큰 이미지 목록을 쓴 ListView·탭 | 이미지가 제 크기로 보이고 행·탭이 그만큼 커진다(전에는 16 픽셀로 줄었다) |
| P12-g | `vsList`·`vsIcon` 모양, 하위 항목 이미지, 실행 중 `ShowColumnHeaders`, 열을 앞에 끼우거나 지운 뒤의 내용 | `vsList` 는 머리글 없이 캡션만, `vsIcon` 은 캡션이 줄바꿈되고 칸이 넓어졌다 |
| P12-g | `TabWidth`/`TabHeight` 를 준 PageControl, `ImagesWidth` 를 준 탭 | 값이 적용된다(전에는 무시). 탭이 높아지면 페이지가 그만큼 줄어든다 |
| P12-h | **그리드의 체크 열, IDE 객체 검사기의 Boolean 속성, 그 밖에 `ThemeServices` 로 체크 상자·라디오 단추를 그리는 컨트롤** | 지금까지 gtk4 에서는 상자가 전혀 그려지지 않았다. 이제 보인다(체크·빈 칸·회색·비활성). 상자 크기는 16(전에 알려 주던 값은 14)이라 체크 열의 배치가 조금 달라질 수 있다 |
| P12-h | 툴바 단추의 드롭다운 화살표(IDE 주 툴바의 열기·실행 옆), 그리드 머리글의 정렬 화살표(머리글을 눌러 정렬) | 화살표가 보인다(전에는 없었다). 정렬 화살표는 실제 그리드에서 확인하지 못했다(N-179) |
| P12-h | 스플리터·쿨바(`GrabStyle = gsGripper`)·`TDividerBevel` 의 손잡이 | 점 5개가 보인다(전에는 아무것도 없었다). IDE 의 객체 검사기 위·아래, 주 툴바 띠 사이 |
| P12-h | AnchorDocking 의 머리글(닫기·최소화 단추, 테마 제목 표시줄 모양), 테마 요소로 직접 그리는 서드파티 컨트롤(콤보 단추·편집란 테두리·스핀·진행 막대·스크롤바·트랙바·탭) | 그려진다(전에는 비어 있었다). 모양이 어색한 것이 있는지 — 기호는 직접 그린 도형이다(N-171) |
| P12-i | **트레이 아이콘의 메뉴**(gnome-shell 의 AppIndicator 확장, KDE 등 실제 호스트): 실행 중에 캡션·활성 상태를 바꾸거나 항목을 더하고 빼는 프로그램, `OnPopup` 에서 메뉴를 채우는 프로그램 | 메뉴를 열 때 지금의 내용이 보인다(전에는 아이콘을 보일 때의 내용). `OnPopup` 이 온다. 호스트에 따라 처음 한 번 옛 내용이 보였다가 바뀔 수 있고, 비어 있다가 `OnPopup` 에서 채우는 메뉴는 열리지 않을 수 있다(N-180) — 그런 경우를 알려 주세요 |
| P12-i | 파일 열기·저장·폴더 선택 대화상자의 `OnShow`(포털을 쓰는 환경 포함) | 이제 온다. 포털에서는 창이 보이기 조금 전에 올 수 있다(N-189) |
| P12-i | 저장 대화상자에 경로가 붙은 `FileName` 을 주는 프로그램(IDE 의 "다른 이름으로 저장" 포함) | 그 파일의 폴더에서 열린다(전에는 `InitialDir` 나 현재 디렉터리) |
| P12-i | **글꼴 대화상자**(IDE 의 편집기 글꼴 선택 포함) | 지금 글꼴이 골라진 채로 열린다(전에는 목록의 첫 글꼴). 그 행이 로드될 때까지 몇 초 동안 "선택" 단추가 꺼져 있을 수 있고, 목록이 그 행으로 스크롤되지는 않는다(N-184). 기다려도 켜지지 않는 글꼴이 있으면 알려 주세요 |
| P12-j | **메뉴가 있는 폼의 크기**(IDE 메인 바 포함) | 창이 메뉴 바 높이만큼 커지고 설계한 클라이언트 높이가 다 보인다(전에는 아래 24px 가 잘렸다). 실행 중에 메뉴를 붙이거나 떼면 창 높이가 바뀐다. 높이를 고정한 폼도 바만큼 커진다(N-202). 최대화 ↔ 복원 사이에 메뉴를 바꾸는 경우도 확인 |
| P12-j | **글자 크기 배율을 바꾼 데스크톱**(접근성의 큰 글자, `Xft.dpi`) | `Screen.PixelsPerInch` 가 그 값을 따르고 글꼴이 다른 GTK 프로그램과 같은 크기로 그려진다(전에는 언제나 96 기준이라 작았다). 폼의 자동 배율(`Scaled`)이 켜진 프로그램은 컨트롤 크기도 달라진다 |
| P12-j | **화면 배율 2 (HiDPI)**, 배율이 다른 모니터 둘 | 폼이 지정한 위치에 놓이고, 팝업·힌트·드롭다운이 컨트롤 옆에 뜨며, `Mouse.CursorPos` 가 맞는다(전에는 X11 좌표가 2배로 어긋났다). 모니터마다 배율이 다른 경우는 재지 못했다(N-199) |
| P12-j | 다중 모니터: 주 모니터가 첫째가 아닌 배치, 패널·독이 있는 모니터 | `Screen.PrimaryMonitor`, `WorkAreaRect`, 최대화 크기, `poScreenCenter` 가 맞는지(N-198). 단일 모니터에서는 IDE 창들이 상단 패널을 피해 32 아래에 열린다 |
| P12-j | 어두운 바탕의 사용자 그리기 편집기(SynEdit 어두운 테마 등) | 캐럿이 흰색으로 보인다(전에는 검정이라 보이지 않았다) |
| P12-j | 단추 옆에 띄우는 팝업·드롭다운 메뉴(`ClientToScreen`, `ControlOrigin`), 창 밖 커서를 읽는 프로그램(색 추출기, 끌어 놓기) | 단추·편집란·트랙바 기준의 좌표가 여백만큼(단추 17,5) 옮겨져 참조 위젯셋과 같아졌다. 창 밖에서도 커서 위치가 온다 |
| P12-j | 다른 프로그램으로 전환할 때의 `Application.OnDeactivate`/`OnActivate`(힌트 숨김, 자동 저장 등), 파일 대화상자가 떠 있는 동안 | 포커스 받은 컨트롤이 없어도 온다. 네이티브 파일 대화상자가 떠 있는 동안 비활성으로 판정되는지 확인(N-201) |
| P12-j | Wayland 세션 | 위의 좌표·작업 영역 수정은 X11 에서만 동작한다. Wayland 에서 전보다 나빠진 것이 없는지(N-199) |
| P12-k | **탭 컨트롤(PageControl)을 처음보다 작게 줄이는 창** — 크기를 바꿀 수 있는 대화상자, IDE 의 객체 검사기·옵션·메시지 창 | 페이지 내용이 왼쪽·위로 밀려 잘리지 않는다(전에는 줄인 폭의 절반만큼 밀렸다). 페이지가 가로·세로 2픽셀 작아져 오른쪽·아래 끝이 다 보인다. IDE 메인 바가 2픽셀 높아졌다(N-215). 다른 GTK 테마에서 페이지 가장자리가 어긋나지 않는지(N-213) |
| P12-k | 포커스가 자식에 있을 때의 Menu 키·Shift+F10 | 자식과 그 부모들이 처리하지 않으면 폼의 `OnContextPopup`·`PopupMenu` 가 열린다(전에는 폼까지 가지 않았다) |
| P12-k | 기본 글꼴 이름을 쓰는 컨트롤에서 `Font.Style` 의 굵게를 켰다 끄는 프로그램(강조 표시) | 끄면 보통 굵기로 돌아온다(전에는 굵은 채로 남았다) |
| P12-k | 단추·체크 상자에 포커스를 두고 **Space** | 클릭·토글되지 않는다 — 이번에 바뀐 것이 아니라 전부터 그렇다(N-205). **그 뒤 고쳤다 — 아래 G2** |
| G2 | 단추·체크 상자·라디오·토글에 포커스를 두고 **Space** | 단추는 클릭, 나머지는 토글된다(전에는 안 됐다). Return 은 전과 같다 |
| G2 | 단추에 포커스를 둔 채 **글자 키** — 같은 폼에 `&` 단축 문자가 있는 단추·체크 상자가 있을 때 | **Alt 없이도 그 컨트롤이 실행된다**(qt5·gtk2 와 같지만 gtk4 에서는 새 동작, N-219). 단추의 `OnKeyDown`/`OnKeyPress` 가 글자 키에도 온다 |
| G2 | 한글 입력기(fcitx5)를 켠 채 단추·체크 상자에 포커스를 두고 글자 키, 그 뒤 편집 상자로 가서 한글 입력 | 단추에서는 조합되지 않는다(N-217). 편집 상자의 한글 입력이 전과 같은지, 단추에서 친 글자가 다른 곳에 들어가지 않는지 봐야 한다 — Xvfb 로 재지 못했다 |
| P12-k (2026-12-25 적용) | **단추·체크 상자·라디오·토글 위의 마우스**(C-DD-08): `OnMouseDown`/`OnMouseUp`, 단추에 단 `PopupMenu` 의 우클릭, 끌어 놓기의 시작 | 이제 온다 — 우클릭 메뉴가 열리고, 어느 단추로 누르든 포커스가 옮겨 가며, `OnClick` 은 `OnMouseUp` 뒤에 온다. 우클릭의 순서는 참조와 다르다(gtk4 `D U CTX`, 참조 `D CTX U`). 일반 클릭·두 번 클릭·체크 상자와 라디오의 토글·모달 폼 안의 단추가 전처럼 동작하는지 봐야 한다(한계 N-209, N-212). 되돌리려면 `patch -R -p1 -d lazarus/lcl/interfaces/gtk4 -i scratch/patches/p12k_button_mouse_optional.diff` |
| G1–G7, A-WIN-12 | **Tab 키 전반** — 폼·대화상자의 탭 순서, `TabStop = False` 건너뛰기, Shift+Tab, IDE 의 편집기(Tab 들여쓰기)·객체 검사기·옵션 대화상자 | Tab 이 이제 LCL 의 탭 순서로 간다(전에는 위젯셋이 바로 다음 컨트롤로). `OnKeyDown` 에 Tab 이 온다. `goTabs` 그리드·`WantTabs` 메모는 Tab 을 자기가 쓴다. IDE 에서의 Tab 은 Xvfb 로 재지 않았다 |
| G1–G7, A-WIN-12 | 단추·체크 상자·라디오의 **화살표 키**, 트랙바·목록 상자·스핀의 화살표 | 단추 종류는 포커스가 옮겨 간다(전에는 아무 일 없음). 트랙바·목록·스핀은 값·선택이 바뀐다 |
| G1–G7, A-WIN-12 | **목록 상자·체크 목록의 Space**, **드롭다운 콤보의 Return·Up·Down** | `OnKeyDown`/`OnKeyPress` 가 온다. 드롭다운의 Return 은 팝업을 열지 않고 기본 단추로 간다(qt5·gtk2 와 같음, gtk4 에서는 새 동작). Up/Down 이 닫힌 콤보의 항목을 옮긴다. Space 는 여전히 팝업을 연다 |
| G1–G7, A-WIN-12 | **`TMemo.OnChange`** 를 쓰는 프로그램 전부 | **지금까지 gtk4 에서는 한 번도 오지 않던 이벤트가 온다** — 타이핑·붙여넣기·코드의 `Lines`/`Text` 변경마다. `OnChange` 에서 무거운 일을 하거나 메모를 다시 고치는 프로그램은 동작이 달라진다 |
| G1–G7, A-WIN-12 | **한글 입력기를 켠 채** 그리드(셀 편집 시작)·트리뷰·SynEdit(IDE 편집기)에 입력: 조합, Space·Enter·BackSpace, 빠르게 치기, 조합 중 화살표·마우스 클릭 | 자판마다 `OnKeyDown` 이 먼저 온다(전에는 글자 키의 `OnKeyDown` 이 없었다). 따로 띄운 fcitx5 로 조합 결과가 전과 같음을 쟀지만 실제 세션(창 관리자·사용자 설정)에서는 재지 못했다. `OnKeyDown` 에서 글자 키를 지우는 프로그램은 그 글자가 입력되지 않는다 |
| G1–G7, A-WIN-12 | 그리드·트리뷰의 `OnKeyPress`, 글자를 쳐서 찾기·셀 편집 시작 | 글자 키에 `OnKeyPress` 가 온다(전에는 `OnUTF8KeyPress` 만). 글자가 두 번 들어가지 않는지 |
| G1–G7, A-WIN-12 | Ctrl+글자를 `OnKeyPress` 로 받는 프로그램 | 문자가 #1..#26 으로 온다(전에는 글자 그대로) |
| G1–G7, A-WIN-12 | `AutoScroll` 스크롤 상자·폼: 막대가 생기고 사라지는 경계의 크기, `ScrollInView`, IDE 의 컴포넌트 팔레트·옵션 대화상자 | `GetScrollbarVisible` 이 실제 상태를 답한다(N-232). Xvfb 의 측정에서는 Range·Page 가 전과 같았다 |
| N-229 | 패널·탭·스크롤 상자·그룹 상자 안의 컨트롤에서 키를 쓰는 프로그램: 부모 컨트롤의 `OnKeyDown`/`OnKeyUp` 에 기대던 코드, `KeyPreview` 폼의 `OnKeyDown` 이 한 번만 오는지, IDE 의 단축키(편집기·객체 검사기·도킹된 창) | 부모 컨트롤은 더 이상 자식의 키를 받지 않는다(qt5·gtk2 와 같음). 부모의 `OnKeyDown` 으로 자식의 키를 가로채던 gtk4 전용 코드는 동작하지 않게 된다 |
| N-229 | 패널 안의 메모·목록 등에서 Escape·Return(취소·기본 단추) | 패널 안 메모의 Escape 가 취소 단추를 누른다(폼 바로 위와 같아짐, N-236) |
| N-229 | 실제 fcitx 세션: 편집란에서 **조합 중 Return**(글이 지워지지 않는지), 패널 안 컨트롤의 한글 입력 | 격리 fcitx 에서 51번 중 1번 글이 조합 글자만 남았다(N-237) — 타이밍 문제로 보이며 재현되지 않았다 |
| N-239 | **폼 바로 위**의 편집란·스핀·콤보에서 Ctrl+Up/Down/Left/Right | 포커스가 옆 컨트롤로 가지 않는다(전에는 편집란의 Ctrl+Down, 스핀의 Ctrl+Up 이 옮겼다). `AutoScroll` 폼에서 Ctrl+화살표로 폼이 스크롤되던 프로그램이 있으면 전과 같은지 |
| N-224 | **스핀**(TSpinEdit·TFloatSpinEdit): 숫자 입력 뒤 Return(값 확정 + 기본 단추), Left/Right/Home/End/BackSpace/Delete, Up/Down·PageUp/PageDown 증감, Menu 키·Shift+F10, **Ctrl+A** | Return 이 기본 단추를 누른다(전에는 스핀에서 멈췄다). `OnKeyDown` 이 이 키들에 온다. Menu 키는 `PopupMenu`/`OnContextPopup` 으로 간다(N-242). Ctrl+A 는 전체 선택을 하지 않는다(N-243, qt5·gtk2 와 같음). IDE 의 객체 검사기·옵션 대화상자의 숫자 칸 |
| N-224 | **편집형 콤보**(csDropDown): 글 입력 뒤 Return(기본 단추·`OnEditingDone`), Left/Right/Home/End/BackSpace/Delete, 목록을 연 상태의 Up/Down/Return/Escape, `AutoComplete`·`AutoDropDown` 콤보, IDE 의 찾기 대화상자·객체 검사기 콤보 | Return 이 기본 단추를 누른다(전에는 아무 일 없음). 목록이 열려 있을 때와 Up/Down 은 전과 같다 |
| N-224 | 실제 fcitx 세션에서 스핀·편집형 콤보에 한글·숫자 입력: 조합 중 BackSpace·Return·화살표, 빠르게 치기 | 격리 fcitx 에서는 전과 같았다. 실제 세션(창 관리자·사용자 설정)은 재지 못했다 |
| C-DD-07 | `TDragImageList` 를 쓰는 끌기(직접 만든 `TDragObject`/`GetDragImages`): 이미지가 포인터를 따라오는지, **투명한 부분이 비치는지**(합성되는 화면 — Xvfb 로 재지 못함), 끄는 동안 창의 활성·포커스가 흔들리지 않는지, 다른 폼·다른 모니터 위로 끌 때, HiDPI | 전에는 이미지가 없었다. Wayland 에서는 여전히 없다 |
| N-241 | **`AutoScroll` 폼**(내용이 폼보다 큰 폼, 작은 화면에서 줄어든 대화상자, IDE 의 옵션 대화상자): 막대가 보이고 휠·끌기로 스크롤되는지, 폼 크기를 바꿀 때 막대가 생기고 사라지는 경계에서 떨리지 않는지, 메뉴·상태 표시줄이 있는 폼, 최대화·복원 | **전에는 폼에 스크롤 막대가 없었다.** 막대가 생기면 클라이언트 폭이 15 줄어든다(`alClient`·앵커 배치가 그만큼 좁아진다). 폼의 `Canvas` 그림은 스크롤을 따라가지 않는다(N-250). 키로는 스크롤되지 않는다(N-251). 폼 디자이너는 전과 같다 |
| N-244 | **스핀**: Up/Down·휠·화살표 단추로 값을 바꿀 때 `OnChange` 가 한 번인지, 칸을 비우고 Return·Tab·다른 컨트롤 클릭 | `OnChange` 가 단계마다 한 번 온다(전에는 두 번, 첫 번째는 빈 글). 비운 칸은 전 값으로 돌아간다(전에는 0). IDE 객체 검사기·옵션의 숫자 칸 |
| N-244 | **편집형 콤보**에 글자 입력: `OnKeyPress`/`OnUTF8KeyPress` 로 글자를 거르거나 바꾸는 프로그램, `AutoComplete`, 붙여넣기(Ctrl+V·Shift+Insert·가운데 단추), IDE 의 찾기·객체 검사기 콤보 | **전에는 오지 않던 문자 이벤트가 온다.** 처리기가 글자를 지우면 입력되지 않는다 |
| N-244 | 실제 입력기 세션에서 편집형 콤보에 한글, **죽은 키·Compose 자판**(예: US 국제)으로 악센트 글자 | 격리 fcitx 에서는 최종 글이 전과 같고 커밋마다 `OnUTF8KeyPress` 가 한 번 왔다. 죽은 키는 Xvfb 로 재지 못했다 |
| N-252 | **창 관리자가 있는 실제 세션**에서: 코드로 폼을 줄이는 프로그램(`Width:=`, `SetBounds`, `ClientWidth:=`, `AutoSize` 폼), 최대화·복원·전체 화면(코드와 제목 표시줄 양쪽), 화면 가장자리 타일, 최대화로 시작하는 폼, `alClient`·앵커 배치가 최대화 크기를 따라가는지. **IDE 메인 바**(시작할 때 높이가 떨리지 않는지, 폭을 줄였다 재시작) | **전에는 보이는 폼이 코드로 좁아지지 않았고, 최대화해도 폼 안 배치가 전 크기에 머물렀다.** 폭 유지 블록은 IDE 메인 바의 진동을 막으려던 것이라 실제 세션(Wayland 포함)에서 봐야 한다 — gnome-shell/Xvfb 측정에서는 진동이 없었다. Wayland 의 제목 표시줄 높이는 재지 못했다(N-262) |
| N-251 | **`AutoScroll` 폼·`TScrollBox` 안에서 키로 스크롤**: 한 줄 편집란에서 Down/Up(한 단계)·Page Down/Up(한 쪽)·Alt/Shift+Down/Up 이 폼(상자 안이면 상자)을 움직이는지, 단추·체크 상자에서 Page 키가 움직이는지; 스핀·콤보·슬라이더·메모의 글 이동·목록에서는 전과 같은지; 처리기가 쓰는 화살표(예: 편집란의 Up/Down 으로 값을 바꾸는 프로그램)가 스크롤을 일으키지 않는지; IDE 의 옵션 대화상자처럼 스크롤되는 폼 안의 편집란에서 Up/Down 이 거슬리지 않는지(전에는 무동작) | 표의 qt5 열과 같은 움직임 |
| N-253 | 폼·대화상자를 열었을 때 첫 포커스: `ActiveControl` 을 준 폼, `TabOrder` 를 바꾼 폼, 첫 컨트롤이 `TabStop=False` 인 폼, IDE 의 대화상자들(찾기, 옵션, 새 항목 등) | **전에는 늘 첫 위젯이었다. 이제 폼이 정한 컨트롤이다** — IDE 대화상자의 첫 포커스 위치가 달라질 수 있다(qt5·gtk2 와 같아진다) |
| N-256 | 편집란·스핀·편집 가능한 콤보에서 글을 **선택한 채** 키를 칠 때: ① 처리기가 거부하는 키(예: 숫자만 받게 `OnKeyPress` 로 거르는 칸에 글자, `NumbersOnly` 편집란) ② 그냥 치는 글자(선택이 그 글자로 바뀌는지) ③ 한글로 선택 바꾸기 ④ Shift+Insert·Ctrl+V 붙여넣기 ⑤ 선택 뒤 BackSpace/Delete. IDE 의 찾기 창·옵션의 숫자 칸·오브젝트 인스펙터의 값 칸 | **전에는 거부된 키가 선택된 글을 지웠다. 이제 선택이 남는다**(①). ②–⑤ 는 전과 같아야 한다 — 선택이 깜박이거나 캐럿이 엉뚱한 쪽으로 가면 알려 달라(X11 의 PRIMARY 보정, N-267). 한글 조합을 선택 위에서 시작하면 선택은 조합 시작 때 지워진다(N-266) |
| N-259, N-260 | 최대화한 창: ① 최대화 ↔ 정상 왕복 뒤 원래 자리·크기로 돌아오는지(제목 표시줄 더블 클릭, 코드의 `WindowState`) ② 최대화한 폼을 숨겼다 보이기(트레이로 숨는 앱) ③ 최대화한 채 닫고 다시 여는 앱의 위치 복원(IDE 메인 바·소스 편집기·tomboy-ng) ④ 모니터가 둘이면 최대화한 창을 다른 모니터로 옮기기 | **최대화 중 `Left/Top` 이 이제 창이 있는 자리다(qt5 와 같음; 전에는 정상 상태의 값).** 닫을 때 `Left/Top` 을 그대로 저장하는 앱은 최대화 상태에서 0,32 류의 값을 저장한다(qt5·gtk2 와 같은 동작; 복원 자리는 `RestoredLeft/Top`). ②: 숨긴 동안 크기가 1x1 이 되지 않는다. ④ 는 재지 못했다 |
| N-253(재수정) | 폼·대화상자를 열자마자 **한글 입력**(첫 포커스가 편집란·콤보인 창: IDE 의 찾기, 새 이름 입력 대화상자, tomboy-ng 검색 칸) | **N-253 수정 뒤(2026-12-26 미커밋 상태)에는 첫 편집란에서 입력기가 켜지지 않았다 — 이번에 고쳤다.** 첫 포커스 컨트롤 자체는 N-253 줄과 같다 |
| N-268 | **코드로 글을 넣는 편집란·편집형 콤보**(`Text:=`): 넣은 뒤 캐럿이 글 끝에 있는지, 편집란보다 긴 글(경로·URL)은 끝이 보이는지; 처리기가 글을 고쳐 쓰는 칸(자동 서식, 대문자 변환, `TMaskEdit`·`TDateEdit`·`TSpinEditEx` 류)에 타이핑·BackSpace·붙여넣기; IDE 의 객체 검사기 값 칸·찾기 콤보·경로 편집란; 메모에 `Lines.Text:=` 뒤 보이는 위치 | **긴 글을 넣은 편집란이 이제 글의 끝을 보여 준다**(전에는 앞; qt5 와 같아짐, gtk2 와 달라짐). **`TMaskEdit` 입력이 된다**(전에는 캐럿이 묶여 있었다). 메모는 `Text:=` 뒤 처음을 보여 준다(전에는 끝) |
| N-269 | 스핀을 비우고 Return·Tab·화살표 단추, 숫자를 치고 지운 뒤 Return; `CharCase` 가 있는 콤보의 `OnKeyPress`; 메모에서 글을 선택하고 글자·Return 을 칠 때 `OnChange` 횟수 | 빈 스핀이 값으로 돌아올 때 `OnChange` 가 없다(전에는 있었다). 치다 지운 스핀은 마지막으로 친 값으로 돌아간다(전에는 그 전 값). `OnUTF8KeyPress` 가 바꾼 글자는 `OnKeyPress` 로 오지 않는다. 메모의 바꾸기는 `OnChange` 한 번 |
| N-264 | `TScrollBox` 안 편집란에서 Ctrl+PageUp/PageDown; 포커스를 가진 스크롤 상자에서 Page 키 | 상자가 가로로 움직이지 않는다(전에는 움직였다). 포커스를 가진 상자의 Page 키는 아무것도 움직이지 않는다(qt5 와 같음; 전에는 상자가 움직였다) |
| N-272 | `AutoSelect=False` 로 둔 편집란에 Tab·클릭·코드로 포커스를 줄 때; **`TDateEdit`·`TFileNameEdit`·`TDirectoryEdit`·`TEditButton` 류에 코드로 `SetFocus`** (검증 실패 뒤 그 칸으로 돌려보내는 프로그램) | **전에는 전체가 선택됐다. 이제 캐럿·선택이 나갈 때 그대로다.** **묶음 편집란은 전에는 코드로 포커스가 가지 않았다 — 이제 간다**(qt5·gtk2 와 같음) |
| N-273 | 스핀: 화살표 키·화살표 단추·휠로 값을 바꾼 뒤 숫자를 침; 코드가 값을 바꾸는 스핀(연동된 두 스핀, 슬라이더와 묶인 스핀)에 타이핑 중일 때; 글자마다 `OnChange` 에서 `SelStart` 를 읽는 프로그램(자동 완성·서식) | **단계 뒤에는 글 전체가 선택되어 친 숫자가 값을 바꾼다**(전에는 앞에 끼어들었다). 코드가 값을 써도 캐럿이 그 자리다(전에는 처음). `OnChange` 안의 `SelStart` 가 친 글자 뒤다(전에는 앞) |
| N-275 | `TMaskEdit`(날짜·전화번호 마스크)에 입력·BackSpace·Delete·Home·화살표: 한 칸 선택 표시가 늘 보이는지 | 전에는 선택 표시가 가끔 사라졌다(동작은 같았다) |
| N-240 | **Ctrl+Tab·Ctrl+Shift+Tab**: 폼·대화상자의 컨트롤에서 눌렀을 때 포커스가 그대로인지; Ctrl+Tab 을 스스로 쓰는 프로그램(탭 넘기기 — IDE 소스 편집기의 탭 전환, `TPageControl` 을 Ctrl+Tab 으로 넘기는 앱), 메모·`WantTabs` 메모 | **전에는 다음 컨트롤로 포커스가 갔다. 이제 가지 않는다**(qt5 와 같음). 메모에서 Ctrl+Tab 으로 빠져나오던 습관은 통하지 않는다. 프로그램의 `OnKeyDown`·단축키는 전처럼 받는다 |
| N-280 ④, N-281 | 폼을 열 때 스핀이 첫 포커스인 창(전체 선택으로 보이는지); 스핀의 `OnKeyPress` 에서 값을 바꾸는 프로그램 | 열 때 선택이 사라지는 경우가 없어야 한다. 값을 쓴 숫자가 `OnKeyPress` 로 다시 오지 않는다 |
| N-283 | **콤보 목록을 연 채 키**: 대화상자(기본·취소 단추가 있는 것)에서 목록을 열고 화살표로 고른 뒤 Return, 또는 Escape; Tab; 폼의 단축키(F 키, Ctrl 조합) | **Return 은 고르기만, Escape 는 닫기만 한다**(처음 구현은 기본·취소 단추도 눌렀으나 qt5 와 달라 `602b9b8` 에서 없앴다 — `PLAN_GTK4_TEST_MATRIX.md` §6 의 H1). Tab 은 목록을 닫고 다음 컨트롤로 간다. 단축키가 목록이 열린 채로도 동작한다 |
| N-284 | 탭 컨트롤의 탭을 눌러 포커스를 탭 줄에 둔 뒤 Left/Right | 앞·뒤 쪽으로 넘어가고 포커스가 그 쪽의 첫 컨트롤로 간다(전에는 아무 일 없음) |
| N-286 | 항목이 많은 콤보(두 종류)에서 아래쪽 항목이 현재 값일 때 목록을 연다(마우스, Alt+Down); Down/Up, Return | 목록이 현재 항목이 보이게 열리고 키보드가 거기서 출발한다(전에는 맨 위가 보이고 첫 줄에서 출발). 마우스로 고르기는 전과 같다 |
| N-288 | 탭 컨트롤의 탭을 눌러 포커스를 탭 줄에 둔 뒤 글자 키·Space; 폼의 `KeyPreview` 단축키(글자 키) | `OnKeyDown`·`KeyPreview` 가 온다(전에는 `OnKeyPress` 만). 쪽 안의 편집란에 치는 글(한글 포함)은 전과 같다 |
| N-290 | 목록형 콤보(닫힌 채)에 포커스를 두고 글자 키; 두 종류 콤보의 목록을 열고 글자 키, Return; 닫힌 콤보에서 PageUp/PageDown(목록형은 Home/End 도) | 글자로 시작하는 항목으로 간다(닫힌 목록형은 바로 고르고, 열린 목록은 그 줄로 가서 Return 이 고른다). 빨리 이어 친 글자는 한 낱말로 찾는다. PageUp/PageDown 은 한 항목씩. 편집형 콤보의 글 입력(한글 포함)은 전과 같다 |
| N-291 | 캡션에 `&` 가 든 탭이 있는 탭 컨트롤에서 Alt+그 글자 — 쪽 안의 컨트롤, 탭 줄, 쪽 밖의 컨트롤에서 각각; 쪽 안에서 Ctrl+PageDown | 그 쪽으로 넘어가고, 포커스가 쪽 안에 있었으면 새 쪽의 **첫** 컨트롤로 간다(Ctrl+PageDown 도 — 전에는 둘째 컨트롤). 탭을 마우스로 누르는 것은 전과 같다 |
| N-294 | `AutoComplete` 가 켜진 편집형 콤보에 항목의 앞 글자들을 이어 친다(예: "alpha" 가 있을 때 a, l, p) | 매번 자동완성된 뒷부분이 선택된 채 남고 다음 글자가 그것을 덮는다(전에는 가끔 "allpha" 처럼 글자가 끼어들었다) |
| N-292 | 닫힌 편집형 콤보에서 Down/Up/PageDown 으로 고른 뒤 글자를 친다; 닫힌 콤보에서 Shift+Down, Ctrl+PageDown, Alt+Up; 탭이 든 쪽 안의 콤보에서 Ctrl+PageDown | 고른 뒤 캐럿이 글 끝에 있다(친 글자가 뒤에 붙는다). Shift+Down·Alt+Up·Ctrl+PageDown 이 항목을 옮긴다(Ctrl+Down/Ctrl+Up 은 아무 일 없음, Alt+Down 은 목록 열기). 쪽 안의 콤보에서 Ctrl+PageDown 은 쪽이 아니라 콤보의 항목을 옮긴다(qt5 와 같다) |
| N-293 | 탭 컨트롤의 다른 탭을 마우스로 누른다 — 포커스가 쪽 안, 탭 줄, 쪽 밖에 있을 때 각각; 현재 탭을 다시 누른다; 단추의 단축 문자를 Alt+Ctrl+글자로 누른다; 코드로 `ActivePageIndex` 를 바꾸는 프로그램 | 쪽이 바뀌면 포커스가 새 쪽의 첫 컨트롤로 간다(바로 글을 칠 수 있다). 현재 탭을 누르면 탭 줄로. Alt+Ctrl+글자는 단추를 누르지 않는다. 코드로 바꿀 때 둘째 컨트롤의 OnEnter/OnExit 가 지나가지 않는다 |
| N-295 | 캡션에 `&` 가 든 체크 상자·라디오 단추를 Alt+글자로 누른다; 단추·체크 상자를 Alt+Shift+글자로 누른다(폼에 `KeyPreview` 단축키나 같은 조합의 메뉴 단축키가 있을 때도); 탭을 마우스로 눌러 쪽을 바꾼다(창 관리자가 있는 화면에서); `ShowTabs = False` 인 탭 컨트롤의 쪽을 단추로 넘기는 프로그램(마법사 꼴) | 체크 상자·라디오 단추가 눌리면서 포커스도 그리로 간다(단추는 포커스가 그대로). Alt+Shift+글자는 `OnKeyDown`·`KeyPreview` 가 먼저 보고, 같은 조합의 메뉴 단축키가 있으면 메뉴가 받는다(전에는 단추가 가로챘다). 탭 누름 뒤 새 쪽 첫 컨트롤의 OnEnter 가 한 번만 온다. 탭 줄 없는 쪽 넘김에서 새 쪽 첫 컨트롤의 OnEnter 가 한 번만 온다. 한글 입력 중의 Alt 조합·편집란 입력은 전과 같다 |
| N-296 | 같은 글자의 단축 문자를 가진 단추 둘에서 Alt+글자를 거듭 누른다; `TStaticText`(`FocusControl` 지정)의 Alt+글자; 탭을 누르면 `OnChanging` 에서 "저장할까요?" 대화상자를 띄우는 프로그램(창 관리자가 있는 화면에서); `OnChange` 에서 그 쪽을 닫는(Free) 프로그램 — 탭의 닫기 동작 등; 편집란 사이를 코드의 `SetFocus` 로 빠르게 옮긴다; 편집란·메모에서 글을 고른 뒤 가운데 단추로 붙여넣는다 | 첫 단추부터 차례로 돈다. 정적 글은 지정한 컨트롤로 포커스가 간다. 대화상자가 떠 있는 동안 포커스가 거기 있고, 닫으면 새 쪽의 첫 컨트롤로 간다. 쪽을 닫아도 멈추지 않는다. `AutoSelect` 의 전체 선택이 빠지지 않는다. 가운데 단추로 붙는 글은 마지막에 고른 것이다 |
| N-287 ① | 두 종류의 콤보에서 F4; 열린 목록에서 다시 F4; 폼 메뉴의 단축키가 F4 인 프로그램 | 목록이 열리고 닫힌다. 메뉴 단축키가 있으면 메뉴가 눌리고 콤보는 열리지 않는다 |
| N-298 | 프로그램이 글을 넣은 편집형 콤보에 글자를 치고 Ctrl+Z | 친 글자만 없어지고 프로그램이 넣은 글은 남는다(전에는 모두 지워졌다). 한글 입력은 전과 같다 |
| N-222 | 프로그램이 줄을 골라 둔 목록 상자·체크 목록에서 화살표·PageUp/PageDown | 고른 줄에서 출발한다(전에는 마지막으로 눌렀던 줄이나 맨 위) |
| H1–H16 | IDE 소스 편집기와 그리드(객체 검사기)에서 한글 조합 중 Return·Space·숫자·다른 곳 누르기, 편집란·스핀·콤보를 눌렀을 때의 캐럿과 끌어 선택하기, 콤보 목록의 Return·Escape 가 폼의 단추를 누르지 않는지, 목록 뷰의 화살표 키·F2 이름 바꾸기·오른쪽 단추, 스핀 위의 휠 | 입력기와 포커스의 순서를 바꿨다. Xvfb 의 따로 띄운 fcitx5 로만 쟀다(`PLAN_GTK4_TEST_MATRIX.md` §7) |

## 8. 이 작업에서 새로 만든 파일

("git 무시" 라고 적은 `scratch/` 의 것 말고는 커밋됐다. `scratch/` 의 파일은 정리해서 없을 수 있다.)

- `PLAN_GTK4_PARITY_FIXES.md`(이 문서)
- `lazarus/example_gtk4_msgmatrix_validation/`: `probe2`·`probe3`·`input2`·`input3` 모드 추가(`msgmatrix.lpr`), 수정 전 로그 `base_pre/`
- `lazarus/example_gtk4_clipmatrix_validation/`: `set-many`·`paste-edit` 모드와 `run.sh` 의 S16·S17 추가, 단계별 로그 `base_pre/`
- `lazarus/example_gtk4_msgmatrix_validation/`: `keys` 모드와 `keysru [ru,us|fr|de|intl]` 모드 추가(P4), 3개 위젯셋 로그 `out/<ws>_keys*.log`; `mouse [nox]` 모드 추가(P5a·P5b, U1–U15, U13b–U13f), 로그 `out/<ws>_mouse.log`
- `lazarus/example_gtk4_msgmatrix_validation/`: `g2` 모드(단추 종류의 글자 키·Space — 컨트롤·부모 패널·폼이 받는 키 이벤트, 단축 문자, 연속 키)
- `tools/parity/valsuite.sh`: `lazarus/example_gtk4_*` 검증 예제 일괄 빌드·실행(회귀 비교용)
- `tools/parity/idesmoke.sh`: 관문용 IDE 기동 스모크(Xvfb, 임시 설정 디렉터리)
- `tools/parity/gtk_implicit_grab_repro/`: GTK 4.6.9 암묵 그랩 결함의 격리 재현(`grab.c`, `drive.sh <none|sens|sensnow|cvis> <a|c|f|l>`)과 실측 로그 3개(P5b)
- `lazarus/example_gtk4_msgmatrix_validation/`: 캔버스 모드 `c-base c-rgn c-fillrgn c-clip c-clipx c-bkcolor c-penpos c-org c-ellipse c-rrect c-font c-pattern c-dash c-rop c-rev`·`eto`(P6; `c-rev` 는 교차 검토 지적의 재현용), 3개 위젯셋 로그 `out/<ws>_c-*.log`
- `lazarus/example_gtk4_msgmatrix_validation/`: `p7` 모드(EnableWindow 반환, 스크롤바 크기, 자동 스크롤 사례, 활성 창, 힌트 창, Application.Title)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p8-<border|caption|font|colordlg|filedlg|lv|od|odc|odl|tray|caps|amp>` 모드(P8a; 화면을 `import` 로 떠서 픽셀을 세는 도우미 포함. `tray` 는 `dbus-run-session` 과 임시 StatusNotifierWatcher 가 필요)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p8-<tabs|tabs2|tabs3|tabs4|tabs5>` 모드(P8b; 탭 숨김/표시·이동·해제, 수명 주기, 숨은 첫 쪽, 핸들 생성 전 구성, `Hide` 뒤 추가)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p8-drop <동작>:<files|remote|text|both>:<form|memo|off>` 모드와 드래그 원본 `dragsrc.py`(P9; GTK4 파이썬, xdotool 로 XDND 드래그)
- `lazarus/example_gtk4_msgmatrix_validation/`: `run_wm.sh <ws> <모드> [display]`(격리한 gnome-shell 을 창 관리자로 띄운 Xvfb 에서 실행, 로그 `out/<ws>_<모드>_wm.log`)와 `p10-<border|icons|popup|taskbar|ontop|icon|min|pos|resize|full|modal|nest|minsize|startmin|startmax>` 모드(P10)
- `tools/parity/idewm.sh`: 같은 창 관리자 환경에서 IDE 를 두 번 실행해 창 위치의 유지·복원을 기록(P10)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12a` 모드(P12-a; A–A7 스크롤 상자, B TScrollBar, C `SetScrollInfo`→`GetScrollInfo`, D `ScrollWindowEx`)
- (추적 파일 수정) `lazarus/example_gtk4_mousematrix_validation/analyze.py`: "클라이언트 밖" 판정이 `READY … client=WxH` 를 쓴다(P12-a)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12b` 모드(P12-b; S1–S9 키 단계, `P12BMOUSE=1` 로 gtk4 마우스 단계 M1–M4·H1·P1·P2·X3–X9·X7, `P12BKEEP=<이름>` 화면 보관, `P12BCLEAR`·`P12BNOPNEW`·`P12BPREADD`·`P12BTRACE` 변형), `run.sh` 의 `MMTIMEOUT`
- `scratch/idemenu.sh <outdir> <display> "x,y esc …"`: Xvfb 의 IDE 에서 메뉴를 차례로 눌러 화면을 뜬다(P12-b; scratch 는 저장소에 넣지 않는다)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12c` 모드(P12-c; A 첫 그리기·픽셀, B 클릭, C 가변 높이, D 체크 목록, E·J 편집형 콤보, F 실행 중 변경, G 키보드, H 기본 그리기·1000개·2열·다중 선택, M 측정 처리기와 항목 변경, K·K2 상태 표시줄; `P12CKEEP=<이름>` 화면 보관)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12d` 모드(P12-d; A0·A1·A 코드로 쓴 텍스트·경계 사례·실행 취소, B 키보드, C 편집형 콤보, D 우클릭·Shift+F10·Menu 키(백그라운드 xdotool), E 텍스트 드래그; `P12DKEEP=<접두어>` 로 화면 갈무리). 측정 `scratch/p12d/`, 변경분 `scratch/patches/p12d_only.diff`, 되돌림 `scratch/p12d_pre/`
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12e` 모드(P12-e; A 겹친 폼·`WindowFromPoint`, B 전역 커서, C 도킹 미리보기, D 캡처, E 누름+이동 순서, F 파일 드롭, G 마우스 처리기에서 연 모달 폼, H 모달 폼 뒤의 대기 클릭)와 도우미 `curs.c`(XFixes 커서 지문)·`dndsrc.c`(GTK4 파일 드래그 원본, `both` 는 글자도 제안). 측정 로그 `scratch/p12e/`
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12f` 모드(P12-f; 항목 번호별 구획 17·01·02·03·04·11·16·22·27·28·29·31·33·33b·34 와 교차 검토 확인용 `R` 구획), `p8-lv2`(위젯으로 넘긴 아이콘의 색: ListView, BitBtn, TImage), `p10-icon2`(창 아이콘의 색: 캔버스 비트맵과 `.ico` 스트림). 기준·결과 로그는 `scratch/p12f/`, 수정 전 소스는 `scratch/p12f_pre/`·`scratch/p12f_pre2/`, 최종 소스 사본은 `scratch/p12f_state/`, 변경분은 `scratch/patches/p12f_only.diff`.
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12h` 모드(P12-h; 테마 요소·`DrawFrameControl`·`DrawText`·`GetStockImage` 측정, `P12HPNG=<파일>` 을 주면 요소를 한 장에 그린 시트를 저장)와 `p12hc` 모드(실제 스플리터·쿨바·그리드, `P12HPNG` 로 화면 저장). 결과는 `scratch/p12h/`, 수정 전 소스는 `scratch/p12h_pre/`, 최종 소스는 `scratch/p12h_state/`, 변경분은 `scratch/patches/p12h_only.diff`, 누적은 `scratch/patches/p12h_cumulative.patch`
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12i`(파일·글꼴 대화상자; `P12IFONTCLICK=<x,y>` 는 글꼴 대화상자를 약 10초 뒤 그 좌표의 클릭으로 닫는다 — gtk4 의 "선택" 단추는 371,444), `p12it`(트레이의 DBus 메뉴; `dbus-run-session` 안에서 `fake_watcher.py` 와 함께 돌린다. `P12IRAW=1` 은 `gdbus` 응답 원문을 적는다), `p12iw`(힌트 창; `run_wm.sh` 로 gnome-shell 아래에서) 모드. `fake_watcher.py` 는 새 파일(임시 StatusNotifierWatcher)
- `lazarus/example_gtk4_msgmatrix_validation/`: `p8-g` 모드(P12-g; 구획 `34`·`38`·`col`·`hdr`·`click`·`36`·`size`·`29`·`pos`·`31`), `P8KEEP=<이름>` 을 주면 구획마다 스크린샷을 `out/<이름>_<번호>.png` 로 남긴다. 결과 로그는 `scratch/p12g/`, 수정 전 소스는 `scratch/p12g_pre/`, 최종 소스 사본은 `scratch/p12g_state/`, 변경분은 `scratch/patches/p12g_only.diff`, 누적 패치는 `scratch/patches/p12g_cumulative.patch`.
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12j`(P12-j; 화면 사각형·커서·모니터·DPI·캐럿·z 순서·응용 활성·메뉴 폼 높이. `run.sh` 와 `run_wm.sh` 양쪽으로 돌린다), `p12jc`(컨트롤 37종의 클라이언트 원점; 부하가 높으면 `MMTIMEOUT=240`). `run.sh`·`run_wm.sh` 의 `MMPRE=<셸 명령>` 은 프로그램을 띄우기 전에 실행된다(`Xft.dpi` 설정 등). `run_wm.sh` 와 `tools/parity/idewm.sh` 는 개요 화면을 닫는 Escape 를 두 번 보낸다. 결과 로그는 `scratch/p12j/`, 수정 전 소스는 `scratch/p12j_pre/`, 수정분만의 패치는 `scratch/patches/p12j_only.diff`.
- `lazarus/example_gtk4_msgmatrix_validation/`: `p12k` 모드(P12-k; 굵게 해제, 콤보 `Style`, `ExtendedSelect`, 컨텍스트 메뉴, 단추 종류 6개의 마우스·키 순서 — 팝업 메뉴는 밖에서 보내는 Escape 로 닫는다)와 `p8-g` 의 `P12K n167 …` 줄(탭 컨트롤을 줄였을 때의 페이지, 오른쪽 끝 띠, 페이지 밖으로 나가는 자식). 결과는 `scratch/p12k/`, 수정 전 소스는 `scratch/p12k_pre/`, 최종 소스 사본은 `scratch/p12k_state/`, 변경분은 `scratch/patches/p12k_only.diff`, 관문 스크립트는 `scratch/p12k_gates.sh`. 단추 마우스 전달의 선택 패치는 `scratch/patches/p12k_button_mouse_optional.diff`(적용한 소스 `scratch/p12k_full/`)
- (추적 파일 수정, 결정 대기 항목) `lazarus/example_gtk4_keymatrix_validation/keymatrix.lpr`: 환경 변수 `KEYMATRIX_OPT`(`wanttabs` 는 메모의 `WantTabs`·그리드의 `goTabs`; 값이 있으면 `STATE2 memotext=<길이> active=<이름>` 줄을 찍는다), F8 로 메모의 코드 변경 묶음 실행
- (저장소 밖 취급, git 무시) `scratch/dp/`: 결정 대기 항목의 측정물 — `fcitx_iso.sh <실행 파일> <컨트롤> <로그> <키…>`(따로 띄운 fcitx5·D-Bus 세션·Xvfb 에서 한글 입력; 환경 변수 `FXTYPE`·`FXDELAY` 로 빠른 타이핑), `syn/syntest.lpr`(SynEdit 한 개짜리 폼), `syn/nesttest.lpr`·`syn/nrun.sh`(스크롤 상자·탭·패널 안 그리드의 키 전달), keymatrix 결과 `km_base/`·`km_fin/`, 관문 결과 `gate_k1/`·`gate_k3/`, 상위 GTK 의 `up/gtkmain_gtk-4-12.c`·`up/gtkmain_gtk-4-16.c`; 패치 `scratch/patches/dp5_w.diff`·`dp5_p.diff`·`dp5_winapi.diff`; 관문 스크립트 `scratch/dp_gates.sh <이름>`
- (추적 파일 수정, N-229) `lazarus/example_gtk4_keymatrix_validation/keymatrix.lpr`: `KEYMATRIX_OPT=inpanel`·`inbox`(모든 컨트롤을 패널 / 스크롤 상자 안 패널에 넣고 부모가 받는 키를 `PARENTKD/KU/KP/U8` 로 찍는다), 값이 있으면 `OnContextPopup` 을 `CTXPOPUP` 으로 찍는다
- (git 무시) `scratch/dp/n229/`: `runset.sh <위젯셋>`(폼 위·패널 안·스크롤 상자 안 × 연속·격리), `arrset.sh`(화살표·Ctrl+화살표), `cmp.py`(수정 전후 줄 단위 비교), 한글 입력 로그 `fx_*`; 패치 `scratch/patches/n229_key_once.diff`; 관문 결과 `scratch/dp/gate_k5/`
- (추적 파일 수정, N-224) `lazarus/example_gtk4_keymatrix_validation/keymatrix.lpr`: F7 이 편집형 콤보의 글·항목 번호·열림 여부·선택 위치도 찍는다, F9 로 콤보의 `DroppedDown` 을 뒤집는다, `KEYMATRIX_OPT` 에 `eatkp13`(`OnKeyPress` 가 #13 을 지움)·`autodrop`·`noarrowtrav`(편집형 콤보의 `AutoDropDown`·`ArrowKeysTraverseList`)
- (git 무시) `scratch/dp/n239/`: `fscroll.lpr`(AutoScroll 폼)·`fsbuild.sh`·`fsrun.sh`, 화살표 묶음 결과 `arr_*.txt`; `scratch/dp/n224/`: `scen.sh`(스핀 시나리오)·`scenc.sh`(콤보)·`opt.sh`(`eatkp13`·`autodrop`)·`fx.sh`(fcitx)·`flat.py`(한 줄 요약)·`same.sh`(수정 전 실행 파일과 최종 값 비교); `scratch/dp/cdd07/`: `dragimg.lpr`·`build.sh`·`run.sh <실행 파일 접미사> [로그 접미사]`(환경 변수 `DRAGIMG_FORMSHOW`·`DRAGIMG_HOT`·`DRAGIMG_TRANSP`·`DRAGIMG_NOIMG`·`DRAGIMG_ESC`·`DRAGIMG_TWICE`·`DRAGIMG_SCALE`)·`red.py`(화면에서 이미지 위치)·`px.py`; 패치 `scratch/patches/n239_form_arrow.diff`·`n224_spin_combo_keys.diff`·`cdd07_drag_image.diff`; 관문 결과 `scratch/dp/gate_k6/`·`gate_k7/`·`gate_k8/`
- (git 무시) `scratch/dp/n241/`: `fsm.lpr`(AutoScroll 폼; `FSM_MODE` 기본·`edge`·`paint`·`cx`·`wm`, `FSM_MENU`·`FSM_DESIGN`)·`fsmbuild.sh`·`fsmrun.sh`·`fsmwm.sh`(gnome-shell)·`prebuild.sh`(수정 전 실행 파일)·`keys.sh`·`fbox.lpr`(스크롤 상자 대조)·`flaky.sh`(검증 예제 반복)·`vdiff.py`; `scratch/dp/n244/`: `spk.lpr`(`SPK_FOCUS`·`SPK_KEYS`·`SPK_OPT`)·`build.sh`·`run.sh`·`scen.sh`(b1–b7·c1–c5·a1–a7·e1)·`scen2.sh`(r1–r8)·`fx.sh`·`fxs.sh`(격리 fcitx)·`kmcmp.sh`(keymatrix 대조)·`dead.sh`(죽은 키 — 무효); 패치 `scratch/patches/n241_form_scrollbars.diff`·`n244_combo_chars_spin_change.diff`; 관문 결과 `scratch/dp/gate_k9/`·`gate_k10/`
- (git 무시) `scratch/dp/n251/`: `fsk.lpr`(AutoScroll 폼의 키 스크롤 측정)·`build.sh`·`run.sh`; `scratch/dp/n252/`: `fwm.lpr`(폼 크기·상태 단계 측정)·`build.sh`·`run.sh`(gnome-shell)·`idewm2.sh`(IDE 메인 바를 줄이고 옮긴 뒤 재시작)·`wmreg.sh`(창 관리자 모드 17개 재실행·비교, `wmref/`·`wmnew/`); `scratch/dp/n253/`: `fac.lpr`(첫 포커스)·`run.sh`·`run2.sh`·`run3.sh`·`runwm.sh`; 패치 `scratch/patches/n252_form_size_state.diff`·`scratch/patches/n253_first_focus.diff`; 관문 결과 `scratch/dp/gate_k11/`
- (git 무시) `scratch/dp/n251/`(N-251 구현): `fsk2.lpr`(컨트롤 20종의 키 스크롤; `FSK_FOCUS`·`FSK_OPT`=`eat`/`formeat`/`noauto`/`nobfar`/`more`/`fxwait`·`FSK_KEYS`)·`build2.sh <위젯셋> [접미사]`·`run2.sh <접미사> "<포커스 목록>" [옵션] [키]`·`cmp2.py <a> <b> [c]`(이동이 있는 키만 나란히)·`fx2.sh`(따로 띄운 fcitx5, Xvfb :88)·`cmp_final.txt`; 실행 파일 `fsk2_gtk4pre`(수정 전)·`fsk2_gtk4s25`(교차 검토 전); `scratch/dp/valone.sh <꼬리표> <예제> <횟수> <패턴>`(검증 예제 하나만 다시 돌리기)·`tokdiff.py`(로그의 토큰 단위 비교); 관문 결과 `scratch/dp/gate_k11/`·`gate_k12/`.
- (git 무시) `scratch/dp/n256/`(N-256): `spk.lpr`(편집란·스핀·콤보; 처리기가 보는 글·선택을 찍는다; `SPK_OPT`=`eatx`/`repy`/`ueatq`/`settextz`/`setx`/`setv`/`colx`)·`spm.lpr`(메모)·`build.sh`·`run.sh`·`scen1.sh`(s1–s12)·`cx.sh`(처리기가 글·선택을 바꾸는 경우)·`rep.sh`(반복)·`cmp.py`(`LOOSE=1`)·`fxs.sh`(fcitx5)·`fxrep.sh`·`bis.sh`(스냅샷 이분)·`verify.sh`(N-253·N-256·N-259/260 측정 묶음, 결과 `verify1.txt`·`verify2.txt`); `scratch/dp/n259/`(N-259·N-260): `fwm.lpr`(`trace`·`startmax`)·`run.sh`(gnome-shell)·`wmreg2.sh`(창 관리자 17모드, 결과 `wmreg2.txt`·`wmreg2b.txt`·`wmnew/`)·`wmdiff.sh`; 패치 `scratch/patches/n256_n259_n260_gtk4widgets.diff`·`n260_getwindowsize_place_only.diff`·`n253b_first_focus_at_map.diff`; 되돌림 지점 `scratch/dp/gtk4widgets_s27.pas`·`gtk4wsforms_s27.pp`·`gtk4winapi_s30.inc`(수정 전), 최종 `gtk4widgets_s32.pas`·`gtk4wsforms_s32.pp`·`gtk4winapi_s31.inc`; 관문 `scratch/dp/gate_k13/`·`gate_k14/`
- (git 무시) `scratch/dp/n268/`(N-268·N-269·N-264): `cap.lpr`(`Text:=` 뒤 캐럿; `CAP_FOCUS=extra`)·`mk.lpr`(`TMaskEdit`)·`build.sh <위젯셋> [접미사] [프로그램]`·`run.sh`·`runp.sh`·`cmp.py`·`verify3.sh`(앞선 항목 재측정, 결과 `v3_g1.txt`–`v3_g4.txt`); `scratch/dp/n256/` 에 추가: `spk.lpr` 의 `SPK_OPT`=`homex`/`selx`/`urepq`/`uhomeq`/`usetq`/`nest`/`fsmax`/`col3`(`SPK_COL`·`SPK_COLMS`), `n269.sh`·`n269cmp.py`, `rv.sh`(교차 검토 지적의 재현); `scratch/dp/n251/fsk2.lpr` 의 `bb` 옵션(상자 안 단추); 패치 `scratch/patches/n264_n268_n269_gtk4widgets.diff`·`n268_memo_caret_gtk4private.diff`; 관문 결과 `scratch/dp/gate_k15/`
- (git 무시) `scratch/dp/n268/`(N-272·N-273·N-275) 에 추가: `cap.lpr` 의 `CAP_FOCUS=extra2`(포커스와 `AutoSelect`)·`extra3`(스핀 단계)·`extra4`(두 편집란의 선택)·`extra5`(`PasswordChar`)·`extra6`(교차 검토 재현; `CAP_NONAV`·`CAP_SHOWSPIN`)·`extra7`(선택 복구)·`extra8`(스핀의 선택과 `Value:=`), `mk.lpr` 의 `MK_TRACE`(`OnEnter`/`OnExit`·예외 기록)·`MK_PRE`(묶음 편집란의 `SetFocus`), `runp.sh` 의 `RTO`(제한 시간), `reg37.sh`(회귀 묶음, 결과 `reg37.txt`), 수정 전 로그 `out/s36/`; 패치 `scratch/patches/n272_n273_n275_gtk4widgets.diff`; 관문 결과 `scratch/dp/gate_k16/`
- (git 무시) N-240·N-280 ④·N-281: `scratch/dp/n229/ctab.sh <위젯셋>`(Ctrl+Tab, 결과 `ctab_<위젯셋>.txt`, 수정 전 `ctab_gtk4_s37.txt`)·`kmall.sh <실행 파일 접미사> <로그 접미사>`(다른 키의 회귀), `scratch/dp/n268/pc.lpr`(탭 컨트롤·메모의 Ctrl+Tab; `PC_EAT=1` 은 폼이 키를 지움), `calrep.sh <횟수>`(달력 예제 반복), 수정 전 실행 파일 `lazarus/example_gtk4_keymatrix_validation/keymatrix_gtk4s37`; 패치 `scratch/patches/n240_n280_n281_gtk4widgets.diff`; 관문 결과 `scratch/dp/gate_k17/`
- (git 무시) N-283·N-284: `scratch/dp/n268/cb.lpr`(콤보 목록의 키; `CB_STYLE`·`CB_KEYS`·`CB_EAT`·`CB_EATCH`·`CB_BTN`·`CB_AUTO`·`CB_PUMP`·`CB_REOPEN`·`CB_NOOPEN`) + `cbset.sh <위젯셋>`(36 시나리오, 결과 `cbset_<위젯셋>.txt`, 수정 전 `cbset_gtk4_s38.txt`)·`cbx.sh`(교차 검토의 경우), `pc2.lpr`(탭 컨트롤의 키; `PC_FOCUS`·`PC_KEYS`·`PC_POS`·`PC_PAGE`·`PC_REFUSE`·`PC_EMPTY`·`PC_DIS`·`PC_HIDEKD`) + `pcset.sh <위젯셋>`(25 시나리오, 수정 전 `pcset_gtk4_before.txt` — 20개), `scratch/dp/n229/pop.sh`; 패치 `scratch/patches/n283_n284_gtk4widgets.diff`; 관문 결과 `scratch/dp/gate_k18/`
- (git 무시) N-286·N-288: `cb.lpr` 에 더한 것(`CB_ITEMS`·`CB_IDX`·`CB_DDC`·`CB_OD`·`CB_SORT`·`CB_DDIDX`·`CB_DDACT`·`CB_FLASH`·`CB_CLICKOPEN`·`CB_SHOT`) + `cbstart.sh <위젯셋>`(출발 줄 36 시나리오, 결과 `cbstart_<위젯셋>.txt`, 수정 전 `cbstart_gtk4_s39.txt`)·`cbedge.sh <위젯셋>`(경계 20 시나리오; `gtk4s39` 로 부르면 수정 전 바이너리), `pc2.lpr` 에 더한 것(`PC_KP`·`PC_EATKD`·`PC_ACC`) + `pcset.sh`(32 시나리오, 8개씩 묶어 실행; 수정 전 `pcset_gtk4s39.txt`); 패치 `scratch/patches/n286_n288_gtk4widgets.diff`; 회귀 `reg40.txt`
- (git 무시) N-290·N-291: `cb.lpr` 에 더한 것(`CB_GAP`·`CB_ADD`·`CB_EATU8`) + `cbta.sh <위젯셋>`(글자 찾기·쪽 키 72 시나리오, 결과 `cbta_<위젯셋>.txt`, 수정 전 `cbta_gtk4_s40.txt`), `pc2.lpr` 에 더한 것(`PC_ENTER`·`PC_NOTABS`·`PC_OFF`·`PC_EXITHIDE`·`PC_EXITFREE`·`PC_CHGHIDE`, 키 자리의 `tab<n>`(탭 클릭)·`pg<n>`(코드로 쪽 바꿈)) + `pcset.sh`(56 시나리오; 수정 전 `pcset_gtk4_s40.txt`), `scratch/dp/n229/cmpuv.py`(keymatrix 로그 두 묶음 비교); 패치 `scratch/patches/n290_n291_gtk4widgets.diff`·`n290_gtk4wsstdctrls.diff`, 사본 `scratch/dp/gtk4widgets_s41.pas`·`gtk4wsstdctrls_s40.pp`·`gtk4wsstdctrls_s41.pp`
- (git 무시) N-292·N-293·N-294: `scratch/dp/n268/` 의 `cbmod.sh`(40)·`cbmod2.sh`(30)·`pcx.sh`(32) `<위젯셋>` — 결과 `<이름>_<위젯셋>.txt`(수정 전 gtk4 는 `_gtk4.txt`, 수정 후 `_gtk4b.txt`), `pc2.lpr` 에 더한 것(`PC_COMBO=list|edit`, `PC_CHK`), 비교 `cmp3.py`(전체 줄; `-q` 는 목록만)·`cmps.py`(상태 줄만)·`show.py`; N-294 는 `scratch/dp/n244/run.sh gtk4v combo <태그> "ctrl+a a l" autocomplete` 를 되풀이; 수정 전(s41) 결과 `pcset_gtk4_s41.txt`·`cbta_gtk4_s41.txt`; 패치 `scratch/patches/n292_n293_n294_gtk4widgets.diff`, 사본 `scratch/dp/gtk4widgets_s42.pas`
- (git 무시) N-295: `scratch/dp/n268/pcy.sh <위젯셋>`(54; 출력은 표준 출력 — `> pcy_<위젯셋>.txt` 로 받는다. 수정 전 gtk4 는 `pcy_gtk4.txt`, 수정 후 `pcy_gtk4e.txt`), `pc2.lpr` 에 더한 것(라디오 `rad`·토글 `tgl`, `PC_DUP`·`PC_MENU`·`PC_TABORD`·`PC_EXITRECREATE`·`PC_EXITRECCHK`·`PC_EXITDIS`·`PC_EXITHIDECHK`·`PC_CHGINGREC`), 회귀 묶음 `reg43.sh`(결과 `reg43.txt`; 수정 전 결과 `pcset_gtk4_s42.txt`·`pcx_gtk4_s42.txt`), `x4rep.sh <횟수>`(N-296 ④ 의 흔들림 재기); 패치 `scratch/patches/n295_gtk4widgets.diff`·`n295_gtk4wscomctrls.diff`, 사본 `scratch/dp/gtk4widgets_s43.pas`·`gtk4wscomctrls_s43.pp`
- (git 무시) N-296: `scratch/dp/n268/pcz.sh <위젯셋>`(75; 결과는 최종 `pcz_gtk4e.txt`·`pcz_qt5b.txt`, 수정 전 `pcz_gtk4old75.txt` — 앞의 66개와 뒤에 더한 9개를 이어 붙인 것), `pc2.lpr` 에 더한 것(`PC_ACT=<자리>:<할 일>`·`PC_GB`·`PC_MODAL`·`PC_MOUSE`·`PC_UML`·`PC_UMLCHK`·`PC_XKB`·`PC_SDUP`·`PC_SDUP2`·`PC_SLOW`, 예외 기록), `psel.lpr`(선택을 메모·PRIMARY 로 넘기기), `vg.sh <판> <번호> "<키>" <환경>` + `vgsum.py`(valgrind, 동적 로더 것을 뺀 요약); 패치 `scratch/patches/n296_gtk4widgets.diff`, 사본 `scratch/dp/gtk4widgets_s44.pas`
- (git 무시) F4 · N-298 · N-222: `scratch/dp/n268/` 의 `f4.sh <위젯셋>`(64)·`f4menu.lpr`, `cu.lpr` + `cu.sh <위젯셋>`(실행 취소 44), `lb.lpr` + `lb.sh <위젯셋> [종류…]`(목록 상자; `LBONLY=<정규식>` 으로 골라 잰다), 비교 `side.py`·`lbcmp.py`, valgrind `vgcu.sh`·`vglb.sh`. 결과 `f4_*.txt`·`cu_*.txt`·`lb_*.txt`(28 시나리오)·`lb4_*.txt`(44), 수정 전 `f4_gtk4_s44.txt`·`cu_gtk4_s44.txt`·`lb_gtk4_pre.txt`; 패치 `scratch/patches/s45_f4_undo_n222.patch`, 사본 `scratch/dp/gtk4widgets_s45.pas`·`gtk4private_s45.pas`; 관문 결과 `scratch/dp/gate_k24/`
