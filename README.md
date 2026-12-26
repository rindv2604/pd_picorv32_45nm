# PicoRV32 45 nm — RTL-to-GDSII Physical Design with Cadence Genus, Innovus and Pegasus

**V3 closes timing at 1 GHz with +11 ps setup slack and +13 ps hold slack.** All three implementations pass Pegasus DRC and LVS on their corrected, merged GDSII files.

[Compare the three runs](#project-overview) · [V3 source and run guide](v3_1ghz) · [39-point sweep](#v3-frequency-sweep) · [Verification reports](results/v3_1ghz/signoff)

RTL → Synthesis → Floorplanning → Power Distribution → Placement → CTS → Routing → STA → Physical Verification → GDSII

------------------------------------------------------------------------

## Final Layout

![PicoRV32 V3 routed layout at 1 GHz](results/v3_1ghz/images/03_layout_v3.png)

*V3 in Innovus, 200.20 × 199.69 µm. [Full Innovus window](results/v3_1ghz/images/innovus_v3.png) · [All 16 screenshots](results/v3_1ghz/images)*

------------------------------------------------------------------------

## Table of Contents

- [Project Overview](#project-overview)
- [RTL Design](#rtl-design)
- [Tools and Technology Stack](#tools-and-technology-stack)
- [Design Configuration](#design-configuration)
- [Physical Design Flow](#physical-design-flow)
  - [1. Logic Synthesis](#1-logic-synthesis)
  - [2. Clock Gating and Multi-Vt Optimization](#2-clock-gating-and-multi-vt-optimization)
  - [3. Floorplanning and Power Distribution](#3-floorplanning-and-power-distribution)
  - [4. Placement and Clock Tree Synthesis](#4-placement-and-clock-tree-synthesis)
  - [5. Routing and Post-Route Optimization](#5-routing-and-post-route-optimization)
  - [6. Static Timing Analysis](#6-static-timing-analysis)
  - [7. Power Analysis](#7-power-analysis)
  - [8. Physical Verification](#8-physical-verification)
  - [9. Layout Versus Schematic](#9-layout-versus-schematic)
  - [Pegasus DRC on Merged GDSII](#pegasus-drc-on-merged-gdsii)
  - [10. GDSII and Design Outputs](#10-gdsii-and-design-outputs)
- [Repository Structure](#repository-structure)
- [Reproducing the Flow](#reproducing-the-flow)
- [Engineering Notes](#engineering-notes)
- [References](#references)
- [Final Status](#final-status)

------------------------------------------------------------------------

## Project Overview

**V2 has the smallest die and lowest estimated power. V3 has the highest clock frequency.** Moving from V1 to V2 reduced die area by 18.04% and estimated power by 33.05%. Moving from V2 to V3 increased the target clock frequency by 3.33×, die area by 18.61% and estimated power by 6.82×.

V1 and V2 share the same RTL and nominal 1.0 V libraries. V3 changes the RTL, cell mix, floorplan and nominal voltage to 1.2 V. The comparison captures the combined effect of those choices. Power figures use default activity estimates at each design’s own frequency and setup corner.

| Metric | V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--|--:|--:| --: |
| Clock period | 5.00 ns | 3.33 ns | 1.00 ns |
| Setup WNS | [+389 ps](results/v1_200mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) | [+4 ps](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) | [+11 ps](results/v3_1ghz/reports/pnr/07_final_setup/picorv32_postRoute.summary) |
| Hold WNS | [+15 ps](results/v1_200mhz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) | [+21 ps](results/v2_300mhz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) | [+13 ps](results/v3_1ghz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) |
| Setup / hold TNS | 0 / 0 ns | 0 / 0 ns | 0 / 0 ns |
| Post-route core utilization | 70.954% | 68.251% | 59.368% |
| Die area | 41,125.88 µm² | 33,706.11 µm² | [39,977.94 µm²](results/v3_1ghz/reports/pnr/physical_summary.txt) |
| Signal wire length, M2–M7 | 202,944.56 µm | 141,958.72 µm | 138,137.25 µm |
| Estimated power | [1.4232 mW](results/v1_200mhz/reports/pnr/07_final_power.rpt) | [0.9528 mW](results/v2_300mhz/reports/pnr/07_final_power.rpt) | [6.5009 mW](results/v3_1ghz/reports/pnr/power_1GHz.rpt) |
| Innovus DRC / connectivity / antenna violations | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| Pre-ECO Pegasus LVS | [MATCH](results/v1_200mhz/reports/lvs/summary.txt) | [MATCH on remapped trial GDS](results/v2_300mhz/reports/lvs_trial/summary.txt) | MATCH after Vt remap |

------------------------------------------------------------------------

## RTL Design

The top module, `picorv32`, uses the native memory interface. The core issues a request through `mem_valid` and waits for `mem_ready`. The interface carries a 32-bit address, 32-bit data and four write strobes. External memory sits outside the physical design boundary.

All three versions use an RV32I configuration with a dual-read register file and 64-bit counters. Hardware multiply, divide, interrupts and compressed instructions are disabled.

[V1 RTL](rtl/picorv32.v) · [V2 RTL](v2_300mhz/rtl/picorv32.v) · [V3 RTL](v3_1ghz/rtl/picorv32.v)

V3 enables `TWO_CYCLE_ALU` and `TWO_CYCLE_COMPARE`. The fetch logic computes sequential and redirected PC candidates in parallel before selecting the next address.

The [RTL regression](results/v3_1ghz/reports/rtl) covers 37 upstream RV32I tests with 10,812 retired instructions per run. With fast memory, V3 uses 47,933 cycles versus 36,519 for V2. At their target frequencies, that translates to **47.93 µs versus 121.73 µs**, a 2.54× speedup. With deterministic wait states, the corresponding times are 54.96 µs and 181.37 µs. These estimates scale measured cycles by the target clock, including memory wait cycles.

------------------------------------------------------------------------

## Tools and Technology Stack

| Component | Role |
|:--|:--|
| Cadence Genus 23.10 | Logic synthesis, technology mapping and clock gating |
| Cadence Innovus 23.30 (V1/V2) and 23.10 (V3) | Floorplanning, placement, CCOpt, NanoRoute, RC extraction, STA and power estimation |
| Cadence Pegasus 23.10 / 26.10-p012 | Initial LVS / merged GDSII DRC and post-ECO LVS |
| GPDK045 v6.0 | 45 nm technology and verification rules |
| GSCLIB045 v4.8 | SVT, HVT and LVT standard cells |

------------------------------------------------------------------------

## Design Configuration

| Setting | [V1 constraints](constraints/picorv32.sdc) | [V2 constraints](v2_300mhz/constraints/picorv32.sdc) | [V3 constraints](v3_1ghz/constraints/picorv32.sdc) |
|:--|--:|--:| --: |
| Maximum I/O delay | 1.000 ns | 0.666 ns | 0.200 ns |
| Setup / hold uncertainty | 200 / 50 ps | 200 / 50 ps | 200 / 50 ps |
| Maximum transition | 350 ps | 300 ps | 300 ps |
| Target core utilization | 60% | 68% | 61% |
| Target clock skew | 80 ps | 60 ps | 60 ps |
| Cell libraries | SVT | HVT, SVT, LVT | HVT, SVT, LVT |
| Clock gating | Disabled | Enabled | Enabled |

The multi-mode, multi-corner setup uses the slow library for setup and the fast library for hold. The maximum I/O delay tracks 20% of the clock period in all three runs. V3 uses 1.08 V at 125 °C for setup and 1.32 V at 0 °C for hold.

[V1 analysis views](scripts/picorv32.view) · [V2 analysis views](v2_300mhz/scripts/picorv32.view) · [V3 analysis views](v3_1ghz/scripts/picorv32.view)

------------------------------------------------------------------------

## Physical Design Flow

### 1. Logic Synthesis

Genus maps the same RTL into 6,195 cells for V1 and 6,055 for V2. Total estimated area, including the net area estimate, drops from 28,738.482 µm² to 25,730.943 µm². [V3 synthesis](results/v3_1ghz/reports/syn/area.rpt) produces 6,795 cells with an estimated total area of 28,226.347 µm².

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 area](results/v1_200mhz/images/01_area.png) | ![V2 area](results/v2_300mhz/images/01_area_v2.png) | ![V3 area](results/v3_1ghz/images/01_area_v3.png) |

### 2. Clock Gating and Multi-Vt Optimization

V3 gates 1,398 of 1,595 flip-flops (87.65%). Its routed design uses 6,630 LVT cells out of 7,297 non-filler instances (90.9%). [Gating coverage](results/v3_1ghz/images/clock_gating_v3.png) · [Vt distribution](results/v3_1ghz/images/vt_summary_v3.png)

Genus inserts 44 integrated clock gates in V2. They control 1,398 of 1,557 flip-flops, covering **89.79%** of the registers. The 93.03% average toggle saving in the report applies to the gated flip-flop group.

![Genus clock gating coverage](results/v2_300mhz/images/clock_gating.png)

*Of the 159 ungated flip-flops, 140 have constant enables and 19 belong to banks below the minimum gating width.*

After V2 place and route, 4,122 of 6,766 logic cells use HVT. LVT accounts for 28.5% of the core and 16 of the 23 combinational cells on the worst setup path.

![Innovus threshold voltage distribution](results/v2_300mhz/images/vt_summary_v2.png)

*The logic cell count excludes 7,970 filler cells.*

[Clock gating report](results/v2_300mhz/reports/syn/clock_gating.rpt) · [Multi-Vt report](results/v2_300mhz/reports/pnr/07_vt_summary.rpt)

### 3. Floorplanning and Power Distribution

All three floorplans distribute 409 signal pins across four edges. Metal3 carries pins on the left and right, and Metal4 carries pins on the top and bottom. A 10 µm margin surrounds the core. The power grid uses vertical Metal8 stripes and horizontal Metal9 stripes connected to the standard-cell rails.

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 util](results/v1_200mhz/images/04_util.png) | ![V2 util](results/v2_300mhz/images/04_util_v2.png) | ![V3 util](results/v3_1ghz/images/04_util_v3.png) |

*Innovus reports utilization after routing. The initial floorplan targets were 60% for V1, 68% for V2 and 61% for V3.*

### 4. Placement and Clock Tree Synthesis

After placement, CCOpt builds the clock tree and balances arrival times. V2 has a 60 ps target skew. Its reported insertion delays span 149–359 ps, a 210 ps spread. The timing reports below show how individual launch and capture paths perform.

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 clock](results/v1_200mhz/images/02_clock.png) | ![V2 clock](results/v2_300mhz/images/02_clock_v2.png) | ![V3 clock](results/v3_1ghz/images/02_clock_v3.png) |

### 5. Routing and Post-Route Optimization

NanoRoute routes signals on Metal2 through Metal7. The V2 flow runs setup, power, hold and electrical rule optimization after routing. Total signal wire length falls by **30.05%** from V1 to V2. V3 uses 138,137.25 µm of routed signal wire.

![V1 routed layout at 200 MHz](results/v1_200mhz/images/03_layout.png)

*V1 baseline, 204.20 × 201.40 µm. The [V2 layout](results/v2_300mhz/images/03_layout_v2.png) measures 184.60 × 182.59 µm. The screenshots use independent zoom levels.*

### 6. Static Timing Analysis

| V2 checkpoint | Setup WNS | Hold WNS |
|:--|--:|--:|
| [Post-CTS](results/v2_300mhz/reports/pnr/05_timing_postCTS_setup/picorv32_postCTS.summary) | −8 ps | +18 ps |
| [Post-route](results/v2_300mhz/reports/pnr/06_timing_postRoute_setup/picorv32_postRoute.summary) | +55 ps | +4 ps |
| [Final](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) | +4 ps | +21 ps |

#### Setup

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 setup sta](results/v1_200mhz/images/05_setup_sta.png) | ![V2 setup sta](results/v2_300mhz/images/05_setup_sta_v2.png) | ![V3 setup sta](results/v3_1ghz/images/05_setup_sta_v3.png) |

On the [worst V2 setup path](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute_all.tarpt), data travels from `latched_store_reg/Q` to `reg_next_pc_reg[30]/D`. It arrives at 3.229 ns against a required time of 3.233 ns, leaving **4 ps**.

#### Hold

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 hold sta](results/v1_200mhz/images/06_hold_sta.png) | ![V2 hold sta](results/v2_300mhz/images/06_hold_sta_v2.png) | ![V3 hold sta](results/v3_1ghz/images/06_hold_sta_v3.png) |

V3 initially missed setup by 1 ps after filler insertion. A [post-route ECO](v3_1ghz/eco.sh) targeted 15 ps setup and 10 ps hold. The final limiting setup path runs from `mem_wordsize_reg[0]/Q` to `mem_la_wdata[22]`. The worst hold path runs from `alu_add_sub_reg[0]/Q` to `alu_out_q_reg[0]/D`. Both analyses cover 2,056 paths with zero violations at 1 GHz.

#### V3 Frequency Sweep

![Post-route setup and hold slack across 39 clock frequencies](results/v3_1ghz/sweep.png)

Innovus reused one routed layout with extracted RC and propagated clocks. The sweep changed the period and maximum I/O delays while keeping setup and hold uncertainty fixed. **34 of 39 samples passed** between 300 and 1,050 MHz.

| Clock | Setup WNS | Hold WNS | Setup violations |
|---:|---:|---:|---:|
| 900 MHz | +73 ps | +13 ps | 0 |
| **1,000 MHz** | **+11 ps** | **+13 ps** | **0** |
| 1,013 MHz | +1 ps | +13 ps | 0 |
| 1,014 MHz | −0.000 ns rounded | +13 ps | 1 |
| 1,025 MHz | −10 ps | +13 ps | 18 |
| 1,050 MHz | −34 ps | +13 ps | 160 |

The highest passing sample was **1,013 MHz**. At [1,014 MHz](results/v3_1ghz/reports/sweep/1014_setup/picorv32_postRoute_all.tarpt) the tool rounds a negative slack to zero. The violation count identifies the failure. V1 and V2 have target-frequency results only.

[All samples](results/v3_1ghz/sweep.csv) · [Timing reports](results/v3_1ghz/reports/sweep) · [Sweep script](v3_1ghz/sweep.tcl)

### 7. Power Analysis

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 power](results/v1_200mhz/images/09_power.png) | ![V2 power](results/v2_300mhz/images/09_power_v2.png) | ![V3 power](results/v3_1ghz/images/09_power_v3.png) |

For V1 and V2, Innovus estimates power at 0.9 V in the setup view using a default activity factor of 0.2. Sequential power falls from 0.8223 to 0.3646 mW, while leakage rises from approximately 0.49 to 0.59 µW. The V1 power excerpt comes from lines 900–941 of `innovus.log2`. V3 uses the 1.08 V setup corner and estimates 3.814 mW internal, 2.684 mW switching and 0.0031 mW leakage. Workload-specific estimates would require switching activity from simulation.

### 8. Physical Verification

#### Design Rule Checking

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 drc](results/v1_200mhz/images/07_drc.png) | ![V2 drc](results/v2_300mhz/images/07_drc_v2.png) | ![V3 drc](results/v3_1ghz/images/07_drc_v3.png) |

*Innovus reports zero routing DRC violations in all three databases. See [Pegasus DRC on merged GDSII](#pegasus-drc-on-merged-gdsii) for the subsequent layout corrections.*

#### Connectivity

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 net](results/v1_200mhz/images/08_net.png) | ![V2 net](results/v2_300mhz/images/08_net_v2.png) | ![V3 net](results/v3_1ghz/images/08_net_v3.png) |

*All three connectivity checks report zero problems and zero warnings.*

#### Antenna

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 antenna](results/v1_200mhz/images/10_antenna.png) | ![V2 antenna](results/v2_300mhz/images/10_antenna_v2.png) | ![V3 antenna](results/v3_1ghz/images/10_antenna_v3.png) |

*All three Innovus process antenna checks report zero violations.*

### 9. Layout Versus Schematic

| V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--:|:--:| :--: |
| ![V1 lvs](results/v1_200mhz/images/11_lvs.png) | ![V2 lvs](results/v2_300mhz/images/11_lvs_v2.png) | ![V3 lvs](results/v3_1ghz/images/11_lvs_v3.png) |

Pegasus matched V1 against its reference netlist. For V2, the [original stream-out](results/v2_300mhz/reports/lvs/summary.txt) produced a **MISMATCH**. The follow-up run used `picorv32_trial.gds` after resolving aliases for 63 HVT and 92 LVT masters. The [mapping check](results/v2_300mhz/reports/lvs_trial/check.txt) records 155 verified aliases and zero missing references.

> **V2 LVS scope** — The [Pegasus MATCH](results/v2_300mhz/reports/lvs_trial/summary.txt) applies to the remapped trial GDS. Repeating the original stream-out alone does not reproduce that result.

### Pegasus DRC on Merged GDSII

Pegasus 26.10-p012 ran all 562 checks in the GPDK045 v6.0 `pvs/pvlDRC.rul` deck on the merged layouts. After a layout ECO, all three runs produced **zero DRC results**. Pegasus also matched each corrected layout against its original LVS reference netlist.

| Check | V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--|--:|--:| --: |
| Initial DRC results | [170](results/v1_200mhz/signoff/before.sum) | [1,334](results/v2_300mhz/signoff/before.sum) | [1,956](results/v3_1ghz/signoff/before.sum) |
| Final DRC results | [0](results/v1_200mhz/signoff/after.sum) | [0](results/v2_300mhz/signoff/after.sum) | [0](results/v3_1ghz/signoff/after.sum) |
| Post-ECO LVS | [MATCH](results/v1_200mhz/signoff/verification.txt) | [MATCH](results/v2_300mhz/signoff/verification.txt) | [MATCH](results/v3_1ghz/signoff/verification.txt) |
| Design-only GDSII | [V1 ECO](results/v1_200mhz/signoff/picorv32_eco_design_only.gds.gz) | [V2 ECO](results/v2_300mhz/signoff/picorv32_eco_design_only.gds.gz) | [V3 ECO](results/v3_1ghz/signoff/picorv32_eco_design_only.gds.gz) |

- **V1** had 86 M1–M6 and 84 M2–M7 via-stack markers. Moving 134 via arrays and extending their landing pads resolved the overlapping stacks.
- **V2** started from the LVS-matched Multi-Vt trial. The ECO moved four via arrays and bridged 1,330 narrow gaps in the NHVT, PHVT, NLVT and PLVT marker layers.
- **V3** moved four M5–M6 via arrays in DEF before RC extraction. The [alias repair](v3_1ghz/restore_vt.py) restores 7 HVT and 96 LVT masters from the local libraries. Pegasus then flagged 1,956 Vt spacing gaps. The [marker ECO](results/v3_1ghz/signoff/eco.json) closed those gaps. [Final Pegasus DRC screenshot](results/v3_1ghz/images/12_pegasus_drc_v3.png)
- **Extraction notes** All three LVS runs report corresponding unconnected top-level pins. V2 also reports four nets with both `mem_la_wdata` and `pcpi_rs2` labels at bits 0, 2, 4 and 7. V3 has shared labels on bits 0, 2, 5 and 7, consistent with output aliases in the netlist. See the [V3 report](results/v3_1ghz/signoff/extraction.rpt), [V1 extraction report](results/v1_200mhz/signoff/extraction.rpt) and [V2 extraction report](results/v2_300mhz/signoff/extraction.rpt).

The timing, power and routing figures above describe the Innovus checkpoints before the GDS edits. V3 timing includes the via repairs. Independent extraction and STA from the final merged GDS remain open for all three designs. The DRC and LVS results apply to the merged files identified by the [V1 hashes](results/v1_200mhz/signoff/sha256.txt), [V2 hashes](results/v2_300mhz/signoff/sha256.txt) and [V3 hashes](results/v3_1ghz/signoff/sha256.txt).

#### Replaying the layout ECO

Use Python with `klayout==0.30.14` and the original merged input matching the SHA-256 in the corresponding manifest. Each manifest records via master names, original positions, offsets and additional Vt rectangles in database units. The [replay script](scripts/apply_signoff_eco.py) rejects other input revisions. The archived design-only GDS files require external cell masters.

```bash
python scripts/apply_signoff_eco.py results/v1_200mhz/signoff/eco.json /path/to/picorv32.gds v1b.gds
python scripts/apply_signoff_eco.py results/v2_300mhz/signoff/eco.json /path/to/picorv32_trial.gds v2a.gds

for layout in v1b v2a; do
    mkdir "${layout}_drc" || exit 1
    (
        cd "${layout}_drc" || exit 1
        pegasus -drc -run_dir . -ui_data -gds "$PWD/../$layout.gds" \
            -top_cell picorv32 "$PDK_DIR/gpdk045_v_6_0/pvs/pvlDRC.rul"
    ) || exit 1
done
```

The replayed layouts matched the checked layouts in a KLayout hierarchy and geometry comparison. GDS timestamps and record order can change file hashes.

### 10. GDSII and Design Outputs

| Run | Images | Reports | Outputs |
|:--|:--|:--|:--|
| V1 | [11 screenshots](results/v1_200mhz/images) | [Synthesis, P&R and LVS](results/v1_200mhz/reports) | [Design files](results/v1_200mhz/outputs) |
| V2 | [13 screenshots](results/v2_300mhz/images) | [Synthesis, P&R and both LVS runs](results/v2_300mhz/reports) | [Design files](results/v2_300mhz/outputs) |
| V3 | [16 screenshots](results/v3_1ghz/images) | [RTL, synthesis, P&R and STA](results/v3_1ghz/reports) · [Pegasus](results/v3_1ghz/signoff) | [Design files](results/v3_1ghz/outputs) |

The [V3 run guide](v3_1ghz/README.md) covers the separate Vt repair and verification steps.

The archived outputs include compressed netlists, SDC, DEF, SPEF, SDF and GDSII. Each `picorv32_design_only.gds.gz` contains the top-level design and via structures. Merge the corresponding standard-cell masters locally before physical verification. The PDK, library GDS files, merged trial GDS and Cadence databases remain external to the repository.

------------------------------------------------------------------------

## Repository Structure

```text
pd_picorv32_45nm/
├── rtl/                 V1 PicoRV32 source
├── constraints/         V1 timing constraints
├── scripts/             V1 Genus and Innovus Tcl
├── run_all.sh           V1 synthesis and P&R
├── v2_300mhz/
│   ├── rtl/
│   ├── constraints/
│   ├── scripts/
│   ├── run_all.sh       V2 synthesis, P&R and LVS
│   └── run_lvs.sh       Standalone Pegasus run
├── v3_1ghz/             V3 RTL, tests, implementation, sweep and ECO scripts
└── results/
    ├── v1_200mhz/       Archived images, reports and outputs
    ├── v2_300mhz/       Archived images, reports and outputs
    └── v3_1ghz/         V3 results, sweep data and physical verification
```

------------------------------------------------------------------------

## Reproducing the Flow

### Environment

Use Bash on Rocky Linux with the Cadence environment loaded. Set `PDK_DIR` to the directory containing `gpdk045_v_6_0` and `gsclib045_svt_v4.8`. The V2 scripts expect `gsclib045`, `gsclib045_hvt` and `gsclib045_lvt` under the same library root. If your multi-Vt package uses a different directory name, adjust `LIB_ROOT` in the V2 Tcl, view, globals and LVS files.

```bash
git clone https://github.com/rindv2604/pd_picorv32_45nm.git
cd pd_picorv32_45nm
export PDK_DIR=/path/to/pdk45
```

### V1 · 200 MHz

Run from the repository root.

```bash
./run_all.sh
./check_results.sh
```

### V2 · 300 MHz

Run synthesis and P&R separately to inspect the layout before LVS.

```bash
cd v2_300mhz
./run_syn.sh
./run_pnr.sh
./check_results.sh
```

The V2 `./run_all.sh` wrapper also invokes Pegasus on `outputs/pnr/picorv32.gds` by default. The alias correction used in the trial was a separate step. Once you have prepared a remapped GDS, pass its absolute path to the LVS script.

```bash
LVS_GDS=/path/to/picorv32_trial.gds ./run_lvs.sh
```

Each invocation creates a separate `reports/lvs.*` directory. New runs write to the working directory for each version, keeping the archived results separate.

------------------------------------------------------------------------

### V3 · 1 GHz

From the repository root with the Cadence environment loaded, run the [V3 flow](v3_1ghz/README.md). The first implementation is the starting point for the timing and layout ECOs.

```bash
cd v3_1ghz
python3 tests/sim.py
bash run.sh 1000 ghz pnr
bash eco.sh speed_eco
```

## Engineering Notes

### Inspecting a checkpoint

After running P&R, open the final checkpoint from the corresponding working directory.

```bash
innovus -init db/07_final.enc
```

In the Innovus Tcl console, inspect timing and routing before selecting a repair procedure.

```tcl
source scripts/02_check_and_fix.tcl
check_all_qor dbg1
# fix_setup_pass
# fix_hold_pass 0.03
# fix_drc_pass 0
```

Check both setup and hold again after any ECO. The final setup reports show zero entries in the Real column for maximum fanout, with 16 entries in Total for V1 and 45 each for V2 and V3. Review those entries separately from timing closure.

------------------------------------------------------------------------

V3 uses separate run directories. For the [1 GHz checkpoint](results/v3_1ghz/reports/pnr), all 151 endpoints flagged in the timing audit resolve to [tie cells](results/v3_1ghz/reports/pnr/tie_check.csv). The 45 fanout entries are clock nets. The checks here do not cover IR drop or electromigration.

## References

- [PicoRV32 processor and native memory interface](https://github.com/YosysHQ/picorv32)
- [V1 synthesis](scripts/00_genus_syn.tcl) and [physical implementation](scripts/01_innovus_pnr.tcl)
- [V2 synthesis](v2_300mhz/scripts/00_genus_syn.tcl) and [physical implementation](v2_300mhz/scripts/01_innovus_pnr.tcl)

------------------------------------------------------------------------

- [V3 synthesis](v3_1ghz/scripts/00_genus_syn.tcl) and [physical implementation](v3_1ghz/scripts/01_innovus_pnr.tcl)

## Final Status

| Check | V1 · 200 MHz | V2 · 300 MHz | V3 · 1 GHz |
|:--|:--|:--| :-- |
| Setup and hold at the Innovus checkpoint | ✅ PASS | ✅ PASS | ✅ PASS |
| Innovus DRC, connectivity and antenna | ✅ PASS | ✅ PASS | ✅ PASS |
| Post-ECO Pegasus LVS | ✅ MATCH | ✅ MATCH | ✅ MATCH |
| Full sign-off DRC on merged GDSII | ✅ [PASS · 0 results](results/v1_200mhz/signoff/after.sum) | ✅ [PASS · 0 results](results/v2_300mhz/signoff/after.sum) | ✅ [PASS · 0 results](results/v3_1ghz/signoff/after.sum) |
