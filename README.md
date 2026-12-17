# PicoRV32 Physical Design Lab (Cadence 23.1 Legacy UI - GPDK045 / GSCLIB045)

Bo script + RTL san sang chay thang tren Rocky Linux (Genus 23.1 `-legacy_ui` + Innovus 23.1 Legacy UI).

## Cach chay nhanh tren server Linux

```bash
# 1. Giai nen vao thu muc lam viec
mkdir -p /home/rindv/my_lab/v2_datk1_lab
cd /home/rindv/my_lab/v2_datk1_lab
unzip -o picorv32_pd_lab.zip

# 2. Load moi truong Cadence
start

# 3. Chay tron luong (Synthesis -> P&R -> Verify -> Xuat GDS/SPEF/SDF/DEF/Netlist)
./run_all.sh
```

## Chay le tung phan

* Chi Synthesis: `./run_syn.sh`
* Chi P&R (khong GUI, tu thoat va in tong ket): `./run_pnr.sh`
* Chi P&R (mo GUI de xem layout): `./run_pnr_gui.sh`
* Xem lai tong ket QoR / DRC / Outputs: `./check_results.sh`

## Debug & Fix tuong tac trong Innovus

```bash
innovus -init db/07_final.enc
# Trong dau nhac innovus 1>:
source scripts/02_check_and_fix.tcl
check_all_qor dbg1
fix_setup_pass
fix_hold_pass 0.03
fix_drc_pass 0      ;# hoac fix_drc_pass 1 neu can xoa day DRC route lai
```

## Ghi chu cau hinh
* PDK mac dinh: `/home/rindv/my_lab/lib/pdk45` (co the ghi de qua `PDK_DIR=... ./run_all.sh`).
* Tu dong nhan thu muc hien tai lam `PROJECT_DIR` (khong can sua duong dan du giai nen o dau).
* Chu ky clock mac dinh: `5.0 ns` (200 MHz) trong `constraints/picorv32.sdc`.
* Da bo `DECAP*` cua `gsclib045_svt_v4.8` (tranh 626 loi internal Metal1 EOL DRC) va dat `extractRC` ngay truoc `rcOut` (tranh loi `IMPEXT-7050`).
