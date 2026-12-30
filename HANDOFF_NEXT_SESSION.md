# GTK4 LCL — 다음 세션 인수인계

갱신: 2026-12-30. 이 문서에는 **지금 상태**만 적는다. 지난 세션의 기록은 `HISTORY_HANDOFF.md`(2026-09-12 까지)와 `HISTORY_LCL_GTK4_DEV.md` 에 있다.

먼저 읽을 것: 이 문서 → `GTK4_LCL_RULES.md`(고칠 때 지킬 규칙) → `TODO.md`(열린 항목) → `PLAN_GTK4_TEST_MATRIX.md` §1(무엇을 고치는가). 빌드와 시험은 `LCL_GTK4_DEV.md` §3.

## 1. 지금 상태

- 브랜치 `main`, 마지막 소스 커밋 `92896c6`(2026-12-30). 작업 저장소에는 원격이 없다.
- 전체 관문 t12 통과: 동작 표 2707칸 실패 0(qt5 와 gtk4 가 모두 실패한 5칸은 실패로 세지 않는다), 메시지 확인 실패 0, IDE 시작·닫기 정상.
- deb `4.4+dfsg-12`(`92896c6` 의 소스) 빌드·검증·설치됨.
- 공개 저장소에는 2026-12-30 에 이 문서가 든 커밋까지 올렸다(소스는 `92896c6`). 그 앞의 push 는 2026-09-12 의 `a11f2de`.

2026-09-12 뒤에 한 일은 `HISTORY_LCL_GTK4_DEV.md` §12·§13 의 표에 커밋별로 있다.

## 2. 남은 일

1. **사용자의 실기 확인**: IDE 와 tomboy-ng(dfsg-12 로 다시 빌드 — 사용자가 직접 한다). 볼 것은 `PLAN_GTK4_PARITY_FIXES.md` §7 과 `TODO.md` 의 "실기로 볼 것".
2. **열린 항목**: `TODO.md` H·I 절. 다음 작업으로 정해 둔 것은 없다. 실제 사용에서 나온 문제가 먼저다.
3. **보류**: 디자인 모드에서 클릭한 네이티브 위젯이 잠깐 바뀌어 보이는 것(LCL 속성은 바뀌지 않는다), Wayland 의 팝업 위치(`PLAN_X11_OVERRIDE_REDIRECT.md` "옵션 2").
4. **이 저장소에서 고치지 않는 것**: 업스트림 Qt5 결함 B7·B8·B9, 환경 E1(`TODO.md`).

## 3. 저장소

- 루트: `/mnt/STORAGE16T/Workspace_STORAGE16T/LCL_GTK4`. KControls, tomboy-ng 등은 `/mnt/STORAGE16T/Workspace_STORAGE16T/` 아래에 있다.
- 위젯셋: `lazarus/lcl/interfaces/gtk4/`, 바인딩은 그 안의 `gtk4bindings/`. 비교 기준은 `lazarus/lcl/interfaces/qt5/`.
- 스크래치는 저장소 안 `scratch/`(추적 안 함, `TMPDIR=scratch/tmp`). `/tmp` 를 쓰지 않는다.
- 벤더 소스가 미추적으로 많이 있다. **`git add .` 금지**, 필요한 파일만 이름으로 더한다.
- 일반 산출물은 `.gitignore`, 이 기계에만 있는 것(`lcl_gtk4/`, `gtk-4.6.9*`, `deb_build/`, `scratch/`)은 `.git/info/exclude` 에 있다.

### 3.1 공개 저장소(스냅샷)

- `https://github.com/onionmixer/LCLGtk4-prototype`. 저장소 안의 클론 `lcl_gtk4/` 에서만, **사용자가 요청할 때만** push 한다.
- 추적 파일의 사본이다. `lazarus/README.md` 는 빼고, 공개 쪽 최상위 `README.md` 는 그대로 둔다.
- 방법: `git ls-files` 목록으로 `rsync --files-from` → `git add --pathspec-from-file` → 양쪽 `git ls-files -s` 의 해시 전수 대조 → 커밋 → `git push origin main`.
  작업 저장소가 강제로 추적하는 `*.log` 는 공개 클론에서 `git add -f` 가 필요하다.

### 3.2 deb 패키지

- 빌드는 저장소 안 `deb_build/4.4/` 에서만 한다. 절차, 함정, 리비전별 기록은 `deb_build/4.4/REBUILD-2026-09-02.md`.
- 설치 스크립트 `deb_build/4.4/install-4.4-dfsg12.sh`(sudo 가 필요해 사용자가 실행한다). 되돌리기용으로 -10, -11 패키지를 남겼다.
- GTK4 부분은 quilt 패치 `add-gtk4-widgetset.patch`(74개 파일)다. `lcl/interfaces/Makefile.fpc` 는 데비안 패치본을 유지한다(덮으면 carbon 이 되살아나 빌드가 깨진다).
- 전체 빌드에 약 4.3G 가 든다. 디스크 여유는 1.2T 다(2026-12-30, 93% 사용).

## 4. 작업 방식

- **무엇을 고치는가**: `PLAN_GTK4_TEST_MATRIX.md` §1 의 A(멈춤·비정상 종료)·B(입력이나 글이 없어짐)·C(보통 쓰임에서 결과가 qt5 와 다름). 나머지는 알려진 차이로 적고 작업으로 만들지 않는다.
- **기준은 qt5**: gtk2 와 qt5 가 다르면 qt5 를 따른다.
- **범위**: `lazarus/lcl/interfaces/gtk4` 만 고친다. IDE(`ide/`)는 고치지 않는다. LCL 공통 코드는 세 위젯셋의 증거와 사용자 승인이 있을 때만.
- 한 항목에 최소한의 변경 하나. 위험한 변경 앞에는 되돌릴 지점을 만든다. 확대 판단을 하지 않는다.
- 소스를 고치면 `tools/parity/gates.sh` 를 돌린다. 측정은 Xvfb 에서 하고, 실제 화면의 확인은 사용자가 한다.
- 교차 검토는 codex(`gpt-6.2-sol`, 추론 강도 medium). 회신은 하나하나 소스나 측정으로 다시 확인한 것만 쓴다.
- 커밋과 push 는 사용자가 요청할 때만. 커밋 메시지 끝에 `Co-Authored-By: <그 세션의 Claude 모델> <noreply@anthropic.com>`.
- 내가 시작한 프로세스만 멈춘다. 사용자의 데스크톱, fcitx5, tomboy-ng 를 건드리지 않는다. `pkill -f` 를 쓰지 않는다.
- 셸의 작업 디렉터리는 명령 사이에 유지된다. 파일은 절대 경로로 고친다.

### 해 보고 되돌린 접근 (다시 하지 않는다)

- 폼의 런타임 키 컨트롤러를 GtkWindow 로 **옮기기**: 컨트롤 없는 폼에서 멈춘다(지금은 컨트롤러를 하나 **더해** 해결했다).
- 편집란의 문자 이벤트를 키 값에서 만들기: 입력기와 겹쳐 한글이 깨진다.
- 입력기의 커밋 순서를 추측으로 다시 맞추기.
- 메뉴를 연 채 항목 하나만 바꿔 끼우기, 빈 포커스를 강제로 되찾기, 팝업이 떠 있는 동안 포커스 통지를 모두 멈추기.
