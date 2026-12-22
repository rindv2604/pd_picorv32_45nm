#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
./run_syn.sh
./run_pnr.sh
./run_lvs.sh
