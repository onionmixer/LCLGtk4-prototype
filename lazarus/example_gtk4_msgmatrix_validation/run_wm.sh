#!/bin/bash
# run_wm.sh <gtk4|qt5|gtk2> <mode> [display] [arg]  -> out/<ws>_<mode>_wm.log
# Like run.sh, but with a window manager: an isolated gnome-shell (own D-Bus session, own
# runtime/config/cache dirs, memory GSettings) on the Xvfb display. Stops only what it started.
S=$(cd "$(dirname "$0")" && pwd); WS=$1; MODE=$2; DN=$3; [ -z "$DN" ] && DN=97
mkdir -p "$S/out"; OUT=$S/out/$WS'_'$MODE'_wm.log'; ERR=$S/out/$WS'_'$MODE'_wm.stderr'
W=$(mktemp -d); mkdir -p $W/run $W/config $W/cache $W/data; chmod 700 $W/run
unset XAUTHORITY WAYLAND_DISPLAY
export DISPLAY=:$DN GDK_BACKEND=x11 QT_QPA_PLATFORM=xcb GSK_RENDERER=cairo NO_AT_BRIDGE=1 GTK_A11Y=none GTK_IM_MODULE=gtk-im-context-simple QT_IM_MODULE=simple LANG=C.UTF-8
export XDG_RUNTIME_DIR=$W/run XDG_CONFIG_HOME=$W/config XDG_CACHE_HOME=$W/cache XDG_DATA_HOME=$W/data GSETTINGS_BACKEND=memory XDG_SESSION_TYPE=x11
Xvfb :$DN -ac -screen 0 1600x1000x24 +extension GLX +render >/dev/null 2>&1 & XPID=$!
for i in $(seq 1 60); do xdpyinfo -display :$DN >/dev/null 2>&1 && break; sleep 0.1; done
dbus-run-session -- gnome-shell --x11 > "$S/out/wm_shell.log" 2>&1 & SPID=$!
for i in $(seq 1 40); do sleep 0.5; xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" && break; done
sleep 2
# gnome-shell starts in the Activities overview, where windows cannot be activated or restored: leave it
# (sent twice: on a loaded machine the shell may not be drawn yet when the first one arrives)
xdotool key Escape; sleep 3; xdotool key Escape; sleep 1.5
xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" || echo "NO WINDOW MANAGER" > "$ERR.wm"
[ -n "$MMPRE" ] && eval "$MMPRE"
timeout 170 "$S/msgmatrix_$WS" "$MODE" $4 > "$OUT" 2> "$ERR"; echo "PROCEXIT $?" >> "$OUT"
pkill -TERM -P $SPID 2>/dev/null; kill $SPID 2>/dev/null; sleep 0.5; pkill -KILL -P $SPID 2>/dev/null; kill -9 $SPID 2>/dev/null
kill $XPID 2>/dev/null; wait 2>/dev/null; rm -rf "$W"
grep -q '^DONE' "$OUT"
