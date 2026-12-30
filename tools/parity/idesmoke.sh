#!/bin/bash
# idesmoke.sh <outdir> [display]  -> starts the repo gtk4 IDE under Xvfb with a throwaway config dir, lets it run
# about 40 s (passing the first-run setup dialog), takes a screenshot, stops it. Prints: alive, window count, error-line count. Logs in <outdir>.
R=$(cd "$(dirname "$0")/../.." && pwd); OUT=$1; DN=$2; [ -z "$DN" ] && DN=93
[ -z "$OUT" ] && { echo "usage: idesmoke.sh <outdir> [display]"; exit 2; }
mkdir -p "$OUT/pcp"; unset XAUTHORITY
export DISPLAY=:$DN GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 GTK_A11Y=none LANG=C.UTF-8
Xvfb :$DN -ac -screen 0 1600x1000x24 >/dev/null 2>&1 & XPID=$!
for i in $(seq 1 60); do xdpyinfo -display :$DN >/dev/null 2>&1 && break; sleep 0.1; done
"$R/lazarus/lazarus" --pcp="$OUT/pcp" --lazarusdir="$R/lazarus" --skip-last-project --no-splash-screen > "$OUT/ide.log" 2>&1 & PID=$!
sleep 14
# a fresh config dir shows the setup dialog first: press its "Start IDE" button (bottom right)
SETUP=$(xdotool search --onlyvisible --name "Welcome to Lazarus" 2>/dev/null | head -1)
if [ -n "$SETUP" ]; then
  eval $(xdotool getwindowgeometry --shell $SETUP)
  xdotool mousemove $((X + WIDTH - 70)) $((Y + HEIGHT - 34)) click 1
  echo "setup dialog: pressed Start IDE"
fi
sleep 25
ALIVE=no; kill -0 $PID 2>/dev/null && ALIVE=yes
WINS=$(xdotool search --onlyvisible --name "." 2>/dev/null | wc -l)
TITLES=$(for w in $(xdotool search --onlyvisible --name "." 2>/dev/null | head -12); do xdotool getwindowname $w 2>/dev/null; done | sort -u | tr "\n" "|")
import -window root "$OUT/ide.png" 2>/dev/null
kill $PID 2>/dev/null; sleep 1; kill -9 $PID 2>/dev/null; wait $PID 2>/dev/null
kill $XPID 2>/dev/null; wait $XPID 2>/dev/null
ERRS=$(grep -c -i -e "access violation" -e "segmentation" -e "CRITICAL" -e "runtime error" -e "exception" "$OUT/ide.log")
echo "alive=$ALIVE windows=$WINS errlines=$ERRS titles=$TITLES"
