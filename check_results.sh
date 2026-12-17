#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

echo "=========================================="
echo "  PICORV32 PD FINAL SUMMARY"
echo "=========================================="

if [[ -f reports/syn/qor.rpt ]]; then
    echo "--- [SYN] reports/syn/qor.rpt (Timing) ---"
    grep -A 10 "^Timing" reports/syn/qor.rpt || true
fi

echo ""
echo "--- [PNR] FINAL SETUP ---"
zcat reports/pnr/07_final_setup/*.summary.gz 2>/dev/null || cat reports/pnr/07_final_setup/*.summary 2>/dev/null || echo "(chua co)"

echo ""
echo "--- [PNR] FINAL HOLD ---"
zcat reports/pnr/07_final_hold/*.summary.gz 2>/dev/null || cat reports/pnr/07_final_hold/*.summary 2>/dev/null || echo "(chua co)"

echo ""
echo "--- [PNR] FINAL DRC / CONNECTIVITY / ANTENNA ---"
tail -n 8 reports/pnr/07_final_drc.rpt 2>/dev/null || echo "(chua co drc)"
tail -n 8 reports/pnr/07_final_conn.rpt 2>/dev/null || echo "(chua co conn)"
tail -n 12 reports/pnr/07_final_antenna.rpt 2>/dev/null || echo "(chua co antenna)"

echo ""
echo "--- [OUTPUTS] outputs/pnr/ ---"
ls -lh outputs/pnr/ 2>/dev/null || true
