# Toolchain

Everything here was run on Linux (x86-64). No root was required: a
self-contained bundle, two git clones, and one vendor install.

## The bundle: oss-cad-suite

Download (712 MB) and extract; nothing to install:

```bash
curl -fL -o oss-cad-suite.tgz \
  "$(gh api 'repos/YosysHQ/oss-cad-suite-build/releases?per_page=1' \
      --jq '.[0].assets[] | select(.name|test("linux-x64")) | .browser_download_url')"
tar xzf oss-cad-suite.tgz -C toolchain   # toolchain/ is gitignored
source toolchain/oss-cad-suite/environment   # puts everything on PATH
```

Everything below goes in this repository's `toolchain/` directory, which is
gitignored: the toolchains are large and machine-local, but they belong beside
the project rather than in a home directory, so a build always runs from the
synced tree.  `scripts/env.sh` is the single place that names them; source it,
or set `TANG_TOOLS` to move the whole set.

What it provides, as measured on 2026-10-08:

| tool | version | note |
|---|---|---|
| `yosys` | 0.69+260 | `synth_gowin -family gw5a` |
| `nextpnr-himbaechel` | 0.11.1-54-g861c57be | built with `-DHIMBAECHEL_GOWIN_DEVICES=all` |
| `openFPGALoader` | v1.1.1 | knows `-b tangconsole` and `-b tangmega138k` |
| `gowin_pack` / `gowin_unpack` | apycula 0.34 | bitstream pack/unpack |
| `apycula` (Python) | 0.34 | device-database library |

The suite's `nextpnr-himbaechel` and its device database are **not** the ones
this project builds with. Both are replaced below.

## The toolchain forks

`nextpnr`'s Gowin architecture is generated *from* apicula's device database at
build time, so the two move together and are pinned together. Both carry the
project's device work on branch `epic/gw5ast138c`:

```
YosysHQ/apicula  ->  mathieufro/apicula  ->  aquasock/apicula
YosysHQ/nextpnr  ->  mathieufro/nextpnr  ->  aquasock/nextpnr
```

```bash
git clone -b epic/gw5ast138c https://github.com/aquasock/apicula.git
git clone -b epic/gw5ast138c https://github.com/aquasock/nextpnr.git
```

The aquasock forks are the same commits as `mathieufro`'s; they exist so the
branch has a home this project may push to. Nothing here needs upstream
`YosysHQ` checkouts.

## The device database

**It is not in either repository, and it is not in the bundle worth having.**
`apycula/.gitignore` carries `*.msgpack.xz`, because the database is *built*
from Gowin's own `.dat` files rather than written — so it is regenerated
locally, never fetched, and a clone alone cannot produce a bitstream.

```bash
export GOWINHOME=/path/to/gowin-1.9.11.03          # a vendor IDE install
cd apicula
PYTHONPATH=. python3 -m apycula.chipdb_builder GW5AST-138C \
    -o apycula/GW5AST-138C.msgpack.xz
```

`msgspec` has to be importable for this, and the bundle does not ship it — see
the traps at the end of the next section.

Expect `sha256 57a1c2a54e9d8b18dbec8442420eb280de79e7d95de598e6ceb9f74ebff9182f`,
850,124 bytes, in about twelve seconds, from the fork's tip as it stands after
the IOLOGIC lane constraint landed (`patches/0003`). That is byte-for-byte the
database the builds here were made from, so a disagreement means a different
`apycula` revision or a different Gowin install, not a race. Before that change
the same install produced
`3cfbe062684bbb807f7b17a0434211dbd0f7be895f16afc7055fd974fec2a9df` at 850,468
bytes; both the size and the hash move, because an IOLOGIC is now offered two
`HCLK` lanes instead of four.

The suite's own database must not be used in its place. Both are for
`GW5AST-138C` and both carry the `PLL` tables; what the suite's lacks is every
*instance-level clock structure*, which is exactly what this project needs.
Measured 2026-10-08:

| database | bytes | `hclk_pips` | `io2hclk` | `hclk_div2` | tiles carrying a `pll` |
|---|---|---|---|---|---|
| suite (apycula 0.34) | 1,155,392 | 0 | 0 | 0 | 0 |
| regenerated | 850,468 | 171 | 6 | 6 | 12 |

