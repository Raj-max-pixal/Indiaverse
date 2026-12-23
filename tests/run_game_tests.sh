#!/bin/sh
# Runs the gameplay suites, four at a time. Usage: tests/run_game_tests.sh [godot binary]
G=${1:-godot}; D=$(cd "$(dirname "$0")/../game" && pwd); T=$(mktemp -d); rc=0; n=0
for p in ${PARTS:-move missions body pets webcam wheels streets people police talk roads rides sky sea surf rain challan fleet0 fleet1 fleet2 exit places0 places1 places2 places3 places4 places5 dive race clear0 clear1 clear2 clear3 race-munnar-bike race-chennai-car race-hyderabad-auto race-visakhapatnam-sport}; do
  ( XDG_DATA_HOME=$T/$p timeout ${LIMIT:-170} "$G" --headless --fixed-fps 60 --path "$D" -- --script=smoke --part=$p >/dev/null 2>$T/$p.log; echo $? >$T/$p.rc ) &
  n=$((n+1)); [ $((n % 4)) = 0 ] && wait
done; wait
for p in ${PARTS:-move missions body pets webcam wheels streets people police talk roads rides sky sea surf rain challan fleet0 fleet1 fleet2 exit places0 places1 places2 places3 places4 places5 dive race clear0 clear1 clear2 clear3 race-munnar-bike race-chennai-car race-hyderabad-auto race-visakhapatnam-sport}; do echo "== $p (exit $(cat $T/$p.rc))"; grep -E "^(PASS|FAIL|RESULT)|SCRIPT ERROR|^ERROR|   at:|\[[0-9]\]" $T/$p.log | grep -vE "resource.cpp|still in use" | awk '!s[$0]++' | head -60; [ "$(cat $T/$p.rc)" = 0 ] || rc=1; if grep -q "SCRIPT ERROR" $T/$p.log; then rc=1; fi; done; exit $rc
