#!/bin/bash
# gates.sh <tag> : all regression gates of the gtk4 widgetset: bigide, message matrix, mouse matrix, validation examples, IDE start,
# behaviour matrix (tools/parity/matrix). Result: scratch/gates/<tag>/gate.txt, ends with ALLDONE. Do not build anything meanwhile.
# The logs of the message matrix and of the examples are compared with the accepted run scratch/gates/base (gates.sh --accept <tag> sets it).
R0=$(cd "$(dirname "$0")/../.." && pwd); SP=$R0/scratch; BASE=$SP/gates/base
if [ "$1" = --accept ]; then [ -f $SP/gates/$2/gate.txt ] || { echo "no run $2"; exit 2; }; ln -sfn $2 $BASE; echo "base = $2"; exit 0; fi
[ -n "$1" ] || { echo "usage: gates.sh <tag> | --accept <tag>"; exit 2; }
TAG=$1
export TMPDIR=$SP/tmp
D=$SP/gates/$TAG; [ -e $D ] && { echo "$D exists"; exit 2; }; mkdir -p $D/post; R=$D/gate.txt; : > $R
cd $R0/lazarus && make bigide LCL_PLATFORM=gtk4 > $D/bigide.log 2>&1; echo "bigide rc=$? errs=$(grep -c -E 'Error:|Fatal:' $D/bigide.log)" >> $R
cd $R0/lazarus/example_gtk4_msgmatrix_validation; ./build.sh gtk4 > $D/msgbuild.log 2>&1; echo "msg build rc=$?" >> $R
for m in p8-od p8-odl p8-odc p8-lv p8-tabs p8-tabs2 p8-tabs3 p8-tabs4 p8-tabs5 p8-caps p8-amp p8-border p8-caption p8-drop p8-font p8-filedlg probe probe2 probe3 p12a p12b p12c p12d p12e p7 mouse keys input input2 input3 c-font c-org c-clip eto p12h p12hc; do
  MMTIMEOUT=120 ./run.sh gtk4 $m 96 >/dev/null 2>&1
  cp out/gtk4_$m.log out/gtk4_$m.stderr $D/post/
  echo "$m: stderr=$(grep -c . out/gtk4_$m.stderr) $(tail -1 out/gtk4_$m.log) diff=$(diff <(sed 's/^[0-9.]* //' $BASE/post/gtk4_$m.log) <(sed 's/^[0-9.]* //' out/gtk4_$m.log) | grep -c '^[<>]') basestderr=$(grep -c . $BASE/post/gtk4_$m.stderr)" >> $R
done
for m in g2 p12k p12j p12jc; do MMTIMEOUT=300 ./run.sh gtk4 $m 96 >/dev/null 2>&1; cp out/gtk4_$m.log out/gtk4_$m.stderr $D/post/; echo "$m: stderr=$(grep -c . out/gtk4_$m.stderr) $(tail -1 out/gtk4_$m.log)" >> $R; done
echo MSGDONE >> $R
cd $R0/lazarus/example_gtk4_mousematrix_validation; ./build.sh gtk4 > $D/mmb.log 2>&1; echo "mm build rc=$? $(grep -c 'Error:\|Fatal:' $D/mmb.log)" >> $R
for k in button combo custom edit formmenu formscroll groupbox listbox listview memo pagecontrol panel scrollbox spin synedit trackbar treeview treeview_gdb treeviewnohint; do ./run.sh gtk4 $k 71 >/dev/null 2>&1; echo "done gtk4 $k ok=$?"; done > $D/mm_run.txt 2>&1
python3 analyze.py --gate > $D/mm_gate.txt 2>&1; echo "mm gate rc=$? $(tail -1 $D/mm_gate.txt) rundiff=$(diff $BASE/mm_run.txt $D/mm_run.txt | grep -c '^[<>]')" >> $R
echo MMDONE >> $R
cd $R0; tools/parity/valsuite.sh $D/val > $D/val.out 2>&1; echo "valsuite rc=$? procexit0=$(grep -l '^PROCEXIT 0' $D/val/*.log | wc -l) logs=$(ls $D/val/*.log | wc -l) stderr=$(cat $D/val/*.stderr | wc -l)" >> $R
rm -rf $D/val/bin
for f in $D/val/*.log; do n=$(basename $f); d=$(diff $BASE/val/$n $f | grep -c '^[<>]'); [ "$d" != 0 ] && echo "  valdiff $n $d" >> $R; done
echo VALDONE >> $R
tools/parity/idesmoke.sh $D/smoke > $D/smoke.out 2>&1; tail -1 $D/smoke.out >> $R; rm -rf $D/smoke/pcp
for i in 1 2; do tools/parity/idewm.sh $D/idewm_$i > $D/idewm_$i.out 2>&1; tail -3 $D/idewm_$i.out >> $R; rm -rf $D/idewm_$i/pcp; done
cd $R0/tools/parity/matrix; ./build.sh gtk4 >> $R; ./build.sh qt5 > $D/matrix_build.txt; [ -d $SP/matrix/qt5ref/qt5 ] || python3 run.py $SP/matrix/qt5ref -w qt5 -j 20 >> $D/matrix_build.txt
python3 run.py $D/matrix -w gtk4 -j 20 > $D/matrix_run.txt 2>&1; MR=$?; ln -sfn $SP/matrix/qt5ref/qt5 $D/matrix/qt5; python3 compare.py $D/matrix --gate > $D/matrix_cmp.txt; echo "matrix rc=$? run rc=$MR $(grep -q '^cells=' $D/matrix_run.txt || echo RUN-INCOMPLETE) $(tail -1 $D/matrix_run.txt) $(grep '^cells=' $D/matrix_cmp.txt)" >> $R
echo ALLDONE >> $R
