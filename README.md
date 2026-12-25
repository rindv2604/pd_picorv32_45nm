# PicoRV32 45 nm — RTL-to-GDSII Physical Design with Cadence Genus, Innovus and Pegasus

**Two physical implementations of the same RV32I core on GPDK045, comparing a 200 MHz SVT baseline with a 300 MHz design using clock gating and multiple threshold voltages.**

RTL → Synthesis → Floorplanning → Power Distribution → Placement → CTS → Routing → STA → Physical Verification → GDSII

------------------------------------------------------------------------

## Final Layout

![PicoRV32 V2 routed layout in Cadence Innovus](results/v2_300mhz/images/03_layout_v2.png)

*V2 after routing in Innovus. The 300 MHz implementation occupies 33,706.11 µm² and meets setup timing with 4 ps of slack.*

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

How much timing margin remains when the clock period drops from 5.00 ns to 3.33 ns? Both implementations meet their constraints in the configured timing views. V2 reduces die area by **18.04%** and estimated power by **33.05%**, while setup slack falls from **389 ps to 4 ps**.

The two runs use identical PicoRV32 RTL. V2 changes the library mix, clock gating, floorplan density and optimization effort together. The results measure their combined effect.

| Metric | V1 · 200 MHz | V2 · 300 MHz |
|:--|--:|--:|
| Clock period | 5.00 ns | 3.33 ns |
| Setup WNS | [+389 ps](results/v1_200mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) | [+4 ps](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) |
| Hold WNS | [+15 ps](results/v1_200mhz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) | [+21 ps](results/v2_300mhz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) |
| Setup / hold TNS | 0 / 0 ns | 0 / 0 ns |
| Post-route core utilization | 70.954% | 68.251% |
| Die area | 41,125.88 µm² | 33,706.11 µm² |
| Signal wire length, M2–M7 | 202,944.56 µm | 141,958.72 µm |
| Estimated power | [1.4232 mW](results/v1_200mhz/reports/pnr/07_final_power.rpt) | [0.9528 mW](results/v2_300mhz/reports/pnr/07_final_power.rpt) |
| Innovus DRC / connectivity / antenna violations | 0 / 0 / 0 | 0 / 0 / 0 |
| Pre-ECO Pegasus LVS | [MATCH](results/v1_200mhz/reports/lvs/summary.txt) | [MATCH on remapped trial GDS](results/v2_300mhz/reports/lvs_trial/summary.txt) |

------------------------------------------------------------------------

## RTL Design

The top module, `picorv32`, uses the native memory interface. The core issues a request through `mem_valid` and waits for `mem_ready`. The interface carries a 32-bit address, 32-bit data and four write strobes. External memory sits outside the physical design boundary.

Both runs use the default RV32I configuration with a dual-read register file and 64-bit counters. Hardware multiply, divide, interrupts and compressed instructions are disabled.

[V1 RTL](rtl/picorv32.v) · [V2 RTL](v2_300mhz/rtl/picorv32.v)

------------------------------------------------------------------------

## Tools and Technology Stack

| Component | Role |
|:--|:--|
| Cadence Genus 23.10 | Logic synthesis, technology mapping and clock gating |
| Cadence Innovus 23.30 | Floorplanning, placement, CCOpt, NanoRoute, RC extraction, STA and power estimation |
| Cadence Pegasus 23.10 / 26.10-p012 | Initial LVS / merged GDSII DRC and post-ECO LVS |
| GPDK045 v6.0 | 45 nm technology and verification rules |
| GSCLIB045 v4.8 | SVT, HVT and LVT standard cells |

------------------------------------------------------------------------

## Design Configuration

| Setting | [V1 constraints](constraints/picorv32.sdc) | [V2 constraints](v2_300mhz/constraints/picorv32.sdc) |
|:--|--:|--:|
| Maximum I/O delay | 1.000 ns | 0.666 ns |
| Setup / hold uncertainty | 200 / 50 ps | 200 / 50 ps |
| Maximum transition | 350 ps | 300 ps |
| Target core utilization | 60% | 68% |
| Target clock skew | 80 ps | 60 ps |
| Cell libraries | SVT | HVT, SVT, LVT |
| Clock gating | Disabled | Enabled |

The multi-mode, multi-corner setup uses the slow library for setup and the fast library for hold. The maximum I/O delay tracks 20% of the clock period in both runs.

[V1 analysis views](scripts/picorv32.view) · [V2 analysis views](v2_300mhz/scripts/picorv32.view)

------------------------------------------------------------------------

## Physical Design Flow

### 1. Logic Synthesis

Genus maps the same RTL into 6,195 cells for V1 and 6,055 for V2. Total estimated area, including the net area estimate, drops from 28,738.482 µm² to 25,730.943 µm².

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 area](results/v1_200mhz/images/01_area.png) | ![V2 area](results/v2_300mhz/images/01_area_v2.png) |

