#!/bin/sh
# Runs the four gameplay suites in parallel. Usage: tests/run_game_tests.sh [godot binary]
G=${1:-godot}; D=$(cd "$(dirname "$0")/../game" && pwd); T=$(mktemp -d); rc=0
for p in ${PARTS:-move missions body streets}; do
  ( XDG_DATA_HOME=$T/$p timeout ${LIMIT:-100} "$G" --headless --fixed-fps 60 --path "$D" -- --script=smoke --part=$p >/dev/null 2>$T/$p.log; echo $? >$T/$p.rc ) &
done; wait
for p in ${PARTS:-move missions body streets}; do echo "== $p (exit $(cat $T/$p.rc))"; grep -E "^(PASS|FAIL|RESULT)|SCRIPT ERROR|^ERROR|   at:|\[[0-9]\]" $T/$p.log | grep -vE "resource.cpp|still in use" | awk '!s[$0]++' | head -60; [ "$(cat $T/$p.rc)" = 0 ] || rc=1; done; exit $rc