With the suite's database `nextpnr` has no placeable PLL bel and no HCLK pips,
so it stops at

```
ERROR: Unable to place cell 'pll_nes.PLL_inst', no BELs remaining to implement cell type 'PLL'
```

With the regenerated one the twelve PLL sites and the clock distribution are
present, and the flow gets past packing, placement and routing. This is the
first thing to check when a build stops at a PLL.

## Building nextpnr against the database

```bash
export PYTHONPATH=$PWD/../apicula     # the FORK's apycula, not the suite's
cmake -S ../nextpnr -B build \
    -DARCH=himbaechel -DHIMBAECHEL_UARCH=gowin \
    -DHIMBAECHEL_GOWIN_DEVICES=GW5AST-138C \
    -DCMAKE_BUILD_TYPE=Release -DPython3_EXECUTABLE=python3
make -C build nextpnr-himbaechel -j"$(nproc)"
```

`PYTHONPATH` is the whole point of the exercise. The build runs
`himbaechel/uarch/gowin/gowin_arch_gen.py` with that interpreter, and it must
import the fork's `apycula` rather than the suite's — otherwise the generated
architecture is the one built from the database above that does not work.

It has to be **exported**, not merely passed on the `cmake` line: the
architecture is generated by the `make` step, so a `PYTHONPATH` set only for
`cmake` is not in force when it matters.  And the option name is
`HIMBAECHEL_*`; a transposed `HIMBAEHCEL_*` is ignored with a warning that is
easy to read past:

```
CMake Warning:
  Manually-specified variables were not used by the project:
    HIMBAEHCEL_GOWIN_DEVICES
```

With a misspelled device list the build still succeeds, having generated the
architecture for **every** Gowin device from whatever `apycula` it found —
which, with the suite's, is the published `GW5AST-138C` that has no PLL site.
The resulting binary reports `no BELs remaining to implement cell type 'PLL'`
at place time, which looks like the device's fault and is not.  Check the
configure output before trusting a build:

```
-- Enabled Himbachel-Gowin devices: GW5AST-138C
```

**Where to build it.**  The fork's binary is expected at
`toolchain/nextpnr-mathieufro/nextpnr-himbaechel`, which is what
`scripts/env.sh` names as `$NEXTPNR_BUILD` and what `scripts/pnr-desktop.sh`
uses unless `NEXTPNR_BUILD` says otherwise.  It is
deliberately outside `/tmp`: a scratch build is lost to a reboot, and this
binary carries the regenerated architecture, so losing it costs a rebuild.  A
build from the fork's `epic/gw5ast138c` tip at `7ed099ec` reproduces the
project's results.  Confirm the architecture rather than the version string —
`nextpnr` reports its own revision, not the database it embedded.

The two generated artefacts can be checked without a full rebuild, which is
worth doing before believing any timing number that comes out of the binary:

```bash
PYTHONPATH=$PWD/../apicula python3 himbaechel/uarch/gowin/gowin_arch_gen.py \
    -d GW5AST-138C -o /tmp/chipdb-GW5AST-138C.bba
```

| artefact | bytes | sha256 |
|---|---|---|
| `chipdb-GW5AST-138C.bba` | 93,487,534 | `4293aa937a80710f7ae7e5e7febe3691594712357fbee09408311f960cfe9c09` |
| `chipdb-GW5AST-138C.bin` | 34,221,966 | `959b6ba54a2e935294c93f4f540eb3fa0ccc45c5dc935dfb1eb6f5b3b0f78c12` |

The `.bin` is that `.bba` compiled by the build's own `bbasm`, and
`bbasm -l in.bba out.bin` reproduces it: checked here by recompiling the
pre-constraint `.bba` and getting the recorded `27d66481762e...` back.

