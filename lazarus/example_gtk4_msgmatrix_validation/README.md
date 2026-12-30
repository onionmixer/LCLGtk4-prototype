# msgmatrix — 메시지·통지·API 대조 하네스 (gtk4 / qt5 / gtk2)

`REVIEW_GTK4_VS_QT5_PARITY.md` §E–§I 의 실측 도구. 같은 프로그램을 세 위젯셋으로 빌드해 Xvfb 에서 LCL 이 받는 메시지와 API 결과를 비교한다.

- `./build.sh <gtk4|qt5|gtk2>`
- `./run.sh <위젯셋> <모드> [디스플레이 번호] [nox]` → `out/<위젯셋>_<모드>.log`
- 모드
  - `probe` — 입력 없이 API 를 호출해 결과를 적는다(`GetLCLCapability`, `EnableWindow`, 화면 정보, 정렬 목록, 리스트 상자·메모·체크박스·콤보·리스트뷰·탭).
  - `c-<이름>` — GDI 점검 하나를 새 프로세스·새 비트맵에서 실행: `rgn`, `base`, `rop`, `penpos`, `pattern`, `fillrgn`, `ellipse`, `clip`, `clipx`, `org`, `bkcolor`, `font`.
  - `eto` — `ExtTextOut(ETO_OPAQUE, nil)` (gtk4 의 접근 위반은 `39c35ac` 에서 고쳤다).
  - `input` — 프로그램이 xdotool 을 직접 구동하고 받은 메시지(`MSG`)와 이벤트(`EVT`)를 적는다. `nox` 를 주면 확장 버튼(8·9) 단계를 건너뛴다.
  - `shot` — 4초간 표시하고 `out/<위젯셋>_shot.png` 로 화면을 저장한다.

필요한 것: Xvfb, xdotool, xdpyinfo, ImageMagick(`import`, `shot` 모드만). 창 관리자가 없어 활성화·최소화·쌓임 순서는 측정할 수 없다.
클릭 좌표는 각 컨트롤의 `ClientToScreen` 으로 구한다. 행 좌표는 `DisplayRect`/`ItemRect` 를 쓰므로 그 값이 틀린 위젯셋에서는 다른 행이 눌린다(로그의 `GEOM`/`STATE` 줄로 확인).
