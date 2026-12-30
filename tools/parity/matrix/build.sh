#!/bin/bash
# build.sh <gtk4|qt5> [program...] : links the matrix programs with the current units into scratch/matrix/bin
# gtk4 = the units of this tree, qt5 = the installed Lazarus 4.4 (the reference)
M=$(cd "$(dirname "$0")" && pwd); R=$(cd "$M/../../.." && pwd); P=$R/lazarus; WS=$1; shift; B=$R/scratch/matrix; mkdir -p $B/bin $B/lib/$WS $R/scratch/tmp; export TMPDIR=$R/scratch/tmp
case $WS in
  gtk4) LCLU=$P/lcl/units/x86_64-linux; LAZU=$P/components/lazutils/lib/x86_64-linux; FT=$P/components/freetype/lib/x86_64-linux; PK=$P/packager/units/x86_64-linux ;;
  qt5) SYS=/usr/lib/lazarus/4.4; LCLU=$SYS/lcl/units/x86_64-linux; LAZU=$SYS/components/lazutils/lib/x86_64-linux; FT=$SYS/components/freetype/lib/x86_64-linux; PK=$SYS/packager/units/x86_64-linux ;;
  *) echo "usage: build.sh gtk4|qt5 [program...]"; exit 2 ;;
esac
RC=0
for p in ${@:-matrix cb pc2 cu lb}; do
  s=$M/$p.lpr; [ -f $s ] || s=$M/scenarios/$p.lpr
  rm -f $B/bin/${p}_$WS
  fpc -MObjFPC -Scghi -O1 -g -gl -l -dLCL -dLCL$WS -Fu$LCLU/$WS -Fu$LCLU -Fu$LAZU -Fu$FT -Fu$PK -Fu$M/scenarios -FU$B/lib/$WS -FE$B/bin -o$B/bin/${p}_$WS $s > $B/build_${p}_$WS.log 2>&1
  if [ -x $B/bin/${p}_$WS ]; then echo "$p $WS ok"; else echo "BUILD FAILED $p $WS"; grep -E 'Error|Fatal' $B/build_${p}_$WS.log | head -5; RC=1; fi
done
exit $RC
