"""groups.py <json of compare.py --json> : the differing cells by cause (H = proposed to fix, K = proposed as known difference).
First match wins; the second pattern looks at the first difference only.  Used for the review of the list; the accepted K groups go to known.txt."""
import json, re, collections, sys
R = json.load(open(sys.argv[1]))
G = [  # id, regex on cell id, regex on info ('' = any)
('H1 콤보 열린 목록 Return/Escape 가 기본·취소 단추를 누름', r'^C\.open/|cbset\..*_(09|10)|f4\.f[el]1[67]|M/combo.*/open-button', r'btn=(def|can);.*qt5|CLICK (ok|cancel)'),
('H2 마우스로 연 콤보 목록에서 첫 화살표', r'M/combo.*/open-button', ''),
('H3 스핀 Ctrl+Z 가 숫자를 지움', r'^(K|E)/f?spin/(ctrl\+z|cut-undo)$', ''),
('H4 메모가 OnKeyDown 에서 지운 키를 그대로 실행', r'^C\.eat/memo/(Down|Return|Delete)|C\.goto/memo/Return', ''),
('H6 포커스 없는 편집란을 끌면 선택 대신 글 옮기기', r'^M/(edit|comboedit|editbutton|f?spin)/drag$', ''),
('H5 그리드 셀에 한글', r'^I/grid/', ''),
('H7 목록 뷰: 코드·클릭 뒤 첫 이동 키', r'^(K|C\.\w+)/listview/(Up|Down|Home|End|Prior|Next)$|M/listview/row|lb\.lview-(01|02|03|04|05|26|36|42|43|46)$|^K/iconview/(Left|Right)', ''),
('H8 목록 뷰 캡션 편집(F2, 두 번 누름)', r'^(K|C\.\w+)/(listview|iconview)/F2|^M/(listview|iconview)/(dblclick|dbl-row)', ''),
('H9 오른쪽 단추가 줄을 고르지 않음', r'^M/(listbox|checklist|listview|iconview)/right', ''),
('H10 코드로 ItemIndex 를 바꿔도 그 줄로 스크롤하지 않음', r'^S/lb/', r'vis=0.*qt5.*vis=1'),
('H11 목록 상자·목록 뷰: 글자 키로 줄 찾기', r'^K/(listbox|checklist|listview|iconview)/a$', ''),
('H12 트랙바 PageUp/PageDown 이 PageSize 를 쓰지 않음', r'/trackbar/(Prior|Next)$', ''),
('H13 스크롤 상자 빈 곳을 누르면 포커스를 가져감', r'^(M|C\.\w+)/scrollbox/(click|dblclick|right|right-menu|drag|leave|press-out|mouse)$', ''),
('K1 편집란의 글자 키에는 OnKeyDown 이 없음(전의 결정)', r'^C\.eat/.*/(a|space)$', ''),
('K2 스핀은 범위 밖 글자도 받고 나갈 때 맞춤', r'^(K|E|C\.\w+|I)/f?spin/', r'text='),
('K3 GTK 의 실행 취소 단위(N-124)', r'^E/.*(undo|many)|^S/cu/cu\.u[ce](08|10|14)|cu\.ui14|^I/.*/undo|^K/memo/ctrl\+z', ''),
('H14 한글 조합 중 Return 이 기본 단추를 누르지 않음', r'^I/(edit|f?spin|comboedit|editbutton)/return', ''),
('K4 GTK4 용 fcitx 모듈(LCL 없는 GTK4 도 같음)', r'^I/', ''),
('K17 End·Ctrl+PageDown 으로 탭 넘김(gtk4 만), Shift+Tab 이 스크롤 상자에 섬', r'pcset\.(07|08|10)$|pcy\.y32$|pcz\.z(16|19|23|29)$|^K/pagecontrol/End|^C\.box/pagecontrol', ''),
('K12b 쪽 바꿈 처리기가 도중에 그 쪽을 없애거나 옮김', r'pcz\.z(10|11|14|80|81)$', ''),
('K5 쪽을 코드로 바꿀 때의 포커스(N-291 결정)', r'^C\.goto/|^S/pc2/', ''),
('K6 PageUp/PageDown 의 한 쪽 크기(줄 높이·테마)', r'/(Prior|Next)$|cbstart\..*_1[23]|cbta\.a2[1-4]$', ''),
('K7 체크 목록의 이동 키·Space(결정: 그대로)', r'^S/lb/lb\.lcheck|^K/checklist/space', ''),
('H15 편집란을 누르면 전체 선택 / 캐럿만', r'^(M|C\.\w+)/(edit|f?spin|comboedit|editbutton)/(click|leave|press-out|mouse)', ''),
('K16 누르는 자리가 두 위젯셋에서 다름, 누른 채 끌기, 우클릭 포커스', r'^M/grid/right-menu', ''),
('K9 마우스로 연 메뉴: 첫 Down 이 둘째 항목(GTK 는 첫 항목이 이미 골라짐)', r'^M/.*/right-menu', ''),
('H16 휠이 스핀 값을 바꾸고 포커스를 가져감, 콤보는 바꾸지 않음', r'^M/(f?spin|comboedit|combolist)/wheel', ''),
('K10 스크롤 상자의 휠 폭', r'^M/.*/wheel', ''),
('K11 Ctrl·Shift·Alt+이동 키, Ctrl/Shift+누름', r'^S/lb/|cbmod|cbta\.a42|f4\.f[el]25|^M/.*/(ctrl|shift)-row', ''),
('K12 F4·OnDropDown 처리기가 도중에 바꿈(결정·N-287)', r'^S/cb/(f4|cbedge)', ''),
('K13 목록의 Ctrl+C 가 줄의 글을 복사', r'^K/.*/ctrl\+c', ''),
('K14 사용자 컨트롤에서 화살표가 포커스를 옮김(qt5)', r'^K/custom/', ''),
('K15 코드·처리기 뒤의 캐럿 자리, 고친 뒤의 ItemIndex', r'^S/(cu|cb)/|^C\.move/|^C\.open/|open-outside|^K/memo/ctrl', ''),
('K16 누르는 자리가 두 위젯셋에서 다름, 누른 채 끌기, 우클릭 포커스', r'^M/|^C\.\w+/memo/mouse|^C\.dis|/dbl-type$', ''),
('K18 읽기 전용 메모의 위·아래(선택 뒤 출발 자리)', r'^C\.ro/', ''),
]
C = collections.OrderedDict((g[0], []) for g in G); U = []
for k, r in R.items():
    if r['v'] not in 'ARF': continue
    for n, a, b in G:
        if re.search(a, k) and re.search(b, r['info']): C[n].append(k); break
    else: U.append(k + ' ' + r['info'][:150])
print('total', sum(map(len, C.values())) + len(U), 'unclassified', len(U))
for n, l in C.items(): print(f'{len(l):4} {n}   ' + ' '.join(l[:(99 if len(l) < 9 else 7)]))
print('\n'.join(U))
json.dump(C, open(sys.argv[1] + '.groups', 'w'), ensure_ascii=False)
