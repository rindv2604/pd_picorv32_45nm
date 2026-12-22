#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
echo "=== [SYN] QoR ==="
grep -A 10 "^Timing" reports/syn/qor.rpt 2>/dev/null || true
echo "=== [PNR] FINAL SETUP ==="
zcat reports/pnr/07_final_setup/*.summary.gz 2>/dev/null || true
echo "=== [PNR] FINAL HOLD ==="
zcat reports/pnr/07_final_hold/*.summary.gz 2>/dev/null || true
echo "=== [PNR] MULTI-VT BREAKDOWN ==="
cat reports/pnr/07_vt_summary.rpt 2>/dev/null || true
echo "=== [PNR] DRC / CONN / ANTENNA ==="
tail -n 6 reports/pnr/07_final_drc.rpt 2>/dev/null || true
tail -n 6 reports/pnr/07_final_conn.rpt 2>/dev/null || true
tail -n 10 reports/pnr/07_final_antenna.rpt 2>/dev/null || true
echo "=== [PNR] POWER SUMMARY ==="
grep -A 16 "^Total Power" reports/pnr/07_final_power.rpt 2>/dev/null || true
