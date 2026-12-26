#!/bin/bash
set -e
cd "$(dirname "$0")"
export PROJECT_DIR=$(realpath "$1") PDK_DIR="${PDK_DIR:-$HOME/my_lab/lib/pdk45}" STAGE=$2
export FREQS="${4:-1000 900 800 700 600 500 400 375 350 325 300 275 250}"
script=$PWD/sweep.tcl
mkdir "$3"
cd "$3"
innovus -no_gui -init "$script" -log tool.log > sweep.out 2>&1
grep -q SWEEP_DONE sweep.out && echo DONE