**The database, the architecture and the packer must all come from one
revision.**  The `.bba`/`.bin` above are from the fork's tip after the IOLOGIC
lane constraint; the same build before that change gave
`3aea299a264462a47a022975e06ff2635f53c7ba5fd4f6763605944104321fcf` at 93,519,317
bytes and `27d66481762e9facbe9c3a39c84c8d9e335769823f84816574a3607ae5335020` at
34,230,238.  `nextpnr-himbaechel` itself is architecture-agnostic -- it loads
the `.bin` from `share/himbaechel/gowin/` next to the binary at run time, so the
binary's size does not change when the device data does and its version string
says nothing about which database it embedded.  `gowin_pack` in turn loads
`apycula/<device>.msgpack.xz` itself at pack time.  Mixing revisions fails
quietly rather than loudly: packing a routed netlist from an older architecture
against a newer database dies inside `get_simple_pip_fuses` with a bare
`KeyError` naming a wire, which reads as a packer bug and is not.

Two traps in the suite's Python that cost time here and are not obvious from
the error: `nextpnr`'s embedded interpreter wants `PYTHONHOME` pointed at the
bundle, and `save_chipdb` — and so `chipdb_builder` above — needs `msgspec`,
which the bundle does not ship.  Keep it outside the toolchain install:
`pip install --target=toolchain/pydeps msgspec`, then put that directory
on `PYTHONPATH` beside the fork's `apycula`.  It once lived in `/tmp/tb/pydeps`
and a reboot deleted it, which broke `chipdb_builder` and `gowin_pack` until it
was restored — the same hazard as a nextpnr build directory under `/tmp`, and
`scripts/build-clock-smoke.sh` still defaults there.

The first of those is worse than it looks, because the bundle's own
`environment` script **unsets** `PYTHONHOME`:

```
# unset PYTHONHOME if set
```

So sourcing `environment` and stopping there leaves the binary aborting with
`failed to get the Python codec of the filesystem encoding`, its prefix
resolved to the `/yosyshq` the suite was built with.  `PYTHONHOME` has to be
set **after** that script runs, and `scripts/pnr-desktop.sh` does so.

## The examples: apicula's own

The fork carries the same examples as upstream:

```bash
cd apicula/examples/gw5a
make tangconsole138k      # → uart-message-tangmega138k.fs
make tangmega138k         # → big-shift-…, attosoc-…, uart-message-…
```

`examples/gw5a/Makefile` and `examples/gw5a/tangconsole138k.cst` are the
authoritative source for the exact device strings and pin constraints; the
scripts in `scripts/` wrap them.

`make` deletes the intermediate `*-…json` after packing. `nextpnr` can be re-run
alone when a variant is wanted (for example to re-pack compressed with
`gowin_pack -c`).

## Board side

- **FPGA**: `GW5AST-LV138PG484AC1/I0`, device revision C, on the Tang Console
  dock (PCB revision 32001C). JTAG readback of the IDCODE returns
  `0001081b`, matching Apicula's `GW5AST-138C` entry.
- **Loading needs the MCU port.** The USB-C port labelled `MCU` is a Sipeed
  FT2232 bridge (`0403:6010`): one channel is JTAG, the other a USB-UART. This is
  the "one-wire" arrangement — the board is powered from that cable alone and
  TinyTang does not run in it. `openFPGALoader` talks to that bridge at 6 MHz:

  ```bash
  openFPGALoader -b tangconsole <design>.fs       # SRAM load, volatile
  ```

  **Power-cycle before every load.**  An SRAM load onto an already-running
  design does not take effect: the board keeps behaving as the *previous*
  bitstream, so a variant appears to change nothing or to change the wrong
  thing, and that reads as a result rather than as a failed load.  Measured in
  core-log entry 8, and again on 2026-10-09 where it produced a plausible
  `hclk` reading for a design that cannot produce one.  Unplug and replug the
  MCU cable, or press the reconfig button, before each `openFPGALoader` run.

  The two cables cannot be combined (the board's modules are powered from one
  input or the other), so programming the FPGA from a host and running TinyTang
  are mutually exclusive arrangements.
- **Recovery** is free: a reconfig-button press or a power cycle, and the FPGA
  is back to whatever its flash holds.
- **The project's own loader** (`tangload`, inside TinyTang) is a Gowin GPIO
  JTAG programmer on BL616 GPIO 0–3 and speaks the vendor's *binary* format, so
  it does not accept these `.fs` images. See `FINDINGS.md` §4.
