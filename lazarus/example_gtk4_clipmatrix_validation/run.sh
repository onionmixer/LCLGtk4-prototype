#!/bin/bash
# run.sh <gtk4|qt5|gtk2> [display-number]  -> out/<ws>.log  (one Xvfb, no window manager, no clipboard manager except cmgr in S14)
S=$(cd "$(dirname "$0")" && pwd); WS=$1; DN=$2; [ -z "$DN" ] && DN=97
BIN=$S/clipmatrix_$WS; OUT=$S/out; mkdir -p "$OUT"; LOG=$OUT/$WS.log; ERR=$OUT/$WS.stderr; : > "$LOG"; : > "$ERR"
test -x "$BIN" || { echo "no binary $BIN"; exit 2; }
export DISPLAY=:$DN GDK_BACKEND=x11 QT_QPA_PLATFORM=xcb NO_AT_BRIDGE=1 GTK_A11Y=none LANG=C.UTF-8
Xvfb :$DN -screen 0 1024x768x24 -nolisten tcp >/dev/null 2>&1 & XV=$!
for i in $(seq 1 50); do xdpyinfo >/dev/null 2>&1 && break; sleep 0.1; done
xdpyinfo >/dev/null 2>&1 || { echo "Xvfb not ready"; kill $XV; exit 3; }
TXT='한글 ABC é'
TMO=20
say() { echo "$*" >> "$LOG"; }
APP=0; APPLOG=$OUT/$WS.app
app() { : > "$APPLOG"; timeout $TMO "$BIN" "$@" >> "$APPLOG" 2>> "$ERR" & APP=$!; }
ready() { local n=$1; [ -z "$n" ] && n=100; for i in $(seq 1 $n); do grep -q '^READY' "$APPLOG" && return 0; kill -0 $APP 2>/dev/null || return 1; sleep 0.1; done; return 1; }
fin() { wait $APP; local rc=$?; grep -v -e '^READY' -e '^QUIT' -e '^END' "$APPLOG" >> "$LOG"; [ $rc -eq 124 ] && say "APP TIMEOUT-KILLED"; [ $rc -ne 0 ] && [ $rc -ne 124 ] && say "APP exit=$rc"; return 0; }
xtargets() { local t; t=$(timeout 5 xclip -o -sel $1 -t TARGETS 2>/dev/null | sort | tr '\n' ' '); [ -z "$t" ] && t=NONE; say "X $1 targets: $t"; }
xget() { local h; local l=$2; if [ -n "$2" ]; then h=$(timeout 5 xclip -o -sel $1 -t $2 2>/dev/null | xxd -p | tr -d '\n' | head -c 200); else l=text; h=$(timeout 5 xclip -o -sel $1 2>/dev/null | xxd -p | tr -d '\n' | head -c 200); fi; [ -z "$h" ] && h=EMPTY; say "X $1 $l: $h"; }
own() { xclip -quiet -i "$@" <&0 >/dev/null 2>&1 & OW=$!; sleep 0.4; }   # <&0: a background job would otherwise read /dev/null
unown() { kill $OW 2>/dev/null; wait $OW 2>/dev/null; }

say "--- S1 app sets text on CLIPBOARD"; app set-text c "$TXT" 2500; ready && { xtargets clipboard; xget clipboard; xget clipboard UTF8_STRING; }; fin
say "--- S2 app sets text on PRIMARY"; app set-text p "$TXT" 2500; ready && { xtargets primary; xget primary; xget clipboard; }; fin
say "--- S3 app sets text then empty string"; app set-empty c "" 2500; ready && { xtargets clipboard; xget clipboard; }; fin
say "--- S4 app sets html"; app set-html c "굵게" 2500; ready && { xtargets clipboard; xget clipboard text/html; xget clipboard; }; fin
say "--- S5 app sets bitmap"; app set-bitmap c "" 2500; ready && { xtargets clipboard; for t in image/bmp image/png; do n=$(timeout 5 xclip -o -sel clipboard -t $t 2>/dev/null | wc -c); say "X clipboard $t bytes: $n"; done; }; fin
say "--- S6 app sets custom binary format"; app set-custom c "" 2500; ready && { xtargets clipboard; xget clipboard application/x-clipmatrix; }; fin
say "--- S7 app owns via OnRequest, external read, then external takes ownership"; app set-request c "" 4000; ready && { xget clipboard; sleep 0.3; own -sel clipboard <<< other; sleep 1; unown; }; fin
say "--- S8 external text -> app"; own -sel clipboard < <(printf '%s' "$TXT"); app get-formats c "" 300; ready; fin; app get-text c "" 300; ready; fin; unown
say "--- S9 external html only -> app"; own -sel clipboard -t text/html < <(printf '<i>기울임</i>'); app get-formats c "" 300; ready; fin; app get-html c "" 300; ready; fin; app get-text c "" 300; ready; fin; unown
python3 -c "
import zlib,struct
def ch(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
raw=b''.join(b'\x00'+b'\xff\x00\x00'*3 for _ in range(2))
open('$OUT/t.png','wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',3,2,8,2,0,0,0))+ch(b'IDAT',zlib.compress(raw))+ch(b'IEND',b''))"
say "--- S10 external png only -> app"; own -sel clipboard -t image/png < "$OUT/t.png"; app get-formats c "" 300; ready; fin; app get-picture c "" 300; ready; fin; unown
say "--- S11 external custom format -> app"; own -sel clipboard -t application/x-clipmatrix < <(printf 'A\0B\0'); app get-custom c "" 300; ready; fin; unown
say "--- S12 app reads its own text"; app set-get-own c "$TXT" 300; ready; fin
say "--- S13 external owner that never answers (SIGSTOP)"; own -sel clipboard <<< frozen; kill -STOP $OW; TMO=45; app get-text c "" 300; ready 440; fin; TMO=20; kill -CONT $OW; unown
say "--- S14 normal exit with a clipboard manager present"; "$S/cmgr" 7 > "$OUT/$WS.cmgr" 2>&1 & CM=$!; sleep 0.5; app set-text c exit-text 800; ready; fin; sleep 1.5
r=$(grep '^CMGR request' "$OUT/$WS.cmgr" | sort | uniq -c | tr -s ' ' | tr '\n' ';'); [ -z "$r" ] && r=NO-REQUEST; say "CMGR saw: $r"; xtargets clipboard; kill $CM 2>/dev/null; wait $CM 2>/dev/null
say "--- S15 app sets text on SECONDARY"; own -sel primary <<< primary-before; P=$OW; app set-text s "sec" 2500; ready && { xget primary; xget secondary; }; fin; kill $P 2>/dev/null; wait $P 2>/dev/null
say "--- S16 app copies a 1 MB text 200 times"; app set-many c "" 1500; ready; fin   # no external read: GTK 4.6.9 itself hangs when an X11 client reads more than about 256 KB (see README)
say "--- S17 edit pastes from an owner that never answers, then from a normal owner"; own -sel clipboard <<< frozen; TMO=45; app paste-edit c late 300; for i in $(seq 1 50); do grep -q '^WAITING' "$APPLOG" && break; sleep 0.1; done; sleep 0.8; kill -STOP $OW; ready 440; fin; TMO=20; kill -CONT $OW; unown; own -sel clipboard < <(printf 'new'); app paste-edit c "" 300; ready; fin; unown
say "--- stderr: $(grep -c -i -e critical -e 'warning' "$ERR") critical/warning lines"
kill $XV; wait $XV 2>/dev/null
echo "done $WS: $(wc -l < "$LOG") lines"