### 2. Clock Gating and Multi-Vt Optimization

Genus inserts 44 integrated clock gates in V2. They control 1,398 of 1,557 flip-flops, covering **89.79%** of the registers. The 93.03% average toggle saving in the report applies to the gated flip-flop group.

![Genus clock gating coverage](results/v2_300mhz/images/clock_gating.png)

*Of the 159 ungated flip-flops, 140 have constant enables and 19 belong to banks below the minimum gating width.*

After place and route, 4,122 of 6,766 logic cells use HVT. LVT accounts for 28.5% of the core and 16 of the 23 combinational cells on the worst setup path.

![Innovus threshold voltage distribution](results/v2_300mhz/images/vt_summary_v2.png)

*The logic cell count excludes 7,970 filler cells.*

[Clock gating report](results/v2_300mhz/reports/syn/clock_gating.rpt) · [Multi-Vt report](results/v2_300mhz/reports/pnr/07_vt_summary.rpt)

### 3. Floorplanning and Power Distribution

Both floorplans distribute 409 signal pins across four edges. Metal3 carries pins on the left and right, and Metal4 carries pins on the top and bottom. A 10 µm margin surrounds the core. The power grid uses vertical Metal8 stripes and horizontal Metal9 stripes connected to the standard-cell rails.

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 util](results/v1_200mhz/images/04_util.png) | ![V2 util](results/v2_300mhz/images/04_util_v2.png) |

*Innovus reports utilization after routing. The initial floorplan targets were 60% for V1 and 68% for V2.*

### 4. Placement and Clock Tree Synthesis

After placement, CCOpt builds the clock tree and balances arrival times. V2 has a 60 ps target skew. Its reported insertion delays span 149–359 ps, a 210 ps spread. The timing reports below show how individual launch and capture paths perform.

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 clock](results/v1_200mhz/images/02_clock.png) | ![V2 clock](results/v2_300mhz/images/02_clock_v2.png) |

### 5. Routing and Post-Route Optimization

NanoRoute routes signals on Metal2 through Metal7. The V2 flow runs setup, power, hold and electrical rule optimization after routing. Total signal wire length falls by **30.05%** across the two implementations.

![V1 routed layout at 200 MHz](results/v1_200mhz/images/03_layout.png)

*V1 baseline, 204.20 × 201.40 µm. The [V2 layout](#final-layout) measures 184.60 × 182.59 µm. The screenshots use independent zoom levels.*

### 6. Static Timing Analysis

| V2 checkpoint | Setup WNS | Hold WNS |
|:--|--:|--:|
| [Post-CTS](results/v2_300mhz/reports/pnr/05_timing_postCTS_setup/picorv32_postCTS.summary) | −8 ps | +18 ps |
| [Post-route](results/v2_300mhz/reports/pnr/06_timing_postRoute_setup/picorv32_postRoute.summary) | +55 ps | +4 ps |
| [Final](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) | +4 ps | +21 ps |

#### Setup

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 setup sta](results/v1_200mhz/images/05_setup_sta.png) | ![V2 setup sta](results/v2_300mhz/images/05_setup_sta_v2.png) |

On the [worst V2 setup path](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute_all.tarpt), data travels from `latched_store_reg/Q` to `reg_next_pc_reg[30]/D`. It arrives at 3.229 ns against a required time of 3.233 ns, leaving **4 ps**.

#### Hold

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 hold sta](results/v1_200mhz/images/06_hold_sta.png) | ![V2 hold sta](results/v2_300mhz/images/06_hold_sta_v2.png) |

Both runs finish with zero violating setup and hold paths. The reported frequencies are constraint targets. Determining maximum frequency would require a separate clock-period sweep.

### 7. Power Analysis

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 power](results/v1_200mhz/images/09_power.png) | ![V2 power](results/v2_300mhz/images/09_power_v2.png) |

Innovus estimates power at 0.9 V in the setup view using a default activity factor of 0.2. Sequential power falls from 0.8223 to 0.3646 mW, while leakage rises from approximately 0.49 to 0.59 µW. The V1 power excerpt comes from lines 900–941 of `innovus.log2`. Workload-specific estimates would require switching activity from simulation.

### 8. Physical Verification

#### Design Rule Checking

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 drc](results/v1_200mhz/images/07_drc.png) | ![V2 drc](results/v2_300mhz/images/07_drc_v2.png) |

*Innovus reports zero routing DRC violations in both databases. See [Pegasus DRC on merged GDSII](#pegasus-drc-on-merged-gdsii) for the subsequent layout corrections.*

#### Connectivity

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 net](results/v1_200mhz/images/08_net.png) | ![V2 net](results/v2_300mhz/images/08_net_v2.png) |

