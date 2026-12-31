#!/usr/bin/env bash
# No device required. Private voice inputs must be present in the device aport.
set -euo pipefail
cd "$(dirname "$0")/.."
export NURA_WORK="${NURA_WORK:-$(dirname "$PWD")}"
. ./config.sh
export PIN_PMAPORTS NURA_ROOT PYTHONDONTWRITEBYTECODE=1
python3 -m unittest discover -s tests/packaging -p 'test_*.py'
python3 "$PIN_MEIZU20_TOOLS_DIR/tests/self_check.py"
for test in tests/packaging/test-*.sh; do bash "$test"; done
