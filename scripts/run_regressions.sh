#!/bin/bash
# Runs the source-level regressions side by side, using the commands in each README.
cd "$(dirname "$0")/.."; mkdir -p .build/regressions
compile() { xcrun swiftc -module-cache-path .build/ModelTestCache promise_timer/$1.swift Tests/$2/main.swift -o .build/regressions/$2 && .build/regressions/$2; }
export -f compile
one() { n=$1; log=.build/regressions/$n.log
  if [ -f Tests/$n/run.sh ]; then bash Tests/$n/run.sh > $log 2>&1
  elif [ $n = NativeAdLayout ]; then echo "skip $n (needs a booted simulator, see its run.py)"; return
  elif [ $n = PixelTypography ]; then python3 Tests/$n/test_guard.py > $log 2>&1
  elif [ $n = CoreEffortRegression ]; then compile PochiCoreEffort $n > $log 2>&1
  elif [ $n = WorkoutSoundRegression ]; then compile WorkoutSoundCue $n > $log 2>&1
  elif [ -f Tests/$n/run.py ]; then python3 Tests/$n/run.py > $log 2>&1
  else awk '/^```sh/{f=1;next}/^```/{exit}f' Tests/$n/README.md > .build/regressions/$n.sh; [ -s .build/regressions/$n.sh ] || { echo "NOCMD $n"; return; }; bash -e .build/regressions/$n.sh > $log 2>&1; fi
  r=$?; [ $r = 0 ] && echo "ok   $n: $(tail -1 $log | cut -c1-90)" || { echo "FAIL $n"; grep -E 'error|rror:|atal' $log | head -5; }; }
export -f one
ls Tests | xargs -P 4 -I{} bash -c 'one {}'
