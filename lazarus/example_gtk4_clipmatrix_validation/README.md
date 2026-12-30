# clipmatrix — 클립보드 대조 하네스 (gtk4 / qt5 / gtk2)

`REVIEW_GTK4_VS_QT5_PARITY.md` §C 의 실측 도구. 같은 프로그램을 세 위젯셋으로 빌드해 Xvfb 에서 `TClipboard` 동작을 비교한다.

- `./build.sh <gtk4|qt5|gtk2>` — 저장소의 빌드된 유닛(gtk4·gtk2) 또는 설치본 Lazarus 4.4(qt5)에 링크한다. `cmgr` 도 함께 빌드한다.
- `./run.sh <위젯셋> [디스플레이 번호]` — 시나리오 S1–S15 를 실행하고 `out/<위젯셋>.log` 를 쓴다. 같은 입력이면 로그가 같아야 한다.
- `clipmatrix <모드> <c|p|s> [인자] [유지 ms]` — 모드: `set-text`, `set-empty`, `set-html`, `set-bitmap`, `set-custom`, `set-request`,
  `set-get-own`, `get-text`, `get-formats`, `get-html`, `get-picture`, `get-custom`. `c`/`p`/`s` 는 CLIPBOARD/PRIMARY/SECONDARY.
- `cmgr <초>` — `CLIPBOARD_MANAGER` 선택을 소유하고 들어온 요청 대상을 기록한 뒤 거절한다(종료 시 저장 요청 여부 확인용).

필요한 것: Xvfb, xclip, xdpyinfo, python3, gcc + Xlib 헤더. 창 관리자와 클립보드 관리자는 띄우지 않는다.
응답 없는 소유자(S13)는 xclip 을 SIGSTOP 으로 멈춰 만든다. 처음 쟀을 때(`13958a5`) gtk4 는 돌아오지 않아 45초 뒤 강제 종료됐고, P3(`39c35ac`)에서 고쳤다.

## S16·S17 (2026-12-23 추가)

- S16 `set-many`: 1 MB 텍스트를 200번 복사한 뒤 상주 메모리 증가량(MB)을 적는다. 외부에서 읽지는 않는다 —
  GTK 4.6.9/X11 은 외부 X11 클라이언트가 약 256 KB 를 넘는 텍스트를 읽으면 소유 응용이 멈춘다
  (LCL 없이 순수 GTK4 응용으로도 재현되는 GTK 쪽 결함).
- S17 `paste-edit late`: 응용이 소유자의 형식을 알게 된 뒤 소유자를 SIGSTOP 하고, 전체 선택한 TEdit 에
  `PasteFromClipboard` 한다. 이어서 정상 소유자에게서 한 번 더 붙여넣는다.