*Both connectivity checks report zero problems and zero warnings.*

#### Antenna

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 antenna](results/v1_200mhz/images/10_antenna.png) | ![V2 antenna](results/v2_300mhz/images/10_antenna_v2.png) |

*Both Innovus process antenna checks report zero violations.*

### 9. Layout Versus Schematic

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![V1 lvs](results/v1_200mhz/images/11_lvs.png) | ![V2 lvs](results/v2_300mhz/images/11_lvs_v2.png) |

Pegasus matched V1 against its reference netlist. For V2, the [original stream-out](results/v2_300mhz/reports/lvs/summary.txt) produced a **MISMATCH**. The follow-up run used `picorv32_trial.gds` after resolving aliases for 63 HVT and 92 LVT masters. The [mapping check](results/v2_300mhz/reports/lvs_trial/check.txt) records 155 verified aliases and zero missing references.

> **V2 LVS scope** — The [Pegasus MATCH](results/v2_300mhz/reports/lvs_trial/summary.txt) applies to the remapped trial GDS. Repeating the original stream-out alone does not reproduce that result.

### Pegasus DRC on Merged GDSII

Pegasus 26.10-p012 ran all 562 checks in the GPDK045 v6.0 `pvs/pvlDRC.rul` deck on the merged layouts. After a layout ECO, both runs produced **zero DRC results**. Pegasus also matched each corrected layout against its original LVS reference netlist.

| Check | V1 · 200 MHz | V2 · 300 MHz |
|:--|--:|--:|
| Initial DRC results | [170](results/v1_200mhz/signoff/before.sum) | [1,334](results/v2_300mhz/signoff/before.sum) |
| Final DRC results | [0](results/v1_200mhz/signoff/after.sum) | [0](results/v2_300mhz/signoff/after.sum) |
| Post-ECO LVS | [MATCH](results/v1_200mhz/signoff/verification.txt) | [MATCH](results/v2_300mhz/signoff/verification.txt) |
| Design-only GDSII | [V1 ECO](results/v1_200mhz/signoff/picorv32_eco_design_only.gds.gz) | [V2 ECO](results/v2_300mhz/signoff/picorv32_eco_design_only.gds.gz) |

- **V1** had 86 M1–M6 and 84 M2–M7 via-stack markers. Moving 134 via arrays and extending their landing pads resolved the overlapping stacks.
- **V2** started from the LVS-matched Multi-Vt trial. The ECO moved four via arrays and bridged 1,330 narrow gaps in the NHVT, PHVT, NLVT and PLVT marker layers.
- **Extraction notes** Both LVS runs report corresponding unconnected top-level pins. V2 also reports four nets with both `mem_la_wdata` and `pcpi_rs2` labels at bits 0, 2, 4 and 7. See the [V1 extraction report](results/v1_200mhz/signoff/extraction.rpt) and [V2 extraction report](results/v2_300mhz/signoff/extraction.rpt).

The timing, power and routing figures above describe the Innovus checkpoints before the GDS edits. Post-ECO parasitic extraction and STA remain open. The DRC and LVS results apply to the merged files identified by the [V1 hashes](results/v1_200mhz/signoff/sha256.txt) and [V2 hashes](results/v2_300mhz/signoff/sha256.txt).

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
└── results/
    ├── v1_200mhz/       Archived images, reports and outputs
    └── v2_300mhz/       Archived images, reports and outputs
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

Check both setup and hold again after any ECO. The final setup reports show zero entries in the Real column for maximum fanout, with 16 entries in Total for V1 and 45 for V2. Review those entries separately from timing closure.

------------------------------------------------------------------------

## References

- [PicoRV32 processor and native memory interface](https://github.com/YosysHQ/picorv32)
- [V1 synthesis](scripts/00_genus_syn.tcl) and [physical implementation](scripts/01_innovus_pnr.tcl)
- [V2 synthesis](v2_300mhz/scripts/00_genus_syn.tcl) and [physical implementation](v2_300mhz/scripts/01_innovus_pnr.tcl)

------------------------------------------------------------------------

## Final Status

| Check | V1 · 200 MHz | V2 · 300 MHz |
|:--|:--|:--|
| Setup and hold at the Innovus checkpoint | ✅ PASS | ✅ PASS |
| Innovus DRC, connectivity and antenna | ✅ PASS | ✅ PASS |
| Post-ECO Pegasus LVS | ✅ MATCH | ✅ MATCH |
| Full sign-off DRC on merged GDSII | ✅ [PASS · 0 results](results/v1_200mhz/signoff/after.sum) | ✅ [PASS · 0 results](results/v2_300mhz/signoff/after.sum) |
