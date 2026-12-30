#!/bin/bash
# valsuite.sh <outdir> [display]
# Builds every lazarus/example_gtk4_*/<name>.lpr against the repo's prebuilt gtk4 LCL units and runs it
# under Xvfb (no window manager), saving stdout to <outdir>/<name>.log. Used to compare the widgetset
# before/after a change: run once per state, then diff the two output directories.
# Skips the interactive harnesses that have their own run scripts.
T=$(cd "$(dirname "$0")" && pwd); P=$(cd "$T/../../lazarus" && pwd)
OUT=$1; DN=$2; [ -z "$DN" ] && DN=97
[ -z "$OUT" ] && { echo "usage: valsuite.sh <outdir> [display]"; exit 2; }
mkdir -p "$OUT/bin" "$OUT/lib"; OUT=$(cd "$OUT" && pwd)
LCLU=$P/lcl/units/x86_64-linux; LAZU=$P/components/lazutils/lib/x86_64-linux; FT=$P/components/freetype/lib/x86_64-linux; PK=$P/packager/units/x86_64-linux
export CHECKLIST_VALIDATION_AUTO=1 STDLISTCOMBO_VALIDATION_AUTO=1   # the two examples whose variable is not <NAME>_AUTO
unset XAUTHORITY; export DISPLAY=:$DN GDK_BACKEND=x11 GSK_RENDERER=cairo NO_AT_BRIDGE=1 GTK_A11Y=none GTK_IM_MODULE=gtk-im-context-simple LANG=C.UTF-8
Xvfb :$DN -ac -screen 0 1280x1024x24 >/dev/null 2>&1 & XPID=$!
for i in $(seq 1 60); do xdpyinfo -display :$DN >/dev/null 2>&1 && break; sleep 0.1; done; sleep 0.3
for lpr in "$P"/example_gtk4_*/*.lpr; do
  d=$(basename "$(dirname "$lpr")"); n=$(basename "$lpr" .lpr)
  case $d in *keymatrix*|*mousematrix*|*msgmatrix*|*clipmatrix*|*allocmatrix*|*trayicon_matrix*) continue ;; esac
  rm -rf "$OUT/lib/$n"; mkdir -p "$OUT/lib/$n"
  ( cd "$(dirname "$lpr")" && fpc -MObjFPC -Scghi -Cg -O1 -g -gl -l -vewnhibq -dLCL -dLCLgtk4 \
      -Fu$LCLU/gtk4 -Fu$LCLU -Fu$LAZU -Fu$FT -Fu$PK -Fu. -Fi$LCLU/../../include -Fi$LCLU/../.. -Fi$LCLU/../../interfaces/gtk4 \
      -FU$OUT/lib/$n -FE$OUT/bin -o$OUT/bin/$n "$lpr" > "$OUT/$n.build" 2>&1 )
  if [ ! -x "$OUT/bin/$n" ]; then echo "BUILDFAIL $n"; echo "BUILDFAIL" > "$OUT/$n.log"; continue; fi
  AV=$(echo "$n" | tr a-z A-Z)_AUTO   # e.g. CALENDAR_VALIDATION_AUTO=1 starts the scripted run
  ( cd "$(dirname "$lpr")" && env "$AV=1" timeout 45 "$OUT/bin/$n" > "$OUT/$n.log" 2> "$OUT/$n.stderr"; echo "PROCEXIT $?" >> "$OUT/$n.log" )
  echo "$n $(tail -1 "$OUT/$n.log") lines=$(wc -l < "$OUT/$n.log")"
done
kill $XPID 2>/dev/null; wait $XPID 2>/dev/null
rm -rf "$OUT/lib"
