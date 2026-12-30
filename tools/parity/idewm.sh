#!/bin/bash
# idewm.sh <outdir> [display]  -> runs the repo gtk4 IDE twice under an isolated gnome-shell (X11 window
# manager on Xvfb, same isolation as example_gtk4_msgmatrix_validation/run_wm.sh) with one throwaway config
# dir. Run 1: record the window positions twice (10 s apart), move the Object Inspector, close the IDE with
# Alt+F4. Run 2: record the positions again. Shows whether windows keep their place, drift, and come back
# where they were. Stops only what it started. Logs and screenshots in <outdir>.
R=$(cd "$(dirname "$0")/../.." && pwd); OUT=$1; DN=$2; [ -z "$DN" ] && DN=94
[ -z "$OUT" ] && { echo "usage: idewm.sh <outdir> [display]"; exit 2; }
mkdir -p "$OUT/pcp"; OUT=$(cd "$OUT" && pwd)
W=$(mktemp -d); mkdir -p $W/run $W/config $W/cache $W/data; chmod 700 $W/run
unset XAUTHORITY WAYLAND_DISPLAY
export DISPLAY=:$DN GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 GTK_A11Y=none LANG=C.UTF-8
export XDG_RUNTIME_DIR=$W/run XDG_CONFIG_HOME=$W/config XDG_CACHE_HOME=$W/cache XDG_DATA_HOME=$W/data GSETTINGS_BACKEND=memory XDG_SESSION_TYPE=x11
Xvfb :$DN -ac -screen 0 1600x1000x24 +extension GLX +render >/dev/null 2>&1 & XPID=$!
for i in $(seq 1 60); do xdpyinfo -display :$DN >/dev/null 2>&1 && break; sleep 0.1; done
dbus-run-session -- gnome-shell --x11 > "$OUT/wm_shell.log" 2>&1 & SPID=$!
for i in $(seq 1 40); do sleep 0.5; xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" && break; done
# gnome-shell starts in the overview; Escape leaves it. On a loaded machine the shell may not be drawn yet when the
# first Escape arrives, so it is sent again (harmless when the overview is already closed and no window exists).
sleep 2; xdotool key Escape; sleep 3; xdotool key Escape; sleep 1.5
xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" || echo "NO WINDOW MANAGER"
abs() { # real position of the client window (xdotool's own figure is off under a reparenting window manager)
  X=$(xwininfo -id $1 2>/dev/null | sed -n 's/.*Absolute upper-left X: *//p'); Y=$(xwininfo -id $1 2>/dev/null | sed -n 's/.*Absolute upper-left Y: *//p')
  WIDTH=$(xwininfo -id $1 2>/dev/null | sed -n 's/.*Width: *//p'); HEIGHT=$(xwininfo -id $1 2>/dev/null | sed -n 's/.*Height: *//p')
}
geo() { # one line per visible IDE window: title, client position and size, frame extents
  for w in $(xdotool search --onlyvisible --name "." 2>/dev/null); do
    n=$(xdotool getwindowname $w 2>/dev/null); case "$n" in *Lazarus*|"Object Inspector"|"Source Editor"|Form1|Messages) ;; *) continue;; esac
    abs $w
    fe=$(xprop -id $w _NET_FRAME_EXTENTS 2>/dev/null | sed 's/.*= //')
    echo "  $1 | $n | $X,$Y ${WIDTH}x$HEIGHT | fe=$fe"
  done | sort
}
run() {
  "$R/lazarus/lazarus" --pcp="$OUT/pcp" --lazarusdir="$R/lazarus" --skip-last-project --no-splash-screen > "$OUT/ide$1.log" 2>&1 & PID=$!
  sleep 14
  SETUP=$(xdotool search --onlyvisible --name "Welcome to Lazarus" 2>/dev/null | head -1)
  if [ -n "$SETUP" ]; then
    abs $SETUP
    xdotool mousemove $((X + WIDTH - 70)) $((Y + HEIGHT - 34)) click 1; echo "run$1: setup dialog: pressed Start IDE"
    # if the overview was still open the first click only closed it: press again while the dialog is there
    for k in 1 2; do
      sleep 3; [ -z "$(xdotool search --onlyvisible --name "Welcome to Lazarus" 2>/dev/null | head -1)" ] && break
      abs $SETUP; xdotool mousemove $((X + WIDTH - 70)) $((Y + HEIGHT - 34)) click 1; echo "run$1: setup dialog: pressed Start IDE again ($k)"
    done
  fi
  sleep 22
  geo "run$1 t0"
  sleep 10
  geo "run$1 t10"
  if [ "$1" = 1 ]; then
    OI=$(xdotool search --onlyvisible --name "^Object Inspector$" 2>/dev/null | head -1)
    [ -n "$OI" ] && { xdotool windowmove $OI 900 300; sleep 2; geo "run1 moved-OI"; }
  fi
  import -window root "$OUT/ide$1.png" 2>/dev/null
  MAIN=$(xdotool search --onlyvisible --name "Lazarus IDE" 2>/dev/null | head -1)
  [ -n "$MAIN" ] && { xdotool windowactivate $MAIN; sleep 1; xdotool key alt+F4; }
  for i in $(seq 1 30); do kill -0 $PID 2>/dev/null || break; sleep 0.5; done
  if kill -0 $PID 2>/dev/null; then
    echo "run$1: still alive after Alt+F4 (windows: $(for w in $(xdotool search --onlyvisible --name "." 2>/dev/null | head -8); do xdotool getwindowname $w; done | tr "\n" "|"))"
    import -window root "$OUT/ide$1_close.png" 2>/dev/null
    kill $PID 2>/dev/null; sleep 1; kill -9 $PID 2>/dev/null
  else
    echo "run$1: closed by Alt+F4"
  fi
  wait $PID 2>/dev/null
  echo "run$1: errlines=$(grep -c -i -e "access violation" -e "segmentation" -e "CRITICAL" -e "runtime error" -e "exception" "$OUT/ide$1.log")"
}
run 1
run 2
pkill -TERM -P $SPID 2>/dev/null; kill $SPID 2>/dev/null; sleep 0.5; pkill -KILL -P $SPID 2>/dev/null; kill -9 $SPID 2>/dev/null
kill $XPID 2>/dev/null; wait 2>/dev/null; rm -rf "$W"
