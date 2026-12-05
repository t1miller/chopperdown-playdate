#!/bin/bash
# Type check (LuaLS, ~15 s), then unit tests (seconds, no Simulator;
# includes the load-order check that catches a game that would crash at
# launch), then the Simulator tests.
#
#   tests/run_all.sh [screenshot-dir]
set -u
cd "$(dirname "$0")/.." || exit 1

echo "type check..."
if ! out=$(tests/run_typecheck.sh 2>&1); then
    echo "$out" | sed 's/\x1b\[[0-9;]*m//g' | grep -E '\.lua:[0-9]+:[0-9]+|problems' | tail -40
    echo "type check FAILED"
    exit 1
fi
echo "type check passed"
echo
tests/run_unit_tests.sh || exit 1
echo
tests/run_sim_tests.sh "$@"
