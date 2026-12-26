# V3 · PicoRV32 at 1 GHz

[Three-way comparison](../README.md) · [Screenshots](../results/v3_1ghz/images) · [Reports](../results/v3_1ghz/reports) · [Physical verification](../results/v3_1ghz/signoff)

The archived run used Genus 23.10-p004_1, Innovus 23.10-p003_1 and Pegasus 26.10-p012 on Rocky Linux. Use the native `picorv32` top. The modified fetch logic applies to the default configuration with compressed instructions and interrupts disabled. The implementation uses nominal 1.2 V GSCLIB045 libraries.

## RTL regression

Run from `v3_1ghz` with Python 3 and Icarus Verilog on PATH.

```bash
python3 tests/sim.py
```

The harness runs V2, an intermediate two-cycle configuration (`base`) and V3 (`speed`) with fast memory and deterministic stalls. Each of the six simulations must print 37 successes and the completion marker. The included test image uses the [upstream tests](https://github.com/YosysHQ/picorv32/tree/ef203c2b0a3fb793280f5114941416c425c5b461/tests) under their [license](tests/LICENSE). To regenerate it, set `TESTS` to the absolute path of that tests directory and `CROSS_COMPILE` to a suitable prefix such as `riscv32-unknown-elf-`, then run `python3 tests/build.py`. The regression excludes multiply, divide and remainder. It does not prove formal equivalence.

## Implementation

Load the Cadence environment first. Set `PDK_DIR` to the parent of `gpdk045_v_6_0` and `gsclib045_svt_v4.8`. The latter must contain SVT, HVT and LVT libraries. Use fresh run directories.

```bash
export PDK_DIR=/path/to/pdk45
bash run.sh 1000 ghz pnr
bash eco.sh speed_eco
```

The first command sets the period to 1 ns and runs synthesis through routing. The second restores `ghz/db/06_route.enc` and applies setup optimization with setup and hold targets of 15 and 10 ps. Check the generated reports and layout after every run. A completed tool invocation alone does not establish timing closure.

### Layout-specific repairs

The archived implementation needed four M5–M6 via adjustments. [patch2.py](patch2.py) extracts the four routes from `speed_eco/outputs/pnr/picorv32.def`. [rebuild2.sh](rebuild2.sh) imports the edited DEF into Innovus, checks physical integrity, extracts RC and writes the `route2` checkpoint. These scripts refer to the original net names, coordinates and [1 GHz SDC](../results/v3_1ghz/outputs/pnr/1000.sdc). For a new build, check that the netlist, constraints and Pegasus markers match before using the edits. Otherwise derive repairs and timing constraints for that layout.

```bash
python3 patch2.py
diff -u ../results/v3_1ghz/signoff/via2.def via2.def
bash rebuild2.sh route2
```

### Timing sweep

Set `design` to your completed run directory. The archived sweep uses `route2`. The driver updates the Genus SDC for each point, resolves BUFX4 in the active corner, propagates clocks and retains 200/50 ps setup/hold uncertainty. Each run uses a fixed routed design. The sweep does not rerun synthesis or placement for each sample.

```bash
design=route2
bash sweep.sh "$design" postRoute route_sta "1000 1025 1050 $(seq 975 -25 300 | xargs)"
bash sweep.sh "$design" postRoute fine_sta "1010 1011 1012 1013 1014 1015 1005 1020"
python3 table.py route_sta fine_sta > sweep.csv
python3 audit.py "$design" route_sta > tie_check.csv
export PROJECT_DIR="$PWD/$design"
innovus -init "$PWD/route_sta/verified_1GHz.enc"
```

The [archive](../results/v3_1ghz/sweep.csv) sorts the two series by frequency. The [stage reports](../results/v3_1ghz/reports/pnr/stages) precede the final ECO. The [final reports](../results/v3_1ghz/reports/pnr) include the corrected routing. The `check_timing` report flags the clock input, which has an explicit transition, and 151 constant endpoints. The library check also flagged missing PG pins on SDFF4RX1 and SDFF4RX2. Neither cell is instantiated in the final DEF.

### Pegasus verification

The archived Innovus stream-out aliased some HVT and LVT cells to SVT geometry. [restore_vt.py](restore_vt.py) verifies the identity mapping and replaces the corresponding masters with the correct PDK definitions. Use the actual merged stream-out from the implementation and its companion powered netlist.

```bash
python3 restore_vt.py route2/outputs/pnr/picorv32.gds correct.gds
bash verify2.sh correct.gds checkvt route2/outputs/pnr/picorv32_lvs.v
```

The first verification returns a nonzero status when DRC findings remain. Check the rule counts and inspect `checkvt/drc/CELLNAME.db`. The archived run had 1,956 rectangular Vt spacing markers. Only for equivalent marker geometry, review and run the following steps.

```bash
python3 bridge.py
bash verify2.sh signoff.gds signoff route2/outputs/pnr/picorv32_lvs.v
```

The final [Pegasus DRC](../results/v3_1ghz/signoff/after.sum) and [LVS](../results/v3_1ghz/signoff/verification.txt) apply to the [identified merged input](../results/v3_1ghz/signoff/sha256.txt). The repository distributes only design geometry and via definitions. Cell masters, rule decks and tool databases require local installations. Report paths have been shortened for publication.
