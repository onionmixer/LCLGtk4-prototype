#!/bin/sh
# usage: drive.sh <mode> <scenario>
MODE=$1; SC=$2; rm -f "$(dirname "$0")/out_$1_$2.log"
D=$(dirname "$0")
GDK_BACKEND=x11 "$D/grab" $MODE >> "$D/out_${MODE}_${SC}.log" 2>&1 &
PID=$!
sleep 2
W=$(xdotool search --onlyvisible --pid $PID | head -1)
eval $(xdotool getwindowgeometry --shell $W)
at() { xdotool mousemove $((X + $1)) $((Y + $2)); sleep 0.3; }
mark() { echo "--- $1" >> "$D/out_${MODE}_${SC}.log"; sleep 0.1; }
case $SC in
  a) at 60 60; mark "click8 on A"; xdotool click 8; sleep 0.4; at 270 60; mark "click1 on B"; xdotool click 1; sleep 0.4; mark "click1 on B again"; xdotool click 1; sleep 0.4;;
  c) at 60 60; mark "click8 on A"; xdotool click 8; sleep 0.4; at 470 40; mark "click1 on button C"; xdotool click 1; sleep 0.4; mark "click1 on C again"; xdotool click 1; sleep 0.4;;
  f) at 60 165; mark "click1 on entry E (focus)"; xdotool click 1; sleep 0.4; xdotool type ab; sleep 0.3; mark "click8 on E"; xdotool click 8; sleep 0.5; mark "type c"; xdotool type c; sleep 0.3; at 470 40; mark "click1 on button C"; xdotool click 1; sleep 0.4;;
  l) at 60 60; mark "left down on A, click8, left up"; xdotool mousedown 1; sleep 0.2; xdotool click 8; sleep 0.3; at 270 60; mark "moved to B, left up"; xdotool mouseup 1; sleep 0.4; mark "click1 on B"; xdotool click 1; sleep 0.4;;
esac
kill $PID; wait $PID 2>/dev/null
