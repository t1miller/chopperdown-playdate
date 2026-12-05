#!/bin/bash
# Unit tests first (seconds, no Simulator; includes the load-order check
# that catches a game that would crash at launch), then the Simulator tests.
#
#   tests/run_all.sh [screenshot-dir]
set -u
cd "$(dirname "$0")/.." || exit 1

tests/run_unit_tests.sh || exit 1
echo
tests/run_sim_tests.sh "$@"
