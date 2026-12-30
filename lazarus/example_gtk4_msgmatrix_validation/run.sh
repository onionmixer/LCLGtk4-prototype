#!/bin/bash
# run.sh <gtk4|qt5|gtk2> <probe|input|eto> [display]  -> out/<ws>_<mode>.log  (Xvfb, no window manager)
S=$(cd "$(dirname "$0")" && pwd); WS=$1; MODE=$2; DN=$3; [ -z "$DN" ] && DN=95
mkdir -p "$S/out"; OUT=$S/out/$WS'_'$MODE.log; ERR=$S/out/$WS'_'$MODE.stderr
unset XAUTHORITY; export DISPLAY=:$DN GDK_BACKEND=x11 QT_QPA_PLATFORM=xcb GSK_RENDERER=cairo NO_AT_BRIDGE=1 GTK_A11Y=none GTK_IM_MODULE=gtk-im-context-simple QT_IM_MODULE=simple LANG=C.UTF-8
Xvfb :$DN -ac -screen 0 1200x900x24 >/dev/null 2>&1 & XPID=$!
for i in $(seq 1 60); do xdpyinfo -display :$DN >/dev/null 2>&1 && break; sleep 0.1; done; sleep 0.3
[ -n "$MMPRE" ] && eval "$MMPRE"
SP=; if [ "$MODE" = shot ]; then ( sleep 3; import -window root "$S/out/$WS"_shot.png 2>/dev/null || xwd -root -silent | convert xwd:- "$S/out/$WS"_shot.png ) & SP=$!; fi
timeout ${MMTIMEOUT:-90} "$S/msgmatrix_$WS" "$MODE" $4 > "$OUT" 2> "$ERR"; echo "PROCEXIT $?" >> "$OUT"; [ -n "$SP" ] && wait $SP
kill $XPID 2>/dev/null; wait $XPID 2>/dev/null
grep -q '^DONE' "$OUT"
