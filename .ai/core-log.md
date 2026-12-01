## 1 COMMIT Unreleased 2026-10-08T15:09:07-07:00

#### Coming From:

Unreleased 3067943

#### Purpose:

Establish whether TinyTang's desktop core can be built for the GW5AST-138C with the user's open-source apicula and nextpnr forks, and record precisely where that build stops.

#### Outcome:

The user's `apicula-mathieufro` and `nextpnr-mathieufro` forks on branch `epic/gw5ast138c` were built and exercised on the Linux workstation and required three environment fixes worth carrying forward: `PYTHONHOME=/home/vash/oss-cad-suite` for nextpnr's embedded interpreter, which otherwise aborts with "failed to get the Python codec of the filesystem encoding" because the suite was built with prefix `/yosyshq`; `PYTHONPATH` pointing at the fork's apycula so nextpnr's build-time architecture generator reads it rather than the bundled 0.34; and a locally injected `msgspec` because `save_chipdb` requires it and the suite does not ship it. A `GW5AST-138C` chipdb generated from the local Gowin 1.9.11.03 install carries the data the published one lacks, namely twelve PLL sites, 171 HCLK pips, six `io2hclk` and six `hclk_div2` entries, and the `HAS_5A_HCLK` flag, where the published database has zero of each. The fork's nextpnr placed and routed its own `ae350-emb-tcm` example and the fork's `gowin_pack` produced a 34,668,145-byte bitstream, which was not loaded. TinyTang's own 8,585-cell netlist, carrying three PLL, one CLKDIV and three OSER10, then placed and routed with zero errors and every clock passing, `clk` at 84.48 MHz against a 21.49 MHz requirement, after the unused and unconstrained `reset2` port and its buffer were dropped. Packing that netlist was refused at the PLL's VCO band check because the design's own parameters compute to 1350, 1485 and 2000 MHz against a permitted range of 650 to 1300 MHz; the design's intent is confirmed rather than misread, since 2000 divided by 93 is the 21.5 MHz NES clock and 2000 divided by 31 is three times it. Two further integration findings were recorded: string-typed PLL parameters arrive from `read_slang` as ASCII bit vectors that the packer reads as numbers, so they require decoding before packing, and `i2c_as_gpio` cannot be passed at all because this die has no I2CCFG block, which makes the design's own `build.tcl` request for it inert under the vendor flow. Artifacts are the built nextpnr in `/tmp/tb/npnr-build`, the generated database in the fork's `apycula` directory where it is gitignored, the routed netlist in `/tmp/tb/join`, and the example bitstream at `/tmp/tb/ae350-emb-tcm.fs`; none of them is committed and all are outside this repository. In the same cycle `.ai/core-reference.md` gained twelve records for this work: TOOL-017 to TOOL-025 covering the open toolchain's own documented behaviour, including the `-v` libfile semantic that drops a design-instantiated primitive, the implicit `SYNTHESIS` define, string parameters arriving as ASCII bytes, the `*_as_gpio` flags this device honours, the database being generated when nextpnr is built, the IDE-version dependence of the vendor device files, the embedded-interpreter prefix trap, the published database's missing clock data, and the bench generator's timebase; DEV-008 and DEV-009 covering the device's twelve PLL sites and the measured pump model, with its region recorded as a measurement rather than a device limit; and PROV-006 covering the licence direction, marking the MIT records as accurate until the change is implemented rather than superseded by it. Each carries a routing row and an index line, and the file's review date moved to 2026-10-08. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff and confirmed that `core-log.md` and `core-reference.md` changed and that `.ai/core.md` did not, validated this entry as number 1 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps and allowed Status values, validated all 158 records for unique identifiers, sequential numbering, the full key set, allowed kinds and statuses, at least one cited source each and index coverage, and confirmed that no settled history was rewritten; no conformance failure needed correction. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Check the vendor placement report for the three PLL frequencies, since that settles whether 2000 MHz is intended or an artifact of how the parameters are read, then either extend the fork's measured VCO model to the region this design uses, including the charge-pump and loop-filter constants that were measured only over 650 to 1300 MHz, or change the design's divider selection so its VCO lands inside the measured band, and only then pack and load the core. The example bitstream at `/tmp/tb/ae350-emb-tcm.fs` remains available for a hardware check of the whole toolchain path once the board is placed in one-wire mode.

#### Files Modified:

None.

#### Status:

- Build: FAIL
- Deployment: NOT RUN
- User Test: NOT RUN

---

## 2 COMMIT Unreleased 2026-10-08T19:00:06-07:00

#### Coming From:

Unreleased 973d80f

#### Purpose:

Make this project's own desktop core pack under the open toolchain and configure on the board, by settling the toolchain divergences that refused it.

#### Outcome:

TinyTang's desktop core -- `nestang_top`, `GW5AST-LV138PG484AC1/I0` revision C -- now packs with the open toolchain and configures on the board, which no project core had done before; everything proven on hardware until now was Apicula's own examples. Four faults stood in the way, all of them in the locally built `apicula` fork, and all settled by reading the vendor's own build of this same design (`TinyTang/build/desktop/source/impl/pnr/desktop.fs`) and then checking the result back against it. First, `gowin_unpack`'s `tile2verilog` BEL-name regex carried `PLLVR` and `RPLL[AB]` but no branch for this device's plain `PLL`, so `belre.match('PLL')` returned `None` and every GW5AST-138C bitstream died on `.groups()`; `PLLA|PLL` was added after `PLLVR`, and a name matching nothing now raises with its own name rather than an `AttributeError`. Second, the charge-pump fit covers `FVCO` 650..1300 MHz and the design's three PLLs run at 1350, 1485 and 2000 MHz; the four derived attributes read back out of the vendor's sites are `(FLDCOUNT 32, KVCO 7, A_ICP_SEL 190, A_LPF_RES_SEL R4)` at 1350 and 1485 and `(32, 7, 140, R4)` at 2000. `FLDCOUNT` and `KVCO` agree with the fitted ladder, which confirms the `FVCO > 1400` step the 138C override drops is really absent on this device; the charge pump does not agree, the vendor holding `R4` where the ladder would step to `R5` (140 against 80, and 190 against 110), so extrapolating from the algebra would have emitted the wrong loop filter. Those three points are now `MEASURED_ABOVE_BAND`, `pump()` refuses any other `FVCO` above the fitted ceiling instead of extrapolating, and `check_pll_fvco` takes the `fref` it needs to tell a measured point from an unmeasured one. Third, the four TMDS outputs sit on pins this chipdb marks `is_true_lvds` and `check_elvds_placement` refused the emulated LVDS the vendor ships there; lifting that refusal for this device exposed two further faults. The packer asked for `IO_TYPE` `LVCMOS_D`, whose generic code 34 this device's `.fse` does not carry (it has 33 and 35), so `add_attr_val` dropped the attribute in silence and the pins packed with no `IO_TYPE` at all, where the device's code is 236; and the emulated output was missing `DRIVE_LEVEL`, `PADDI` and attribute 51, all three of which the vendor programmes and the inherited `ELVDS_OBUF` set omits. `DRIVE=8` rather than `TLVDS_OBUF`'s 0 is what identifies the path as emulated rather than true LVDS. The packed result now matches the vendor tile for tile: the four PLL attributes are equal at all three PLLs, and the IOB fuse set at all four TMDS pins is `vendor_only=0 open_only=0` -- ten fuses, ten shared. `gowin_pack -d GW5AST-138C` then completes, giving a 35,730,232-byte bitstream with `sha256 b574930fbbc084e40a914b0e084a80ebef9e06084bd5ef4904d72210f0343164`. The chain behind it was shown reproducible rather than asserted: the device database regenerates from the Gowin 1.9.11.03 install to `sha256 3cfbe062684bbb807f7b17a0434211dbd0f7be895f16afc7055fd974fec2a9df`, and nextpnr's generated `chipdb-GW5AST-138C.bba` and `.bin` to `3aea299a2644...` and `27d66481762e...`, each byte-identical to what the build used; the full values are in `TOOLCHAIN.md`. On the board, `openFPGALoader -b tangconsole` read IDCODE `0x1081b`, erased the SRAM, loaded to 100% and reported `DONE`, so the open-built bitstream is accepted by the real part. The user's test could not run, and not because the design failed: this core has no observable without a host. The OLED's PMOD lanes are released by `active_word`, which only the BL616 writes, to register `0xc0` over the keylink (`desktop_pmod.sv:26,71,74,80`, `desktop_regs.sv:127`), so with TinyTang not running in the one-wire arrangement `personality` stays 0, `enables` stays `8'h00` and all eight lanes stay tri-stated; and the design's UART is that same keylink with no peer, which is why a capture on `/dev/ttyUSB1` returned 18-22 bytes of `0x8A` noise rather than a payload. The design is otherwise running: `sys_resetn <= ~(joy1_btns[5] && joy1_btns[2])` releases it with no gamepad attached. Two further things were recorded in this cycle. `TOOLCHAIN.md` was rewritten, because it described the device-database build as not needed and the published database as what had been used, whereas the suite's database carries no instance-level clock structures for this part at all -- `hclk_pips` 0 against 171, `io2hclk` 0 against 6, `hclk_div2` 0 against 6, PLL-carrying tiles 0 against 12 -- and following it leads straight into the wall this cycle was spent on. And the fork work was pushed to `aquasock/apicula` and `aquasock/nextpnr` on `epic/gw5ast138c`, since `core.md` permits a push only to an `aquasock` repository and the branch's parent lives at `mathieufro`. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 2 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. One departure from the convention is recorded rather than hidden: `TOOLCHAIN.md` was committed as `f953ca4` before this entry was written, because at that moment the cycle's work stood unrecorded and unpushed, so the entry was committed after its tree change rather than with it. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Convert Gowin's text `.fs` into the vendor binary `.bin`, so that TinyTang's in-firmware `tangload` accepts it: the core's intended arrangement is the FPGA paired with TinyTang on the BL616 loading from the SD card, and that is the only arrangement in which the OLED lights and the gamepad works, because the PMOD lanes are released by a keylink register only the BL616 writes. Until that exists the core can be shown to configure and nothing more, so the next cycle is the `.bin` writer and its evidence, keeping the method that settled this one: where a structure is contested, read it out of `TinyTang/build/desktop/source/impl/pnr/desktop.fs` rather than reasoning about it, and validate the writer by re-reading what it produced. The known shape of the gap is in `FINDINGS.md` section 4.

#### Files Modified:

- TOOLCHAIN.md

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: NOT RUN

---

## 3 COMMIT Unreleased 2026-10-08T20:02:52-07:00

#### Coming From:

Unreleased 9fee748

#### Purpose:

Close the binary format gap so that TinyTang's own loader can program this project's core from the SD card.

#### Outcome:

Gowin's text `.fs` and binary `.bin` turned out to be the same configuration data in two encodings, and the conversion is a bit-pack: the `.fs` carries one ASCII `0` or `1` per configuration bit, the `.bin` is those bits packed eight to a byte most significant bit first, and nothing is added, prepended or appended -- the device idcode, the user code and the CRC are fields inside the configuration data rather than around it. That was measured against a design for which both encodings exist rather than reasoned about: the vendor's own `TinyTang/build/desktop/source/impl/pnr/desktop.fs` carries 36,192,256 non-comment characters, every one of them `0` or `1`, and their `desktop.bin` is 4,524,032 bytes, exactly one eighth with no remainder, and packing the one reproduces the other byte for byte at `sha256 c8406c7f8573097b98de3923def1693ffdd9f8fe304e224775249fc5f0e9c592`. `tools/fs-to-bin.py` implements the conversion, refuses a non-binary or ragged input rather than half-converting, and prints the sha256 of what it wrote; it was verified while the `.fs` header read `//Compress: OFF`, which the docstring records as the condition the mapping was measured under. The desktop core's packed bitstream converts to 4,463,286 bytes at `sha256 fadd00bab669a4a1c3a5d2e9029fb48823cff50bc8adf38d032f4ff6caab069d`, and it was copied to the console's SD card as `evidence/desktop-open.bin` is the repository's copy. On the board, TinyTang's `tangload /cores/console138k/desktop-open.bin` accepted it -- `Writing 4463286 bytes...ID=0001081b`, erase, `Load SRAM`, `Usercode=0x00000000, status=0x00026230`, `tangload: core loaded` -- which is the first time a core built entirely with the open toolchain has been programmed by the project's own loader rather than by `openFPGALoader` over the MCU port. `tang.ini` was then set to declare the OLED on `pmod0`, and the shell's own `tangini` reported `pmod0 oledrgb, pmod1 none; word 0x0010` and later `core 0x54 (ABI 1.1) has 0xc0 = 0x0010, as declared`, so the keylink write and its read-back both work against the loaded core. `fpga` reports `core 84 answering on UART1 at 2000000 baud`, and 84 is `0x54`, `THIS_CORE_ID` from `nestang_top.sv`; that answer comes back over the link whose FPGA-side baud divisor is derived from the design's 21.492 MHz clock, so a coherent reply is evidence that the clocking settled earlier in these cycles is working on silicon. The user test did not reach a result and the cycle was closed on that. The display observable could not be obtained as expected: the OLED's cells are pushed to the core by TinyTang over the keylink (`ports/bl616/phosphor/oled_link.cpp` writes register `0x200+`, which `src/desktop/desktop_regs.sv` decodes as `oled_cell_index`), so a blank panel is not evidence about the bitstream, and the user had no PMOD seated for the first attempt; the board's BL616 also rebooted between the load and the check, its uptime reading `0 days 00:06:53`, so the SRAM load may have been lost and the `core 84` seen afterwards may have been the flash core, which carries the same identifier. Three further things were recorded rather than acted on. The loaded bitstream's preamble is shorter than the vendor's: ours reaches the `a5c3` marker at offset `0x16` and theirs at `0x22`, theirs carrying a `dede dede` field and the multiboot, security-bit and CRC options that `gowin_pack` is not given, which is a packer-option question and not a conversion one and is the first thing to suspect if TinyTang ever behaves oddly around this core. The user elected to defer, to a later cycle, the identification of a component that came off the console's dock near the antenna and the second USB-A port; the schematic (`TinyTang/docs/Tang_Mega_138K_Console_32001C__Schematics.pdf`, sheet 14) puts Murata `LXES15AAA1-153` ESD parts on `USB_A1`/`USB_A2` plus a `0402ESDA-05N` and an `RCLAMP0524P` array, with `15K/1%` host pull-downs (`R113`, `R114`) as the only parts there whose loss would have a symptom, and the board demonstrating a live BL616, mounted SD, `ble: radio up` and a loaded core is consistent with a protection part. And the fix for the missing `tang.ini` was made on the card, the previous contents kept as `/tang.ini.bak`. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 3 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Obtain the display observable that this cycle could not: seat the PMOD OLED in the socket the card's `tang.ini` declares, re-run `tangload /cores/console138k/desktop-open.bin` so the load is certainly this build rather than whatever flash holds, and then either read the panel or drive the cells with TinyTang's own desktop layer, since it is TinyDesk that fills the core's OLED cells over the keylink and not the core itself. Two things are then owed. The component that came off the dock is to be identified properly by testing the USB-A port rather than by inference from the schematic, and the result recorded with the board. And if TinyTang ever treats this core oddly, the bitstream preamble is where to look first: `gowin_pack` is not being given the multiboot, security-bit and CRC options the vendor's own build enables, which is a difference in the packer's options and not in the converter, which is proven byte-for-byte against the vendor's own pair.

#### Files Modified:

- tools/fs-to-bin.py

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: NOT RUN

---

## 4 COMMIT Unreleased 2026-10-08T20:28:46-07:00

#### Coming From:

Unreleased 32a7737

#### Purpose:

Record the observed hardware result of the core built in the previous cycle, and close the user test that cycle could not reach.

#### Outcome:

No new build was performed; the artefact under test is the one entry 3 recorded, `evidence/desktop-open.bin` at `sha256 fadd00bab669a4a1c3a5d2e9029fb48823cff50bc8adf38d032f4ff6caab069d`, and it was re-flashed to the board after a fresh BL616 boot so that the running core was certainly this build rather than whatever the flash holds. `tangload` accepted it again -- erase, `Usercode=0x00000000`, `status=0x00026230`, `core loaded` -- and the socket word was declared and read back as `0xc0 = 0x0010`. The user then observed, on hardware and unprompted, that HDMI outputs 720p, that TinyDesk is running, and that the pointer moves under the paired Bluetooth mouse. That is the whole stack in one loop: the BL616's radio, TinyDesk, keylink register writes, the core's register file, and the desktop, driven in both directions by a person. It exercises every layer these cycles touched, and it is the first time a core built entirely with the open toolchain has been observed working on this board with a display and live input. This supersedes entry 3 in two respects. Its User Test, recorded there as NOT RUN because no display observable was obtainable, is now PASS on the user's report. And its leading suspect is disproven: entry 3 attributed the OLED's unpowered panel to the video clock chain, on the reasoning that `desktop_pmod` latches its socket word only at `cx == 0 && cy == 720` and that the panel's power enable is a lane the design drives, so a dead `hclk5` would leave every lane released -- but HDMI working proves the chain from `pll_hdmi` through `hclk5` at 371.25 MHz and the CLKDIV to `hclk` at 74.25 MHz runs, so the raster counts and the latch is not clock-starved. The OLED remains dark and its remaining suspects are narrower and none of them bears on the core: the declared socket, since entry 3 set `pmod0 = oledrgb` on the strength of `docs/tang.ini` while the configuration actually on the card beforehand declared no OLED at all, the flip setting, or the panel's own power path. Two corrections of emphasis are recorded with it. `tangini` reads register `0xc0`, the `socket_word`, and not the latched `active_word`, so its line about the socket being "as declared" is weaker evidence than entry 3 implied; the frame counter at `0x108` would settle the question directly, but the firmware's `fpga_debug_request` read path is not exposed as a shell command. And `desktop` takes over the console, so the shell is unavailable while TinyDesk runs and the prompt returns only when it quits. One housekeeping change landed in this window and was committed separately as `32a7737` without an entry of its own: the harness's `.codewhale/` directory was added to `.gitignore`, because it is session state rather than project content. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 4 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The core itself is no longer in question, so what remains is housekeeping around it. The OLED should be settled by declaring the socket the panel is actually seated in rather than the one guessed from the template, which is a one-line change to `tang.ini` on the card followed by `tangload` and a look at the panel; if it stays dark with the right socket declared and the right flip, the panel's power path is the thing to suspect and the dock component that came off earlier becomes relevant again, since the power enables are lanes the core drives. The bitstream preamble remains open: `gowin_pack` is not being given the multiboot, security-bit and CRC options the vendor's build enables, which is a difference in the packer's options rather than in the converter, which is proven against the vendor's own pair. And the campaign's evidence store should still be located, or its absence documented in the repository, because a large part of what these cycles rest on traces to measurements that are not present here.

#### Files Modified:

None.

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 5 COMMIT Unreleased 2026-10-08T20:53:06-07:00

#### Coming From:

Unreleased 30a7088

#### Purpose:

Record the controlled comparison that shows this project's bitstream does not drive the display, and correct the user test the previous entry recorded.

#### Outcome:

The previous entry's user test is superseded, and it recorded the wrong thing. A controlled comparison was run on the same board, monitor and `tang.ini`, with only the bitstream differing and each load followed by the same console output and a wait of at least thirty-five seconds: this project's build, `evidence/desktop-open.bin` at 4,463,286 bytes, produced no video on four loads, while the vendor's own desktop core from the card, `desktop.bin` at 4,463,306 bytes, produced video every time, showing TinyDesk's console with the commands just typed. The monitor was ruled out before the comparison rather than after it: it re-locks within seconds, the user waits at least thirty seconds before calling a mode absent, and the control was loaded following the fourth failure of ours, so both sides were measured under the same conditions. What the failure is not matters as much as what it is. It is not the keylink, because the core answers `core 84` on UART1 at 2000000 baud under both bitstreams, so the 21.5 MHz `clk` domain and the register file are working. It is not the TMDS IO configuration, because the IOB fuse set at all four TMDS pins was measured equal to the vendor's when this bitstream was built, ten fuses and ten shared. And it is not the OLED, which is dark under the vendor's core as well and which the user reports is unfinished in this project's own design, the desktop's 2x2 graphics mode having only worked since the previous day and the Tang-Phosphor core only ever having shown a colour screen; it cannot serve as an observable for a toolchain change and was carried as one for far too long. Two candidates remain. The first is timing on `hclk5` at 371.25 MHz, the clock this design feeds to the OSER10 serialisers and the only constrained clock nextpnr has never reported a maximum frequency for, because it drives IOLOGIC and never reaches a flip-flop pair. One observation of this bitstream did appear to work, the previous entry's TinyDesk and moving pointer, which followed a load with no power cycle between it and the observation, and one success against four failures is the signature of a marginal path rather than a wrong configuration. The second is the bitstream's option preamble, the one structural difference the two files are known to have: the vendor's carries a `dede` field and the multiboot, security-bit and CRC settings that `gowin_pack` is not being given, where ours reaches the `a5c3` marker twelve bytes earlier. The error being corrected is one of inference rather than measurement. The previous entry treated a load the agent had performed as proof of what was running when the user looked, and never verified it; the user asked for evidence before believing results and was right to, and the weakest link in an otherwise well-checked chain was that one unverified step. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 5 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Separate the two candidates before rebuilding anything. The method that has already worked twice is to read a bitstream back and compare it with the vendor's at the sites that matter, and it applies here directly: unpack this project's bitstream and the vendor's and compare the three PLLs, the CLKDIV that divides `hclk5` down to `hclk`, and the OSER10 and IOLOGIC tiles, because a difference in the clock or serialiser configuration would name the fault outright while an exact match would leave timing as the explanation. This project's `.fs` is not committed, only its `.bin`, but the packing is one-to-one so the text form can be reconstructed from it and neither file needs the board. Timing can then be attacked by giving nextpnr something it can report on for that path, or by measuring the achieved delay through the serialiser clock, since the absence of any maximum frequency for `hclk5` is the reason this was never caught at build time and is the gap that let the previous entry's result stand. Only if both of those come back clean is the option preamble worth pursuing, and it is the most invasive of the three because it means changing what `gowin_pack` is asked to write. Nothing in this needs the board, and the board should be left as it is.

#### Files Modified:

None.

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: FAIL

---

## 6 COMMIT Unreleased 2026-10-08T21:48:31-07:00

#### Coming From:

Unreleased 7b48976

#### Purpose:

Isolate the desktop core's clock chain in a minimal design that can be built, loaded and observed on the board, so that the display path's failure can be attributed to a clock or ruled out of it.

#### Outcome:

The display path's failure was attacked by isolating its clock chain, and the isolation changed what is known. `fpga/clock-smoke/` carries nothing but `sys_clk` 50 MHz into `pll_27`, that into `pll_hdmi`, and that through the desktop core's own `CLKDIV #(.DIV_MODE(5))` to `hclk`, with counters in all three domains as the readout; it is built by `scripts/build-clock-smoke.sh` against the locally generated database. Two faults had to be cleared before it would build. Left unpinned, nextpnr chose exactly the sites the upstream fuzz campaign had already measured as broken in this open flow's model, `PLL_B[0]`, `PLL_B[2]` and HCLK block 1, which `fuzz/gw5ast138c/shapes/clocking_e2e.py` records as unable to route `CLKOUT0` to fabric and as carrying no modelled clock escape, and routing then failed on `hclk`; pinning `pll_27` to `PLL_L[1]`, `pll_hdmi` to `PLL_L[3]` and `div5` to `X181Y81/CLKDIV_3` fixed it, the first two by `INS_LOC` in the constraint file and the third by an RTL `BEL` attribute, which is the desktop core's own arrangement and the only spelling nextpnr's `.cst` reader takes for a CLKDIV on this die. The readout itself had to be replaced. The first version drove `led[0..4]` at the balls Apicula's `tangconsole138k.cst` names, W19, F19, E22, W20 and F20, and the user saw nothing, because the console schematic maps those five to PMOD1_IO0, IO2, IO4, IO1 and IO3 on the PMOD1 header and this carrier has no FPGA-driven LED at all, its one status LED being wired to the FPGA's dedicated READY and DONE configuration nets. The readout is therefore the FPGA's UART on ball U15, the channel `evidence/uart-live-capture.bin` already proved, and `tools/decode-clock-smoke.py` measures it; `evidence/clock-smoke-readout.txt` holds this cycle's capture, its decode and a sample of the lines. What the board then showed is that the clock chain runs. Both PLLs lock, `lock=11` on every one of about five thousand lines, which puts two further operating points on the charge-pump model this project extended, and `sys_clk`, `clk27` and `hclk` all toggle, which means `pll_hdmi`'s 371.25 MHz does reach the CLKDIV and the CLKDIV does divide it, even though nextpnr reached that lane only through general routing after refusing the dedicated path. That is a measured answer to the gap `clocking_e2e.py` records as unbuildable and it bears on the display question directly, because the chain that was suspected is not the broken one. Two things are not settled and are recorded rather than smoothed over. The user test could not be run as designed, because the observable it was written for does not exist on this carrier; the user's one hardware report, an HDMI flicker at load, is the reconfiguration being seen and not a clock result, and the clock result is an agent-run device-side capture, which is not user acceptance. And the counters' top flops are being trimmed by synthesis, `cnt_sys` declared 25 bits with only bit 24 read coming back as 24 flops, so the absolute rates read out for `clk27` and `hclk` are ambiguous by a factor of two between the designed 27.00 and 74.25 MHz and their doubles; `(* keep *)` did not prevent it, `sys_clk` is not ambiguous because the line period and a clean 115200 decode agree on 49.98 MHz, and the desktop core's own keylink answering at a baud derived from `pll_nes` argues the PLLs are right, but that is inference and is labelled as such. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 6 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Settle the counter indexing before anything else, because it is one small change and it decides what the result means. Reporting two bits of each counter in the message, `cnt_sys[24]` alongside `cnt_sys[23]` and so on, makes the design state its own indexing, since a measured 2:1 ratio between a bit and its neighbour confirms 27.00 and 74.25 MHz and closes the cycle while a 1:1 ratio would mean the PLLs are doubled, which would itself explain the dark display and redirect the work; `(* keep *)` on the counters did not stop the trim, so the fix is that plus a second bit per counter, or a counter whose top bit is genuinely needed. Once the rates are settled, the CLKDIV result is the thread to pull: this cycle has shown that `pll_hdmi`'s output reaches the divider and divides, so the two candidates entry 5 left open, timing on `hclk5` and the bitstream's option preamble, remain the live ones, and the `hclk5` question can now be attacked with a design that gives nextpnr something it can report a maximum frequency for on that net. The design, `scripts/build-clock-smoke.sh` and `tools/decode-clock-smoke.py` are the instruments for that and should be kept working. The board was left loaded with `clock-smoke` in SRAM and needs a power cycle or the reconfig button to return to its flash core.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- fpga/clock-smoke/clock_smoke.cst
- fpga/clock-smoke/clock_smoke.sdc
- scripts/build-clock-smoke.sh
- tools/decode-clock-smoke.py

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: FAIL

---

## 7 COMMIT Unreleased 2026-10-08T22:05:01-07:00

#### Coming From:

Unreleased 6a8fd4f

#### Purpose:

Settle the factor-of-two ambiguity entry 6 left in the `clk27` and `hclk` rates by making the readout measure cycles rather than report bits.

#### Outcome:

Entry 6 left the rates of `clk27` and `hclk` ambiguous by a factor of two, and this cycle was to settle them by measuring cycles instead of reading bits, which it did. The readout no longer reports a counter bit at all: it counts the edges of bit 12 of `cnt_27` and `cnt_hclk`, each crossed into the `sys_clk` domain as a single bit and counted there, so what is delivered is a count of 8192-cycle units and the reader never has to know which bit was read. That distinction is what entry 6 could not make and the answer needed, because a flop count does not reveal a bit's position. Two faults of this cycle's own making were found and fixed before the result could be trusted. The decoder divided by 2^12 where bit 12 toggles every 2^13 cycles, which halved every frequency and made this cycle's first reading look like the designed values; it was caught against a hand calculation on a single line, where `c27` advances 0x1148 = 4424 per line and 4424 x 8192 / 0.6737 s = 53.8 MHz. And the readout had been transmitting about 9300 bytes per second into a link that carries only about 100 to 170, which is why entry 6's last capture arrived degraded at 307 B/s and the next arrived as nothing at all; the one-wire path forwards the FPGA UART through the BL616, and swamping that bridge presents as silence rather than as errors. A power cycle cleared it, and what proved the link rather than the design was `evidence/uart-message-compressed.fs`, the Apicula example that produced the 17 KB capture, silent before the cycle and talking after it. The cadence was then slowed to 2^25 `sys_clk` cycles, 671.08864 ms, to sit inside the channel. What the board reports is that both PLLs run at exactly twice their configured rate. `clk27` is 53.7911 MHz against a configured 27.0000 and `hclk` 147.9306 MHz against 74.2500; the ratios to `sys_clk` are 1.0800 and 2.9700 where the design says 0.5400 and 1.4850, exactly double to about three parts in a thousand, and both `pll_27` and `pll_hdmi` report LOCK on all 105 lines. Two independent references agree on the scale, `sys_clk` being 49.81 MHz from the line cadence and 49.997 MHz from the design's own UART baud, an agreement of 0.377 per cent. The counter indices are not inferred this time: `cnt_27` is 24 flops for a declared `[23:0]` register and `cnt_hclk` 25 for `[24:0]`, so no bit was dropped or shifted and bit 12 is bit 12 by construction. The consequence is that `hclk5` is 742.5 MHz rather than 371.25, and since the desktop core's own `pll_27` carries this configuration, a pixel clock of 148.5 MHz where the monitor expects 74.25 is a concrete candidate for the display failure that entry 5 could only narrow. The doubling is value-dependent rather than general: `pll_hdmi`, MDIV 55 and ODIV 4, behaves exactly as declared, so the fault sits at `pll_27`, MDIV 27 and ODIV 50, and the desktop core's `pll_nes` at MDIV 40 is left alone, which is why its keylink still answers and why that evidence never contradicted this. That narrows a claim entry 2 recorded: the four PLL attributes it compared are the charge-pump set, `FLDCOUNT`, `KVCO`, `A_ICP_SEL` and `A_LPF_RES_SEL`, and the dividers were never compared, which is the gap this walked through. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 7 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Settle the divider question without the board, since the next step needs no hardware and the board is presently running `clock-smoke` in SRAM. Unpacking this project's desktop core and the vendor's `TinyTang/build/desktop/source/impl/pnr/desktop.fs` with the fork's `gowin_unpack` puts the three PLL instances side by side; comparing the divider parameters, `MDIV_SEL` and `ODIV0_SEL` above all, against the values the netlist asked for names the fault outright, and comparing them against each other says whether `gowin_pack` derives the dividers wrongly or writes them wrongly. This project's `.fs` is not committed, only its `.bin`, but the conversion is one to one so the text form reconstructs from it, as `evidence/clock-smoke-readout.txt` records for the reconstruction already made. The prediction to test is that `pll_27`'s dividers differ from the vendor's while `pll_hdmi`'s match, because that is the pattern the board measured; if they do differ the fix belongs in the fork's packer and the display follows from it, and if they match then the divider model is right and the error is in what the packer is handed. Nothing in this needs the board.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- tools/decode-clock-smoke.py

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: FAIL

---

## 8 COMMIT Unreleased 2026-10-08T22:30:58-07:00

#### Coming From:

Unreleased e80a9a8

#### Purpose:

Separate the two things that were varying at once in entry 7's factor of two, the bitstream and the state the board was in, by power-cycling before every run.

#### Outcome:

The factor of two entry 7 recorded was not a property of the design, and this cycle separated the two things that had been varying at once. The instrument was corrected first: `tools/decode-clock-smoke.py` averaged edge deltas without normalising by the line-counter step, so samples spanning two line periods read as a doubled clock, which is what the earlier control run's `min 2211, max 4440` actually was; only deltas of exactly one line period are used now. The packer was then checked directly, because a nondeterministic packer would have explained everything: three packs of the same P&R JSON and the file that was loaded are byte-identical at `sha256 78227dd6...`, so the bitstream is not the variable. The user then proposed and ran the decisive protocol, a power cycle before every load, and it exposed something that had been corrupting readings all session: an SRAM load without a power cycle does not take effect. The three runs made without one fit a strict one-behind pattern, baseline loaded and read as baseline, variant B loaded and read as baseline, baseline loaded and read as variant B, and it had been invisible because the two bitstreams emit character-identical text. With a power cycle before each load the measurement reproduces. The two bitstreams differ by one `defparam`, `pll_27.ODIV0_SEL = 50` against `100`, and four rebooted runs gave two clean pairs, `50` twice at `1.0800 x sys_clk` with 4423.7 bit-12 edges per line and `100` twice at `0.5400 x sys_clk` with 2211.8, `hclk` following at 2.9700 and 1.4850 and `lock=11` on every line of every run. So the requested divider value is effectively halved: 50 divides by 25 and puts the 1350 MHz VCO at 54 MHz, 100 divides by 50 and puts it at the designed 27 MHz. The halving is not uniform, `pll_hdmi` carrying `ODIV0_SEL = 4` and measuring correct in those same runs, so where the boundary lies is not known. The consequence that matters is that the desktop core's own `pll_27` carries `ODIV0_SEL = 50`, which makes its `clk27` 54 MHz and its pixel clock 148.5 MHz where the monitor expects 74.25, and that one number is now the next thing to test; the four captures and this reasoning are in `evidence/clock-smoke-divider-runs.txt`. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 8 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Reproduce the divider result before acting on it, since the one-behind behaviour shows how easily a measurement here can be of the wrong thing: six power-cycled runs of one bitstream, all of which must read the same ratio. Once that holds, change `pll_27`'s `ODIV0_SEL` from 50 to 100 in the desktop core, build it with the project's own scripts, load it after a power cycle, and look at the display, which is the observable this whole line of work has been missing. `pll_hdmi` should be left alone, having measured correct in these runs. If the display comes up then the same change belongs upstream in the fork's packer rather than in the RTL, because halving the requested divider is a scaling fault that every PLL this project builds inherits. The board is left running variant B in SRAM and a power cycle returns it to its flash core.

#### Files Modified:

- tools/decode-clock-smoke.py

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: NOT RUN

---

## 9 COMMIT Unreleased 2026-10-08T22:41:42-07:00

#### Coming From:

Unreleased 1846415

#### Purpose:

Establish that entry 8's divider result reproduces before acting on it, by running one bitstream six times with a power cycle before every load, all six required to agree.

#### Outcome:

The divider result reproduces. Six power-cycled runs of variant B, the bitstream whose only difference from the committed design is `defparam pll_27.ODIV0_SEL = 100`, all measured `0.5400 x sys_clk` with 2211.8 bit-12 edges per line, `hclk` following at `1.4850 x sys_clk` and `lock=11` on every line of every run; 43 samples were used per run with none skipped, so every step in the line counter was exactly one period. The six captures are byte-identical, `sha256 44732b80...`, 2156 bytes and 44 lines each with `n` from 0x0001 to 0x002c, and that is expected rather than suspicious because the design resets to the same state on every configuration while the capture opens before the first line arrives. It is also exactly what a wedged buffer looks like, so it was checked rather than assumed: the same running design captured for sixty seconds returned 122 lines rather than the same 44, so the data is live and the six runs are six real measurements. That check then exposed a second anomaly, recorded and not resolved. The sixty-second capture runs at 2.02 lines per second where the six thirty-second runs ran at 1.43, with `d(c27)` per line constant at 2211.8 in both, which is `0.5400 x 2^25` clk27 cycles per line. If a line really is 2^25 `sys_clk` cycles then the line rate cannot change, so either the cadence is not 2^25 cycles in the implementation or the line rate is not stable, and which of the two is not known. It does not touch the ratio result, which compares two bitstreams measured under the same conditions, but the absolute frequencies rest on assumptions that this leaves unverified: the UART anchor assumes the design's baud is exactly 115200 and the ratio assumes the cadence is exactly 2^25 cycles. The drift also fits the load and configuration trouble entry 8 found, since the board appears to change behaviour while left running. One framing in entry 7 is corrected here: the 3.9 per cent disagreement it noted between the cadence and UART anchors is an artefact of dividing the whole capture window by the number of line intervals when the window opens before the first line arrives, and is not a discrepancy in the design. The consequence for the project is that `pll_27`'s `ODIV0_SEL` is now worth changing in the desktop core itself, where the display is the observable. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 9 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Change `pll_27`'s `ODIV0_SEL` from 50 to 100 in the desktop core, build it with the project's own scripts, load it after a power cycle rather than on top of whatever is running, and look at the display, which is the observable this line of work has been missing and which needs no absolute frequency to be meaningful. `pll_hdmi` should be left alone, having measured correct in these runs, and `pll_nes` likewise, since its keylink still answers. If the display comes up then the same change belongs upstream in the fork's packer rather than in the RTL, because halving the requested divider is a scaling fault every PLL this project builds inherits, and the boundary of the halving is still unknown after `pll_hdmi` measured correct at `ODIV0_SEL = 4`. The line-rate instability is worth a cycle of its own before any absolute frequency is quoted as fact, and the decoder should take its line period from the first to the last line rather than from the whole capture window. Evidence for this cycle is in `evidence/clock-smoke-six-runs.txt`; the board is left running variant B in SRAM and a power cycle returns it to its flash core.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: PASS
- User Test: NOT RUN

---

## 10 COMMIT Unreleased 2026-10-08T23:00:03-07:00

#### Coming From:

Unreleased 028d3bf

#### Purpose:

Test whether the divider scaling found in clock-smoke transfers to the desktop core, where the display is the observable the line of work has been missing.

#### Outcome:

The fix does not transfer, and the attempt got further than the attempt itself. The design tree was reconstructed from the pinned nestang commit with the portability patch applied, and the only change made to the design was `defparam PLL_inst.ODIV0_SEL = 50` to `100` in `src/pll/gowin_pll_27.v`, verified by `git diff` on that file to be the whole of it. Synthesis passed at 8,585 cells with 3 PLL, 1 CLKDIV, 3 OSER10 and 4 ELVDS_OBUF, matching this project's recorded netlist. Place and route then failed twice before it passed, and both failures were in `scripts/pnr-desktop.sh` rather than in the design or the tools. It calls bare `nextpnr-himbaechel` from PATH, and sourcing the oss-cad suite puts the suite's build first, the one whose GW5AST-138C has no placeable PLL bel, so the script's "known wall" message is at least partly stale tooling rather than a limit of the open flow. And even the fork's nextpnr cannot place three PLLs unconstrained: the chipdb knows all twelve `PLL_{L,R,B}[n]` sites but the placer's free choice does not find three it considers valid, which is the same lesson clock-smoke already recorded. Pinning them to the sites the vendor's own place-and-route used, `PLL_L[1]` at X0Y45, `PLL_L[3]` at X1Y81 and `PLL_B[1]` at X32Y108, let the run complete with `Program finished normally`, 0 errors and 957 routing warnings against the 947 the design's own successful run emitted. Packing then failed on the change itself: `gowin_pack` raised that the 11010100110000.0MHz frequency is outside the permissible range of 3 to 800 MHz, a garbage figure out of a 1350 MHz VCO divided by an ODIV of 100. So the packer decodes `ODIV0_SEL` rather than using it arithmetically, and 100 is not a value it can interpret in this PLL's attribute set, while clock-smoke's `pll_27` accepted the same request and ran at the designed 27 MHz. The difference between the two is the fields around it, the desktop IP setting `ODIV1_SEL` to `ODIV6_SEL` to 8 with those outputs disabled where clock-smoke sets them to 0, so the effective halving is not a clean write-twice-the-value encoding and the one-number fix is not the fix. A second script defect was found the same way: the fork's nextpnr needs the suite environment sourced rather than `PYTHONHOME` set alone, or its embedded interpreter dies on `encodings`, and `SYNTH_DESKTOP_NO_ENV=1` must be set or the script re-sources the suite and clobbers the fork on PATH, which is what produced a spurious "Invalid constraint" on a `PLL_L[1]` macro that the fork accepts. The board was not touched this cycle, nothing was loaded, and it still runs variant B in SRAM. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 10 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Map which `ODIV0_SEL` values the packer actually accepts and what the decode is doing, off-board and on the desktop PLL IP rather than on clock-smoke's, since the rejection is a decode failure rather than a range check on the divider and the effective halving is not a simple scaling. In parallel, fix `scripts/pnr-desktop.sh`: it should select the fork toolchain explicitly instead of taking whatever `nextpnr-himbaechel` is first on PATH, should set `SYNTH_DESKTOP_NO_ENV` and source the suite for the embedded interpreter, and should carry the three `INS_LOC` lines, because the desktop core cannot be placed without them and the current script silently uses a nextpnr that cannot place a PLL at all. That script fix is worth doing even before the divider question is settled, since it is the difference between a build that runs and one that stops at a wall that is no longer there. Only once a packable configuration exists is the display testable, and the board should be left alone until then; `evidence/desktop-odiv100-attempt.txt` records the run.

#### Files Modified:

None.

#### Status:

- Build: FAIL
- Deployment: NOT RUN
- User Test: NOT RUN

---

## 11 COMMIT Unreleased 2026-10-09T00:33:58-07:00

#### Coming From:

Unreleased 6ac21dd

#### Purpose:

Make the desktop core pack and load with the divider changed, so that the display becomes the observable, and find out why it has never come up.

#### Outcome:

The desktop core packs now, and the display is still dark, but the day removed most of the field and named one real defect. Packing failed for a reason no one had looked for: `read_slang` keeps a Verilog *string* parameter as a bit vector where `read_verilog` keeps it a string, so this flow's netlist reached `gowin_pack` carrying the ASCII of "50" and "TRUE" instead of those strings -- `FCLKIN = 0011010100110000` against clock-smoke's `FCLKIN = 50` for the same `defparam`. The packer wants the strings, and `float("0011010100110000")` is 1.1e13, which is the exception text this project had already seen, `11010100110000.0MHz`, leading zeros stripped. The diagnosis is exact because the exception was its own fingerprint. The fix is in `scripts/synth-desktop.sh` and its scope is load-bearing: a first attempt tested "does this value decode to printable text" over the whole netlist and would have converted 536 parameters including LUT `INIT` values such as `'_3'`, silently corrupting the design's lookup tables; it did not run, which was luck rather than design. Scoped to PLL-family cells it is safe by construction, because a PLL's numeric fields are 32-bit and a realistic divider leaves its high bytes 0x00, and it restores 129 parameters, 43 for each of three PLLs, matching the string set the cell library declares. Gowin's own IP record settled the ODIV question in the same pass: `src/pll/gowin_pll_27.ipc` says `ClkinClockFrequency=50`, `Clkout0VCODivideFactorStatic=50` and `Clkout0ExpectedFrequency=27`, so the requested divider means divide-by-50 and our 54 MHz is a packer fault, not a design one; a sweep of `ODIV0_SEL` over 4, 8, 16, 32, 64 and 100 showed the field occupying 48 bits in six groups of eight at a 1,584-bit stride, six tiles of the PLL site, and showed it is not a positional binary divide. The packer's refusal of 100 on the desktop IP was also not about the divider: `get_pll_attrvals` calls `float()` on `A_FCLKIN`, which is the cell's `FCLKIN` verbatim, and the front end had made that the ASCII of "50". A second, real defect was found and fixed in the fork: `GW5AST_138C.get_out_iologic_attrs` added the fast-clock selection and the OSER16 aux attributes but never removed `LSRIMUX_0`, which belongs to the input half against the output's `LSROMUX`, so every output serialiser was spending one fuse the vendor does not -- which is precisely the `LSRIMUX_0` difference this project recorded once and never explained, at the TMDS tiles, which are OSER10s. Re-packing moved 14 bits of 35.7 million, every cluster `0 -> 1`, in the TMDS region. On hardware the desktop core loaded three times, each after a power cycle, and the display stayed dark every time; on a better monitor that distinguishes the two, it reported "no signal" rather than "out of range", which means no TMDS clock at all rather than timings it cannot use. That, with the rest of the day, rules out the pixel clock, which was the working hypothesis the previous three cycles were built on: the committed build runs it at 148.5 MHz and this one at 74.25, and both give no signal. It also rules out the placement, which matches the vendor's at every clock and serialiser cell, and the CLKDIV and its lane, which clock-smoke measured at 74.2452 MHz from that exact site. What the observation exposes is a gap in the method rather than in the design: the desktop core has no readout, so its clocks cannot be measured and every question about them has to be asked by loading it and looking at a dark screen. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and `core-log.md` was, and validated this entry as number 11 of the active log with a conforming header, six sections in canonical order, prose in Outcome and Next Steps, and an allowed Status set. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Put the display chain into the design that can talk. clock-smoke reports over the UART this project has already proven on the board, and the desktop core reports nothing, so adding one `OSER10`, one `ELVDS_OBUF` and a TMDS clock lane to clock-smoke makes the serialiser path measurable: if a monitor syncs to that design, the serialiser works and the desktop core's fault is elsewhere, and if it does not, the fault is localised to a design whose clocks are known good rather than one that can only be stared at. Repair `scripts/pnr-desktop.sh` in the same cycle, since it silently uses the suite's nextpnr, which has no placeable PLL bel, and needs `SYNTH_DESKTOP_NO_ENV`, the suite environment sourced for the embedded interpreter, and the three `INS_LOC` PLL pins; it is the difference between a build that runs and one that stops at a wall that is no longer there. The divider scaling itself remains unfixed and `ODIV0_SEL = 100` remains a workaround written into the RTL, so the next cycle that touches the packer should correct the encoding rather than compensate for it. `evidence/desktop-display-cycle.txt` records all of the above, including the negative results, so that none of them has to be re-derived.

#### Files Modified:

- scripts/synth-desktop.sh

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: FAIL

---

## 12 COMMIT Unreleased 2026-10-09T01:09:09-07:00

#### Coming From:

Unreleased 9c25bb5

#### Purpose:

Find out why the desktop core's HDMI display has never come up, now that the core is known to load and run on the board.

#### Outcome:

The display cannot come up, and the reason is the device's clock routing rather than the core, which the two-wire test finally let the project observe with confidence. That cycle ran the vendor's core as a live control at the boot script's prompt and then replaced it with ours through `tangload` on the card's SD image; the load reported `core loaded`, the core answered `core 84 answering on UART1 at 2000000 baud` after a full SRAM erase, and the console returned to its prompt with no hang, while the display stayed dark and the monitor again reported "no signal" rather than a picture it cannot use. That rules out the overlay as the confound, which every earlier dark-screen observation had been unable to exclude, and it separates the two halves of the failure: the core runs, and only the display path is dead. The `.bin` path was eliminated in the same pass, because every earlier load had used the `.fs` over JTAG and two-wire is the first time this project's binary reaches `tangload`: `tools/fs-to-bin.py` reproduces the vendor's own `.bin` from the vendor's own `.fs` byte for byte (`c8406c7f8573097b98de3923def1693ffdd9f8fe304e224775249fc5f0e9c592`, `cmp` clean), `fpga_program` in `ports/bl616/tang_jtag_programmer.c` shifts file bytes straight to TDI without parsing any framing, and the vendor's 96-bit prologue that apicula omits is shown harmless because clock-smoke, which ran on this board, carries apicula's framing exactly. Two routes were then closed so they are not re-walked: `gowin_unpack` cannot decode this device's PLL attribute table at all, reporting `Unknown attr name for table: PLL code:211` against the vendor's bitstream as well as ours, so the PLL configuration cannot be read back from a bitstream; and the output-buffer count difference between the two unpacks is an artifact, because the HDMI outputs are `ELVDS_OBUF`, which is emulated LVDS built from single-ended halves and decodes as `OBUF_A`/`OBUF_B` pairs rather than a primitive of its own. What the P&R log actually contains is 947 `Failed to route ... using dedicated routing` lines, breaking down as `clk` 943, `hclk5` 3 and `clk27` 1, and the three `hclk5` failures are the whole finding: `hclk5` is the 371.25 MHz TMDS bit clock and its only loads are the three OSER10s at the TMDS data pads, `X181Y102`, `X181Y100` and `X181Y57`, so the serialisers never receive a fast clock and no valid TMDS leaves the part. Three clocks of this design cannot reach their loads on dedicated routing because the architecture offers a single global clock buffer, `BUFG: 1/1`, against four clocks, leaving three of them on general fabric; general routing is good enough to count edges, which is why clock-smoke's 74.2452 MHz reading was both true and insufficient, and it cannot clock a serialiser at 371.25 MHz. The clock model that does exist is real and current: the GW5AST-138C database regenerated from the local Gowin install carries `hclk_pips` 171, `io2hclk` 6, `hclk_div2` 6 and `HAS_5A_HCLK` where the published one has zero of each, and nextpnr was built ten minutes after that database so it embeds it, and the SDC is applied, since the log shows all three clocks being constrained. So the regeneration step this project had queued is already done and the remaining gap is the network's coverage and the global buffer count, not the tables' absence. Nothing in the core is implicated: the PLL configuration is correct, reproduced 2/2 with power cycles, at 26.9982 MHz for `pll_27` and 371.25 MHz for `pll_hdmi`; the placement matches the vendor's at every clock and serialiser cell; the pad configuration matches the vendor's tile by tile at all four TMDS pins; and the TMDS tiles' serialiser attributes match the vendor's apart from the `LSRIMUX_0` fixed in the previous cycle. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 12 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Extend the clock model for GW5AST-138C rather than the core, because the remaining gap is data about the device and not logic in the design: raise the global clock buffer count beyond the single `BUFG` the architecture currently admits and widen `hclk_pips` so the path from a PLL output to an output serialiser's `FCLKA` exists, both regenerated from the local Gowin 1.9.11.03 install that produced the current database, and then re-place the desktop core and check that the `hclk5` dedicated-routing failures are gone before packing and loading anything. Which of the two is load-bearing is not yet known and should be settled by the same log, since `BUFG: 1/1` starving three clocks and a sparse `hclk_pips` network both predict the observed failures and the fix for each is different. `evidence/desktop-clock-routing.txt` records the failures net by net and the database counts, and `evidence/desktop-2wire-cycle.txt` records the two-wire load, so that neither the dark-screen result nor the exclusions above has to be re-derived. The two dead ends recorded above, unpacked PLL attributes and the output-buffer count, should not be re-walked on this device.

#### Files Modified:

None.

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: FAIL

---

## 13 COMMIT Unreleased 2026-10-09T01:22:58-07:00

#### Coming From:

Unreleased a8fe80f

#### Purpose:

Determine whether apicula's HCLK clock model for GW5AST-138C is missing the data the desktop core's display clock needs, and correct the mechanism entry 12 asserted.

#### Outcome:

This cycle went looking for missing HCLK data and found the clock model largely complete, so it ends with four refuted candidates and one correction rather than a fix. The model is real and present: the database regenerated from the local Gowin install carries `hclk_pips` 171, `io2hclk` 6, `hclk_div2` 6 and `HAS_5A_HCLK`, and nextpnr was built after it. The device has exactly six HCLK blocks, at `(27,0)`, `(27,181)`, `(81,0)`, `(81,181)`, `(108,64)` and `(108,117)`, and `gw5_hclk_idx` is a pure table lookup over those six returning `-1` everywhere else; the vendor's own `.fse` carries table-48 wiring only inside the block tiles, 159 to 165 entries each, against 0 on every interior tile tested on rows 81, 108 and 57. So there is no die-wide pip grid and the predicate that skips interior tiles loses nothing, which refutes the first candidate, missing interior spines, because there are none to miss. The HCLK lines are produced as `add_node` nodes rather than as pips, so searching `hclk_pips` for them returns nothing by construction, which refutes a second candidate that was an error of method rather than of device. `make_hclk_pip` registers both endpoints of every pip as nodes under the same name the producer uses, so the block at `(81,181)` and the IOLOGIC at `(102,181)` are joined by `create_global_nodes` under `HCLK3_HCLK30` and become one routable node, which refutes a third candidate about unjoined wires and a fourth about switch matrices being built only at the 171 pip sites, since the intervening tiles do not need one. The FCLK hooks are present at all three serialisers, `FCLKA <- HCLK30..33` at `(102,181)` and `(100,181)` and `FCLKA <- HCLK10..13` at `(57,181)`. The correction this entry owes is that entry 12 named the single `BUFG` as the cause of the clock failures, which its own evidence file already declined to establish and which the router's line `'hclk5' net was routed using global resources partially` contradicts, since a global path plainly existed; that mechanism is superseded and the mechanism is recorded as not established, with what survives being only that `hclk5` fails dedicated routing to all three serialisers. The one live lead is measured rather than inferred: `_gw5_hclk_logic_entry_wires` is `("CLK0", "CLK1", "CLK2", "LSR2")`, three tile clock wires and one ordinary fabric wire, and the comment on it, measured at `P1.T27` from the vendor's own bitstreams, records that a clock reaches lane 3 over fabric and never over the global plane; two of this design's three TMDS data serialisers are on lane 3 and the PLL at `X1Y81` is adjacent to block 2 at `(81,0)` and so feeds lane 2, which predicts both the symptom and the router's wording. It is deliberately not asserted, because the vendor's build works at the same three serialiser sites with the same forced PLL placement, so either the reading of that comment is incomplete or the vendor flow has something this one lacks. All four refuted candidates failed the same way, a real number read out of the wrong structure, since `hclk_pips`, `db.nodes`, the wire namespace and nextpnr's global node list each hold a different part of the HCLK data, and `evidence/desktop-clock-routing.txt` now records the refutations, the lane-3 lead and that method note so none of them has to be re-derived. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 13 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Compare the HCLK mux state decoded from the vendor's bitstream against this build's at the three serialiser FCLK inputs, which is like-for-like because both builds place those serialisers at the same three sites: `gowin_unpack` already reads `db.hclk_pips` as the block's configured and fuse-bearing mux state, so the comparison is available offline with no power cycle and needs no hardware. It either confirms the lane-3 reading or kills it, and until one of those happens the mechanism stays unestablished and no fix should be written against it. The `BUFG` mechanism entry 12 asserted is superseded by this entry and is not to be built on.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 14 COMMIT Unreleased 2026-10-09T01:26:09-07:00

#### Coming From:

Unreleased a0ec7cf

#### Purpose:

Run the comparison entry 13 named as its next step -- the HCLK mux state at the three serialiser FCLK inputs, decoded from the vendor's bitstream and from this build's -- and find out why the TMDS serialisers never receive a fast clock.

#### Outcome:

The comparison was run and it localises the dark display completely: this build's bitstream has no `FCLK` connection at any of its three TMDS serialisers. Both bitstreams were unpacked with the same tool for the same device, and at the same three sites the vendor's carries `.FCLK(R58C182_HCLK0)`, `.FCLK(R101C182_HCLK0)` and `.FCLK(R103C182_HCLK0)` while this build's carries only `.PCLK`, on all three. The design itself does connect it, which is what makes the absence a packing result rather than a design one: `evidence/desktop-core-netlist.json.gz` shows all three `OSER10` cells in `nestang_top` with `FCLK: [2025]`, one shared net, alongside `PCLK: [40]`. The chain is therefore complete and each link is evidenced separately. The design connects all three serialiser `FCLK` inputs to one net, `hclk5`; `hclk5` is the 371.25 MHz TMDS bit clock and is generated correctly, reproduced 2/2 with power cycles; nextpnr cannot route it to `FCLKA` at any of the three serialisers, which is 3 of the 947 dedicated-routing failures, and it records `'hclk5' net was routed using global resources partially`; so the connection never reaches the bitstream; the vendor's bitstream has it, from a Gowin build whose display works; and a serialiser with `FCLK` but no bit clock cannot shift a bit, so no TMDS leaves the part and the sink never locks. `PCLK` being present is what makes the rest of the core work, since the pixel-side logic is clocked and the UART answers at 2 Mbaud, which is exactly why the failure looked like a display fault and not a clocking one. Two earlier leads are retired by this result rather than left standing: the lane-3 finding is not the cause, because the vendor connects `FCLK` at the same three sites and so lane 3 is demonstrably reachable; and the chipdb is not implicated, because the arcs exist in it, `FCLKA <- HCLK30..33` at `(102,181)` and `(100,181)` and `FCLKA <- HCLK10..13` at `(57,181)`, and those sites are in `hclk_pips`, so `create_hclk_switch_matrix` runs for them and creates the pip -- nextpnr has the edge and still cannot route to it. What is left is a single defect: the route from a PLL output through the inter-HCLK network to an IOLOGIC's `FCLK` is not achievable in this nextpnr build for this device even though the graph contains the arcs, which is a routing or model defect rather than missing data. The method that found it is the one the packer's own comments had already used twice, comparing this build's bitstream against Gowin's at a site where both agree and looking for what is absent rather than what differs, and it worked here because the pad configuration and the TMDS serialiser attributes had already passed that same comparison, which put the remaining gap one layer up in the routing. `evidence/desktop-clock-routing.txt` now carries the port maps from both unpacks, the six-link chain and what this result retires. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 14 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Scope the routing defect before writing anything against it, since the fix belongs in nextpnr's Gowin arch or router rather than in the core, the packer or the database, and the shape of it is not yet known: establish whether the PLL output reaches the serialisers' lane at all through the inter-HCLK wires, or whether the failure is in the last hop that `create_hclk_switch_matrix` does create, and settle that from nextpnr's own routing state rather than by further inference, because this cycle's predecessor and this one both show that reads of these tables are easy to make against the wrong structure. The desktop core needs no change for this and should not be rebuilt until the route works. Entry 13's next step is discharged by this entry and entry 12's `BUFG` mechanism remains superseded.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 15 COMMIT Unreleased 2026-10-09T01:32:38-07:00

#### Coming From:

Unreleased 36fe909

#### Purpose:

Bring `README.md` and `FINDINGS.md` in line with the project's actual state, because both still described a wall the project passed and would have sent the next agent back into it.

#### Outcome:

The documentation now matches the work, which it had stopped doing in the one way that matters for a handoff. `README.md`'s status list claimed the desktop core "cannot place a PLL" because "`GW5AST-138C` has no clock model in the open database" with "`pad_pll`/`hclk_pips` empty"; the database regenerated from the local Gowin install carries `hclk_pips` 171, `io2hclk` 6, `hclk_div2` 6 and `HAS_5A_HCLK`, the PLLs place, and the design places, routes, packs and loads — so that item is corrected and split into the part that works and the part that does not, the latter being the missing `FCLK` route rather than a missing clock model. Its `.fs` → `.bin` item was unticked and is now ticked, since `tools/fs-to-bin.py` reproduces Gowin's own `.bin` from Gowin's own `.fs` byte for byte and the result loaded through `tangload` on the board. The README also claimed `oss-cad-suite` carries a usable `GW5AST-138C` database, which contradicts `TOOLCHAIN.md` and is false, so the reproduce section now says the database is built locally and points at the recorded hash. Its "no project core has been built this way yet" and "binary format gap" entries in the not-verified list are retired and replaced with what is genuinely unproven — the display, the OLED and audio paths, and timing at pixel rates — and its verified list gained the desktop core's two loads and the exercised `.bin` path. Its core-location line now says `fpga/desktop` lives in the TinyTang tree and that this repository's `fpga/` holds `clock-smoke`, its layout gained the scripts and tools it was missing, and its `pnr-desktop.sh` line no longer says the script stops at the PLL. `FINDINGS.md` changed in five places: section 4's heading called the binary gap the main obstacle and now records it closed, with the validation and the one real encoding difference, the vendor's 96-bit prologue that apicula omits and that clock-smoke's successful run shows is harmless; section 6's list of what is unproven is replaced, since the clock tree and the TMDS path are no longer untested and the display's cause is located; section 7's next steps are replaced with the two that remain; section 8's provenance note said the published database was in use and that using it "needs nothing", and now records that the database in use is generated from the vendor install at `/home/vash/tools/gowin-1.9.11.03`, why the published one cannot drive this part, and the hash a successor can check against; and section 9's place-and-route paragraph, which recorded the wall as current, now records that it is gone and that the display fails for one located reason. Four links written during this cycle pointed outside the repository and were corrected before commit. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 15 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

`scripts/pnr-desktop.sh` is still unrepaired and is the remaining handoff hazard, because it calls bare `nextpnr-himbaechel` and so takes whatever is first on PATH — the suite's, which carries the published database and would reproduce the wall the README no longer describes — while the binary that works is the fork's build and currently lives in a scratch directory; pin it and fail clearly when it cannot be found. After that, scope the missing clock route in nextpnr, which is the one defect keeping the display dark, from nextpnr's own routing state rather than by inference. Neither needs a hardware cycle, and the desktop core should not be rebuilt until the route works.

#### Files Modified:

- README.md
- FINDINGS.md

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 16 COMMIT Unreleased 2026-10-09T05:23:46-07:00

#### Coming From:

Unreleased dc36999

#### Purpose:

Repair `scripts/pnr-desktop.sh` so it builds against the fork's nextpnr rather than oss-cad-suite's, and settle where that binary lives so the build is reproducible by someone who is not us.

#### Outcome:

The binary this project builds its cores with was gone, and recovering it turned out to be most of the cycle. `nextpnr`'s fork build had been left in a scratch directory under `/tmp`, which was empty; only the fork's source at `/run/media/vash/GIT/nextpnr-mathieufro`, clean at `7ed099ec` on `epic/gw5ast138c`, and the database regenerated from the local Gowin install survived, both on real disks. The rebuild now lives at `/home/vash/tools/nextpnr-mathieufro/nextpnr-himbaechel`, deliberately outside `/tmp`, and it is verified equivalent rather than assumed: run over the surviving prepared netlist it reproduces the lost run exactly, `exit=0` with 3 `hclk5` route failures out of 947, and the architecture it generated is byte-for-byte the expected one at `3aea299a264462a47a022975e06ff2635f53c7ba5fd4f6763605944104321fcf`, 93,519,317 bytes. One script defect and two build traps cost real time. The defect is in `scripts/pnr-desktop.sh`: the suite's own `environment` script **unsets** `PYTHONHOME`, so the script sourced it, never set it again, and nextpnr's embedded interpreter resolved its prefix to the `/yosyshq` the bundle was built with and aborted with `failed to get the Python codec of the filesystem encoding`; the script now sets `PYTHONHOME` after sourcing that file, takes the fork's binary by default, honours `NEXTPNR_HIMBAECHEL`, refuses oss-cad-suite's copy by path with the reason spelled out rather than failing later with a misleading error, and fails clearly when the binary is absent. The traps are that the architecture is generated by the `make` step and not by `cmake`, so `PYTHONPATH` must be exported for the whole build rather than passed on the configure line, and that a transposed `-DHIMBAEHCEL_*` is ignored by CMake with a warning that is easy to read past, so the build succeeds having generated the architecture from the suite's published database instead of the fork's and the resulting binary then reports the old `no BELs remaining to implement cell type 'PLL'` at place time, which reads as the device's fault and is not. TOOLCHAIN.md was misread rather than wrong: its three flags were already spelled `HIMBAECHEL` correctly and its snippet already exported `PYTHONPATH`, so this cycle changed none of them and instead recorded the two traps beside them and added what it lacked, which is where the binary is expected to live and how to tell a correct build from a wrong one by the configure line and the architecture hash. `scripts/pnr-desktop.sh`'s obsolete "known wall" text, which described the published database as if it were unavoidable, is replaced by a diagnostic that names a wrong binary as the cause. All of this is verified end to end: the script ran the whole flow with `exit=0`, `957 warnings, 0 errors`, and the same 3-of-947 signature, so the repository can rebuild and re-place its own core from its own scripts again. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 16 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Scope the missing clock route in nextpnr, which is still the one defect keeping the desktop core's display dark: whether the PLL output reaches the serialisers' lane at all through the inter-HCLK wires, or whether the failure is in the last hop that `create_hclk_switch_matrix` does create, settled from nextpnr's own routing state rather than by further inference from the tables. The recovered binary at `/home/vash/tools/nextpnr-mathieufro/nextpnr-himbaechel` is the instrument for that, and the `3`-of-`947` signature it reproduces is the baseline any change should be measured against. The desktop core still needs no change for this and should not be rebuilt until the route works. Nothing in this cycle touched the board.

#### Files Modified:

- scripts/pnr-desktop.sh
- TOOLCHAIN.md

#### Status:

- Build: PASS
- Deployment: N/A
- User Test: N/A

---

## 17 COMMIT Unreleased 2026-10-09T05:44:03-07:00

#### Coming From:

Unreleased 9376ea6

#### Purpose:

Scope the missing clock route from nextpnr's own routing state rather than by further inference from the clock tables, and find out where the display clock is lost.

#### Outcome:

The route does not fail, which is not what the previous three entries assumed; it succeeds and is then not representable in the bitstream. nextpnr exposes its state after routing through a post-route Python hook, and himbaechel's binding is not the one its docs describe -- `ctx.nets` is an `IdNetMap` with no `keys()` -- but a net resolves to `driver`, `users` and `wires` and a `PortRef` to `cell` and `port`, so `hclk5` can be read directly. It has four users, `div5.HCLKIN` at `X181Y81/CLKDIV_3` and all three serialisers' `FCLK` at `X181Y102/IOLOGICAO`, `X181Y100/IOLOGICAO` and `X181Y57/IOLOGICAO`, driven from `pll_hdmi.PLL_inst.CLKOUT0` at `X1Y81/PLL`, and its 44 wires include `X181Y102/FCLKA`, `X181Y100/FCLKA` and `X181Y57/FCLKA`. All three serialisers are reached. What fails is the three dedicated-routing warnings for this net, after which nextpnr falls back and carries it through general fabric -- and where it goes is the finding: among the 44 wires are `X0Y0/HCLK31` and `X0Y0/HCLK11` alongside `SPINE16`, `SPINE25`, `GT00` and `GB10`. `X0Y0` is not one of the 171 tiles in `hclk_pips`, so it has no HCLK switch matrix and no HCLK pip, yet the HCLK wire names exist there because `create_global_nodes` walks every node and calls `create_reuse_wire` at each of its positions. Read against the unpack of section 8, where this bitstream has no `FCLK` at any of the three serialisers and the vendor's has one at all three, the sequence is that the packer resolves the serialiser's clock source from the HCLK structures and does not recognise a route carried by general fabric through an HCLK wire name at a non-HCLK tile, so it emits no `FCLK`. What is established from nextpnr's own state is that the net is routed to all four users and that all three `FCLKA` wires are in it; what is established from the unpack is the absent `FCLK` and the vendor's present one; what is a hypothesis, and is labelled as one in the evidence, is that the packer drops a `FCLK` driven over general fabric or over an HCLK wire outside `hclk_pips`. Two related readings are recorded beside it: `clk27` has the same shape, one user and its single sink among the warnings, so it is routed and presumably unpacked the same way; and `clk`, the 21.49 MHz NES clock, reports 2138 users and 2138 wires, one wire per sink, so it is routed as a star over general fabric rather than through a clock spine, which is why the rest of the core works while the 371.25 MHz clock does not. The recovered binary from entry 16 is the instrument, and it reproduced the baseline exactly -- 3 `hclk5` failures of 947 -- so the reading is of the same run the earlier entries describe. `evidence/desktop-clock-routing.txt` now carries the resolved driver, users and wire list, the `X0Y0` observation, and the established-versus-hypothesis split. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 17 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Test the hypothesis directly before writing any fix against it, because the fix differs depending on which half of the disjunction is true: pack the routed JSON from this run with `gowin_pack` and unpack the result, which is minutes and needs no board, so that the `FCLK` mux is either present -- meaning the loss is elsewhere in the pack and the read above is wrong -- or absent -- meaning the packer drops a general-fabric `FCLK` and the fix belongs in `get_out_iologic_attrs` or in how nextpnr is permitted to fall back. If it is the packer, the narrow fix is to make the FCLK source resolvable for a general-fabric route, or to make nextpnr refuse the fallback for a net whose sink is an IOLOGIC `FCLK` rather than routing it into a state the packer cannot encode; if it is the router, the fix is the `X0Y0` reuse-wire availability, which allows an HCLK wire name to be routed at a tile with no HCLK resource. The desktop core still needs no change and should not be rebuilt until one of those is chosen. Nothing in this cycle touched the board.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 18 COMMIT Unreleased 2026-10-09T06:18:16-07:00

#### Coming From:

Unreleased 5ea7c57

#### Purpose:

Run the test entry 17 named -- pack the routed netlist and unpack the result -- and correct the record if it disagrees.

#### Outcome:

It disagrees, and this entry supersedes entry 14 on the point it rests on. Packing the routed netlist from the same run with `gowin_pack` and unpacking the result shows **FCLK present at all three TMDS serialisers**, `R58C182`, `R101C182` and `R103C182`, each `.FCLK(...HCLK0)` beside its `.PCLK(...CLK0)` -- the same source wire the vendor's own unpack shows. So the packer does not drop it, entry 17's hypothesis that it discards an FCLK driven over general fabric is refuted, and entry 14's finding that this build's bitstream has no `FCLK` at any of the three serialisers was wrong. What makes the reading decisive rather than a third reading of the same kind is that the pack reproduces the loaded bitstream exactly: the freshly packed `.fs` is `ec6baf2a894a8b6c3f991874d969b27ff5bab391a26d8440d85efe39dc80b6f1` and its `.bin` is `9b70a448dfc3f83c1c9d7afd02f0cab6c9fbf18824f12cb905d9badf0aa0f6e5`, both byte-identical to the hashes recorded for the files that were staged and loaded on the board, so the bytes that were on the board are the bytes that were unpacked. Why the earlier unpack read differently is not recoverable, because `unpack-ours.v` lived in `/tmp` and is gone, and this entry does not pretend to explain it; what it records is that the surviving inputs were re-derived twice over and agree, and that the earlier reading is the one to distrust. The correction reaches three files: `README.md`'s status item and its not-verified list, `FINDINGS.md` sections 6 and 9, and the evidence file, whose section 11 now carries the correction and marks sections 8 to 10 as superseded. The second result is the more useful one. The bitstream is **byte-reproducible from this repository's own tools**: the fork's nextpnr at `7ed099ec`, the fork's `gowin_pack`, and the database regenerated from the local Gowin install reproduce the project's own core exactly, from its own netlist, hours after the binary that first built it was lost. That is now recorded in the README's verified list, and it changes what a next cycle can do, because a structured comparison against the vendor's build no longer depends on a build that cannot be repeated. What remains is that the serialisers are clocked, the pad and serialiser configuration matches the vendor's, the PLL frequencies are right, and the display still does not come up, so the difference from the vendor's build is somewhere other than the serialisers' clock port and is open again. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 18 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history -- entry 14 is left as written and named here as superseded, which is what the syntax asks for. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Find what else differs from the vendor's build, now that the serialisers' clock port does not, and use the reproducibility to do it: the same structured per-site comparison that cleared the pad configuration and the serialiser attributes is available again, and the places it has not been applied are the HCLK block mux state and the CLKDIV, which is where the lane a serialiser is clocked from gets selected rather than merely named -- `FCLK` naming `HCLK0` in both builds says nothing about which lane's HCLK sits behind it or how that lane is driven. Compare those cells and their configuration between the two bitstreams, tile by tile, and treat any difference as the next lead; if there is none, then the fault is not in the bitstream's configuration at all and the next cycle should say so and move to the board side. The desktop core still needs no change, and the three candidates refuted in entries 14 and 17 -- a missing `FCLK`, an unjoined HCLK node, and a dropped general-fabric `FCLK` -- should not be re-walked.

#### Files Modified:

- README.md
- FINDINGS.md

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 19 COMMIT Unreleased 2026-10-09T06:33:04-07:00

#### Coming From:

Unreleased a8ec490

#### Purpose:

Compare the HCLK block mux state between this build's bitstream and the vendor's, which entry 18 named as the next place to look once the serialisers' clock port turned out to match.

#### Outcome:

It found the first real difference in the search, and it is in the right place. The comparison wrapped apicula's own `parse_hclk_block` and ran the ordinary unpack over both bitstreams, so both readings come from the decoder rather than from a reimplementation, and exactly one block decodes to anything in either: `(81,181)`, the HCLK block for lane 3, which serves two of this design's three TMDS serialisers. Ours decodes `HCLK3` with `HCLK_MUX_BETA31="L2HCLK31"` and `HCLK_MUX_BETA33="L2HCLK33"` beside `CLKDIV_3: DIV_MODE="5"`; the vendor's decodes `HCLK3` with `HCLK_MUX_GAMMA30="HCLK_UNK581"` and `HCLK_MUX_ALPHA30="HCLK_BUF_BO30"` beside `CLKDIV_0: DIV_MODE="5"`. `L2HCLK` is the logic-to-HCLK entry, a block whose clock arrives from fabric, and ours selects it where the vendor selects `HCLK_UNK581`, which is the band the inter-HCLK wires live in -- the block-to-block traffic of the dedicated HCLK network, the wires `gw5_make_hclk_pips`' `_IHCLK` branch names out of that band. So the vendor's lane 3 is driven over the dedicated network and ours is driven from general fabric, and the CLKDIV slot differs as well, `CLKDIV_3` against `CLKDIV_0`. This joins up with what was already measured and explains the software path end to end: nextpnr reports 3 dedicated-routing failures for `hclk5`, falls back to general fabric, and `gowin_pack` faithfully encodes the resulting fabric entry, so the bitstream is not lying about the route -- the route is one that cannot work at 371.25 MHz. The serialisers' own `FCLK` and `PCLK` sit downstream of the lane and are untouched, which is why they matched the vendor's and why the last three cycles kept arriving back at them. The block beside the PLL, `(81,0)` for lane 2, decodes to `{}` in both bitstreams, so that is not a difference and is recorded here so the search does not go there. One caveat is stated rather than buried: the vendor bitstream compared is `TinyTang/build/desktop/source/impl/pnr/desktop.fs`, whose `.bin` is `c8406c7f...` and is not the file that runs on the card, `desktop.bin` at `4fcc62e6...`; it is a Gowin build of the same source with the same pin constraints, which is what makes a per-site configuration comparison valid, but its own display has not been confirmed working and a comparison against the card's image would be stronger. What is established is the difference and its direction; that a fabric clock is what makes 371.25 MHz unusable here is inferred from the physics and from the vendor's choice, not measured, and `evidence/desktop-clock-routing.txt` section 12 keeps those apart. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 19 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Strengthen the reference before writing any fix, because the whole reading rests on a vendor build whose own display is unconfirmed: the card's `desktop.bin` at `4fcc62e6...` is the file that actually drives a working display, it is only on the SD card, and decoding its HCLK block state and putting it beside the two readings here would either make the lane-3 difference conclusive or replace it. Then, if it holds, the fix is that nextpnr must carry the PLL's clock to lane 3 over the inter-HCLK network rather than falling back to fabric -- the three warnings are the moment it gives up -- which is a change in how the HCLK network is modelled or routed rather than anything in the core, the packer or the database. The desktop core still needs no change, and the refuted candidates -- a missing `FCLK`, an unjoined HCLK node, and a dropped general-fabric `FCLK` -- should not be re-walked.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 20 COMMIT Unreleased 2026-10-09T06:42:35-07:00

#### Coming From:

Unreleased 3a314d1

#### Purpose:

Decode the bitstream that actually drives a working display and settle whether entry 19's lane-3 difference holds against it, since that entry's whole reading rested on a vendor build of unconfirmed provenance.

#### Outcome:

The difference holds, and the caveat that limited it is retired. The card was not mounted, but the bitstream it carries is in the tree: three files under `TinyTang/build/oled-terminal/` hash to `4fcc62e6570805b4ea02fb7356c3344e7df90ad980bfe78c66475f1245439873`, which is the `desktop.bin` on the SD card, and one of them sits in a full Gowin build tree with its `.fs` beside it, `sweep-blockfix/reconstruct.qb3T82/impl/pnr/desktop.{bin,fs}`, with `sweep-blockfix/place2/desktop.bin` and `qualify/desktop-blockfix.bin` the other two. Decoded with the same wrapped `parse_hclk_block`, its block at `(81,181)` is `CLKDIV_0: DIV_MODE="5"` and `HCLK3` with `HCLK_MUX_GAMMA30="HCLK_UNK581"` and `HCLK_MUX_ALPHA30="HCLK_BUF_BO30"` -- IDENTICAL to the tree's other Gowin build, which entry 19 compared and whose own display was unconfirmed, and DIFFERENT from ours, which selects `L2HCLK` on both BETA muxes with `CLKDIV_3`. Two independent Gowin builds agreeing with each other is what settles it: the difference is not a build-to-build artifact, and it is not an artifact of having compared against the wrong bitstream, because the reading of `source/impl/pnr/desktop.fs` at `c8406c7f...` and the reading of the card's file at `4fcc62e6...` are the same. Every other block site decodes to `{}` in all three bitstreams, including `(81,0)`, lane 2's block beside the PLL, so that is confirmed as not a difference. What is established is the difference and its direction: the working bitstreams drive lane 3's clock over the dedicated HCLK network by selecting the inter-HCLK wire `HCLK_UNK581`, ours selects the logic-to-HCLK entry `L2HCLK`, which is fabric, the CLKDIV slot differs likewise, and nextpnr's 3 dedicated-routing warnings for `hclk5` are the moment it gave up and fell back -- with `gowin_pack` then encoding that fallback faithfully, so the bitstream is not lying about the route. What is still inferred and not measured is that a fabric clock is what makes 371.25 MHz unusable here; the physics and two vendor builds' choice both point that way, but nothing has put a probe on the pin, and `evidence/desktop-clock-routing.txt` section 13 keeps the two apart exactly as section 12 did. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 20 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Attack the fallback rather than the core, because the defect is now located in the flow and not in the design: nextpnr must carry the PLL's clock to lane 3 over the inter-HCLK network instead of giving up at the three warnings and routing it through fabric, and the question to settle first is why the dedicated path is not found when the arcs for it exist in the chipdb and `create_hclk_switch_matrix` creates the pip -- whether the inter-HCLK arcs between the blocks are missing from the generated architecture, or present and unusable because the router cannot reach the block that would source them. `--test` reports the architecture database as integral, so it is not malformed data; the generator and the router are the two places left. If that turns out to need upstream work rather than a patch here, say so in the next entry rather than widening this one. The desktop core still needs no change, the three earlier candidates -- a missing `FCLK`, an unjoined HCLK node, and a dropped general-fabric `FCLK` -- should not be re-walked, and a fabric clock at 371.25 MHz should not be written up as measured until something measures it.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 21 COMMIT Unreleased 2026-10-09T06:48:18-07:00

#### Coming From:

Unreleased 8d11ffb

#### Purpose:

Rebuild clock-smoke and decode its HCLK block, to settle whether the lane-3 entry that entries 19 and 20 pointed at is really the cause and to close the question of whether the PLL's encoding is sound.

#### Outcome:

It closes the PLL question in the strongest form yet, and it retracts the lane-3 direction. clock-smoke was rebuilt with the recovered toolchain, and its bitstream is byte-identical to the one whose readings are recorded -- `78227dd66d75521230be62e1efbc1d2ba84119ebad993ac6aa4c8701820f23ea`, 34,668,145 bytes, both matching -- so the decode is of the design that measured 26.9982 MHz on `clk27` and 74.2452 MHz on `hclk` on real silicon, 2/2 with power cycles and the PLL lock bits reading 11 throughout. Decoded at `(81,181)`, the same site, its block reads `CLKDIV_3: DIV_MODE="5"` and `HCLK3: HCLK_MUX_BETA33="L2HCLK33"` -- which is OURS, not the vendor's, and the same `CLKDIV_3` and `L2HCLK` fabric entry the desktop core carries. Two things follow and the second is stronger. The lane-3 difference is a property of the open flow rather than of this core, because a design built the same way and known to work on this board has the same entry, so it is a real difference from Gowin's output and it is not why the display is dark. And `hclk` is the `CLKDIV_3` OUTPUT: for it to read 74.2452 MHz the divider's input, 371.25 MHz, had to arrive through that same fabric entry and be divided correctly, which is a measured datum that a 371.25 MHz clock on the fabric entry is usable on this silicon at least as far as a CLKDIV. The inference entries 19 and 20 carried -- that a fabric clock is what makes 371.25 MHz unusable -- does not survive that and is retracted here rather than left standing. On the PLL itself this is the best evidence the project has: the fuse encoding is exercised end to end through a real design, at two frequencies, on the board, with both PLLs locking, and none of tonight's findings places any part of it in doubt -- the differences found are all in the clock network and in routing, not in the PLL. What clock-smoke cannot show is whether a clock on that entry can drive a serialiser's `FCLK`, because it has no OSER10, and that is now the remaining gap between the two designs: the three open-flow and Gowin bitstreams decoded at `(81,181)` are recorded in the evidence, and everything else compared with a working one has matched. Two smaller findings from running the build script: it defaults `NPNR` to `/tmp/tb/npnr-build`, the path lost to `/tmp` being cleared, and its default output directory is `/tmp/tb/clock-smoke`, which is why the previous clock-smoke bitstream had to be rebuilt rather than read; both are instances of the hazard entry 16 fixed in `pnr-desktop.sh` and neither was changed in this cycle. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 21 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Compare the OSER10 cells between our bitstream and a working one -- their clock selection and gearbox configuration -- because that is now the only place the two designs differ in kind: clock-smoke drives a CLKDIV from the fabric entry and is measured working, while the desktop core drives three OSER10s from the same entry and is not, and clock-smoke has no serialiser to test that last hop with. The comparison is the same shape as the ones that have already been made and it has not been run; `FCLK` naming `HCLK0` in both builds is established, but what the serialiser does with it internally is not. Repair `scripts/build-clock-smoke.sh` in the same pass, since its `/tmp` defaults reintroduce exactly the hazard that lost the last bitstream, and record the rebuilt bitstream's hash beside the readings it belongs to. The desktop core still needs no change, and the retracted and refuted candidates should not be re-walked.

#### Files Modified:

None.

#### Status:

- Build: PASS
- Deployment: N/A
- User Test: N/A

---

## 22 COMMIT Unreleased 2026-10-09T06:58:44-07:00

#### Coming From:

Unreleased ff0d794

#### Purpose:

Compare the OSER10 cells' internal configuration between this build's bitstream and one that drives a working display, which entry 21 named as the last place the two differ in kind.

#### Outcome:

The cause is found, and it supersedes entry 21 as well as the three candidates before it. The comparison wrapped the unpacker's `parse_attrvals` and logged every IOLOGIC call, and both bitstreams decode 320 IOLOGIC attribute sets. In the working bitstream exactly three of them -- the three OSER10s -- carry `CLKOMUX 61`, `FCLKSEL0 79`, `FCLKSEL1 81`, `FCLKSEL2 114`, `FCLKSEL3 86`, `HWL 107`, `LSRIMUX_0 1`, `LSROMUX_0 1`, `OUTMODE 16` and `WRFCLKSEL 102`; in ours the same three carry only `CLKOMUX 61`, `OUTMODE 16` and `WRFCLKSEL 102`. Our serialisers are missing `FCLKSEL0` through `FCLKSEL3`, the fast-clock lane selection, and `HWL`, `LSRIMUX_0` and `LSROMUX_0` with them. The mechanism was read in the packer rather than guessed: `get_out_iologic_attrs` adds `fclk_select_attrs(bel, 'FCLKSEL1', 'FCLKSEL2')`, and that function begins `lane = self._fclk_lane.get(bel.fclk); if lane is None: return []`. `_fclk_lane` maps `SPINE10`..`SPINE13` to lanes 0..3, so when the FCLK is not carried on a spine -- which is what the router's fallback to general fabric leaves it -- `bel.fclk` is `None`, nothing is selected, and no lane selection reaches the bitstream. The serialiser's clock input is left unselected, so it has no bit clock. The whole chain is then read rather than assumed: nextpnr cannot route `hclk5` on dedicated routing to any of the three serialisers and falls back to fabric, which entries 2 and 10 recorded as 3 of the 947 warnings; `FCLK` is therefore not on a spine and `bel.fclk` is `None` at pack time; `fclk_select_attrs` returns `[]`; the clock mux is unselected; and no TMDS leaves the part, which is the dark display and the sleeping monitor. The vendor's build routes over the dedicated network, so its `bel.fclk` is set and all four `FCLKSEL`s are written, which is why it works. Two consequences for the record. Entry 21 retracted the lane-3 entry as a cause on the reasoning that clock-smoke carries the same fabric entry and is measured working, and that reasoning is wrong and is superseded here: clock-smoke takes its clock at a CLKDIV, which needs no IOLOGIC lane selection, so it never exercised the thing that turns out to be missing, and the lane entry is implicated after all -- not because fabric is too slow, which entry 21 was right to doubt, but because the packer cannot express a fabric-routed FCLK at all. What is established is that ours lacks `FCLKSEL0` through `FCLKSEL3` where the working bitstream has them and that `fclk_select_attrs` writes nothing when `bel.fclk` is `None`; what is inferred from those two, though tightly, is that an unselected clock mux is why the serialiser is silent, and the link that would settle it -- `bel.fclk` being `None` in this run -- is checkable with the post-route hook that produced entry 17's dump and has not been checked. The fix is not in the core, the design, the packer's tables or the database: it is that nextpnr must route the FCLK on the dedicated HCLK network, which is what the recovered binary and the regenerated database exist to test. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 22 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Check the one inferred link before writing any fix: run the post-route hook from entry 17 over the same routed design and print `ctx.cells[...].ports['FCLK'].net.name` for the three OSER10s and the bel's fclk attribute, to confirm that `bel.fclk` is `None` when the net is fabric-routed -- which would make the chain airtight rather than tightly inferred -- and to record which IOLOGIC bel and lane it would have had. Then the fix belongs in nextpnr: make the FCLK route on the dedicated HCLK network, or refuse to fall back for a net whose sink is an IOLOGIC FCLK rather than routing it into a state the packer cannot express, so that the failure is loud instead of silent. A packer-side alternative, teaching `fclk_select_attrs` to express a fabric source, is possible in principle but pointless at 371.25 MHz. The desktop core still needs no change, and the two earlier findings that this supersedes -- the FCLK connection being absent (14) and the lane entry not being the cause (21) -- should not be re-walked in their original form.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 23 COMMIT Unreleased 2026-10-09T07:17:21-07:00

#### Coming From:

Unreleased 561cfe2

#### Purpose:

Run the two checks entry 22 named -- whether `bel.fclk` really is `None`, and whether the packer can encode the lane our serialisers are on -- and settle the chain before writing any fix.

#### Outcome:

Both were run and between them the cause is settled, though not in the shape entry 22 gave it. The first check refutes that entry's inferred link: nextpnr's routed JSON carries `IOLOGIC_FCLK: 'HCLK_OUT1'` on all three OSER10s, so the attribute is set and names a lane; `gowin_pack.set_iologic_bel_fclk` maps `HCLK_OUT0..3` to `SPINE10..SPINE13`, `HCLK_OUT1` becomes `SPINE11`, `_fclk_lane` gives lane 1, and `fclk_select_attrs` does run -- which is why `WRFCLKSEL`, one of the three attributes it writes, is present in our decode while the lane pair is not. The mechanism was right and the specific cause was wrong. The second check is positive and decisive: the three `IOLOGIC_FCLK` attributes were rewritten to `HCLK_OUT2` in the routed JSON and the design repacked without re-routing, and the `FCLKSEL1`/`FCLKSEL2` pair appeared, at 81 = `HCLK2` and 114 = `HCLK2_`, where with lane 1 they do not appear at all and nothing warns. The bitstream hash changed between the two packs, so the attribute is genuinely read. Put beside the working bitstream's serialisers, which carry `FCLKSEL0` 79 = `HCLK0`, `FCLKSEL1` 81 = `HCLK2`, `FCLKSEL2` 114 = `HCLK2_` and `FCLKSEL3` 86 = `HCLK0_`, the conclusion is that the IOLOGIC's fast-clock mux encodes lanes 0 and 2 and has no representation for lanes 1 or 3. Our run lands the FCLK on lane 1, the packer writes values with no fuse rows, and the attributes are dropped in silence, leaving the clock mux unselected and the serialiser without a bit clock. What is established is the whole chain, each link measured rather than inferred: the router cannot use the dedicated network and falls back; the fallback sources the FCLK from lane 1; the mux encodes lanes 0 and 2 only; the packer drops the lane-1 pair silently; and the unselected mux is what leaves the display dark. What is NOT yet known, and it decides which fix is right, is whether lanes 1 and 3 are impossible on this silicon or merely unpopulated in the tables -- the packer's comment asserts this die has no `FCLKSEL0`/`FCLKSEL3` row, which the working bitstream disproves by carrying all four, so that comment was generalised from one measured cell just as this cycle's predecessor was. One more difference from the same comparison is recorded rather than explained: `LSRIMUX_0` and `LSROMUX_0` are present in the working bitstream's serialisers and absent from ours, so entry 11's fix removed one fuse and did not restore the pair. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 23 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Settle what the fix must do before writing it, because the two possibilities need opposite changes and the available evidence can decide between them: scan the vendor bitstreams already in the tree -- there are three dozen `desktop*.bin` under `TinyTang/build/` matched by hash, plus their `.fs` siblings -- for any IOLOGIC whose `FCLKSEL` selects lane 1 or lane 3, which would show the mux can encode them and make the fix a matter of populating tables rather than constraining placement. If none exists, constrain the flow instead: nextpnr must not source an IOLOGIC FCLK from lane 1 or 3, and the packer must raise rather than silently dropping a value it cannot encode, so that a bitstream with an unclocked serialiser cannot be built at all. The packer guard is worth writing either way, since a silent miscompile is what let this through six cycles of investigation. The desktop core needs no change, and the refuted links -- fclk `None` (22) and the retraction of the lane entry (21) -- should not be re-walked.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 24 COMMIT Unreleased 2026-10-09T07:32:38-07:00

#### Coming From:

Unreleased fccbfb1

#### Purpose:

Calibrate which `HCLK_OUT` values the IOLOGIC clock selection can actually encode, land the packer guard that makes the silent drop impossible, and capture the fork edit durably.

#### Outcome:

The calibration ran and changed what the fix has to be, and the guard is landed and verified. Four packs of the same routed netlist, each with the three serialisers' `IOLOGIC_FCLK` forced to one value, give: `HCLK_OUT0` and `HCLK_OUT2` both produce `FCLKSEL1` 81 = `HCLK2` and `FCLKSEL2` 114 = `HCLK2_` and are byte-identical to each other, sha `e77ff5b8...`; `HCLK_OUT1` and `HCLK_OUT3` produce neither, sha `ec6baf2a894a8b6c3f991874d969b27ff5bab391a26d8440d85efe39dc80b6f1`, which is the hash of the bitstream that was loaded on the board. The control therefore validates the method exactly: forcing the value the flow actually chose reproduces the as-built bitstream byte for byte, so the calibration measures the real thing rather than a model of it. Even values encode, odd values do not, and the mapping is many-to-one because two different even values give the same output -- which is why the rule is a table and not the block-minus-one that entry 23's next step guessed at, and why guessing it would have been wrong. The second result is that even the encoding value does not reproduce the vendor's set: the working serialisers carry ten attributes including `FCLKSEL0` 79, `FCLKSEL3` 86, `HWL` 107, `LSRIMUX_0` 1 and `LSROMUX_0` 1, and the good lane still yields only `FCLKSEL1`, `FCLKSEL2` and `WRFCLKSEL`. So the packer is incomplete for this device across several IOLOGIC attributes, not merely on the lane, and entry 23's note that the vendor's bitstream disproves the "no `FCLKSEL0`/`FCLKSEL3` row" comment is joined by a second instance of the same thing. The guard was then written in the fork's `get_iologic_attr_val`, and its first form was wrong: refusing every pair `add_attr_val` cannot find also refused `LSROMUX_0`, which the working vendor bitstream carries and these tables do not, and that stopped the one lane that packs from packing. That refusal is itself the second instance -- the tables are incomplete in both directions -- and it scoped the guard to the `FCLKSEL` attributes, where dropping a value leaves a cell with no clock and nothing says so. Verified both ways: the netlist as routed now raises `IOLOGIC FCLKSEL2='HCLK1_' is not encodable on GW5AST-138C`, naming the pair and the consequence, and the `HCLK_OUT2` variant still packs to 35,752,331 bytes. The fork edit is captured as `patches/0002-iologic-refuse-unencodable-clock-selection.patch`, 25 insertions and one deletion, because a fork working tree is as losable as `/tmp` was and this project already carries its design edits as patches. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 24 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Complete the packer's IOLOGIC attribute coverage for this device, which the guard has now shown to be the real defect and whose shape is known: `LSROMUX_0`, `LSRIMUX_0`, `HWL`, `FCLKSEL0` and `FCLKSEL3` are all carried by a working vendor bitstream and absent from these tables, so the work is to find their fuse rows and populate them, the way the PLL pump constants were measured from vendor bitstreams rather than derived. The vendor builds already in the tree are the reference and the guard makes the work safe, because anything still missing will refuse instead of vanishing. Which of those five actually matter for the display is not known and should be settled by repacking and comparing, not by assuming that matching the vendor's attribute list is the same as matching its behaviour. The lane question is subordinate to this: once the tables are complete, an odd `HCLK_OUT` will either encode or refuse loudly, and either answer is better than the silent drop that cost six cycles. The desktop core still needs no change, and nothing in this cycle touched the board.

#### Files Modified:

- patches/0002-iologic-refuse-unencodable-clock-selection.patch

#### Status:

- Build: PASS
- Deployment: N/A
- User Test: N/A

---

## 25 COMMIT Unreleased 2026-10-09T07:57:44-07:00

#### Coming From:

Unreleased 97c3aa7

#### Purpose:

Check whether the IOLOGIC rows entry 24 said were missing really are, and fix what the answer turns out to be.

#### Outcome:

The rows are not missing, and the defect is a name-versus-id confusion in the packer. Probing the device's own table shows every attribute entry 24 proposed to populate already present, with fuse rows: `LSROMUX_0` id 21 on value 1, `LSRIMUX_0` id 20 on value 1, `HWL` id 117 on value 107, `FCLKSEL0` id 79 on 79, 80, 82 and 83, `FCLKSEL1` id 85 on 1, 79, 80 and 81, `FCLKSEL2` id 86 on 2, 82, 86 and 114, and `FCLKSEL3` id 129 on 79 and 86. So the plan entry 24 wrote was wrong, and the lesson is the one this project keeps relearning: check which structure holds a datum before concluding it is absent. What is actually wrong is that the packer passes `AttrVal('LSROMUX_0', '1')`, and `get_iologic_attr_val` resolves any string through `iologic_attrvals`, where `'1'` is the code 2 while this device's table keys that attribute on the value 1 -- so the pair looked up had no row and the fuse vanished in `add_attr_val`'s silent `if attrval:`. Passing the int skips the name table. That is the branch our OSER10s take, since their `OUTMODE` is not `ODDRX1`, which is exactly why a working vendor bitstream carries `LSROMUX_0 1` on its serialisers and this packer wrote nothing. The packer's three `LSROMUX_0` sites were changed to pass value ids, and the 0002 patch regenerated to cover both this and entry 24's guard -- the guard is kept, because its refusal of the lane-1 case is a genuine one and the `LSROMUX_0` refusal it also produced was the caller bug now fixed. Verified by repacking the `HCLK_OUT2` variant, which the guard permits: our serialisers now decode as `CLKOMUX 61`, `FCLKSEL1 81`, `FCLKSEL2 114`, `LSROMUX_0 1`, `OUTMODE 16` and `WRFCLKSEL 102`, against the vendor's ten -- so four attributes remain: `FCLKSEL0`, `FCLKSEL3`, `HWL` and `LSRIMUX_0`. The last of those corrects entry 11, which removed `LSRIMUX_0` from output cells on the reasoning that the vendor does not spend that fuse; the working vendor bitstream carries `LSRIMUX_0 1` on its serialisers and on all 314 ordinary IOLOGICs as well, so that reasoning was wrong or was drawn from the tree's other vendor build, and entry 11's change should be revisited rather than trusted. What is established is the lookup defect, that the table rows exist, and that one attribute now reaches the bitstream. What is not established is whether the four still missing matter for the display, which repacking and comparing would settle rather than assuming. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 25 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Revisit entry 11's `LSRIMUX_0` removal, which this cycle's evidence contradicts, and find the other three the same way: `FCLKSEL0`, `FCLKSEL3` and `HWL` have fuse rows in the device's table, so if the packer is not writing them the reason is a caller that does not emit them at all rather than a value that cannot resolve, and that is a different and smaller question than the one entry 24 posed. Then settle whether any of the four matters by repacking and comparing behaviour rather than attribute lists, since matching the vendor's list is not the same as matching its behaviour. The lane remains the substantive question: `FCLKSEL1` carries `HCLK1` but `FCLKSEL2` does not carry `HCLK1_`, so an odd lane half-encodes, and that is why the guard refuses it; whether nextpnr should be constrained to the lanes the device can select is still open and is the last thing between here and a display. The desktop core needs no change, and nothing in this cycle touched the board.

#### Files Modified:

- patches/0002-iologic-encodable-fuses.patch

#### Status:

- Build: PASS
- Deployment: N/A
- User Test: N/A

---

## 26 COMMIT Unreleased 2026-10-09T08:02:10-07:00

#### Coming From:

Unreleased 6dd72a3

#### Purpose:

Explain the anomaly entry 25 left open -- why forcing `HCLK_OUT0` appeared to produce `FCLKSEL1` 81 rather than 79 -- and record the state such that a successor can make the last change without re-deriving any of this.

#### Outcome:

The anomaly is explained and it is benign, and the constraint it was blocking is now grounded on the real variable. An instrumented pack logged what the packer computes at both stages: `set_iologic_bel_fclk` turns `IOLOGIC_FCLK` into `bel.fclk` and `fclk_select_attrs` turns that into the attribute-value pairs. For `HCLK_OUT0` it produces `bel.fclk='SPINE10'` and the pairs `FCLKSEL1=HCLK0` and `FCLKSEL2=HCLK0_`; for `HCLK_OUT2`, `SPINE12` with `HCLK2` and `HCLK2_`; for `HCLK_OUT1`, `SPINE11` with `HCLK1` and `HCLK1_`. So the packer maps lane to value correctly at every step and the `81`/`114` a decode reports for the lane-0 case is the decoder aliasing `FCLKSEL1` values 79 and 81 onto the same fuses -- which is also why `HCLK_OUT0` and `HCLK_OUT2` pack byte-identically. Neither nextpnr's `HCLK_OUT<n>` handling nor the packer's `_fclk_lane` needs changing; the value is what cannot be encoded. The constraint is therefore precise and measured: an IOLOGIC's fast clock can only be selected from lanes 0 and 2, because `FCLKSEL2` carries `HCLK0_` and `HCLK2_` and has no row for `HCLK1_` or `HCLK3_`; our serialisers are served by lanes 1 and 3, and their pairs are dropped, leaving the clock mux unselected. The vendor's serialisers use lane 2, the PLL's own lane. The change left is to constrain the serving wire in apicula's `gw5_hclk_arcs` and `gw5_create_hclk_iol_pip`, which is where `io2hclk` is built, so an IOLOGIC's FCLK can only come from a lane-0 or lane-2 wire. `evidence/desktop-clock-routing.txt` section 18 is now written as a handoff and carries the state, the exact change, the offline verification steps with their acceptance criteria, the instrument locations under `/home/vash/tools/pnr-test`, the traps that cost time in this session, and the list of readings already refuted so none is re-walked. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 26 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Make the one change section 18 of `evidence/desktop-clock-routing.txt` specifies -- constrain the IOLOGIC FCLK's serving wire to lanes 0 and 2 in `gw5_hclk_arcs` and `gw5_create_hclk_iol_pip` -- then rebuild the chipdb and nextpnr, re-place and re-pack, and decode the three OSER10s' attributes, with the acceptance criterion that they carry the vendor's ten attributes including all four `FCLKSEL` values rather than the three they carry now; section 18 lists the commands, the expected database and architecture hashes, and the router baseline of 3 `hclk5` dedicated-routing failures out of 947 to measure against. Do not change nextpnr's `HCLK_OUT<n>` handling or the packer's `_fclk_lane`, and do not re-walk the readings section 18 lists as refuted. Revisit entry 11's removal of `LSRIMUX_0` in the same pass, since the working vendor bitstream carries it and that removal is now contradicted. Nothing here needs the board until the bitstream carries the selection, at which point the desktop core can finally be loaded and looked at.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 27 COMMIT Unreleased 2026-10-09T08:45:02-07:00

#### Coming From:

Unreleased a47855e

#### Purpose:

Make the one change section 18 of the evidence file specified -- constrain an IOLOGIC's fast clock to a lane this device can encode -- and record what it does to the routed and packed design.

#### Outcome:

The lane constraint is made, and it is not where the handoff said. Reading the generated database rather than the code settled the site: every IOLOGIC was offered all four HCLK lanes of its serving block by the `for i in range(2): for j in range(4)` loop in apicula's `gw5_make_hclk_pips`, measured as `HCLK30..HCLK33` at `(102,181)` and `(100,181)` and `HCLK10..HCLK13` at `(57,181)`, while the two functions section 18 named -- `gw5_hclk_arcs` and `gw5_create_hclk_iol_pip` -- return the serving *block* index and a yes/no gate respectively, so editing either would have changed nothing about the display; that misdirection is itself the finding, because the log had spent eight cycles on numbers read out of the wrong structure and this would have been the ninth. The loop now iterates a measured, device-scoped lane set, `(0, 2)` on the GW5AST-138C and all four wherever nobody has measured, and the invariant behind it is a table lookup: a lane is selectable exactly when the device's `IOLOGIC` table can spell it both plain and underscored, `FCLKSEL1 = HCLK<n>` and `FCLKSEL2 = HCLK<n>_`, which covers lanes 0 and 2 and neither odd lane, since `FCLKSEL1` has no `HCLK3` row and `FCLKSEL2` has no `HCLK1_` row. The lane turns out to be chosen by the router and not at placement, which is why the routable arcs are the lever: nextpnr's `postRoute()` reads the name of the wire driving each `FCLK` port and indexes `hclk_up_wire[block][out]` to report `IOLOGIC_FCLK = HCLK_OUT<out>`, so nothing in nextpnr's `HCLK_OUT<n>` handling and nothing in the packer's `_fclk_lane` was changed, and neither needs it. The change was verified against a control rather than a baseline: the pre-change binary and its architecture were kept, the same routed netlist was placed and routed twice, and the control reproduced the recorded baseline exactly -- 947 `Failed to route` lines, `clk` 943, `hclk5` 3, `clk27` 1 -- with its routed JSON differing from the archived one in exactly one key, `settings['cst.filename']`, which is a path, so any difference between the two runs is attributable to the architecture. The lane-fixed architecture produces the same 947 / 943 / 3 / 1 signature, which retires the "0 `hclk5` failures" criterion this project had implied, and moves the three `OSER10`s from `HCLK_OUT1` three times to `HCLK_OUT2`, `HCLK_OUT0` and `HCLK_OUT0`, while the HCLK block at `(81,181)` goes from driving lanes 1 and 3 to lanes 0 and 3 -- lane 0 for the serialisers, which is the lane the vendor's own build drives, and lane 3 for the `CLKDIV` that divides `hclk5` down to `hclk`. Packing then succeeds where the guard had been refusing: the `.fs` is `8ce8671df6723f5c5015428a50d94d31845c656fe24fecc7b68ff7abd5853484` at 35,752,331 bytes, converting through the repository's own `tools/fs-to-bin.py` to a `.bin` of `bb5d01cc90c22f5d03e9fefc948d1f0a074e491d55acdf3994c9574b95ff8c37` at 4,466,048 bytes, and the three serialisers decode with seven attributes -- `CLKOMUX 61`, `FCLKSEL1 81`, `FCLKSEL2 114`, `LSRIMUX_0 1`, `LSROMUX_0 1`, `OUTMODE 16`, `WRFCLKSEL 102` -- where the previous build carried three and no lane selection at all. `LSRIMUX_0` is the cycle's second change and it reverses entry 11: that removal rested on `TinyTang/build/desktop/source/impl/pnr/desktop.fs`, which entry 19 had already flagged as not the file that drives the working display, and re-measuring the working bitstream `e83e2d4afbd7...` shows `LSRIMUX_0 1` on its serialisers and on 314 ordinary IOLOGICs, so the revert restores them to the vendor's set and leaves the ordinary cells unchanged. Two claims are retracted with it: the packer's assertion that this die "has no `FCLKSEL0`/`FCLKSEL3` row", which the device's own table disproves, `FCLKSEL0` being id 79 on `HCLK0`, `HCLK1` and `HCLK3` and `FCLKSEL3` id 129 on `HCLK0` and `HCLK0_`, and which had been generalised from one measured `OSER4`; and the "0 `hclk5` failures" acceptance criterion. What is explicitly NOT established, and is written into the code and the evidence as open rather than acted on, is whether the four-attribute difference that remains at the serialisers is a difference in fuses at all: the decoder aliases `FCLKSEL` values onto the same fuses, since forcing `HCLK_OUT0` and `HCLK_OUT2` packs byte-identically and both decode as `FCLKSEL1 81`, so an attribute-list difference is not evidence of anything and the comparison has to be made at the fuse level at the three TMDS tiles or on the board, and nothing was loaded this cycle, which leaves the display a hypothesis rather than a result. Two environment facts were established rather than assumed. `msgspec`, which the bundle does not ship and which `save_chipdb`, `chipdb_builder` and `gowin_pack` all need, had been lost with `/tmp/tb/pydeps` when `/tmp` was cleared and is restored to `/home/vash/tools/pydeps`, with the documented `chipdb_builder` command verified back to byte-identical output against the recorded database hash before anything was changed. And `gowin_pack` loads the chipdb at pack time, so the database, the architecture and the packer must come from one apicula revision; mixing them fails with a bare `KeyError` from `get_simple_pip_fuses` that reads as a packer bug and is not, which `TOOLCHAIN.md` now records beside the corrected database, `.bba` and `.bin` hashes. The other measured device was regression-checked by building it rather than by argument: the GW5A-25A database is byte-identical before and after this change, which the device-scoped default makes true by construction and the paired build confirms. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 27 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Load the bitstream at `bb5d01cc...` and look at the display, which is the test this cycle could not run: if it is lit, the only work left is the unquantified `FCLKSEL0`/`FCLKSEL3`/`HWL` difference at the serialisers, and if it is dark that difference is the first thing to compare at the fuse level at the three TMDS tiles rather than as attribute lists, because the decoder aliases the values and the list cannot settle it. `scripts/build-clock-smoke.sh` still defaults its build to `/tmp/tb/...` and should be pointed somewhere durable the way `scripts/pnr-desktop.sh` was, and any re-run must regenerate the device database, the architecture and the packer's tables together. The desktop core still needs no change; the change site is not `gw5_hclk_arcs` or `gw5_create_hclk_iol_pip`; the vendor's lane is 0 and not 2; and the readings section 18 and section 19 list as refuted should not be re-walked.

#### Files Modified:

- patches/0002-iologic-encodable-fuses.patch
- patches/0003-hclk-iol-fclk-lanes.patch
- README.md
- FINDINGS.md
- TOOLCHAIN.md
- evidence/desktop-clock-routing.txt

#### Status:

- Build: PASS
- Deployment: N/A
- User Test: N/A

---

## 28 COMMIT Unreleased 2026-10-09T09:45:28-07:00

#### Coming From:

Unreleased 797e5bb

#### Purpose:

Put a visible output in front of the user for the first time -- eight LEDs driven by a bitstream this repository built -- and record the run beside the UART report that verifies it.

#### Outcome:

The board now shows the open toolchain working, and the run is verified two ways at once. `scripts/build-clock-smoke.sh` was repaired first, because it defaulted its output directory, its nextpnr directory and its Python dependency directory into `/tmp` and had already lost this design's only bitstream to a reboot once: they now point at `/home/vash/tools/clock-smoke`, `/home/vash/tools/nextpnr-mathieufro` and `/home/vash/tools/pydeps`, the script refuses oss-cad-suite's nextpnr by path with the reason written out, and it fails clearly when the Python dependencies are absent. Rebuilding through it produced a bitstream byte-identical to the one `evidence/clock-smoke-readout.txt` recorded before this cycle's changes -- `78227dd6...` at 34,668,145 bytes -- where an expectation recorded earlier in the cycle had said the change to the device database would necessarily move the hash; the prediction was wrong and the reason is the better result: the lane constraint only removes HCLK arcs an IOLOGIC may use for its fast clock, this design has no OSER10 and so no IOLOGIC that selects a lane, so its placement, routing and packed output are untouched. That is the change demonstrated behaviour-preserving for a design with no IOLOGIC FCLK rather than argued, and it also rules out the desktop core's dark display being caused by the edit perturbing placement. The bitstream was then loaded over the MCU port in the one-wire arrangement and captured twice off `/dev/ttyUSB1` at 115200: 46 lines over 31 seconds and 23 over 15, `lock=11` on every one of both, no sample skipped and every line-counter step exactly one period, `sys_clk` 49.9968 MHz from the UART anchor in both, `clk27` 1.0800 and `hclk` 2.9701 times `sys_clk`, the two runs agreeing to about three parts in 10^5 and carrying the same counter values at the same line index (`n=0007` reads `c27=7907 hk=4cd1` in both), which makes the design deterministic from reset across separate loads. The doubled clock rates are not new: `clock_smoke.v` carries `defparam pll_27.ODIV0_SEL = 50` and `evidence/clock-smoke-divider-runs.txt` records that 50 divides by 25 where 100 divides by 50, so 54 and 148.5 MHz are what this committed design reports and hclk5 follows at 742.5 rather than 371.25, while the desktop core's own pll_27 asks for 100. With an 8-LED PMOD in PMOD1 the user then reported LEDs 1, 2 and 5 blinking and 3, 4, 6, 7 and 8 dark, and against the lane order this project records for the dock -- lanes 0-7 on module pins 1, 2, 3, 4, 7, 8, 9 and 10, interleaved onto IO0/2/4/6 and IO1/3/5/7 -- the three blinking are exactly the three counter lanes including the non-adjacent lane 4 read as LED5, a set that cannot match by accident, so if the module's own LEDs run in lane order then the dock's interleave is confirmed on hardware for the first time; the module was not identified, and that assumption is the one thing the reading rests on and is written down as such. The two dark LEDs are the two pins the design holds steadily high, the PLL lock bits, which makes this module active-low -- an LED lights when its pin is driven low -- so those two are dark precisely because both PLLs are locked, the same fact the UART reports as `lock=11` read by eye instead of by tool, and it also explains the power-on state the user reported, all eight lit with nothing loaded, since a ball with no design on it reads low; an expectation recorded earlier in the cycle said the three undriven lanes would stay lit and five would be steady, which was the opposite polarity and was wrong, and the user's observation corrected it. What this does NOT establish is anything about the display: this design drives no TMDS and its screen output is blank by construction, so the desktop core's dark screen and its two unresolved candidates, the fabric-versus-dedicated clock path and the serialiser attribute difference, are untouched and remain in sections 18 and 19 of `evidence/desktop-clock-routing.txt`. Nor are the three blink rates measured: they follow from the counters and the doubled rates at 1.49, 3.22 and 4.43 Hz, and the user read the three as similar rates with phase offsets rather than as rates two to three times apart, which is worth a re-look and is not a finding. The run is recorded in `evidence/clock-smoke-led-and-uart.txt` with the artifact digest, both decodes, the lane table, the module-order caveat and the reproduction commands. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 28 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Settle what the LED observation was allowed to claim by identifying the 8-LED module and confirming that its LEDs run in lane order, because the dock's interleave only becomes measured once that assumption is closed; everything else in section 3 of `evidence/clock-smoke-led-and-uart.txt` is already hardware-backed. Re-read the three blink rates while the design is loaded, since rates two to three times apart and three similar rates with phase offsets cannot both be true, and the answer distinguishes a perception artifact from a divider problem. Then return to the display, which is where this project's purpose still sits: the two candidates recorded in sections 18 and 19 are the fabric-versus-dedicated clock path at the HCLK block, where ours still arrives over fabric and the working vendor build uses the dedicated inter-HCLK wire, and the serialiser attribute difference, which needs comparing at the fuse level at the three TMDS tiles rather than as attribute lists because the decoder aliases `FCLKSEL` values. `scripts/build-clock-smoke.sh` and the durable paths under `/home/vash/tools` are now the instruments for that, and any re-run must regenerate the device database, the architecture and the packer's tables together.

#### Files Modified:

- scripts/build-clock-smoke.sh
- evidence/clock-smoke-led-and-uart.txt
- FINDINGS.md

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 29 COMMIT Unreleased 2026-10-09T09:55:20-07:00

#### Coming From:

Unreleased 8550ed6

#### Purpose:

Drive all eight PMOD1 lanes as a chaser so the dock's lane order becomes readable by eye, and give the user a recognisable output from a bitstream this repository built.

#### Outcome:

The chaser works and it confirmed the mapping, corrected a polarity claim recorded an entry earlier, and exposed a reproducible clock failure that matters more than either. All eight lanes are now driven, one at a time, stepping at 4 Hz so a lap takes two seconds and every lane blinks at 0.5 Hz, with the step counted in the `sys_clk` domain so the marker is independent of every PLL in the design and cannot be confused with a clock report; the five per-clock lanes this replaces are gone, and what they exposed is not lost because the UART already carries the counters and both lock bits. The user reports the marker walking LED 1 through LED 8 in order and then repeating, which is the first hardware confirmation of the dock's interleave, recorded until now from Tang-Phosphor's constraint files and its `pmod_slot.sv`; it also retires the one assumption that entry 28's section 3 rested on, that the module's own LEDs run in lane order, since an out-of-order walk would have shown that assumption false and the walk is in order. The first load of the chaser produced a travelling HOLE rather than a travelling light: with the lit lane driven LOW the user saw a dark marker and the other seven lit, which makes this module active-HIGH, so the drive was inverted and the second build shows a lit marker travelling, which is the effect that was asked for. That makes entry 28's section 3 conclusion of active-low WRONG, and `evidence/clock-smoke-led-and-uart.txt` section 3 is marked corrected rather than rewritten; the likely error is the glance at two LEDs rather than the pin state, since `lock27` and `lock_hdmi` are active-high and were driven high, so those two lanes should have been lit on an active-high module and either they were misread or they were not driving. It also explains the power-on state the user reported, all eight lit with nothing loaded, because a ball with no design on it reads high. The chaser's evidence is preferred because it drives a lane known by construction, which is the third time this project has recorded that a claim generalised from one or two cells is not a measurement. The substantive finding is in the clock. The UART reports both PLL lock bits set and `clk27` at 1.0800 times `sys_clk` while the `hclk` count is exactly zero, in two different chaser builds each loaded after its own power cycle, against two pre-chaser loads of the same board that measured 2.9701 and 2.9700 times `sys_clk`; the loads were checked in the routed netlist rather than inferred, and `div5.HCLKIN` is driven by `hclk5`, `div5.CLKOUT` drives the net named `hclk`, that net clocks 25 counter flops, and `cnt_hclk[12]` -- the bit the report actually reads -- is driven by a flip-flop whose clock net is `hclk` and feeds the sampler whose count the UART prints. The design therefore states that `hclk` must toggle and be counted, and the count is zero, so the CLKDIV's output is not toggling on silicon in this design while it did in its predecessor. Losing the pin consumer of the counter's top bit is not the explanation: bit 12 still has a driven path and nextpnr still constrains `hclk` and reports endpoints for it. What is inferred, and deliberately not asserted, is that `hclk5` reaches the CLKDIV over the general-fabric fallback after its single `Failed to route ... using dedicated routing`, and that this fallback is fragile enough to be broken by an unrelated change to the I/O and a little `sys_clk` logic. That inference is why this is worth recording: it is the desktop core's open candidate in miniature, since section 18 records that the working vendor build drives lane 0 of the HCLK block from the dedicated inter-HCLK wire while ours arrives over fabric, and a small design in which a 371.25 to 74.25 MHz division either works or does not, with a UART to say which, is the instrument that question has lacked. One measurement was discarded rather than counted: a load made without a power cycle produced a plausible 2.5874 times `sys_clk` for a design that cannot produce it, the user stopped the capture and named the cause, and `TOOLCHAIN.md` now records in its board-side section that a power cycle precedes every load, which core-log entry 8 had measured and which still cost a false reading here. The run is recorded in `evidence/clock-smoke-chaser.txt` with both bitstream digests, the whole session's `hclk` readings in order including the discarded one, what was checked in the routed netlist, and the discrimination still owed. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 29 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Discriminate the `hclk` failure before drawing anything from it, because the two candidate causes have different consequences and one build separates them: keep the chaser but drive only the original five lanes, leaving IO5, IO6 and IO7 unconsumed, and see whether `hclk` returns; if it does, the three extra driven lanes are what disturbs the `hclk5` fallback, and if it does not, the chaser's own `sys_clk` logic is, and either answer is a measurement about how fragile that fallback is. Compare the two routed netlists' `hclk5` wire sets while doing it, from nextpnr's own state rather than from the tables, since that is where the difference must be if the fallback is the mechanism and the project has already lost eight cycles to reads of the wrong structure. Then take the answer back to the display, which is what this is all for: sections 18 and 19 of `evidence/desktop-clock-routing.txt` remain the handoff, section 4 of `evidence/clock-smoke-chaser.txt` is now the instrument for the clock half of it, and the serialiser attribute half still needs comparing at the fuse level at the three TMDS tiles rather than as attribute lists because the decoder aliases `FCLKSEL` values. Keep the discarded-power-cycle rule in mind on every load, and do not re-walk the polarity claim in `clock-smoke-led-and-uart.txt` section 3 -- it is corrected here and the correction is the measurement.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- fpga/clock-smoke/clock_smoke.cst
- evidence/clock-smoke-chaser.txt
- evidence/clock-smoke-led-and-uart.txt
- TOOLCHAIN.md

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 30 COMMIT Unreleased 2026-10-09T10:20:20-07:00

#### Coming From:

Unreleased 069d404

#### Purpose:

Make the clock-smoke panel cover all three of the desktop core's PLLs and measure each one, so that a PLL's ability to take a divider and produce the frequency asked for is established before the HDMI is touched again.

#### Outcome:

The third PLL now exists in the instrument, is measured rather than inferred, and measuring it forced the correction of a two-times error in this project's own decoder that five entries had built conclusions on. `pll_nes` was added on PLL_B[1] at X32Y108, the same site the desktop core's own place-and-route used, so this design holds the trio the real core holds, PLL_L[1], PLL_L[3] and PLL_B[1], and nextpnr reports three of twelve PLLs placed; its configuration is the desktop core's own, MDIV 40 to a 2000 MHz VCO and ODIV0 93 to 21.505 MHz. Until this cycle that clock's correctness was inferred only: the desktop core's keylink answered coherently at a baud derived from it, which argues the clock is right without measuring anything. The eight lanes became a liveness panel in which each heartbeat's divider sits IN THE CLOCK'S OWN DOMAIN, which is the property that makes a lane a witness to that clock and to nothing else, a divider clocked by sys_clk proving only that sys_clk is alive; each modulus is that clock's cycles in half a second at its nominal frequency, so a lane blinks at exactly 1 Hz when the clock is right and at 2 Hz when it is wrong by a factor of two, and the three spare lanes are held high so that nothing on the panel is dark by accident and any dark lane is a fault whose kind is read from its position. The report grew to 58 bytes with three lock bits and three rates, `clock-smoke s=A lock=DEF c27=XXXX hk=XXXX ns=XXXX n=XXXX`, and the first load after a power cycle returned every one of 37 lines reading `lock=111` with no sample skipped: all three PLLs lock, and the three outputs measure 26.9982, 74.2452 and 21.5040 MHz against designed 27.00, 74.25 and 21.50. The user reports the four heartbeat lanes blinking at 1 Hz and in phase, which is both the design's prediction and the sync question answered on hardware, since there is no second oscillator here for anything to drift against. The correction the panel forced is the cycle's most important result. The design counts EDGES of bit 12 of each counter; that bit has a period of 8192 cycles and yields two edges per period, so a count of N edges spans N times 4096 cycles, where tools/decode-clock-smoke.py multiplied by 8192 on the reading that an edge count is a cycle count. Every rate it reported since entry 7 was twice the truth, and the disagreement was confirmed three ways without the corrected script: by the panel, whose four lanes blink at 1 Hz in phase and could not if clk27 were 54 MHz; by hand arithmetic on a raw capture, where c27 advancing 0x1148 per line gives 4424 times 4096 over 2^25 equals 0.5400 times sys_clk and hk advancing 0x2F76 gives 1.4832; and by the record itself, since decoding with the corrected factor reproduces the 74.2452 MHz that `evidence/clock-smoke-readout.txt` recorded before entry 7 changed that factor. The design's own SDC had said 27 MHz for clk27 all along while the decoder reported 54 for the same net, and a constraint file and a measurement contradicting each other for five cycles went unreconciled. What this overturns is that the committed design was never doubled, and that the ODIV conclusion inverts: the field is a straight divisor, so 50 divides by 50 exactly as the design asks and 100 halves the output to 13.5 MHz, which is what entry 9's six power-cycled variant-B runs say when re-read through the corrected factor. The desktop core's `ODIV0_SEL = 100`, the workaround entries 10 and 11 landed, is therefore a two-times error that halves pll_27 to 13.5 MHz, halves pll_hdmi's reference, and puts hclk5 at 185.6 MHz instead of 371.25, half the TMDS bit clock, in the very bitstream loaded on 2026-10-09; it does not by itself crack the display, because entry 11 compared two pixel rates and the valid one was dark, but the current core now carries two defects and the known one should be removed before the unknown one is tested. Two smaller results are recorded rather than left. The hclk anomaly from entry 29 is bounded: the chaser's two builds reported hclk as zero while this panel and the two pre-chaser builds report it alive, with zero route errors and a timing pass in all four, so it is placement-dependent rather than design-dependent and remains unexplained in mechanism but reproducible and measurable. And the readout's `s=` field reads 0 on every line when it should alternate at 1.49 Hz, because `cnt_sys` is declared `reg [24:0]` and comes back as 24 flop cells so bit 24 is gone -- the same silent trim the RTL's own comment says `(* keep *)` was added to prevent, which it is evidently not preventing for that counter; nothing depends on the field today but it is recorded rather than left as a loose end. The decoder's message format changed with the design, so captures older than this cycle no longer parse, which is expected and is stated in the evidence; five evidence files that carry the two-times rates now open with a correction banner naming the factor, the inversion, and this entry. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 30 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Run the sweep, which is what the instrument was built for and is now a script rather than an investigation: change one PLL's divider, rebuild, load after a power cycle, and confirm the measured rate follows the request, one PLL at a time, with the UART as the number and the panel as the light; a rate that does not follow the request is the finding, and a rate that does is the capability the user asked to have established before the HDMI is touched. Then revert the desktop core's `ODIV0_SEL` from 100 to 50, because with the decoder corrected that value is a two-times error that halves its pll_27 and its hclk5, and it is in the core as committed; a rebuild and a reload there removes a known confound so that a dark screen means something new rather than something already understood. Keep the power-cycle rule on every load, since a load onto a running board produced a plausible and meaningless reading this session. The `(* keep *)` that is not holding for `cnt_sys` deserves a look the next time the readout is touched, and the readings corrected here -- the doubled clocks, the ODIV0 halving, and any conclusion drawn from either -- should not be re-walked in their original form.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- fpga/clock-smoke/clock_smoke.cst
- fpga/clock-smoke/clock_smoke.sdc
- tools/decode-clock-smoke.py
- evidence/clock-smoke-panel.txt
- evidence/clock-smoke-divider-runs.txt
- evidence/clock-smoke-six-runs.txt
- evidence/clock-smoke-led-and-uart.txt
- evidence/clock-smoke-chaser.txt
- evidence/desktop-display-cycle.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 31 COMMIT Unreleased 2026-10-09T10:45:09-07:00

#### Coming From:

Unreleased cc313c0

#### Purpose:

Run the sweep's first step by setting pll_27's ODIV0_SEL to the value whose meaning five entries got wrong, and diagnose the phase drift the user reported on one lane.

#### Outcome:

The divider is a straight divisor, measured on silicon, and the drift was this project's arithmetic rather than the PLL's. The user reported that lane 4 walked against lanes 1 to 3 -- a small fast phase shift, plainly out of sync after two or three minutes, while 1 to 3 stayed locked -- and estimated the beat at about an hour, saying they would have liked to catch it but could not watch that long. They were right on both counts and wrong about the cause: pll_nes has a 2000 MHz VCO and a divider of 93, so it produces 21.505376 MHz and cannot produce a round 21.5, and the modulus had been written for 21.5, a 250 ppm error. Four independent views agree. The eye gave a beat of about an hour; arithmetic gives 250 ppm, one slip every 4000 s or 67 minutes; a 180-second capture gives lanes 1 to 3 all blinking at 0.999936 Hz against lane 4 at 1.000185 Hz, a difference of 249.2 ppm and a beat of 0.2492 mHz, one slip every 66.9 minutes; and the measured ratios settle the cause, because clk_nes sits within 0.8 ppm of its designed ratio and the PLL is therefore exact. Those ratios are reference-free -- both the clock and sys_clk scale with the same crystal so its error cancels -- which is what makes this a PLL measurement and not a crystal one: clk27 landed 0.2 ppm from its designed ratio, hclk 0.3 and clk_nes 0.8, all three at the limit of what 398 lines resolve. Lanes 1 to 3 stand still for the same reason: their nominals are exact and the crystal's 65 ppm error is common to all three, and a common error is a fixed phase offset rather than a drift. The modulus is corrected to 10,752,688 cycles, half a second at the achievable 21.505376 MHz, with a comment saying that a modulus taken from a requested frequency rather than an achievable one is a deliberate drift and belongs in a test rather than a default. A side result is recorded because it corrects an earlier claim: the 1 Hz panel resolved a 249 ppm difference by eye in two or three minutes, where an earlier reading here dismissed 1 Hz LEDs as far too coarse for anything small and prescribed a TIA for the work. The sweep step itself then measured cleanly: with pll_27's ODIV0_SEL taken from 50 to 100, clk27 reads 0.2700 times sys_clk or 13.4992 MHz against 0.5400 before, hclk reads 0.7425 or 37.1226 against 1.4850, and clk_nes is UNCHANGED at 0.4301 -- 90 lines over 60 seconds, every one of them lock=111, no sample skipped. pll_hdmi follows because its reference is clk27, its VCO landing at 742.5 MHz which is still inside the fitted 650 to 1300 MHz band, which is why it still locks; pll_nes does not move at all, because it runs from the crystal and not from clk27, so the tree's dependency structure is now shown on hardware rather than argued. One divider changed, exactly the two clocks downstream of it moved by exactly the predicted factor, the independent one did not, and the user reports all four heartbeat lanes locked and holding with the drift gone -- which is the capability this cycle was for. The consequence matters more than the demonstration. The desktop core carries ODIV0_SEL = 100, the workaround entries 10 and 11 landed on the strength of the decoder error, and it is now MEASURED that the value halves its pll_27 to 13.5 MHz, halves pll_hdmi's VCO to 742.5, and puts its hclk5 at 185.625 MHz instead of 371.25 -- half the TMDS bit clock, in the bitstream loaded on 2026-10-09. Entry 11's comparison of two pixel rates still stands and the pixel clock is still not the display's cause; what this does is remove a known two-times defect from a core that is carrying it before the unknown one is tested again. One thing the user raised and this entry leaves open: the CASCADE ORDER they see, lane 3 then lane 2 then lane 1, is not what the clock tree implies, since sys_clk should start first with no PLL to lock and hclk last after two PLLs and the CLKDIV; a mirrored numbering is ruled out by the chaser's in-order walk, the UART cannot see phase, and it needs either a phase instrument or a deliberate test. `FINDINGS.md` section 7 now puts the ODIV0 revert first and says why, `evidence/desktop-display-cycle.txt` carries the measurement beside its correction banner, the panel evidence records the corrected modulus, and `evidence/clock-smoke-sweep.txt` holds the drift diagnosis, the fix, the sweep measurement and what remains open. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 31 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Revert the desktop core's `ODIV0_SEL` from 100 to 50, rebuild it and load it after a power cycle, because that single number is now measured to halve its pll_27 and therefore its hclk5 to 185.625 MHz, and a core carrying a known two-times defect should not be used to test an unknown one; the HDMI is the next thing after that, with sections 18 and 19 of `evidence/desktop-clock-routing.txt` still the handoff for it. Continue the sweep from here, since the mechanism is proven and each rung is cheap: a deliberately fast beat is the best next one, because a one per cent offset turns the 67-minute beat into about ten seconds and makes the arithmetic visible in a single glance, and other dividers on other PLLs follow the same shape. Give the cascade order a real look when a phase instrument exists or a deliberate test can be built, since it is the one observation from the user that no counter here can confirm or deny. Keep the power-cycle rule on every load, keep `/home/vash/tools` as the durable home for builds, and do not re-walk the doubled clocks or the ODIV0 halving, both corrected in entry 30 and both now measured here.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- evidence/clock-smoke-sweep.txt
- evidence/clock-smoke-panel.txt
- evidence/desktop-display-cycle.txt
- FINDINGS.md

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 32 COMMIT Unreleased 2026-10-09T11:04:41-07:00

#### Coming From:

Unreleased 6ea8b47

#### Purpose:

Give the four working lanes a heartbeat instead of a blink, one beat a second at the ordinary adult cardiac shape, so that all three PLLs are exercised into a shape the eye can judge rather than a duty cycle it cannot.

#### Outcome:

The four lanes now beat like a heart, each clocked by its own clock, and the waveform is verified without a board. The panel keeps its four lanes -- sys_clk, clk27, hclk and clk_nes, one per LED, LEDs 5 to 8 still the three lock flags -- but a blink becomes a new `heartbeat` module instantiated once per lane and clocked by the very clock it measures: `TICK_DIV` is that clock's cycles in one millisecond, so a tick IS a millisecond whichever clock counts it, `TICKS` is 1000, and a beat is therefore one second, which is 60 beats a minute; nothing divides one clock by another, and no lane depends on another lane or on the 50 MHz reference, so each lane is still a witness to its own clock. Each beat carries two sounds, a loud S1 and a quieter S2, each a fast attack and a slow decay, which is what a pulse both sounds and looks like, with the loudness carried on PWM: `pwm` free-runs through 256 values in the lane's own clock and the LED is high while `pwm` is below the envelope, so mean brightness is the envelope over 256 and the carrier is that clock over 256, 84 to 290 kHz across these four clocks, far above anything an eye resolves. This build also returns `pll_27.ODIV0_SEL` to 50, its nominal point, so all four clocks are nominal together and the four hearts beat together; the previous build carried 100 as the sweep's step 1. The waveform is verified by `tools/test-heartbeat-waveform.sh`, a new deterministic tool beside the decoder: the whole design cannot be simulated because `PLL` and `CLKDIV` are Gowin primitives with no model here, so the tool extracts the primitive-free `heartbeat` module and simulates one beat of it at `TICK_DIV` 1000, the smallest tick that still contains the 256-clock PWM carrier, with every figure the module reports in ticks and a tick a millisecond by construction so the simulated timing is the design's timing. It measures and asserts S1 107 ms wide beginning at the beat, S2 68 ms wide beginning at 332 ms, 598 ms of diastole, 1000 ms per beat, and brightness tracking the envelope to within 6 of 256, and it exits non-zero if any of those move, so the shape is now a regression rather than a one-off. Simulating it taught two things worth keeping. Nothing in `clock_smoke.v` has a reset and that is load bearing: the design relies on Gowin flops powering up at zero, which every build so far has silently depended on, and a simulator starting at x sat at x forever until the testbench forced the state a real device begins in -- fine as bring-up practice, but a real reset is warranted if this instrument grows. And the PWM carrier has to be far shorter than the tick: a first attempt simulated a tick small enough that the 256-clock carrier outran it and brightness aliased back and forth, a testbench artifact that states a real constraint. The build itself is clean on the same flow as every build since entry 7, `yosys` then `nextpnr-himbaechel` then `gowin_pack`: the artifact `/home/vash/tools/clock-smoke/clock-smoke.fs` has sha256 `ea4a9b9fa54417b1f27b4601b32f86bcb5988816f6c4093c9bbf1093ff85aa3c` and is 34,668,145 bytes, there are no timing failures, and post-route maximum frequency is 202.51 MHz for clk27 against its 27.00, 189.50 for hclk against 74.25, 167.50 for clk_nes against 21.50 and 181.88 for the sys domain, with the usual dedicated-router fallbacks of 75 attempts on clk27, 74 on clk_nes and 1 on hclk5 all fabric-routed, which at these rates are harmless. One constraint caveat is recorded because it bounds how much a future number from this SDC can be trusted: the `create_clock` lines for `sys_clk` and `hclk5` do not appear to bind, the report naming the sys domain `hb_sys.clk` and constraining it at nextpnr's 12 MHz default rather than the 20 ns asked for, which changes no conclusion here because that domain's maximum frequency is 181.88 MHz and so passes 50 MHz too. This cycle stops before deployment and that is a deferral rather than a failure: the heartbeat has never been on the board, no power cycle was taken because the user was still watching the build entry 31 deployed, and they asked for the cycle to be logged and pushed as it stands, which the log's rules allow when the user defers a cycle after implementation began. That watch is worth recording even though it tests the previous artifact and not this one: the user held `57dcef1c` for fifteen minutes and reports all four lanes still locked and in phase, against the three minutes entry 31 recorded, and since the drift entry 31 diagnosed was a quarter per thousand and showed a visible slip inside two or three minutes, fifteen minutes with no drift is a strong negative and closes the drift question for the 1 Hz heartbeats; entry 31's artifact is the one under test there, and entry 31's User Test already records that acceptance, which is why this entry claims no user test of its own. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 32 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Deploy the heartbeat build after a power cycle, since `ea4a9b9f` has never been on the board, and have the user confirm that all four lanes beat together at a rate they can count against a clock, which is the user test this cycle deferred and the first thing to close. Then take the desktop core's `ODIV0_SEL` from 100 to 50, rebuild it and load it, because entry 31 measured that this single number halves its pll_27 and therefore its hclk5 to 185.625 MHz, half the TMDS bit clock, and it is the open thread entry 31 handed over; the HDMI comes after that, with sections 18 and 19 of `evidence/desktop-clock-routing.txt` still the handoff. Two smaller things stay open and neither blocks the above: the cascade order the user sees, lanes 3 then 2 then 1, still wants a phase instrument or a deliberate test, and the SDC's `sys_clk` and `hclk5` constraints want binding before any marginal timing number from this design is believed. Keep the power-cycle rule on every load, keep `/home/vash/tools` as the durable home for builds, and do not re-walk the doubled clocks or the ODIV0 halving, both measured in entry 31.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- tools/test-heartbeat-waveform.sh
- evidence/clock-smoke-heartbeat.txt

#### Status:

- Build: PASS
- Deployment: NOT RUN
- User Test: NOT RUN

---

## 33 COMMIT Unreleased 2026-10-09T11:52:22-07:00

#### Coming From:

Unreleased b26acf8

#### Purpose:

Find out why the heartbeat's brightness never showed on the board, and give the envelope a shape an eye can actually watch.

#### Outcome:

The heartbeat now beats visibly, and the first board test of it was dark for a reason worth more than the panel. Four lanes dark with the three lock lanes lit is the signature of a fault common to all four instances rather than of any clock, and it was the state encoding: yosys's FSM pass re-encoded the three-bit `st` register ONE-HOT, six state bits for six states, and the transition table it built has rows only for states 0 to 5. Gowin flops power up at zero, so on silicon `st` came up as six zeros, which is not a valid one-hot code, with no transition defined out of it and no reset -- a trap in which `env` never leaves 0 and the LED comparison is never true. The synthesis log says it in one line (`mapping auto encoding to 'one-hot' for this FSM`) and the routed netlist proves it: evaluating the next-state logic with every flop at its power-up value gives all-zero for all four FSMs. The fix is one attribute, `(* fsm_encoding = "none" *)` on `st`, which keeps the register binary -- and binary zero IS `ST_WAIT1`, the state the beat starts from -- so the design's no-reset convention becomes safe instead of fatal; afterwards the FSM pass extracts nothing, the register is three flops, the same evaluation reports every FSM leaving the all-zero state, and the beat appeared on the board. That generalises: any reset-less `case` FSM in this flow on this device is one-hot and dead in the bitstream, silently, with a clean timing report, and no simulation can show it because the simulation keeps the binary encoding and the testbench forces the state that is valid in binary. The brightness took five more board tests and three of four hypotheses died. A second, entirely different modulator -- an eight-bit accumulator whose carry drives the LED, adder-only, the same structure as the working counters -- looked exactly as flat as the magnitude comparison, which is what moved the fault off the packer and off the logic. A carrier ladder across the four lanes, a decade apart and two thousand times in total, 195 kHz down to 100 Hz, changed nothing, which cleared the rate. The `s=` field of the message then cleared the envelope: it had been a sanity bit for the 50 MHz input, stuck at 0 since `cnt_sys` came back as 24 flops instead of 25, and it now reports the largest envelope value seen below the top of the ramp -- which a ramping envelope must pass through on its way up. It reads `f`, so the envelope had been ramping all along and the design was right the whole time. The LEDs were cleared by putting a STEADY six per cent duty at 200 Hz on the spare lane: it reads clearly dim beside the full-brightness lock lanes, so these LEDs do render a duty as brightness. What was missing was time. A brightness change has to outlast the eye's integration window to be seen as a change at all, and the envelope decayed over 64 ms inside a single 107 ms sound, so four perfectly correct lanes read as nothing but on and off -- and no carrier rate could have fixed that, which is exactly why the ladder changed nothing. The delivered shape keeps the beat at one second and the attack fast, 43 ms to full, and stretches only the decay to 255 ms, so the brightness can be watched coming down; S2 begins at 402 ms, peaks at 120 of 255 so it is clearly the quieter of the two, and fades over 120 ms; 454 ms of the second is dark. The carrier is about 200 Hz on every lane, one `CARRIER_DIV` value per lane, so a lane's carrier is that clock over `256 * CARRIER_DIV`. One probe is recorded as a mistake to avoid: a one-hertz carrier at six per cent duty was read as proof that the LED displays duty, which it was not -- it is on for 62 ms a second, a statement about timing, not about brightness; the steady-dim probe is what actually answers the brightness question. `tools/test-heartbeat-waveform.sh` asserts every figure of the new shape and fails if any moves, and it taught its own lesson twice, because the testbench must name every register the design relies on powering up at zero and a newly added register left at `x` makes the LED read dead. The cycle's artifact is `/home/vash/tools/clock-smoke/clock-smoke.fs`, sha256 `f46456056d5a5c31df0d05d4a7bdb392cc3df897fd0b63da15b6ff558df46706`, with no timing failures, 202.51 MHz for clk27 against 27.00 asked, 142.39 for hclk against 74.25, 146.24 for clk_nes against 21.50, and no FSM extracted at all; the user reports the fade visible and the second sound quieter, and accepted the result. The `hclk` counter again reads `hk=0000` in this placement, the placement-dependent anomaly already recorded, with `lock=111` throughout. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 33 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Make all eight lanes look good together, which is what qualifies the LED PMOD as an instrument: the four heartbeats are settled, so the remaining work is the three lock lanes and the spare reading as part of one panel rather than as leftovers, and only then is the socket characterised well enough to build on. After that the desktop core's `ODIV0_SEL` still wants taking from 100 to 50, since entry 31 measured that it halves its pll_27 and puts hclk5 at 185.625 MHz instead of 371.25, half the TMDS bit clock; the HDMI comes after that with sections 18 and 19 of `evidence/desktop-clock-routing.txt` still the handoff. Carry the one-hot finding into that work: any reset-less `case` FSM in the desktop core is silently dead in its bitstream, and a display pipeline is exactly where one would hide, so the cheap check is to re-synthesise with the log kept and look for `Recoding FSM`. Keep the power-cycle rule on every load, keep `/home/vash/tools` as the durable home for builds, and do not re-walk the carrier ladder or the carrier rate, both refuted in this entry.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- tools/test-heartbeat-waveform.sh
- evidence/clock-smoke-heartbeat-visible.txt
- evidence/clock-smoke-heartbeat.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 34 COMMIT Unreleased 2026-10-09T12:10:35-07:00

#### Coming From:

Unreleased 77cd3c4

#### Purpose:

Make all eight lanes read as one panel, and settle what this LED socket can and cannot express.

#### Outcome:

All eight lanes now pass and the panel is the instrument the display work will be read with. The four beat lanes are unchanged -- four clocks, each beating from its own clock, brightness `env/256` -- and the four lanes that used to be leftovers now do something: the three lock lanes echo the beat, the same sound single and crisp, each beginning later than the last at 550, 700 and 850 ms so the three ring down through the dark half of the second, each still clocked by its own clock and each gated by its own lock at the pin so an unlocked PLL goes dark rather than lying; and the spare lane breathes, a four-second triangle. Making that work added three parameters to `heartbeat` -- `DELAY_MS`, `S2_EN` to switch the second sound off, and `FALL` so a ping can decay faster than a heart -- and the carrier counter widened from eight bits to sixteen, which is the lane's clock over 65536 and puts the carrier at 328 to 1133 Hz with no prescaler at all. Measuring what the lights can express turned into the real content of the cycle, and it went through a wrong answer first. Four steady lanes at 6, 25, 50 and 100 per cent duty are rated by eye at 70, 80, 90 and 100 per cent brightness, so the top of the duty range collapses into the top third of the perceived range, and the obvious conclusion was that the envelope should be mapped into a lower duty band. A ladder of peaks at 1.6, 3.1, 6.2 and 12.4 per cent was built to find that band, and it was a dead end: the spare lane's four-second triangle at a 6.2 per cent peak is reported as fading properly from zero to full, which shows that a fade from off to on reads as a full excursion at any peak and that the duty range is not the variable that matters. Brightness was therefore set back to the `env/256` the user had already accepted, and what remains true from that detour is that the real constraint is time -- a brightness change has to outlast the eye's integration window, which is exactly why a 64 ms decay was invisible and a 255 ms one is not. What the cycle found instead was a defect, on the board report that lanes 6 and 7 were dead while lane 5 blinked: the state machine's second-sound gate is `phase >= S2_ONSET + DELAY_MS`, so a lane whose delay pushes that sum past the end of the second never leaves `WAIT2` and blinks exactly once, at power-up, and the 550 ms lane survives only because 952 is still inside the second. With the second sound switched off, `WAIT2` is now a single-tick state that returns straight to the start. That defect had passed the regression, which is the more useful lesson: the test only checked the delayed lane's first onset, and when a check was added for the second beat it was verified to fail against the old code rather than assumed to catch it -- and it did not fail, at first, because the test's delayed lane used a 550 ms delay, which is inside the second and therefore passes on the broken design. It now uses 700 ms, the delay that actually failed, and reports the second onset at 1702 ms where the broken version reports -1. The delivered artifact is `/home/vash/tools/clock-smoke/clock-smoke.fs`, sha256 `47ea82c309d87697d9656f72e06b03ca88be7747f3d5aaff8ff1c94e2218018b`, with no timing failures and no FSM extracted; the user reports all eight lanes passing and names the panel the LED validation to carry into the display work. The `hclk` counter again reads `hk=0000` in this placement, the placement-dependent anomaly already recorded, with `lock=111` throughout, and the UART's `s=` field continues to report the envelope's ramp directly rather than a stuck sanity bit. `evidence/led-pmod-validation.txt` records what the socket can express, what it cannot, and the two defects this panel found, so the next cycle starts from the measurement instead of the argument. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 34 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The panel is now the readout for the display work, which is what comes next: each of the three PLLs has a lane that beats from its own clock, a lock flag, and a UART message whose `s=` field reports the envelope ramp, so a clock that stops, drifts or loses lock is visible on the board without an instrument -- and the HDMI problem is a clock-routing problem. Before the display is attacked again, the desktop core's `ODIV0_SEL` still wants taking from 100 to 50, since entry 31 measured that it halves its pll_27 and puts hclk5 at 185.625 MHz instead of 371.25, half the TMDS bit clock. Carry the one-hot finding into that work as well: any reset-less `case` FSM in the desktop core is silently dead in its bitstream, a display pipeline is exactly where one would hide, and the cheap check is to re-synthesise with the log kept and look for `Recoding FSM`. Sections 18 and 19 of `evidence/desktop-clock-routing.txt` remain the handoff for the display itself. Do not re-walk the carrier ladder or the duty ladder, both refuted here and both recorded in `evidence/led-pmod-validation.txt`; do not claim a carrier rate limit, because none was measured. Keep the lane meanings, keep the `s=` readout, keep the power-cycle rule on every load, and keep `/home/vash/tools` as the durable home for builds.

#### Files Modified:

- fpga/clock-smoke/clock_smoke.v
- tools/test-heartbeat-waveform.sh
- evidence/led-pmod-validation.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 35 COMMIT Unreleased 2026-10-09T12:28:13-07:00

#### Coming From:

Unreleased 6545ee8

#### Purpose:

Check the desktop core for the one-hot FSM hazard the heartbeat exposed, revert its measured 2x clock defect, and take the corrected core to the board to see whether the display comes up.

#### Outcome:

Both fixes are now on the board and the display is still dark, which is a negative result that retires both of them. The FSM check came first and closed a branch: the synthesis log of the tree that built the core extracts four state machines -- `keyboard_link`, `keyboard_link2`, `sys_inst.desktop_endpoint.state` and `sys_inst.fdd_state` -- and yosys re-encodes all four ONE-HOT, which is the exact shape that killed the clock-smoke heartbeat. But every one of them carries a `<RESET STATE>` in its state encoding and the first input of each is `sys_resetn`, so they power up in a valid one-hot code; the hazard is one-hot WITHOUT a reset and the core has none. No rebuild was needed to establish that, because the log was already on disk beside the last build, and it is recorded as a negative rather than left unasked because a display pipeline is precisely where a dead state machine would have hidden. The divider came next. `ODIV0_SEL = 100` lived in `reconstruct.jhpQys/src/pll/gowin_pll_27.v`, in the tree that `source-path.txt` names as the one that built the core, so the workaround was live rather than stale; it is back to 50 and that file is now unmodified against upstream, so the workaround was its only edit there. The direction is settled by measurement rather than by the correction banner -- clock-smoke at 50 reads clk27 at 0.5400 x sys_clk = 27.0 MHz, which is what the design asks for, and at 100 reads 13.5 MHz -- and it is durable rather than local, because `ODIV0_SEL` appears nowhere in TinyTang's patch series, so a rebuild from the patches produces 50 on its own. The core was then built through the documented pipeline: `synth-desktop.sh` gives the netlist with the census the project expects, `CLKDIV 1`, `OSER10 3`, `ELVDS_OBUF 4`, `DPB 10`, `ALU 1096`; `pnr-desktop.sh` routes it with zero errors; and packing with the fork's apycula gives `desktop.fs` sha256 `882222d6ece66f0256f89ae10ba978e4d63e60bddba887f34d9acf198fc288e1`, 35,752,331 bytes. Before spending the board, the packed bitstream was checked offline with `iol-state.py`, which decodes the IOLOGIC attribute set from the fuses: the previously loaded build carried `CLKOMUX 61, OUTMODE 16, WRFCLKSEL 102` and NO `FCLKSEL` at all, the vendor's working build carries ten attributes including `FCLKSEL0` through `FCLKSEL3` and `HWL`, and this build carries seven -- `FCLKSEL1 81` and `FCLKSEL2 114` among them -- at all three serialisers. That is the lane selection genuinely present where it previously was absent, and it is the build FINDINGS section 7 describes as ready and never loaded. On the board the core runs: UART1 at 2 Mbaud returns a steady twelve-byte keylink frame about four times a second, so the system clock path, the fabric and the UART all work. The display is still dark, and the brief flash the monitor gives at load time is identical to previous loads, so it is the monitor reacting to configuration and carries no information. The consequence is the point of the cycle: the lane constraint is not sufficient, since with a lane selection at all three serialisers the display is still dark, and the 2x clock defect is not the cause, since with `pll_27` at the vendor's own 27 MHz and `hclk5` at the full 371.25 rather than half it is still dark. Neither is a dead FSM. One flow gotcha is recorded so it is not re-derived: `pnr-desktop.sh` passes nextpnr no `*_as_gpio` options, so the packer must be run without them too, and passing the vendor's six makes `gowin_pack` refuse with a conflicting-settings error, which is the packer working correctly rather than failing. The cycle also answered what to do with the desktop work, and the answer is that it already has a designed home: TinyTang carries `third_party/patches/` -- a nestang series 0001 through 0007 plus `desktop/0001-desktop-host.patch` -- applied by its own scripts, and the tree that built the core carries a nine-file, 662-insertion diff of that work as uncommitted changes in a scratch build directory, including untracked new files, with nothing in this repository holding it. That fragility is recorded in the evidence and left for now at the user's direction. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 35 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Two branches remain and the first is now the more valuable. Put the validated clock panel into the desktop core, so that the display clocks can be measured on silicon: every offline check agrees with the vendor -- the serialiser clock and pad configuration, the PLL frequencies -- and the two defects this cycle retired were both offline arguments, so the question that has never been asked is whether `clk27`, `hclk` and `hclk5` are actually running on the board, and the core has no readout with which to ask it. The panel answers it, the design is validated and regression-tested, the core's clock chain is the same trio clock-smoke already reports on, and its PMODs are driven through a personality register that gives the panel somewhere to live. Doing so needs the three PLL wrappers to export their `lock` signals, which they currently hide. The second branch is offline and cheaper: compare the fuses at the three TMDS tiles against the vendor's, which is what FINDINGS section 7 prescribes if the display is still dark, using the unpacker and the instruments under `/home/vash/tools/pnr-test`. Do not re-test the lane constraint or the 2x clock defect on the board, both retired here; do not claim the packer is at fault for refusing the `*_as_gpio` mismatch; and keep the power-cycle rule on every load. The desktop work's patch consolidation is recorded and deliberately deferred.

#### Files Modified:

- evidence/desktop-display-cycle.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: FAIL

---

## 36 COMMIT Unreleased 2026-10-09T12:38:47-07:00

#### Coming From:

Unreleased b2b8346

#### Purpose:

Stop inferring what the HDMI output is and measure it, using a receiver.

#### Outcome:

The HDMI output is not dead, and that premise was wrong. The user's idea was a capture card on the Tang's output, and a capture card is a TMDS receiver: it will happily hand over the pixels, which makes it the first instrument here that can say what the output IS rather than whether a screen lit up. Fifteen seconds of raw YUYV capture, and a separate sixty-frame run, both returned the same shape: 36 frames of legal video black, 863 frames of the card's own logo, one torn frame. Legal black means luma 16 throughout, which is what a conformant source puts in active pixels, so the Tang is emitting a valid TMDS signal that a receiver locks onto and decodes -- carrying black -- and then, after about 0.6 s, the link drops and does not come back until the capture is reopened. Two kinds of frame had to be told apart to read that, and the first attempt got it wrong: a frame at luma 16 everywhere is the source's video black, while a frame with a background of luma 0 and bright text on it is the CARD's logo, drawn when its link is buggy or not synced -- legal video never has 0 in the active pixels. The card's logo was briefly read here as the Tang displaying text; the user identified it, and `tools/hdmi-frames.py` now classifies frames so the distinction is mechanical rather than a judgement. The consequence is that the monitor was never the problem either: its flash and then loss is the same six tenths of a second of lock seen from a second receiver, which retracts this project's own earlier reading that the load-time flash was the monitor reacting to configuration and carried no information. Both receivers agree, and what they agree about is signal integrity rather than absence of signal. The router's own report says where: of 947 dedicated-routing failures, 943 are on `clk`, which is the ~21.5 MHz NES clock and is fine on fabric -- the keylink answering steadily for as long as it has been watched proves that -- while 3 are on `hclk5`, the 371.25 MHz TMDS bit clock, whose segments are therefore on general fabric rather than the dedicated clock network. At 371 MHz that is jitter, and jitter is what makes a receiver lock and then fall out, which is exactly what both receivers do. That is the defect the project already named -- the route carrying the TMDS bit clock to the serialisers -- now measured from the receiving end instead of inferred from fuses. Three tools are added so none of it has to be re-derived: `tools/capture-hdmi.sh` frames the capture, and `tools/hdmi-frames.py` and `tools/hdmi-render.py` read the result, the latter because this agent cannot view images and a frame has to be turned back into characters to be seen at all. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 36 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Compare how the VENDOR's bitstream routes `hclk5` against ours. That build works on this board, so whatever it does with that net that ours does not is the answer, and it is a comparison rather than a hunt: the project already carries `hclk-state.py` and `dump-routing.py` for reading HCLK state out of an unpacked bitstream, and both bitstreams are on disk. Anything that gives the bit clock a dedicated route -- a different placement for the CLKDIV relative to the PLL site, a different HCLK pipe, or the clock network itself -- is then testable offline before it costs a board cycle. The clock-liveness panel planned as the previous cycle's next step is now DEPRIORITISED and should stay that way: it answers whether the clocks run, and the receiver has already proved they do, since a link that locks is a link with a clock. What is missing is the quality of that clock's route, which no readout on the board would have shown. The desktop patch consolidation recorded in `evidence/desktop-display-cycle.txt` section 7 remains deliberately deferred at the user's direction. Keep the two frame kinds in mind before concluding anything from a capture, keep the power-cycle rule on every load, and do not re-test the lane selection or the 2x clock defect, both retired in entry 35.

#### Files Modified:

- tools/capture-hdmi.sh
- tools/hdmi-frames.py
- tools/hdmi-render.py
- evidence/hdmi-capture-card.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 37 COMMIT Unreleased 2026-10-09T12:49:16-07:00

#### Coming From:

Unreleased db2b83a

#### Purpose:

Find out why the TMDS bit clock falls back to general fabric, by comparing our routing against the vendor's.

#### Outcome:

The TMDS bit clock's route is located, to a wire, a tile and a missing pip. The comparison began with the HCLK blocks of both bitstreams and reproduced what `evidence/desktop-clock-routing.txt` sections 14 and 15 already recorded -- the CLKDIV slot differing, `CLKDIV_3` against `CLKDIV_0`, and the fabric lane entry -- before it was noticed that the evidence already held it. The slot and the fabric entry are both already refuted there, since clock-smoke measured working at 74.2452 MHz on the same entry, so the comparison's own value was smaller than it first appeared and this entry says so rather than presenting it as new. What the comparison did not have, and could not have had, is entry 36's measurement: section 15 left open whether a clock on that entry can drive a serialiser, and the capture card has now shown that it can, since the serialisers produce valid TMDS a receiver locks onto. That closes the correctness half of the open question and leaves stability. The chain into the divider's input explains the rest: `HCLK_UNK581 -> HCLK_MUX_GAMMA30 -> HCLK_MUX_ALPHA30 -> CLKDIV_I30`, where the vendor selects the GAMMA path fed by an HCLK-network wire and ours selects ALPHA/BETA fed by `L2HCLK`, the fabric entry -- same tile, same divider setting, different input selected. The reason is in the database: `HCLK_MUX_GAMMA30` has three candidate sources and not one is driven from another tile, two being destinations only inside the divider's own tile and the third driven nowhere, so nextpnr cannot route a clock into the network input at all. Nor is there a per-tile path to fall back on, because the HCLK switch matrix carries only two tiles on row 81, at x=0 and x=181, with the 180 columns between them empty, while the failing route is exactly that span. The crossing is meant to be the spine, and the spine model shows two sections with their spines at columns 92 to 94, at rows 81 and 27; the PLL and the CLKDIV are both in the bottom section, and our build additionally carries an HCLK block at row 27 column 181, the top section, which the vendor does not -- so our path hops sections as well as taking the fabric entry. Two smaller things are recorded because they mislead. The arch generator applies one hardcoded timing class to every HCLK pip, `get_tm_class(db, "X01")` with an `XXX` beside it, so the router is given no timing reason to prefer HCLK. And apicula's hand-written name table disagrees with its own pip data by four, calling wire 585 `HCLK_MUX_GAMMA30` while the pips carry 581 and not 585; the arch is generated from the pips, so the arch is probably right and the name cosmetic, but it was the name that led here. One wrong turn is retracted: an earlier reading in this cycle concluded from grepping the generated `.bba` that `HCLK_UNK581` was not a wire and in no pip, which was an artefact of that file declaring every name once as a `str` and referring to wires by index, so that a working resource looks exactly like a missing one; the generator has no name filter at all, and the conclusion drawn from the grep is withdrawn. The resulting chain has three measured links -- the receiver's 0.6 s of lock, the router's three `hclk5` failures, and the database's unconnected network input -- and one that is inference and marked as such: that fabric jitter on the bit clock is what breaks the link. `evidence/hclk-route-gap.txt` records the whole of it, and three offline probes join the repository: `tools/chipdb-hclk-probe.py`, `tools/chipdb-hclk-tiles.py` and `tools/chipdb-hclk-trace.py`. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 37 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The target is an apicula chipdb gap, and it is specific: the interconnect that drives `HCLK_UNK571` and `HCLK_UNK581` is not modelled, so the HCLK network's span between the PLL's section and the CLKDIV's does not exist for nextpnr. Modelling it, from the vendor's `.dat` and `.fse` files the chipdb builder already parses, is what would give the TMDS bit clock a dedicated route; after that, re-place and check whether the three `hclk5` dedicated-routing failures are gone, which is offline and costs nothing, and only then spend a board cycle. The inferred link should be closed deliberately rather than assumed: a scope on the TMDS pair would show the jitter directly, and a build with the route restored would show the link holding. Do not re-walk the CLKDIV slot or the fabric lane entry, both refuted in sections 14 and 15, nor the lane selection and the 2x clock defect, both retired in entry 35; do not conclude anything about a wire from grepping the `.bba`, which is what the retraction above is for. The desktop patch consolidation recorded in `evidence/desktop-display-cycle.txt` section 7 remains deferred at the user's direction. Keep the power-cycle rule on every load.

#### Files Modified:

- tools/chipdb-hclk-probe.py
- tools/chipdb-hclk-tiles.py
- tools/chipdb-hclk-trace.py
- evidence/hclk-route-gap.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 38 COMMIT Unreleased 2026-10-09T14:11:42-07:00

#### Coming From:

Unreleased ed550df

#### Purpose:

Search for a route for the TMDS bit clock that does not depend on the unmodelled HCLK network, and take the desktop core to the board on the display half that does not need it.

#### Outcome:

Two searches for the bit clock's route were run and both are refuted by measurement, and the desktop core was then taken to the board on the half that does not need it, where it works. Six placement seeds were swept in parallel, one work directory each, and none removed the fallback: seeds 7, 11, 13 and 17 finished with 3, 4, 3 and 4 `Failed to route net 'hclk5'` respectively, alongside 943 on `clk` and one on `clk27` every time, while seeds 23 and 29 died outright with `ERROR: Net hclk5 has no route to the FCLK of u_hdmi.hdmi.serializer.gwSer0 (sink wire X181Y102/FCLKA)`. The divider's bel was the other knob that reaches the vendor's configuration rather than merely its seed, and the control answered it: across the eight runs that finished, the placer put `div5` on `X181Y81/CLKDIV_0`, `X181Y81/CLKDIV_2` and `X181Y81/CLKDIV_3` -- including the vendor's own `CLKDIV_0` -- and every one of them still failed `hclk5` 3 or 4 times, so the bel is not the variable. Pinning it is not possible in any case: `INS_LOC "div5" CLKDIV_0` and `CLKDIV_2` are rejected by every run with `ERROR: Unknown placement macro CLKDIV_0 in INS_LOC for cell div5`, because `INS_LOC` takes placement macros and only the PLLs have them. The turn to VGA came from reading those counts against the core's two display halves: `hclk`, the 74.25 MHz pixel clock that VGA is registered on, produced no dedicated-routing failure at all, while `hclk5`, the 371.25 MHz bit clock that only the TMDS serialisers need, produced 3 or 4 in every run. Reaching VGA needs the sockets declared, and the core's own README names the tested seating -- J1 on PMOD1 nearest the HDMI connector, J2 on PMOD0 -- which is `pmod0 = vga_j2` and `pmod1 = vga_j1`, word `0xc0 = 0x0230`; the first attempt here used the opposite order at `0x0320`, and the monitor locked, then reported `OUT OF FREQUENCY RANGE H:002kHz V250.0Hz` and dropped, repeatedly, because the declaration named the halves the wrong way round and the core drove each socket with the other half's personality. With the seating declared correctly, the vendor's own Gowin-built core -- preserved first as `/cores/console138k/desktop-vendor.bin`, 4,463,306 bytes -- produced a synced raster and the console on the same card, monitor, cable and declaration, leaving the bitstream as the only variable. The open build then did the same: `/cores/console138k/desktop-open.bin`, 4,463,286 bytes, the artifact recorded at `sha256 fadd00bab669a4a1c3a5d2e9029fb48823cff50bc8adf38d032f4ff6caab069d` with the repository's copy at `evidence/desktop-open.bin`, the card-side copy being identified by size and provenance rather than by hash because the TinyDesk shell carries no hash tool; `tangload` reported `Writing 4463286 bytes` and `core loaded`, `fpga` answered `core 84 answering on UART1 at 2000000 baud`, `tangini` read back `core 0x54 (ABI 1.1) has 0xc0 = 0x0230, as declared`, and `osd desk` reported `on, 135419 cells in 2747 rows sent, 0 refused`, which is the load-bearing number because the core accepted every cell of the layer pushed at it. The user then read the session's own output, including a marker naming the build, off the VGA monitor and photographed it. What this establishes is narrower than a working display and more useful: in an open-built bitstream the system clock path, the compositor, the register file, the raster generator and the 74.25 MHz pixel domain all work on silicon, so the HDMI defect is bounded to the serialiser half -- the OSER10s and `hclk5` -- which is where entries 36 and 37 had already put it from the receiver and from the chipdb, and this reaches the same place from the display side. It also further weakens entry 5's second suspect, the packer's option preamble: a bitstream carrying that same difference configures, runs, answers on UART1, takes the socket word, accepts every layer cell and drives a complete display, rather than behaving oddly. Four offline tools join the repository. `tools/sweep-hclk5-seeds.sh`, `tools/sweep-hclk5-parallel.sh` and `tools/sweep-clkdiv-variants.sh` run the sweeps, and `scripts/build-desktop-core.sh` drives synthesis, place-and-route and packing for this core end to end, the three steps the project had been running by hand; `scripts/pnr-desktop.sh` takes `PNR_WORK`, `PNR_CST`, `NEXTPNR_SEED` and `NEXTPNR_PLACER` passthroughs so a sweep can give each run its own directory, try a variant constraint and fix a seed without editing the tree, because without `PNR_WORK` parallel seeds overwrite each other's routed netlist and log. A run only counts here when nextpnr's own completion line is in its log, since an interrupted run has no route failures in it and reads as a perfect score. One workflow gotcha is recorded so it is not re-derived: the board's two-wire shell on `/dev/ttyACM0` produced a console feedback storm when driven with hand-rolled `termios`, the shell echoing fragments of its own ANSI-coloured prompt back into its own stdin as commands, while `pyserial` at 115200 on the same port is clean; the observation is recorded rather than the cause diagnosed. `evidence/desktop-vga-display.txt` records the declaration, the load, the sweeps and what the result does and does not establish. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 38 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The target is unchanged and now sharply bounded: `HCLK_MUX_GAMMA30`, the network input that would feed the divider, has no source modelled in apicula, so nextpnr cannot route `hclk5` into the HCLK network and falls back to fabric at 371.25 MHz, which is the jitter both the capture card and the monitor see; modelling that interconnect from the vendor's own `.dat` and `.fse` files is the fix. The acceptance test for it is offline and free, since this cycle has shown that neither the seed nor the bel produces a zero: sweep seeds and require zero `Failed to route net 'hclk5'` before any board cycle. Two things are owed behind it. The bitstream's option preamble should be closed rather than left as a standing suspect, because entry 5 raised it and nothing has yet compared the packer's options against the vendor's, and a display observable now exists to check changes against -- `desktop-open.bin` with `/tang.ini` declaring the VGA pair is a board test that costs one load. Do not re-walk the placement seed, the divider bel or the fabric lane entry, all refuted; do not try to pin a CLKDIV bel, which `INS_LOC` cannot express; and keep the power-cycle rule on every load along with the seating rule, `pmod0 = vga_j2` and `pmod1 = vga_j1` with J1 in the socket nearest HDMI, because a declaration that does not match the seating produces a synced raster and then an out-of-range drop rather than an obvious failure. The desktop patch consolidation recorded in `evidence/desktop-display-cycle.txt` section 7 remains deferred at the user's direction.

#### Files Modified:

- scripts/build-desktop-core.sh
- scripts/pnr-desktop.sh
- tools/sweep-clkdiv-variants.sh
- tools/sweep-hclk5-parallel.sh
- tools/sweep-hclk5-seeds.sh
- evidence/desktop-vga-display.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 39 COMMIT Unreleased 2026-10-09T14:53:10-07:00

#### Coming From:

Unreleased 39f6fa2

#### Purpose:

Reduce the console's card to project-built images by removing the Gowin-built desktop cores, after backing the card up to this workstation.

#### Outcome:

The card now carries only project-built images. Its vendor-built desktop family was obsolete because the desktop core is built by the open flow and drives a display, so the whole card was copied to this workstation and the Gowin desktop images were removed. The copy had to be file-level with the card out of the board, because there is no board-to-workstation path for card files: `tangput` is push-only, and `tools/tinytang_memdump.py` dumps regions the firmware's own `peek` allows, which is MCU memory rather than the FAT filesystem. The backup is `/home/vash/tang-sd-backup-2026-10-09`, 359 files and 1917 MB, and it was verified before anything was deleted: the name-and-size listings of source and backup are identical, and all 20 files under `/cores` are byte-identical by sha256. Five files were then removed, 22,459,358 bytes in total -- `desktop-vendor.bin` at 4,463,306, `desktop-lsrimux.bin` at 4,466,048, and `rollback/desktop-unaligned.bin`, `rollback/desktop-abi1.0.bin` and `rollback/desktop-abi1.1-countfault.bin`. That `desktop-vendor.bin` is the Gowin build is now confirmed rather than assumed, which also confirms entry 38's identification of the vendor control: it matches two local copies under `build/oled-terminal/` byte for byte at `sha256 4fcc62e6570805b4ea02fb7356c3344e7df90ad980bfe78c66475f1245439873`, both under a `reconstruct.*/impl/pnr/` path, which is where `gw_sh` writes, so the deleted file remains reproducible here as well as in the backup. Kept were the open core as both `desktop.bin` and `desktop-open.bin`, the phosphor family including `rollback/phosphortang-abi1.8.bin`, and the patched nestang as `nestang-desk.bin` and `nestang-menu.bin`; deliberately untouched were the BL616 firmware images, which are the board's RISC-V firmware rather than FPGA cores, along with `ble/bonds.bin`, the roms, the scripts and the `tang.ini` files. The card was then flushed and returned to the board, and the user reports that in two-wire mode the console and the desktop both work on it. Three consequences are recorded rather than acted on. Entry 38 names `/cores/console138k/desktop-vendor.bin` as the preserved vendor control and that path no longer exists on the card, the file now living only in the backup and in the local build tree, and because settled entries are not rewritten the disposition is recorded here instead. `/scripts/desktop-lsrimux.tdsh` is a dangling launcher for the removed image and was left in place because it is a script rather than a core, and `open-flow-test.fs` at the card root was left in place because it is a project artifact and not a Gowin build. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry is the only `.ai` change, and validated it as number 39 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The card is as intended and the display work's target is unchanged: the interconnect behind `HCLK_MUX_GAMMA30` is not modelled in apicula's chipdb, and requiring zero `Failed to route net 'hclk5'` across a seed sweep remains the offline acceptance test, as entries 37 and 38 set out. One consequence of this cycle has to be honoured before any further board comparison against the vendor core, because that file is no longer on the card: restore it with `cp /home/vash/tang-sd-backup-2026-10-09/cores/console138k/desktop-vendor.bin /run/media/vash/TINYTANG/cores/console138k/`, and its `sha256 4fcc62e6570805b4ea02fb7356c3344e7df90ad980bfe78c66475f1245439873` is what a board copy can be checked against. Two small decisions remain with the user, whether to remove the dangling `/scripts/desktop-lsrimux.tdsh` and whether to keep `open-flow-test.fs` on the card. Do not re-walk the placement seed, the divider bel or the fabric lane entry, all refuted; do not try to pin a CLKDIV bel, which `INS_LOC` cannot express; and keep the power-cycle rule on every load along with the seating rule for the VGA pair. The desktop patch consolidation recorded in `evidence/desktop-display-cycle.txt` section 7 remains deferred at the user's direction.

#### Files Modified:

- evidence/sd-card-prune.txt

#### Status:

- Build: N/A
- Deployment: PASS
- User Test: PASS

---

## 40 COMMIT Unreleased 2026-10-09T18:41:11-07:00

#### Coming From:

Unreleased 0ea360c

#### Purpose:

Explain why the console's socket declaration kept failing to reach the desktop core, and fix it where it actually went wrong.

#### Outcome:

The socket declaration was never reaching the core, and the reason was in the firmware. `tangload` printed `core loaded` and then, most of the time, nothing at all -- no `sockets declared` line -- and the core came up with `c0 = 0x0000`, so every VGA socket stayed released and the monitor stayed asleep. Reading the boot path in TinyTang settled it: `tdsh_bl616_run_until()` runs the card's `scripts/boot.tdsh` at shell start, `boot.tdsh` calls `tangload`, and on success `tangload` calls `tang_ini_core_loaded()`, which looks the loaded core's ID up in a table and requires `read_reg(REG_ABI, abi)` to succeed before it prints anything or writes the word. If that read misses, `socket_core_loaded()` returns nullptr and `tang_ini_core_loaded()` returns **silently**: no declaration, no message, nothing to see. And the read is a single shot. The function directly above it, `core_id()`, retries three times with 100 ms gaps and its own comment says why -- *"a core that has only just been configured may miss the first ask"* -- while `read_reg()` next to it had no retry at all, and the boot-time call runs immediately after programming, which is exactly the moment a miss is most likely. That also explains the asymmetry that had been misleading this session for hours: `fpga` uses `core_id()` and its three retries and nearly always answered, while `tangini` needs the ABI read and failed roughly one time in three, reporting `core 0x54 has no PMOD sockets` -- which is not a property of the core at all but a read that did not come back. Measured on the board, three consecutive reads of the same core gave the ABI line, then `no PMOD sockets`, then the ABI line again. The fix gives `read_reg()` the retry `core_id()` already had, and `write_reg()` with it, three attempts with a 20 ms gap; retrying the write is safe because the socket write is idempotent. It was built as `bbfbf4e-dirty.b3ba88e`, flashed with `tools/tinytang_flash.py` over the console, and after the power cycle the same read answered six times out of six where it had been failing one time in three, and the cold boot declared the sockets on its own. One thing this cycle cost, and it is recorded rather than glossed: two attempts at the flash were spent stalled because `tinytang_flash.py` is interactive -- it asks `install ... on /dev/ttyACM0? [y/N]` -- and both were run with their stdin from `/dev/null` and their output through a buffered `tail`, so the question and the wait were invisible from here and the process looked hung; `--yes` is the flag, and the flash process itself is upload, stage, commit, then **power-cycle to run**, with the board presenting as an FT2232 in between. The cycle's durable lesson is methodological and it has now been paid for twice: a single console reading, positive or negative, is not evidence on this link, and every conclusion from one was withdrawn. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry and the next are the only `.ai` changes, and validated it as number 40 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. The changes this entry describes are in TinyTang, not in this repository, which is why Files Modified is `None.` No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Commit the fix in TinyTang -- `ports/bl616/phosphor/pmod_sockets.cpp` is modified there and uncommitted, alongside a pre-existing dirty `THIRD_PARTY.md` and `tinydesk` submodule that are not this work -- and rebuild and reflash only if the file is touched again, since the running firmware is the fixed one. The same single-shot register read exists in `ports/bl616/phosphor/oled_link.cpp` and `ae350_play.cpp`; they were found while reading and deliberately not changed, because neither is in the path this cycle was about, and changing them would have widened the cycle. Do not re-derive the boot path: `tdsh_bl616_run_until` runs `scripts/boot.tdsh` once at shell start, `tangload` applies `/tang.ini` on success, and the table is `s_socket_cores` in `pmod_sockets.cpp`, keyed `0x50` at ABI 1.8 and `0x54` at ABI 1.0, both on register `0xc0`. And judge every future console result on repeated reads.

#### Files Modified:

None.

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: N/A

---

## 41 COMMIT Unreleased 2026-10-09T18:41:11-07:00

#### Coming From:

Unreleased 0ea360c

#### Purpose:

Find why the desktop core's bitstream configured the FPGA and produced no working core, and make the flow incapable of publishing one that does.

#### Outcome:

The flow had been publishing builds that failed their own timing report. `67e8d724` loaded, reported `core loaded`, and then produced nothing -- no UART answer, no raster -- on a card verified byte for byte, and the difference between it and the build that worked was not the source but the place-and-route: the build carried **ten hold violations** on the `clk` domain, with clock skew of up to -2.09 ns, and `scripts/pnr-desktop.sh` passes nextpnr `--timing-allow-fail`, so nextpnr reported them and the flow packed the netlist anyway, because nothing downstream ever read the report. Hold violations do not care about frequency: a register that can capture one edge early is a register that can come up in the wrong state, which is exactly how a dead keylink and a dead raster look from outside. TinyTang's Gowin recipe already refuses to publish a binary with any setup or hold violation, which is why the vendor's build has none. Underneath the violations is the clock: `clk`, the 21.477 MHz main clock out of `pll_nes`, fails dedicated routing for **all 943 of its sinks** and rides general fabric, because the database's clock network cannot span the die -- `tools/chipdb-hclk-tiles.py` shows 171 HCLK tiles, two per row at x=0 and x=181 with 180 unmodelled columns between them, and row 108 carrying a hole at x=12..36. That is the same gap `evidence/hclk-route-gap.txt` records for the TMDS bit clock, so the two display symptoms share one cause. What placement decides is therefore not whether the clock rides fabric but how much skew that costs, and that is measurable: eight seeds on the tree's own constraints gave 5 to 10 hold violations and never zero, but every failure originated at `X32Y108/MPLLCLKOUT0`, the `pll_nes` output, and the tree pins the PLLs through `ins_loc` macros of which there are exactly twelve -- four on row 108, all of them inside the gaps, and eight on the edges. The vendor's own place-and-route put `pll_nes` at `PLL_B[1]`, which is X32Y108, and Gowin's tool knows the real network where the open database does not, so the vendor's site is the worst one available here. Sweeping site against seed found it: `PLL_R[0]`, X177Y27, the site nearest the logic, which clusters around x=133..157, with seed 23, measures **zero setup and hold violations** with every clock passing its constraint, and `div5` lands on `CLKDIV_0`, the vendor's own slot, as a side effect. That build is `7b95d942` (4,492,268 bytes from `desktop.fs` `84915457`), the user installed it, and reports VGA coming up on every one of four power cycles. What this is not is a repaired clock network: all 943 fabric fallbacks remain, the result is clean by nextpnr's delay model, which is the model the vendor's flow trusts but is a model, and the board test is what settled it. The guarantee now lives in the flow rather than in anyone remembering to look: `scripts/build-desktop-core.sh` defaults `NEXTPNR_SEED` to 23 and runs `tools/pnr-timing.py` on the place-and-route log between routing and packing, exiting without packing if any clock failed its constraint or any setup or hold path violated. The new tool reads the log rather than nextpnr's JSON because the JSON carries `fmax`, `critical_paths` and `utilization`, and `critical_paths` holds the worst setup paths only -- hold violations appear in no structured field -- and its exit code is the acceptance criterion for a desktop-core bitstream, the same bar the vendor's recipe sets. `tools/sweep-timing-parallel.sh` is the sweep that found the placement, kept because the next one will need it. One trap is recorded because it cost time and will cost it again: `7b95d942` and the violating `67e8d724` are the same byte count, 4,492,268, because they are the same design placed differently, so nothing on the board's console can tell them apart and a build's identity has to be established on the host. This entry also corrects the log's own record: entry 36 dismissed the 943 `clk` fallbacks as harmless because the design still ran, and they are not harmless, they are the root of the skew. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed `core.md` was not changed and that this entry and the previous one are the only `.ai` changes, and validated it as number 41 of the active log with a conforming four-field header, six sections in canonical order, prose in Outcome and Next Steps, an allowed Status set, and no rewrite of settled history. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The target is unchanged and now better described: model the HCLK interconnect in apicula's chipdb, from the vendor's own `.dat` and `.fse` files the builder already parses, because that is what would let both the main clock and the TMDS bit clock reach the dedicated network instead of general fabric -- and HDMI is still dark for exactly that reason. The acceptance test for the clock is offline and now exists: `tools/sweep-timing-parallel.sh` requires zero violations, and the count of `Failed to route net 'clk'` falling from 943 is the direct measure of whether the network was modelled. Two things ride along. TinyTang's committed `fpga/desktop/desktop.cst` does not carry the PLL pinning at all -- the tree's copy does, along with the whole porting work, and all of it is uncommitted there, so the placement this cycle depends on lives only in a scratch tree and must be carried into the patch series before the next clean reconstruction. And the desktop patch consolidation recorded in `evidence/desktop-display-cycle.txt` section 7 remains deferred at the user's direction. Do not re-walk the placement seed alone, which never reached zero on the vendor's site, nor the CLKDIV bel, which `ins_loc` cannot express; do not identify a build from its size on the card; and keep the power-cycle rule on every load.

#### Files Modified:

- scripts/build-desktop-core.sh
- tools/pnr-timing.py
- tools/sweep-timing-parallel.sh
- evidence/desktop-timing-defect.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 42 COMMIT Unreleased 2026-10-09T19:31:32-07:00

#### Coming From:

Unreleased d69ab3c

#### Purpose:

Diagnose the VGA vertical stripes that appeared after the timing placement change by checking the actual clock constraints and comparing an identical-routing solid-white image on the board.

#### Outcome:

The user's Dell E772c shows a repeatable data-dependent defect: the original desktop has vertical dark lines, a constant-white derivative is clean, and restoring the original brings the lines back, with a power cycle before each load. The baseline routed netlist was recovered from `/tmp/pllseed/PLL_R_0_-23/pnr.json`, preserved under `build/vga-diagnostic/baseline/`, and repacked byte-identically to the running `.fs` at `84915457d3dcab4103d2d8f441ad351af639cd96beb993c6b3841d00cc9c8f56`. `tools/make-vga-solid.py` changes only sixteen LUT INIT values, fifteen dedicated RGB register inputs and their shared synchronous clear, proving that all connections, BELs and routes remain intact; its white `.bin` is `bbccefcb2c7002a1bde909d5ad870f9736a94ec9bcffcb91401c2a09f83e820c`, 4,492,268 bytes. Both white and the preserved baseline `7b95d942925497e9a63267ae5d979dca3eb5e4367bc08c68a5a64bbdcb0f077b` were staged at separate card paths, loaded successfully, and checked with three consistent core-ID/socket read-back pairs each; the original desktop is restored and the boot image is preserved. The exact baseline report exposed a verification gap in entry 41's acceptance claim: the post-IBUF board clock and the pixel clock were both checked at nextpnr's default 12 MHz. The routing script now appends primitive-pin constraints for 50 MHz, 27 MHz and 74.25 MHz, refusing changed divider recipes, and the build gate requires the reported 50 MHz board, 74.25 MHz pixel and existing 21.49 MHz main constraints. Corrected-clock routing reproduced the baseline connections, parameters, BELs and routes exactly, with zero setup/hold violations and modeled maxima 129.82, 115.83 and 74.97 MHz respectively, so the constraint correction changes verification rather than the image. The pin-inspection hook completed on that same routing; its structural interconnect-only RGB/raster cones span 4.002 to 7.340 ns through three combinational stages, excluding LUT, clock-to-Q and board delays and including possible inactive declaration/flip alternatives, which is not a demonstrated violation. The existing source video regression passed all 1,237,500 VGA raster pixels and 921,600 visible HDMI pixels against an independent reference. These results leave both pixel-generation and switching/output-path effects possible: a clean constant does not establish correct RGB transitions, and the stripe defect is not fixed. `evidence/desktop-vga-stripes.txt` preserves the artifacts, commands, results and limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that only this appended entry changed there and that `core.md` and settled history are intact, and validated sequential numbering, the four-field header, six canonical sections, prose, allowed Status values and the 42-entry capacity. No new third-party source or intellectual property was introduced.

#### Next Steps:

Separate RGB register data from its shared clear, or drive a known changing pixel pattern while bypassing the compositor, to distinguish pixel generation from transition timing before selecting a hardware fix; do not repeat the flat-white test or treat the former 12 MHz check as proof of a slow pixel clock. Preserve the baseline for comparisons and power-cycle before loads. The missing HCLK interconnect, HDMI failure, uncommitted TinyTang socket-retry fix and deferred desktop patch consolidation remain open, and no FPGA RTL was changed in this cycle.

#### Files Modified:

- scripts/build-desktop-core.sh
- scripts/pnr-desktop.sh
- tools/desktop-clock-constraints.py
- tools/inspect-vga-routing.py
- tools/make-vga-solid.py
- tools/pnr-timing.py
- evidence/desktop-vga-stripes.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 43 COMMIT Unreleased 2026-10-09T19:44:44-07:00

#### Coming From:

Unreleased 179f7ba

#### Purpose:

Test known changing RGB data with the original desktop routing while bypassing compositor dependencies to narrow the VGA vertical-line defect.

#### Outcome:

The user's Dell E772c displays the eight-pixel green/red diagnostic bands cleanly, and restoring the exact original desktop brings the vertical lines back. `tools/make-vga-pattern.py` changes only seventeen LUT INIT values in the preserved baseline routed JSON: the final glyph selector passes an already-routed registered coordinate bit, fifteen colour muxes select fixed colours, and the shared RGB synchronous clear is disabled. The cell/font/colour dependencies are bypassed while the pipeline registers, clocks, VGA blanking, connections, BELs and routes remain intact, with exact deep comparison enforcing that boundary. Packing produced `92fda658a2adafa1490fdd237196db382c896653474e6a63871325b7f773c386`, 4,492,268 bytes, staged separately as `/cores/console138k/desktop-vga-bands8.bin`. Regeneration, exhaustive selector truth-table checks, colour-function checks across 1,280 horizontal positions and all ignored colour inputs, corrupted-selector and cross-clock refusals, Python compile and whitespace checks passed. The user power-cycled before both loads; each completed and returned three consistent core-ID/socket pairs at core 84, ABI 1.1 and word 0x0230. The baseline `7b95d942925497e9a63267ae5d979dca3eb5e4367bc08c68a5a64bbdcb0f077b` is running again with `osd desk on`, and the user confirms the desktop and original lines returned; the normal boot image is preserved. This extends entry 42 by showing that this downstream path can display these particular RGB transitions cleanly, leaving the bypassed data dependencies and shared clear as suspects without ruling out every data-dependent output effect or claiming a fix. `evidence/desktop-vga-pattern.txt` records the isolation, reproduction and limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed only this appended entry changed there and that `core.md` and settled history remain intact, and validated sequential numbering, the four-field header, six canonical sections, prose, allowed Status values and the 43-entry capacity. No FPGA RTL or new third-party source was introduced.

#### Next Steps:

Propose an identical-routing original-desktop control that disables only the shared RGB synchronous clear, retaining the original pixel data functions, to distinguish clear/alignment effects from the data path before selecting a repair. The changing-band and flat-white comparisons are complete and should not be repeated without new evidence. Preserve the baseline and require a fresh power cycle for each load; the missing HCLK interconnect, HDMI failure, uncommitted TinyTang socket-retry fix and deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/make-vga-pattern.py
- evidence/desktop-vga-pattern.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 44 COMMIT Unreleased 2026-10-09T19:50:01-07:00

#### Coming From:

Unreleased 3a3f107

#### Purpose:

Disable only the shared RGB synchronous clear while preserving original desktop data and routing to test its contribution to the VGA vertical lines.

#### Outcome:

The user reports that the vertical lines remain unchanged with only the shared RGB clear disabled. `tools/make-vga-clear.py` changes exactly one LUT INIT in the preserved baseline routed JSON, `u_hdmi.wide_on_rr_LUT2_I1` at `X158Y70/LUT4` from `0111` to `0000`, retaining all pixel data functions, registers, clocks, VGA blanking, connections, BELs and routes. The tool verifies fifteen synchronous-clear RGB registers on one clock, refuses unrelated clear users or a changed original clear function, and restores the old INIT in memory to demand exact equality with the input. Regeneration, the one-property comparison, all four clear truth-table addresses, unrelated-user/wrong-INIT/asynchronous-register refusal checks and Python compilation passed. Packing produced `cb7bb7872d65b09b4ef74730e85581e0da2d6d1176fc85b09795f0915d550024`, 4,492,268 bytes, uploaded separately as `/cores/console138k/desktop-vga-no-clear.bin`; no synthesis or rerouting occurred. The user power-cycled before the diagnostic load and the baseline restoration, both completed with three consistent core-ID/socket pairs at core 84, ABI 1.1 and word `0x0230`, and `osd desk on` was applied. The original baseline `7b95d942925497e9a63267ae5d979dca3eb5e4367bc08c68a5a64bbdcb0f077b` is running again; restoration was verified from the console without requesting another visual result for that unchanged image. Combined with entries 42 and 43, this shows disabling the clear alone does not improve the defect and directs the next investigation toward original glyph/colour data dependencies, without ruling out effects from finer RGB transitions or proving a particular fault. `evidence/desktop-vga-clear.txt` preserves the controlled result, artifacts, reproduction and limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed only this appended entry changed there and that `core.md` and settled history remain intact, and validated sequential numbering, the four-field header, six canonical sections, prose, allowed Status values and the 44-entry capacity. No FPGA RTL or new third-party source was introduced.

#### Next Steps:

Propose a control that forces only glyph selection to background while retaining original cell background colours, the pixel pipeline, clear and routing, to see whether the lines persist without glyph selection; a clean result would still require distinguishing data correctness from reduced RGB transitions before choosing a repair. The clear-only test is complete and did not fix the defect. Preserve the baseline and require a fresh power cycle before every FPGA load; the missing HCLK interconnect, HDMI failure, uncommitted TinyTang socket-retry fix and deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/make-vga-clear.py
- evidence/desktop-vga-clear.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 45 COMMIT Unreleased 2026-10-09T20:09:43-07:00

#### Coming From:

Unreleased 2cdd365

#### Purpose:

Test an intermediate constant grey and, if clean, two-pixel grey transitions with identical routing to check differences the full-brightness VGA controls had not exercised.

#### Outcome:

Both grey controls lack the original black vertical lines on the user's Dell E772c. The existing solid-image helper generated neutral `7f7f7f`, truncated to registered RGB `787878` and VGA channel code `0111`; the active theme was not established, so the shade is not claimed to match the current window background. The user reports that this constant grey is clean. The pattern helper now supports two-pixel bands through one additional dedicated LUT already in the glyph-selector cone, refuses intermediate paths with unrelated users, and preserves the original eight-pixel image exactly. Alternating `7f7f7f` and `808080` produces VGA codes `0111` and `1000`, exercising opposite transitions of the upper bit and lower three. The user saw a solid-looking grey screen and explicitly confirmed that the original black lines were absent; the adjacent grey bands were not resolved visually, so this is not a measured waveform or visual verification of each transition. Exact deep comparisons enforce sixteen INIT-only changes for constant grey and eighteen for the fine pattern, with all connections, BELs and routes retained. Regeneration, exhaustive selector/input truth tables, actual colour-function checks across 1,280 positions and all ignored fg/bg inputs, shared-intermediate refusal and Python compilation passed. The separately staged binaries are `c77c5a3934efd60a55b45f9814a12e9ac84f75255c881227bd3174a989e9fc74` at `/cores/console138k/desktop-vga-grey.bin` and `f32c76ab19a9d12853c11c1188488aed3f174031a582db82d768a9110efb22c0` at `/cores/console138k/desktop-vga-grey-bands2.bin`, both 4,492,268 bytes. The user power-cycled before each diagnostic load and baseline restoration; all three loads completed and returned three consistent core-ID/socket pairs at core 84, ABI 1.1 and `0x0230`. The exact original baseline is running again with `osd desk on`, and the boot image is preserved. In response to the user's doubling hypothesis, source review confirms that the 640x360 desktop repeats pixels horizontally and vertically on the 1280x720 raster, without intentional black gaps, and routed RGB register enables are constant VCC rather than alternate-pixel strobes. The results narrow the observed failure but do not establish every colour/transition or identify a repair. `evidence/desktop-vga-grey.txt` preserves reproduction, artifacts and limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed only this appended entry changed there and that `core.md` and settled history remain intact, and validated sequential numbering, the four-field header, six canonical sections, prose, allowed Status values and the 45-entry capacity. No FPGA RTL or new third-party source was introduced.

#### Next Steps:

Compare actual mapped font/colour selection and coordinate alignment with the expected repeated pixel pairs before choosing another hardware change, retaining the distinction between source simulation, routed truth functions and packed hardware behavior. The constant-grey and fine-grey comparisons are complete; intended 2x scaling does not itself explain black columns, and the unresolved visual distinction between the two fine greys must not be treated as direct proof of their waveform. Preserve the baseline and require fresh power cycles for loads; the missing HCLK interconnect, HDMI failure, uncommitted TinyTang socket-retry fix and deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/make-vga-pattern.py
- evidence/desktop-vga-grey.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 46 COMMIT Unreleased 2026-10-09T20:44:06-07:00

#### Coming From:

Unreleased 0294fbd

#### Purpose:

Investigate the VGA timing-placement regression by explicitly distributing the main PLL clock through the modeled global clock network and preserve the failed hardware result for handoff.

#### Outcome:

The CLOCK/BUFG plus static CLK0 DCS candidate passes modeled timing and packing but fails hardware: after a fresh user-confirmed power cycle, tangload reports core loaded and all three FPGA identity requests receive no UART1 response, and the user later reports that the installed core will not boot. The deterministic helper splits only the main PLL output and adds the distribution cell/net; renderer logic and clock recipes remain unchanged, while placement/routing is rerun at seed 23 with the baseline CST and actual-frequency constraints. Final maxima are 126.55 MHz at 50 MHz, 121.88 MHz at 74.25 MHz and 79.83 MHz at 21.49 MHz, with zero setup/hold violations and no main-clock fabric fallbacks, although five clk27/hclk5 warnings remain. This qualifies entry 41's broad main-clock routing explanation as an incomplete account of the model; successful modeled global routing does not prove a functioning physical clock or resolve HDMI. The failed binary is `3f8704bb97b707e0a6accbb595d409cbc6766ac73bc1e6c7ef46f88f4fb0363a`, 4,526,774 bytes, and its text bitstream is `f1b865c513f90b4320a27777c1fccf1c4023fa2d4f30ddfc05ca18e26fe92739`, 36,239,160 bytes. The user stopped the proposed baseline restoration, then explicitly directed replacement of `/cores/console138k/desktop.bin` and `desktop.fs` without starting the core; both transfers acknowledged exact sizes and the directory listing agreed, with no agent load/start during that replacement. No restoration was performed, and the baseline remains separately staged and preserved locally. The build scripts still select this failed experimental DCS path, which is recorded rather than presented as a working default. `evidence/desktop-clock-distribution.txt` preserves the current card state, tool revisions, reproduction, serial results, artifact identities, limits and recovery context; exact input regeneration, refusal/gate checks, Python compilation, shell syntax and whitespace checks passed. No new third-party source, firmware change or edits to TinyTang/Tang-Phosphor were introduced. The core-syntax audit re-read the directives and syntax, inspected the complete `.ai` diff, confirmed that only this appended entry changed and that `core.md` and settled history remain intact, and validated the header, six sections, prose, Status values, sequential numbering and 46-entry capacity.

#### Next Steps:

Hand off the failed installed image and experimental build integration for investigation of the actual DCS clock selection, routing and packed fuses; root cause remains unproved, and UART failure alone does not establish a stopped clock. Resume hardware work only in a subsequent user-directed cycle, preserve the separately staged baseline and require a fresh confirmed power cycle before any recovery load. Do not repeat the completed colour-pattern controls or accept clean STA as hardware success; eventual acceptance requires working FPGA identity, clean normal VGA and stable sync as well as valid timing. The separate HDMI HCLK failure, existing dirty TinyTang socket-retry changes and desktop patch consolidation remain open.

#### Files Modified:

- scripts/build-desktop-core.sh
- scripts/pnr-desktop.sh
- tools/desktop-clock-distribution.py
- tools/pnr-timing.py
- evidence/desktop-clock-distribution.txt

#### Status:

- Build: PASS
- Deployment: FAIL
- User Test: FAIL

---

## 47 COMMIT Unreleased 2026-10-09T21:08:43-07:00

#### Coming From:

Unreleased 4364a8c

#### Purpose:

Establish whether a clean timing report actually proves the desktop core's clocks work, and make the flow refuse to publish a bitstream whose clocks are not on the dedicated network.

#### Outcome:

The user asked, after two "good core" claims that failed on hardware, whether the flow is checking the clocks for real and whether there are more unmodelled routes than the 943 already known, and the answer is measured rather than argued: the gate was inverted. Run with the build script's own arguments, the existing `tools/pnr-timing.py` fails the baseline that boots VGA (`build/vga-diagnostic/timed/nextpnr.log`, `84915457...`) and passes the DCS build that did not boot (`3f8704bb...`), because it required only `clk` to be dedicated and the DCS transform moved exactly that one clock. The 943 is one net's sinks and not 943 nets: `clk`'s 943 flip-flops fall back to fabric, while the same log shows `hclk5` (four sinks), `clk27` (one) and the 74.25 MHz `desktop_sockets.pixel_clk` on global resources -- the last carrying no warning at all, and present in the good build too, so the count is neither complete nor a bound. Four changes follow. The new `tools/clock-route-inventory.py` inventories every clock net and exits non-zero unless all are dedicated, with no report-only mode; `scripts/build-desktop-core.sh` splits the gate into a hard setup/hold gate with no override and a topology gate that refuses to pack unless `ALLOW_UNVERIFIED_CLOCK=1`, which bypasses only the topology gate and labels the build unverified; `scripts/pnr-desktop.sh` makes the static-DCS transform opt-in because it produced the non-booting image; and `tools/pnr-timing.py` now also rejects a clock that reports `routed but not connected end to end`, which closes a hole where a partly routed clock that later printed `was routed.` was called dedicated. The integrated flow was run end to end: with the DCS transform off and the override set it produced `desktop.fs` `84915457d3dcab4103d2d8f441ad351af639cd96beb993c6b3841d00cc9c8f56`, byte-identical to the preserved VGA baseline, and without the override the same build routed, passed the hard gate, and was refused at the topology gate with exit 1. For the root gap, the new `tools/chipdb-hclk-gaps.py` measures the chipdb's HCLK pips and finds 171 tiles, 105 at the die edges and 66 on row 108, and 876 wire names of which 236 are consumed but never driven and 316 are driven but never consumed, with the input-mux wires the prior evidence named (`HCLK_UNK571`, `581`) confined to a single tile rather than spanning; one negative result is recorded because it refutes the simplest story, since by shared wire name the tiles form a single connected component, so the interconnect is not grossly absent and the modelling work is a specific path. Every result is offline and reproducible from the logs and chipdb already present, and no hardware was touched. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 47 of the active log and a count within the 100-entry limit. No FPGA RTL, no firmware and no third-party source was changed; the apicula fork's chipdb was read, not modified.

#### Next Steps:

Restore the board before any hardware test, since the card still carries `3f8704bb...` at `/cores/console138k/desktop.bin` and `desktop.fs`, the preserved `84915457d3dcab4103d2d8f441ad351af639cd96beb993c6b3841d00cc9c8f56` baseline is the restoration source, and the SD card and serial port must be attached first. Then close the root gap the inventory located: model the HCLK interconnect the chipdb leaves undriven, the 236 consumed-but-unfed wire names, beginning with the input mux at `(81,181)`, from the vendor `.dat`/`.fse` the builder already parses, and use `tools/clock-route-inventory.py`'s count of non-dedicated clocks falling to zero as the acceptance measure, since an offline pass means nothing until that count reaches zero. Do not re-run the completed colour-pattern or DCS controls, do not treat a gate pass as hardware acceptance, and do not identify a build by its size on the card. The VGA vertical-line defect, the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- scripts/build-desktop-core.sh
- scripts/pnr-desktop.sh
- tools/clock-route-inventory.py
- tools/chipdb-hclk-gaps.py
- tools/pnr-timing.py
- evidence/clock-topology-verification.txt

#### Status:

- Build: PASS
- Deployment: NOT RUN
- User Test: NOT RUN

---

## 48 COMMIT Unreleased 2026-10-09T21:20:57-07:00

#### Coming From:

Unreleased 071f7ca

#### Purpose:

Restore the non-booting board to the preserved baseline and test whether the chipdb's skipped inter-HCLK bridge cells are what keep the desktop core's clocks off the dedicated network.

#### Outcome:

The user attached the Tang and directed both the restore and the first modelling experiment. The card's boot path loads `/cores/console138k/desktop.bin`, which held the non-booting DCS build (`3f8704bb...`), so it was replaced over the console with `tools/tinytang_put.py` from the preserved baseline: `desktop.bin` from `7b95d942925497e9a63267ae5d979dca3eb5e4367bc08c68a5a64bbdcb0f077b` (4,492,268 bytes) and `desktop.fs` from `84915457d3dcab4103d2d8f441ad351af639cd96beb993c6b3841d00cc9c8f56` (35,962,597 bytes), each acknowledged by `tangput` and confirmed by size in the card listing, and after the user's power cycle the restored core answered three times out of three as `core 84 answering on UART1 at 2000000 baud`, so the board is back on the baseline. The modelling work then established that the model can be changed and measured without rebuilding nextpnr, because the architecture is a runtime `.bin`: regenerating the chain reproduced the recorded hashes exactly, chipdb `57a1c2a5...` to `.bba` `4293aa93...` to `.bin` `959b6ba5...`, so a chipdb edit is testable in about two minutes offline. Reading `gw5_make_hclk_pips` found two candidate defects: the inter-HCLK pip branch is dead code, because its `elif srcid in range(hclk_off, ...)` sits inside the `if srcid < hclk_off:` that contradicts it, and the five inter-HCLK bridge cells are skipped because `gw5_hclk_idx` returns -1 for them while the comment beside it claims that loses nothing. Both were changed in the fork and measured. Fixing the dead branch alone took the chipdb to `6024616c...`, and the routed log still read `948 warnings, 0 errors` with the same 943 `clk` fabric fallbacks and an inventory identical to the baseline; admitting the bridge cells took it to `9ed2b1b9...` and moved the wire count from 876 to 1000 and the tile count from 171 to 176 but left the spanning-wire count at exactly 132, so no new cross-tile connectivity appeared. The changes add pips only inside tiles that already carried those wires, which is why the router's behaviour is unchanged, and the hypothesis is refuted: adding intra-tile HCLK pips cannot help, because the model's count of wires that span two tiles is what bounds a route and it did not move. The fork, the regenerated chipdb and the runtime `.bin` were then restored byte-for-byte to `4281068`, `57a1c2a5...` and `959b6ba5...`, and nothing was pushed to the fork. `evidence/hclk-bridge-experiment.txt` records the measurements, the reverted change and the limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 48 of the active log and a count within the 100-entry limit. No FPGA RTL or firmware was changed, and the only third-party edit was transient and is fully reverted.

#### Next Steps:

The next modelling attempt must create a wire that actually spans two tiles, because a frozen spanning count of 132 is exactly what made both changes inert; the evidence to follow is `evidence/hclk-route-gap.txt`, which locates the divider's input mux whose feed wires (`HCLK_UNK571` and `581`) are confined to tile `(81,181)`, and the router's own failing route `X1Y81/MPLLCLKOUT0 -> X181Y81/CLKDIV_I33`. Take the routed inventory as the acceptance measure before trusting the spanning proxy again, since the proxy has now agreed with the router once and disagreed with it zero times, and do not repeat the bridge-cell or dead-branch changes. The user should report the restored board's display before the next hardware cycle; the VGA vertical-line defect, the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open; and any further fork change should be reverted unless the routed inventory improves.

#### Files Modified:

- evidence/hclk-bridge-experiment.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: NOT RUN

---

## 49 COMMIT Unreleased 2026-10-09T21:31:33-07:00

#### Coming From:

Unreleased 6a172b5

#### Purpose:

Replace the all-dedicated clock gate that no build can satisfy with a regression check against the hardware-proven build's own recorded clock topology.

#### Outcome:

Entry 47's gate `2c` demanded that every clock be dedicated, and this cycle established that no build on record can satisfy it, so it was replaced with a regression check and the plain flow works again without an override. The probe found why: the fabric PLL output does exist as a `PLL_O` node (`MPLL4CLKOUT0` at tile `(27,177)`), but **no clock pip anywhere on the device is sourced from a PLL output wire**; the clock plane's PLL-class inputs are a different family, `BLPLL0CLK0..3`, at the central bridge `(54,88)/(54,93)`, and nextpnr states the consequence itself, `no clock gate reaches both its source and its loads`. A die-wide clock therefore cannot be dedicated in this model, which is why the baseline has `clk` on fabric for 943 sinks, `hclk5` 4 and `clk27` 1 with the 74.25 MHz pixel clock on global resources, and why even the DCS build kept the pixel clock global-only. `tools/clock-route-inventory.py` now records each clock net's binding as a profile (`--write-profile`) and fails only on regression against it (`--compare`), the recorded profile being `evidence/desktop-clock-profile.json` taken from the build that reproduces the hardware-proven `.fs`; `scripts/build-desktop-core.sh` gate `2c` runs that comparison, prints the whole topology and writes it to `.open-pnr/clock-topology.txt`, and stops only when a clock that was better has become worse, with `ALLOW_UNVERIFIED_CLOCK=1` still forcing a pack. Verified: the preserved baseline and the DCS logs both pass, the CLOCK-only log now fails with `clk` fallbacks 943 to 2829 and partially connected, and a plain build with no override set passes 2b and 2c and produces `84915457d3dcab4103d2d8f441ad351af639cd96beb993c6b3841d00cc9c8f56`, the baseline byte-for-byte. The same log answered entry 46's open question about the BUFG: with one inserted the net's source becomes `X91Y9/CLK1`, the partial-route line fires, and the router falls back for the same reason, so clock insertion does not fix the source-to-load span and the real lead is gate coverage. One limit is recorded rather than glossed: this gate would NOT have caught the DCS build, whose `clk` improved to dedicated and still did not boot, so acceptance remains hardware only. `evidence/clock-topology-regression-gate.txt` records the measurements and limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 49 of the active log and a count within the 100-entry limit. No FPGA RTL, no firmware and no third-party source was changed; the apicula fork and its chipdb were read, not modified.

#### Next Steps:

Target gate coverage rather than clock insertion or spanning pips, since the concrete lead is nextpnr's own `no clock gate reaches both its source and its loads` and the question of why the plane's gates are quadrant-local while the desktop's clock is die-wide; do not repeat the spanning/bridge, all-dedicated or BUFG-insertion attempts. Regenerate `evidence/desktop-clock-profile.json` deliberately if a change to the clock topology is intended, rather than passing the gate by accident, and do not treat a passing 2c as hardware acceptance. The board remains on the restored baseline; the VGA vertical-line defect, the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open, and any experimental bitstream that is loaded should be followed by a fresh power cycle and repeated console reads.

#### Files Modified:

- scripts/build-desktop-core.sh
- tools/clock-route-inventory.py
- evidence/desktop-clock-profile.json
- evidence/clock-topology-regression-gate.txt

#### Status:

- Build: PASS
- Deployment: NOT RUN
- User Test: NOT RUN

---

## 50 COMMIT Unreleased 2026-10-09T21:36:14-07:00

#### Coming From:

Unreleased 703b00b

#### Purpose:

Record that the fabric clock fallback predates the desktop core and identify the mechanism that the early clock-smoke cycle left unexplained.

#### Outcome:

The user asked whether the clock trouble traces back to the project's own origin, having started the toolchain with the simplest design they could think of -- a blinking LED -- and the record confirms it. Every early bring-up log fails dedicated routing for its PLL-derived clocks while the raw input clock stays dedicated: `clock-smoke` reports 75 fallbacks on `clk27`, 74 on `clk_nes` and 1 on `hclk5`, with `hb_sys.clk` the only dedicated clock and `hclk` on global resources only; `clock-smoke-fix` reports 72, 71 and 1; `clock-smoke-repro` reports 75, 74 and 1; and `clock-smoke-panel` reports 151, 150 and 1 with `brd.clk` the only dedicated clock. The project knew and named it at the time, `evidence/clock-smoke-heartbeat.txt` calling it the usual fallback and `evidence/clock-smoke-panel.txt` section 5 recording that it is placement-dependent, that an unrelated I/O change can make it fail, and that it is the display's failure in miniature while remaining unexplained in mechanism. Cycle 48 supplies that mechanism: no clock pip anywhere on the GW5AST-138C is sourced from a PLL output wire, so a PLL clock always rides fabric and whether its fabric route reaches the CLKDIV is whatever placement gives it, which is also why the DCS build could force a dedicated path that the model accepts and the silicon does not implement. One correction to the framing is recorded because it changes the target: the `clk` loads on the proven baseline are not die-wide but occupy X118..179 and Y41..85 with the source at X177Y27, a single region straddling the clock plane's half boundary, so the operative property is span rather than size. `evidence/clock-fabric-fallback-origin.txt` carries the counts, the quotations and the limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 50 of the active log and a count within the 100-entry limit. This is a documentation-only cycle; no build, deployment or user test applied, and no FPGA RTL, firmware or third-party source was changed.

#### Next Steps:

Aim the next attempt at the half-boundary span rather than at a die-wide clock network: the source sits in the top half and most loads in the bottom half of the plane over roughly sixty columns and forty-five rows, and the question to answer is why no gate covers both. Do not repeat the spanning/bridge, all-dedicated or BUFG-insertion attempts. The board remains on the restored baseline; the VGA vertical-line defect, the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open, and any experimental bitstream that is loaded should be followed by a fresh power cycle and repeated console reads.

#### Files Modified:

- evidence/clock-fabric-fallback-origin.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 51 COMMIT Unreleased 2026-10-09T21:38:26-07:00

#### Coming From:

Unreleased 8577e04

#### Purpose:

Measure how far each clock gate of the GW5AST-138C model reaches, to decide whether a gate could cover both the main clock's source and its loads.

#### Outcome:

The lead recorded in the previous cycle was that `nextpnr/himbaechel/uarch/gowin/globals.cc` decides a clock's fate by walking every clock-buffer bel until one gate reaches both the net's source and its loads, and the measurement of that reach does not agree with the router. The new `tools/clock-plane-reach.py` builds the plane graph from the chipdb alone, using pips for connections inside a tile and nodes for the same net across tiles, and finds 48 clock-gate sites split sharply: 16 reach about 19,620 of the 19,621 tiles, the whole die, and do so through exactly two wires, `CLK1` at twelve sites and `CLK2` at four; the other 32 reach only their own tile, and which of a site's two clock wires is the wide one is per-site rather than uniform, so at `(17,0)` it is `CLK2` that spans and at `(26,181)` it is `CLK1`. Against that, nextpnr reports `no clock gate reaches both its source and its loads` in every log, so the two accounts cannot both be right: either the BFS is more permissive than nextpnr because it applies none of its four pip filters, or the binding rule in `globals.cc`, which skips any gate wire another net has already taken, is doing the work. That second reading is a real lead, because if only `CLK1` and `CLK2` are die-wide and the desktop core has several clocks wanting one, the first net to bind the wide wire takes it and the rest fall back by contention rather than by absence, which would also explain why `keyboard_link.clk` routes dedicated while `clk` does not and why moving the PLL site changed nothing; it is a hypothesis, not a result, and nothing in this cycle establishes it. No model, script or design file was changed, so this is a measurement cycle and every status is not applicable. `evidence/clock-plane-gate-reach.txt` records the method, the split, the discrepancy and the limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 51 of the active log and a count within the 100-entry limit. No FPGA RTL, firmware or third-party source was changed, and the apicula fork and its chipdb were read, not modified.

#### Next Steps:

Close the discrepancy before drawing anything from it, since the model's reach and the router's verdict cannot both stand: either re-run the reachability BFS with nextpnr's own pip filters applied, or, more directly, read a routed netlist and see which gate wire each clock actually bound and whether `CLK1` and `CLK2` are consumed by the clocks that did route. If contention for the two die-wide wires is the mechanism, the design-level answer is fewer clocks wanting a die-wide wire rather than more model, and that would be a change to propose to the user rather than to make. Do not repeat the spanning/bridge, all-dedicated, BUFG-insertion or PLL-site attempts, and do not treat any offline pass as hardware acceptance. The board remains on the restored baseline; the VGA vertical-line defect, the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/clock-plane-reach.py
- evidence/clock-plane-gate-reach.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 52 COMMIT Unreleased 2026-10-10T06:31:30-07:00

#### Coming From:

Unreleased 40dad80

#### Purpose:

Read the routed netlist to settle whether the design's clocks contend for the two die-wide gate wires, and to resolve the disagreement between the reach measurement and the router.

#### Outcome:

The routed design refutes both the contention lead and the previous cycle's reach measurement. The new `tools/clock-wire-dump.py` post-route hook walks `ctx.nets` and prints every wire each clock net holds, stringifying the WireId as `X#Y#/WIRE` and the hop through the entry's PipMap; counts of `X#Y#/CLK1` and `X#Y#/CLK2` wires are `clk` 432 of 1666 wires spanning X118..179 and Y27..85, `desktop_sockets.pixel_clk` 509 of 930 spanning X88..181, `keyboard_link.clk` 191 of 340, `hclk5` 2 of 75 and `clk27` 0 of 10, so every clock except `clk27` uses the clock wires heavily and nothing is starved by a first taker, which refutes the contention lead outright. The same data shows the reach measurement was wrong in precisely the way its own evidence file flagged as possible: `tools/clock-plane-reach.py` treated the wire name `CLK1` as one net and let the BFS step between every tile mentioning it, where the routed design shows those are per-tile wires sharing a name, 432 of them in `clk` alone, so its "16 gate sites reach the whole die" was an artefact of name-sharing and nextpnr was right. The tool is retained with that refutation written into its docstring rather than deleted, and its reach numbers must not be used. What this leaves is narrower than gate reach and gate contention: `clk` is demonstrably on clock wires across its own extent and nextpnr still logs 943 failed dedicated routes for it, with `'clk' net was routed but not connected end to end; leaving it to the router`, so the difference is between what the dedicated router requires and what the ordinary router then provides. No model, script or design file was changed beyond the new hook and the docstring warning, so no build, deployment or user test applies. `evidence/clock-wire-dump.txt` records the method, the counts, the refutation and the limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 52 of the active log and a count within the 100-entry limit. No FPGA RTL, firmware or third-party source was changed, and the apicula fork and its chipdb were read, not modified.

#### Next Steps:

Ask what `route_clk_net` requires that this route does not satisfy, since `clk` already holds 432 clock wires and the problem is the dedicated router's criterion rather than reaching the plane; read the two router entry points in `nextpnr/himbaechel/uarch/gowin/globals.cc` before writing anything against them. Do not reuse `tools/clock-plane-reach.py`'s numbers, and do not repeat the spanning/bridge, all-dedicated, BUFG-insertion, PLL-site or contention attempts. The board remains on the restored baseline; the VGA vertical-line defect, the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/clock-wire-dump.py
- tools/clock-plane-reach.py
- evidence/clock-wire-dump.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 53 COMMIT Unreleased 2026-10-10T07:30:14-07:00

#### Coming From:

Unreleased 1177d74

#### Purpose:

Find a known-good VGA build to compare the vertical-line defect against, and use it to close off the mode and placement theories and name a suspect.

#### Outcome:

This cycle gives the vertical-line defect its first known-good artefact and ends with one named suspect. `evidence/desktop-open.bin`, sha256 `fadd00bab669a4a1c3a5d2e9029fb48823cff50bc8adf38d032f4ff6caab069d` at 4,463,286 bytes -- the artefact the record called visually good but unstable-sync -- was staged and loaded on the board after a clean power cycle, and the user reports that TinyDesk looked and worked perfectly in both console and desktop mode; a booted Phosphor core failed as expected and a Nestang core was not tried. That matters beyond having a good image, because TinyDesk is the same text-and-glyph desktop that shows the lines in the current build, so the glyph path itself is not the fault and the font and column hypotheses built on the earlier `b` map are refuted. The monitor's own OSD reports H 44.9 kHz and V 59.9 Hz with the perfect build -- identical to the lined build -- so the horizontal resolution and mode theory is refuted, both being 1280x720p60 from `TOTALWIDTH 1650` at a 74.25 MHz pixel clock. The current tree was then rebuilt with `pll_nes` back on the vendor's site `PLL_B[1]` (X32Y108) and staged as `desktop-vendor-site.bin`, sha256 `5b8648ea0a46d3bc49a043f8fd496d326fc280d18b226cd3a3b7cd25ddba63d5` at 4,463,286 bytes, and after a clean power cycle and a proper load the core answered on UART three times out of three but the VGA was dead, so the PLL site is refuted and the earlier dead-VGA observation was not an artefact of a bad load. A bitwise comparison shows the reference and the current baseline differ as designs rather than tweaks, 4.8% of bytes across 61,945 clusters with different lengths, and the project's own edits against upstream `tangcore/nestang/src` are interface plumbing with `iosys/textdisp_wide.sv`, the glyph and column logic, unchanged. The named suspect is TinyTang `16b49b3`, titled Align desktop VGA timing and qualify four placement variants, dated 2026-10-07, which is the only commit in that history touching VGA timing: it changed `fpga/desktop/desktop_pmod.sv` so that `visible`, `hs` and `vs` became registered on the pixel clock while the compositor's `rgb`, already registered from `cx` and `cy`, did not move, which is a one-output-pixel horizontal phase shift against a grid of two output pixels per font column and has the shape of columns that alternately line up and do not; the commit's own comment says it was done to stop the previous line's blanking glyph appearing at x=0. This is a suspect and not a confirmed cause, and nothing has been built or tested from it. Two measurements were added: the new `tools/clock-skew-report.py` post-route hook reports the real routed skew of every clock net, because `tools/pnr-timing.py` prints `clk-skew` only inside violation blocks so a passing build reports 0.000 meaning unmeasured rather than none, and the timing-clean build actually carries `clk` 4.389 ns, `hclk5` 2.758 ns and `desktop_sockets.pixel_clk` 0.209 ns, which also refutes the skew theory of the lines because the vendor site carries more `clk` skew at 5.606 ns with identical pixel-clock skew; and an eight-seed sweep shows only seed 23 has zero setup or hold violations while the others have two to ten, with violation count tracking skew, so there is no alternate bootable placement to compare against. One correction is carried here as required: entry 48 recorded User Test as NOT RUN because it was committed before the user reported, and the user's later confirmation that the restored board booted and answered on UART is recorded in this entry, which follows it; entry 48 itself is left as settled history. `evidence/vga-output-phase.txt` carries the method, the artefacts, the suspect and the limits, including that the attempted `.bin` to `.fs` reversal produced a malformed stream and that the reference's exact routed netlist is still not recovered. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 53 of the active log and a count within the 100-entry limit. No FPGA RTL, firmware or third-party source was changed in this cycle; the apicula fork and its chipdb were read, not modified.

#### Next Steps:

Build the current tree with the VGA output phase corrected and test it on the CRT, since a one-pixel shift against a two-pixel column grid is the shape of the defect and the change that introduced it is identified; the cleaner of the two variants is to keep `visible` registered and register `rgb` on the same edge so data and gating share one phase, rather than reverting `visible` to combinational and restoring the x=0 blanking leak the commit was written to fix. Confirm first whether the reference build's picture differs from the lined one anywhere else besides the columns, since the reference shows TinyDesk cleanly and is therefore a like-for-like comparison. Do not repeat the mode, PLL-site, spanning-pip, all-dedicated, BUFG-insertion or contention attempts, and do not treat any offline pass as hardware acceptance. The board is left running the perfect reference build with a power cycle returning to the lined baseline; the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/clock-skew-report.py
- evidence/vga-output-phase.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 54 COMMIT Unreleased 2026-10-10T07:40:48-07:00

#### Coming From:

Unreleased 41a2593

#### Purpose:

Stamp every build with its own content hash and emit the loadable binary, so no future artefact can be as untraceable as the one this session lost a cycle to.

#### Outcome:

`scripts/build-desktop-core.sh` now ends with a provenance step that names every build after its own contents and emits the binary as well as the text bitstream. The stamp is the first twelve hexadecimal characters of the artefact's own sha256 -- `desktop.<binhash>.bin` and `desktop.<fshash>.fs` -- which is this project's existing prose shorthand written into the filename, so the name is the identity and two builds with the same name are the same bytes. A commit-based stamp was written first and rejected: it ties the name to a working tree that is dirty, local and unreproducible for anyone else, whereas a content hash says what the artefact is. Nothing hashes on the board; the BL616 only ever receives a byte stream, and the stamp is computed once at build time on the host. The plain `desktop.fs` and `desktop.bin` names are still written because the card's boot path and other tools expect them, and the binary is now produced by the flow at all -- previously only the `.fs` was packed, which is why a card-ready image always needed a manual conversion. Verified by running a full build end to end: it produced `desktop.7b95d9429254.bin` and `desktop.84915457d3dc.fs`, whose stamps are exactly the identifiers this log already uses for that build (`7b95d942` and `84915457`), which both validates the scheme and confirms the build was the one expected. This is the change that makes the next cycle possible: a sweep is about to generate many candidate placements, and without stamped artefacts their results would be as lost as `fadd00ba`'s were. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 54 of the active log and a count within the 100-entry limit. No FPGA RTL, firmware or third-party source was changed.

#### Next Steps:

Generate a set of candidate placements in parallel, stamp each, and have the user load them and rank them on the CRT, because placement is the only variable that has changed the outcome so far -- good, lined and dead from three different placements -- and the timing model is now itself suspect, since the vendor's own site scores hold violations in our model while Gowin ships that placement. Record each candidate's stamp, its violation counts and the user's verdict together, so the results accumulate instead of being lost. Do not repeat the mode, PLL-site-alone, spanning-pip, all-dedicated, BUFG-insertion or contention attempts. The board is left running the perfect reference build; the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- scripts/build-desktop-core.sh

#### Status:

- Build: PASS
- Deployment: NOT RUN
- User Test: NOT RUN

---

## 55 COMMIT Unreleased 2026-10-10T08:09:50-07:00

#### Coming From:

Unreleased 4905a20

#### Purpose:

Test the candidate causes of the VGA vertical lines on the board, and establish what the one build that renders perfectly can and cannot share with the build that does not.

#### Outcome:

Seven probes were run against the display and all seven candidate causes are closed, leaving a timing knife-edge as the explanation. The known-good reference is confirmed real: `evidence/desktop-open.bin` at `fadd00bab669a4a1c3a5d2e9029fb48823cff50bc8adf38d032f4ff6caab069d`, the artefact recorded as visually good but unstable-sync, renders TinyDesk perfectly in both console and desktop mode on the user's Dell E772c -- the same text-and-glyph desktop that shows the lines today, on the same monitor, at the same mode -- which also refutes the mode, since both builds report H 44.9 kHz and V 59.9 Hz. Every subsequent probe breaks the timing-clean state and every build with hold violations produces a dead display: seed 59 has one violation and was dead, the vendor PLL site `PLL_B[1]` at X32Y108 has five and was dead, reverting `desktop_pmod.sv` to its pre-`16b49b3` combinational form has ten and was dead, the PLL sites unpinned has six and was not loaded, and removing the OLED terminal from `desktop_pmod` has six and was refused by gate 2b, while an eight-seed sweep found zero violations only at seed 23, which is the lined baseline. The OLED probe is the sharpest negative: removing its 640-odd lines from the pixel-clock domain made timing worse, so its presence is not what broke the VGA. Two candidate causes are withdrawn with reasons rather than left standing: the `16b49b3` output phase cannot be isolated this way because reverting it changes the netlist and the placer re-runs, and clock skew cannot be the lines' cause because the pixel clock's routed skew is 0.209 ns in every build, pinned or unpinned, clean or violating, while the vendor site carries more `clk` skew at 5.606 ns than the baseline's 4.389 and is the placement the user remembers as good. What remains is the project's long-standing root cause: `clk` rides general fabric with 4.389 ns of skew, 33% of a pixel period, because the chipdb's clock network is not modelled, and the design has grown by about 878 lines since the build that renders perfectly, adding the OLED terminal, a rewritten `desktop_regs.sv` and the pmod timing change, so the fabric-clocked paths no longer tolerate it. The lines are therefore a symptom of a clock that is not where it should be, and the knife-edge explains why every earlier round circled: there is no placement to find, only dead or lined. Three tools came out of the session: `tools/clock-skew-report.py` measures the real routed skew of every clock net, which `tools/pnr-timing.py` cannot show for a passing build, and it is what refuted the skew theory; `tools/sweep-desktop-bins.sh` builds, packs, converts and content-stamps a batch of placement candidates so a candidate that reaches the screen can be identified; and `scripts/build-desktop-core.sh` now stamps every build with its own content hash and emits the binary, because `fadd00ba` had no recorded provenance and cost a cycle in a failed reconstruction. `evidence/vga-lines-knife-edge.txt` records the probes, the withdrawals and the limits, including that the pre-commit and unpinned probes re-placed the design so their counts are placement results rather than clean isolations, that the violations-imply-dead claim rests on four observations rather than a mechanism, and that a high-skew build has never produced a visible picture, so the skew theory of the lines is untested rather than refuted. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 55 of the active log and a count within the 100-entry limit. No FPGA RTL was committed: the `desktop_pmod.sv` variants used for the probes were made in the scratch build tree and the tree has been restored, and no third-party source was changed.

#### Next Steps:

Model the HCLK interconnect in apicula's chipdb from the vendor's `.dat` and `.fse` files, because it is the project's long-standing root cause, the only fix that is not a workaround, and what would give both the main clock and the TMDS bit clock a dedicated route; the acceptance measure already exists as the count of `Failed to route net 'clk'` falling from 943 and `tools/clock-route-inventory.py` reporting clocks on the dedicated network. Do not repeat the mode, PLL-site, output-phase, OLED, spanning-pip, all-dedicated, BUFG-insertion or contention probes, and do not sweep placements expecting a clean one, since the evidence is that none exists. The board is on the bootable baseline; the perfect reference remains on the card as `desktop-oldgood-test.bin`; the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- tools/sweep-desktop-bins.sh
- evidence/vga-lines-knife-edge.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 56 COMMIT Unreleased 2026-10-10T08:24:24-07:00

#### Coming From:

Unreleased 66e1a4d

#### Purpose:

Turn the chipdb's incomplete clock network from a symptom into a measured quantity and a location, by reading the vendor's own device data rather than guessing at table entries.

#### Outcome:

The question this cycle asked was what the clock model is actually missing, and it is now answered from source rather than inferred. Three local sources were used: the vendor's device data at `$GOWINHOME/IDE/share/device/GW5AST-138C/GW5AST-138C.fse`, read with the same `apycula.fse_parser` the chipdb builder uses; the vendor's own bitstream at `TinyTang/build/desktop/source/impl/pnr/desktop.fs`, sha256 `c17cfd90...`; and the model at `apicula-mathieufro/apycula/GW5AST-138C.msgpack.xz`, sha256 `57a1c2a5...`. Two findings came out, one small and one central. The small one: every HCLK cell carries table 48, and the five inter-HCLK bridge cells `(63,0) (63,181) (108,0) (108,118) (108,181)` carry exactly eight entries each, all eight inter-HCLK, with destinations in bands of four at a stride of sixteen; `gw5_make_hclk_pips` walks only cells whose `gw5_hclk_idx` is non-negative and that returns -1 for all five, so forty inter-HCLK pips the vendor's data carries are never built -- but cycle 48 already measured that admitting them changes no route, because they are intra-cell muxes named uniquely per cell, and it is recorded here so the attempt is not repeated expecting a different answer. The central finding: at the two tiles the fork's own comment identifies as where the spine path runs, `(54,88)` with ttyp 80 and `(54,93)` with ttyp 85, the fse carries 1672 and 1259 distinct named `(dest, src)` pairs in table 38, and the model's `clock_pips` holds only 943 and 823 -- so 848 and 579 pairs present in the vendor's own data are absent from the model, roughly 1400 pips at the clock distribution's hub. The comparison is between sets of distinct named pairs, so a dict collapsing duplicates cannot account for it, and the reverse direction is small and correct, 119 and 143 pairs being the `CLOCK_MUX_TOP` and `CLOCK_MUX_BOTTOM` additions that `fse_clock_pips_138` is supposed to make. Three candidate causes are named and all are cheap to distinguish: tile-shape deduplication, which the arch generator logs and which would merge the bridge's shape with a less-populated one; a second writer replacing rather than merging `clock_pips`, since `fse_clock_pips_138` builds its own dict alongside the assignment at chipdb.py around line 5691; and a filter in the build path, for which one real asymmetry is recorded -- `fse_pips` consumes an entry with a negative `srcid` and never inserts it, while `fse_clock_pips_138` negates and uses the same entry, and although there are zero negative ids on these two tiles so it is not the cause here, it is a genuine divergence worth checking wherever pips go missing. Two API details that cost time are written down for the next agent: `wirenames.clknames` is None until `wirenames.select_wires(device)` is called, and `gowin_unpack` emits Verilog rather than JSON despite the output being named `.json` in earlier cycles. Nothing was modified in either repository: the apicula fork remains at `4281068` with its chipdb at `57a1c2a5...`, and every probe was read-only. Because this is a diagnostic cycle with no build and no hardware, all three statuses are not applicable. `evidence/clock-chipdb-ground-truth.txt` carries the table numbering, the two findings, the three candidates and the limits, including that only two tiles were compared in detail and that the comparison is by name using the fork's own `clknames`. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 56 of the active log and a count within the 100-entry limit.

#### Next Steps:

Trace the `clock_pips` build path for tile `(54,88)` through `chipdb_builder` and `chipdb` and establish which of the three candidates -- tile-shape deduplication, a second writer replacing rather than merging, or a filter -- drops the 848 pairs, repeating the pair-set comparison above as the measurement; then fix exactly that and re-measure with `Failed to route net 'clk'` falling from 943 and `tools/clock-route-inventory.py` reporting clocks on the dedicated network, which remain the acceptance measures. Do not re-try admitting the five inter-HCLK bridge cells, and do not repeat the mode, PLL-site, output-phase, OLED, spanning-pip, all-dedicated, BUFG-insertion, contention or placement-sweep probes. The VGA vertical lines are a symptom of this root cause rather than a separate defect; the board is on the bootable baseline with the perfect reference on the card as `desktop-oldgood-test.bin`; and the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

- evidence/clock-chipdb-ground-truth.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 57 COMMIT Unreleased 2026-10-10T08:34:14-07:00

#### Coming From:

Unreleased 7c53791

#### Purpose:

Assess whether the agent itself could run inside the Tang rather than on the workstation, and settle what that would and would not buy this project.

#### Outcome:

The question was whether Codex, Codewhale or Claude could run on the AE350, since the agent already has broad access to the workstation, and the assessment is that the model cannot run there and that the useful part of the idea is different. Two things had to be separated first: what runs on the workstation is not the model but the harness, the shell and file and tool access that gives the agent hands, so the intelligence is served elsewhere and there is nothing on the PC to port that would carry the thinking with it; and the AE350 is a genuinely capable platform, with `crt0.S` and `linker.ld` and `main.c` software, a file-request mailbox to the BL616, `USER()` debug registers, a JTAG loader, the Gowin DDR3 controller in `ae350_ddr3_top.sv` and a PSX JIT in `lightrec`, so the assessment is about compute and memory rather than about whether the platform exists. The numbers settle it: an LLM needs roughly two FLOPs per parameter per token and must read every parameter every token, while the AE350 is a scalar RV32 with no vector unit at optimistically a few hundred MFLOP/s and DDR3 bandwidth through the Gowin controller of perhaps a gigabyte or two per second, so a one-billion-parameter model at four bits is about five hundred megabytes of weights and spends roughly half a second per token merely streaming them, and a model small enough to be quick, on the order of ten million parameters, cannot hold a conversation of this kind or follow an argument like the mode being identical and therefore not the cause. The conclusion is stated as a bound rather than a preference: a model that fits there cannot do this work and a model that can do this work cannot fit there, and the one hundred and thirty-eight thousand LUTs do not change it, since a fabric accelerator might reach a few GFLOP/s, enough for a toy model at seconds per token and not for an agent. The useful reading of the question is then recorded, because it points at the real constraint: what limits the agent inside the FPGA is not intelligence but instruments, since every result this session came through the user, who looked at the CRT and drew pixel maps, pressed the power button and typed the commands, and the two decisive facts of the day, that the mode is identical and that the vendor-site build is dead, both came from the user's eyes rather than from the agent. The direction chosen, and it needs no processor at all, is therefore to give the agent senses inside the fabric: cycle counters like those `fpga/clock-smoke` already uses, which measure real clock rates on the board and settled a factor-of-two ambiguity in entries six to eight by counting cycles rather than reading bits, ported into the desktop core and read through the keylink that already answers. That answers the user's own framing, that it is not yet known whether the FPGA is actually running properly and that another RISC-V should not be added to the mix yet: a cycle counter reports whether each clock is at its intended rate on silicon, and counters placed far apart on the die and driven by the same net report whether the clock reaches regions the model claims it does not, which is a direct hardware test of the nine hundred and forty-three fabric fallbacks. Either outcome is decisive, since clocks that are correct confirm the model is pessimistic and redirect the search, and clocks that are wrong find the defect directly. One risk is recorded because this session measured it: any change tips this design into hold violations, so the monitor must be as small as possible and its tipping the timing would itself be a finding. No code was written and no build was run in this cycle, so all three statuses are not applicable, and nothing in either repository was modified. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 57 of the active log and a count within the 100-entry limit. Records this as settled assessment rather than an open proposal: the question is answered and the direction is chosen.

#### Next Steps:

Port a cycle counter into the desktop core, as small as it can be made, and read it back through the keylink that already answers, to report on silicon whether each clock is at its intended rate; then place counters far apart on the die on the same clock net and read them back, which tests directly whether the clock reaches the regions the model says it does not. If the counters tip the design into hold violations, record that as evidence about the missing margin rather than as a failure. Do not add an AE350 or any other processor until the FPGA is known to be running correctly, and do not resume the chipdb modelling until the clock question has an answer from hardware; the pair-set comparison at tile `(54,88)` in `evidence/clock-chipdb-ground-truth.txt` remains the modelling lead when it does. The board is on the bootable baseline with the perfect reference on the card as `desktop-oldgood-test.bin`; the HDMI HCLK failure, the uncommitted TinyTang socket-retry fix and the deferred desktop patch consolidation remain open.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 58 COMMIT Unreleased 2026-10-10T10:03:45-07:00

#### Coming From:

Unreleased 8356d97

#### Purpose:

Build the clock-monitor instrument entry 57 chose, take it through the open flow to a violation-free bitstream, and read the desktop core's clocks back on the board so the timing model's claim about them can be checked against silicon.

#### Outcome:

The instrument exists, the flow builds it cleanly, and the clocks measure correct on hardware, with two repository defects found on the way and one of them fixed. The monitor itself is in TinyTang -- `fpga/desktop/clock_monitor.sv`, five free-running 32-bit counters read as read32 registers 0x120..0x130 with the stamp 0x134, wired by `third_party/patches/desktop/0002-clock-monitor.patch`, plus the BL616 commands `fpgar` and `fmon`; that work, its off-board simulation result and its commit `ea72e0f` are recorded in TinyTang's own log as entry 72, and because the changes are in that repository rather than this one the Files Modified here lists only this repository's paths. What this repository gained is the flow and the evidence. The build is `desktop.90d3fa3a84fa.bin` at 4,463,286 bytes with `desktop.1e465857f24d.fs`, content-stamped by `scripts/build-desktop-core.sh`, and it measures setup 0 and hold 0 with every clock passing -- but only once the PLLs are pinned, which is the first defect. A fresh reconstruct plus build at seed 17 with no constraint override refuses to find any violation-free placement and dies outright on seeds 23 and 29 with `Net hclk5 has no route to the FCLK of u_hdmi.hdmi.serializer.gwSer0`, because `TinyTang/fpga/desktop/desktop.cst` carried no `INS_LOC` PLL pins and the placer's free choice put `pll_nes` inside a row-108 clock gap; with `pll_nes` at `PLL_R[0]` the same tree has clean seeds 17 and 19, and the pins were the ones the board's working baseline (`build/vga-diagnostic/baseline`, `7b95d942`) was built with, preserved only in that build directory and in `build/desktop/reconstruct.jhpQys` and never committed. On the user's instruction those three pins are now in the committed constraint file, and the verification that the fix is complete is that a fresh reconstruction and build with no `PNR_CST` override reproduces `90d3fa3a84fa` and `1e465857f24d` byte for byte, so this repository can rebuild its own working core again. The second defect is in `scripts/build-desktop-core.sh` itself: the clock-topology gate ran `tools/clock-route-inventory.py` as a bare command under `set -e`, so any regression aborted the script before the next line read the exit code, which made the documented `ALLOW_UNVERIFIED_CLOCK` override unreachable on exactly the runs it exists for. Wrapping the invocation in `if` is the smallest change that makes the code do what its comment says, and with it the override works and the build above was produced. What the gate then said is itself the cycle's sharpest number: `clk: fabric fallbacks 943 -> 1199`, and the monitor adds exactly 256 `clk`-domain flops, 64 counters and 192 synchroniser, so every one rides fabric -- the chipdb gap entries 55 and 56 describe, restated as a measurement, which is why the build is labelled experimental even though its timing is clean. The routed skew for that placement is `clk` 4.077 ns over 1199 sinks, `desktop_sockets.pixel_clk` 0.209 ns and `hclk5` 2.759 ns, the pixel figure being the same one every build has shown. On the board, `fpgar` first proved the readback against the running baseline's own registers, `0x00` returning `0x00544453`, `0x04` returning `0x00010001` and `0x134` correctly absent with status 4, and then `tangload` loaded the monitor core and `fmon` ran three times with every run agreeing: `clk` 21.5038 to 21.5053 MHz against its 21.49 MHz constraint, `hclk` 74.2499 to 74.2500 MHz against its intended 74.25, the 50 MHz reference counting 500,235,740 cycles in 10,004 ms, both probes agreeing to about 0.007 percent and the 32-bit counters observed to wrap mid-measurement and still return the right delta. So the clocks are at their intended rates on silicon in an open-flow-built core, which is the question entry 57 asked and the model could not answer, and the small excess on `clk` is the design's own PLL dividing a 2000 MHz VCO by 93 rather than a fault. The user's part was the power cycle and the display was not reported; `User Test` is `NOT RUN` because the log's own rules say an agent-run device-side diagnostic is not user acceptance. `evidence/clock-monitor.txt` carries the raw output, the two defects, the skew report and the limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 58 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Ask the user what the screen shows with the monitor core loaded, since the display is the one result this cycle produced no evidence for, and record it in the next entry rather than here; the core is timing-clean but carries 1199 `clk` fabric fallbacks where the baseline had 943, so the expectation is the lined baseline's behaviour and not a repaired picture. Do not re-derive the placement search: `pll_nes` at `PLL_R[0]` with seed 17 or 19 is clean, the pins are now committed, and seed 23 is no longer the answer for this design. Do not rebuild the cst from artefacts; it is in the repository now. The open question the instrument was built to settle has an answer, so the next cycle should either spend it -- measuring a second core, or a build with different `clk` routing, and comparing against these figures -- or take up the chipdb modelling lead recorded in `evidence/clock-chipdb-ground-truth.txt`, which is unchanged and still the root cause of the 1199 fallbacks. The board is on the baseline after a power cycle, the monitor image stays on the card as `/cores/console138k/desktop-monitor.90d3fa3a84fa.bin`, and the uncommitted TinyTang socket-retry fix and deferred desktop patch consolidation remain open. One non-conformance is recorded rather than silently fixed: the project's own `tools/check_core_log.py` (run as this cycle's audit) reports TinyTang's active log as failing because its entries are numbered 41 through 72 instead of 1 onward, which `.ai/core-syntax.md` requires of an active log after a rollover; that is pre-existing, the pre-edit file fails identically, and entry 72 follows the log's own convention, but it is a real defect in a second repository's control metadata and a mechanical renumber is the correction.

#### Files Modified:

- scripts/build-desktop-core.sh
- scripts/synth-desktop.ys
- evidence/clock-monitor.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: NOT RUN

---

## 59 COMMIT Unreleased 2026-10-10T10:07:32-07:00

#### Coming From:

Unreleased 0b185a8

#### Purpose:

Record the user's hardware result for the monitor core and the conclusion it overturns, which entry 58's Next Steps asked for and could not obtain in its own cycle.

#### Outcome:

The user reports a **perfect VGA image** on the monitor core, at the console prompt, and the observation is tied to a named bitstream rather than assumed: the running core answers the monitor's stamp, `fpgar 134` returning `0x4d4f4e31` with status 0, and the desktop magic, `fpgar 0` returning `0x00544453`, so the picture is `desktop.90d3fa3a84fa.bin` and not the baseline. That overturns a standing conclusion. Entry 55 closed the vertical-line search with the finding that there is no clean placement to sweep for, only dead or lined, because every timing-clean configuration it could reach was the lined baseline; this build is timing-clean on the same terms, setup 0 and hold 0, and renders perfectly, so the vertical black lines are placement-dependent and a good placement exists -- the same current source that is lined at the baseline's placement is clean at seed 17 with `pll_nes` at `PLL_R[0]`, and the pins that make that reachable were committed in this cycle's previous commit. No new mechanism is needed to explain it, only the one already measured: the same build's clocks were read back as correct, 21.504 MHz for `clk` and 74.250 MHz for `hclk`, so clock rate was never the lines' cause, and what differs between the two clean placements is skew. This placement routes `clk` with 4.077 ns of skew over 1199 sinks, against the 4.389 ns recorded for the baseline, which is a lead and not a controlled comparison because the two netlists differ by about 75 cells. Two limits are recorded rather than glossed. First, this is one session's observation and not a stability result, and entry 55's own standard was four power cycles before calling a display good, so repeats are the next evidence and the claim here is that the image was perfect once, not that the configuration is stable. Second, the root cause is untouched: 1199 `clk` fabric fallbacks remain, 256 more than the baseline, and all that has changed is that this placement's consequence for the picture is invisible. The monitor's own answer stands unchanged and is the substantive half of this cycle: the clocks run at their intended rates on silicon in an open-flow-built core, which is what entry 57 asked for and the timing model could not answer. `evidence/clock-monitor.txt` now carries the user's report and the attribution check beside the silicon measurements. TinyTang's own log entry 72 keeps `User Test: NOT RUN` because that entry is settled history and the syntax rules forbid rewriting it; this entry is where the acceptance is recorded, and the observation concerns an image built by this repository's flow rather than a change in that one. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 59 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Have the user power-cycle the board several times with `desktop.90d3fa3a84fa.bin` as the boot default and report each result, since a single perfect image is a point and entry 55's standard was four power cycles before stability was believed; if it holds, this becomes the shippable desktop configuration -- seed 17 with the now-committed `pll_nes` pin -- and it should go on the card as the baseline, which is a one-line change to `desktop.bin` and a decision for the user rather than the agent, because it would displace the lined baseline that this project has been measuring against. If the difference between 4.077 ns and 4.389 ns of `clk` skew is to be claimed as the lever rather than a lead, the lined baseline's skew has to be measured on a like-for-like netlist, which means re-routing the preserved `build/vga-diagnostic/baseline/pnr-input.json` with `tools/clock-skew-report.py` as the post-route hook and the same constraints. Do not resume the old placement sweeps for a clean seed: one has been found and named, and entry 55's search is answered. The chipdb lead in `evidence/clock-chipdb-ground-truth.txt` is unchanged and remains the root cause of the 1199 fallbacks, and the uncommitted TinyTang socket-retry fix and deferred desktop patch consolidation remain open.

#### Files Modified:

- evidence/clock-monitor.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: PASS

---

## 60 COMMIT Unreleased 2026-10-10T10:18:15-07:00

#### Coming From:

Unreleased c8f3cc2

#### Purpose:

Confirm across repeated power cycles, and not by a single observation, that the perfect VGA image entry 59 recorded is a stable property of `desktop.90d3fa3a84fa.bin` rather than a lucky session.

#### Outcome:

Four power cycles were run and all four rendered perfectly, so the configuration meets the standard entry 55 set for calling a display good. The boot path was made to exercise the right image first: `/scripts/boot.tdsh` does `CORE=/cores/console138k/desktop.bin` and then `tangload "$CORE"`, and that file was still the lined baseline, so the first power cycle booted the baseline and `fpgar 134` reported status 4 -- a test of the wrong image, recorded in the tally rather than dropped so the count is not inflated. The monitor image was then installed as `/cores/console138k/desktop.bin` itself, which is the one change this cycle made to the board, and with the lined baseline preserved on the card as `desktop-vga-baseline.bin` and on the host at `build/vga-diagnostic/baseline/desktop.bin` so reverting is one `tangput`. Every boot was tied to the bitstream by two independent reads of the monitor stamp rather than by file size or assumption, `fpgar 134` returning `0x4d4f4e31` with status 0 on all four, with `fpgar 0` returning `0x00544453` and the core answering as `core 84` at 2 Mbaud, which is the practice this project adopted after `7b95d942` and `67e8d724` proved to be the same byte count and nothing on the console could tell them apart. The clocks were re-read on every boot and never moved: `clk` between 21.5020 and 21.5053 MHz against its 21.49 MHz constraint, `hclk` between 74.2496 and 74.2501 MHz against its intended 74.25, both probes agreeing inside 0.02 percent each time, so the same instrument that answered entry 57's question now also shows the delivered core is not drifting between boots. The waiting time was spent testing entry 59's skew lead rather than leaving it as a hunch, and the lead is weaker than it looked: seed 19, the only other timing-clean placement the pinned configuration has, routes with `clk` skew of 4.657 ns, which is *above* the lined baseline's 4.389 ns, while seed 17's 4.077 ns renders perfectly; so `clk` skew does not order the outcome, entry 55's withdrawal of the skew theory survives this measurement, and the honest position is that the lines are placement-dependent without a known mechanism. That splits into two readings that predict differently -- a threshold below about 4.2 ns makes seed 19 lined, a cause unrelated to `clk` skew makes it perfect -- and seed 19's bitstream was built and kept as the discriminator, `desktop.aa6b0f9d733b.bin` at 4,463,286 bytes, packed from the same routed netlist the 4.657 ns was measured on and, on a separate measurement, timing-clean at setup 0 and hold 0. It has deliberately not been run, because loading it during the stability run would confound the two results. What this cycle does not claim: four boots on one board with one monitor is a bar, not a proof, and it says nothing about other placements, other boards or a cold board. `evidence/clock-monitor.txt` carries the four-boot tally, the wrong-image first attempt, the boot-path and card state, the seed-19 skew result and the reasoning that separates the two readings. TinyTang's own log entry 72 keeps `User Test: NOT RUN` because it is settled history, and TinyTang entry 73 records the acceptance against the core it describes. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 60 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Run the seed-19 discriminator and record which reading it supports, because that is the difference between shipping an understood configuration and shipping a coin flip: load `build/clock-monitor/desktop.aa6b0f9d733b.bin` after the seed-17 run is closed, and expect it lined if a `clk` skew threshold below about 4.2 ns exists and perfect if the lines have a cause unrelated to `clk` skew. If seed 19 is also perfect then skew is not the discriminator and the next suspect should be something structural about seed 17's placement rather than a scalar property of the clock net, which is the shape of answer entry 55's withdrawn suspects failed to give; if seed 19 is lined then the threshold is real and the flow should screen clean placements by `clk` skew before staging one, which `tools/clock-skew-report.py` already measures as a post-route hook. Whether the monitor image stays the card's boot default is the user's call and is currently yes; reverting is one `tangput` of `desktop-vga-baseline.bin` over `desktop.bin`. The chipdb lead in `evidence/clock-chipdb-ground-truth.txt` is unchanged and remains the root cause of the 1199 `clk` fabric fallbacks, and the uncommitted TinyTang socket-retry fix, the deferred desktop patch consolidation and the TinyTang active-log numbering non-conformance all remain open.

#### Files Modified:

- evidence/clock-monitor.txt

#### Status:

- Build: PASS
- Deployment: PASS
- User Test: PASS

---

## 61 COMMIT Unreleased 2026-10-10T10:23:55-07:00

#### Coming From:

Unreleased e19093d

#### Purpose:

Audit `.ai/core-reference.md` against what this session established and record the findings that are facts about the device, the toolchain and the core contract rather than project history.

#### Outcome:

The audit found one record substantively wrong and eight externally defined facts that were missing, and the file now carries them as DEV-010, DEV-011, TOOL-026, TOOL-027, TOOL-028, EXTCTL-006, PROT-010 and BRD-009, with a routing row and an index line each. The wrong record is DEV-008, which stated the device's twelve PLL sites were "PLL_L[0] through PLL_L[5] and PLL_R[0] through PLL_R[5]": that is twelve names but not the twelve sites, and the correct set, read on 2026-10-10 from the fork's own `_gw5a_pll_slots` table and cross-checked against the names this project's builds actually constrain, is PLL_L[0..3], PLL_R[0..3] and PLL_B[0..3]. Per the file's own rule, its statement was not rewritten; DEV-008 is marked SUPERSEDED with `superseded_by: DEV-010`, and DEV-010 carries the row, column and vendor site index of each of the twelve along with the consequence that matters most here, which is that the four PLL_B sites sit on row 108, the row the device's clock network leaves in gaps, so an unpinned PLL the placer puts there is the worst placement available. TOOL-026 records that `INS_LOC` takes a placement macro and that on this device only those twelve PLL names are macros, so a PLL can be pinned and a clock divider cannot -- the divider form is refused as an unknown placement macro -- and that the cell must be written as the flattened name. TOOL-027 records what the SDC reader accepts, that it refuses C++-style comments and has no `set_output_delay`, and that an unconstrained clock silently takes nextpnr's own 12 MHz default, which is the trap behind this flow's primitive-pin constraints. TOOL-028 records that some placements cannot complete the TMDS bit clock's dedicated route at all and that nextpnr fails outright rather than degrading, which makes a seed a correctness variable and not only a timing one. DEV-011 records the measured consequence of the device's missing clock network: the main clock rides fabric at every sink, 943 in the recorded baseline and 1199 once the monitor added 256 flops to that domain, and its routed skew differs between placements that are equally clean, 4.077, 4.389 and 4.657 ns, so skew does not order the display outcome and the largest of the three is not the lined one. EXTCTL-006 records the desktop core's read32 register map and the byte layout of an extended request and its reply, including that the CRC covers the frame's type byte and the first twelve payload bytes and that a read returns in bytes 9 to 12. PROT-010 records that a core's identity over the link is a family constant with no build hash, which is why two builds of this design can be 4,492,268 bytes each and the console cannot tell them apart. BRD-009 records the board's FPGA clocks as measured on silicon, 21.5020 to 21.5053 MHz for the main clock and 74.2496 to 74.2501 MHz for the pixel clock, and that the main clock is the design's own 2000 MHz VCO divided by 93 rather than the 21.492 MHz its constraint names. One candidate finding was deliberately left out: the shell's `set -e` semantics, under which a bare failing command aborts a script before the next line reads `$?`, which is what made `scripts/build-desktop-core.sh`'s clock override unreachable. It is a real trap and it cost this project a build, but it is generic language behaviour rather than a fact about this board, its SDK, its toolchain or its core contracts, so it stays in entry 58 and in the script's own comment instead of becoming a reference record. The file was validated rather than eyeballed as part of the audit: it parses as YAML, holds 166 records and 166 index lines with a one-to-one correspondence, has no duplicate identifiers, and every record has the full key set, a kind and status from the schema's own lists and at least one cited source, with no unresolved `superseded_by`, routing or index reference; `last_reviewed` moved from 2026-10-08 to 2026-10-10. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that this entry and the reference update are the only `.ai` changes, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 61 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Run the seed-19 discriminator in `build/clock-monitor/desktop.aa6b0f9d733b.bin`, because DEV-011 now records that skew does not order the outcome and the discriminator is what separates a threshold that would make placements screenable from a cause nothing here has yet identified; the prediction is that it is lined if a threshold below about 4.2 ns exists and perfect if the cause is elsewhere. Do not re-derive what the reference now carries: the PLL macro names and their rows, the `INS_LOC` macro rule, the SDC reader's limits and default, the fabric failure at some seeds, the read32 map, the absence of a build identity on the link, and the measured clock frequencies are all recorded with sources and need to be cited rather than re-measured. The chipdb lead in `evidence/clock-chipdb-ground-truth.txt` remains the root cause of the 1199 `clk` fabric fallbacks and is unchanged. Whether the monitor image stays the card's boot default is still the user's call, and the TinyTang active-log numbering non-conformance still wants a mechanical renumber.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 62 COMMIT Unreleased 2026-10-10T11:03:15-07:00

#### Coming From:

Unreleased 9212ef6

#### Purpose:

Profile the core this project's own flow produces -- what works on the board and what does not -- so the question of whether Tang-Build has got TinyTang running on an open toolchain can be answered from measurement rather than from the README's checkboxes.

#### Outcome:

The open-built desktop core is profiled end to end and the answer is that the toolchain goal is met for everything except the display's HDMI half. What works, measured over the two-wire console or reported by the user: the core loads from the card with `tangload` and answers on UART1 at 2 Mbaud as `core 84`; its register endpoint returns the documented map, 0x00 `0x00544453`, 0x04 `0x00010001`, 0x08 `0x0000000f`, 0xc0 `0x00000230`, 0x100 `0x00180010` and 0x134 `0x4d4f4e31`; the socket declaration is accepted and read back, `/tang.ini` declaring `pmod0 vga_j2, pmod1 vga_j1` as 0x0230 and the core confirming `0xc0 = 0x0230`; the clock monitor's five counters agree between probes and survive a 32-bit wrap; the clocks are correct on silicon at 21.5020 to 21.5053 MHz for `clk` and 74.2496 to 74.2501 MHz for `hclk`, steady across four power cycles; and VGA renders a perfect image on all four of those cycles. What does not work is HDMI, and this cycle gives that defect the one thing it has never had, a control. The user rebooted with both outputs connected and only VGA came up; then, in the same session, on the same board, the same monitor on both inputs, the same cable, the same firmware and the same 0x0230 seating, a core built by Gowin's own place-and-route -- the Phosphor core, `phosphortang.bin`, answering as `core 80` at ABI 1.10 -- drove both VGA and HDMI, mirrored, perfectly. With everything else held constant the bitstream is the only variable, so the board, the cable, the monitor, the firmware and the socket seating are excluded by experiment rather than by argument, and the defect is in the open build. The mechanism was already located and this build matches it: `hclk5`, the 371.25 MHz TMDS bit clock whose period is 2.6936 ns, fails dedicated routing at all four of its sinks here -- 4 `Failed to route net 'hclk5'` out of 1204 warnings -- with a routed skew of 2.759 ns, more than one bit period, while the vendor's bitstream selects the GAMMA input of the divider's mux fed by an HCLK-network wire and ours selects ALPHA/BETA fed by `L2HCLK`, the fabric entry, the network input being modelled as unconnected in the chipdb. The contrast with VGA is one line of the same report: the pixel clock has zero fabric fallbacks and 0.209 ns of skew, which is why it works. Two things that read as faults are not: `oled_frames` and the cursor return 0 because VGA is the selected personality and the OLED path is undriven, and `nesload` does not apply because this core carries no NES machine. Two things were not tested and are recorded as untested rather than assumed: the front USB-A keyboard link, no keyboard having been confirmed in the port, and TinyDesk run from the prompt, the layer and console on screen being confirmed but the window manager not separately reported. The readback tool is worth one correction to its own description: `fpgar` and `fmon` read any core, and answered the Phosphor core as readily as this one, but a register's meaning is per-core -- that core's word at 0x00 is `0x54504830`, not `0x00544453` -- so the tool is a generic reader and only the desktop map is interpretable. What the open build carries from vendors is recorded while it is in view: no Gowin executable runs in its build at any step, but three files in it are Gowin-authored IP source, `src/pll/gowin_pll_27.v`, `_hdmi.v` and `_nes.v`, whose headers name Gowin Semiconductor and tool version 1.9.11.01, and it carries no Gowin DDR or board IP block, unlike the Phosphor core, whose owner reports a DDR block to be removed later. `evidence/desktop-open-profile.txt` carries all of this, including the working comparison core. On the project's purpose, the honest position is that Tang-Build has the core building, placing, routing, packing, converting, loading, running, displaying over VGA and measuring correct on silicon, all with no vendor tool in the chain and reproducible byte for byte from the repository, and has not yet got its own HDMI out of a build; "fully open-source" is therefore met for everything except that half, which is now the whole of the remaining gap. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 62 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The remaining gap is one defect and it is now bounded by a working control, so the next cycle should either fix it or decide not to. Fixing it means making nextpnr select the HCLK network's input at the divider instead of the fabric entry `L2HCLK`, which is a chipdb modelling task, not a design change: the network input is recorded as unconnected in the fork's database, and two vendor-built bitstreams are now available as the reference for what the fuses should be -- the vendor's desktop core, whose HCLK blocks were already decoded in `evidence/hclk-route-gap.txt`, and the Phosphor core built by Gowin, which drives this board's HDMI today and is therefore the proof that the route exists and is selectable. The acceptance measure is unchanged from entry 55: `Failed to route net 'hclk5'` falling to zero, and the display confirmed by the user rather than by the model. Do not re-derive the exclusions -- the board, cable, monitor, firmware and seating are all excluded by the controlled comparison above. If the HDMI route is not to be attempted this cycle, then say so and record the build as VGA-only deliberately, because a build that renders VGA perfectly and is honest about HDMI is a usable result and a better one than a build whose status is unclear. Still open and untouched by this cycle: the seed-19 discriminator in `build/clock-monitor/desktop.aa6b0f9d733b.bin`, which answers whether seed 17 is understood or lucky; the chipdb lead in `evidence/clock-chipdb-ground-truth.txt`; the uncommitted TinyTang socket-retry fix; and the TinyTang active-log numbering non-conformance.

#### Files Modified:

- evidence/desktop-open-profile.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: PASS

---

## 63 COMMIT Unreleased 2026-10-10T11:25:48-07:00

#### Coming From:

Unreleased 84dd7a0

#### Purpose:

Record the cycle the user asked for between the profile and the HDMI work, in which the desktop app's About window was made to name the open-source toolchain the FPGA image is built with.

#### Outcome:

The cycle is complete and it changed nothing in this repository, which is why Files Modified is `None.` The change is in TinyTang: `ports/bl616/td_desktop_bl616.c` sets the port's one About line to `desktop:   yosys+nextpnr+apicula (open)`, committed there as `4f54cc8` and recorded in that repository's log as entry 74, which carries the detail. The engineering substance worth having here is the reason it needed no patch: the About app renders exactly one line supplied by the port -- `si->extra` in the sysinfo struct -- and the app's own height calculation already counts it, so naming the toolchain was a string change in this project's own port code, with no `third_party/patches/tinydesk/` entry, no edit to the TinyDesk submodule and no `THIRD_PARTY.md` obligation added. That hook was already carrying the shell version, and the user chose not to add a second line -- which would have needed an upstream patch, because the app's labels are single-line and would truncate a newline rather than wrap it -- so the shell version now lives only on the console, where `platform` prints it. The wording took three iterations at the user's direction, from `desktop.bin:` to `desktop:` to a label padded to the 11-column convention of the rows above, each iteration answering what the previous one looked like on screen, and the firmware was built and flashed three times ending at `4df6b6fb`. The user reports the line looks right and that the cycle passes. One cost is recorded rather than smoothed over: the first flash attempt failed with `could not open port /dev/ttyACM0` because the board was not connected to this workstation, not because anything was wrong with the tool or the image, and it was confirmed absent rather than assumed -- neither of the board's two USB identities, `ffff:5454` for the two-wire console and `0403:6010` for the one-wire loader, was present. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 63 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The next cycle is the one the user named before this one interrupted it: make the open build drive HDMI, which is the whole of the remaining gap between this project and its purpose. Step 1 is cheap and read-only and still not run -- find in the vendor's `.fse` the pairs that drive `HCLK_UNK561`, `HCLK_UNK563` and `HCLK_UNK585` at tile (81,181) and classify each source tile, because the earlier experiment established that adding pips inside tiles the model already has changes no route and the failure needs a wire that carries a clock between tiles; if the vendor's feed is cross-tile the lead can work, and if it is intra-tile the lead dies the way the previous two did and the cycle should stop there rather than iterate. That work modifies the apicula fork, which is still clean at `4281068`, and needs the user's explicit approval before anything is written there. The acceptance is unchanged: `Failed to route net 'hclk5'` falling to zero, `clk` falling from 1199, and the display confirmed by the user rather than by the model. Also still open: the seed-19 discriminator in `build/clock-monitor/desktop.aa6b0f9d733b.bin`, the chipdb lead in `evidence/clock-chipdb-ground-truth.txt`, the uncommitted TinyTang socket-retry fix, and the TinyTang active-log numbering non-conformance.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: PASS

---

## 64 COMMIT Unreleased 2026-10-10T11:31:44-07:00

#### Coming From:

Unreleased 278a317

#### Purpose:

Test whether admitting the clock model's missing table-38 pairs turns them into the cross-tile wire the HDMI defect needs, so the HDMI cycle either advances or loses its lead cheaply.

#### Outcome:

The lead was tested and is closed, and the measurement that closed it is worth more than the change would have been. Two findings first came together as one: entry 56 measured that the vendor's `.fse` carries 1,672 and 1,259 distinct named `(dest, src)` pairs in table 38 at tiles `(54,88)` and `(54,93)` where the model holds 943 and 823, and `tools/chipdb-hclk-trace.py` showed that the divider's network input `HCLK_MUX_GAMMA30` is fed from another tile, `HCLK_MUX_EPSILON30` at `(0,0)`, which is a destination nowhere -- the cross-tile wire with no driver. Reading `fse_clock_pips_138` corrected one thing the previous cycle's handoff had asserted: table 38 *is* read, added by a still earlier cycle together with the measured CLKDIV escape wires, but only those measured ids are let through its `105..128` and `164..236` filters. The experiment removed that restriction for table 38, admitting every one of its sources at those cells. The chipdb grew from 850,124 to 855,660 bytes at `e4937467...`, so pips were added -- and the gate did not move at all: spanning 132, undriven 236, dead-end 316, identical before and after. The reason is the finding, and it reframes entry 56's number: the bridge cells `(54,88)` and `(54,93)` are **not keys in `hclk_pips` at all**, before or after, so table 38's rows never join the clock-plane graph the router sees and no amount of admitting them can change a route. The ~1,400 pairs are therefore not connections missing from the network but pairs belonging to cells the model does not treat as clock tiles in the first place, which is the same shape of answer the earlier bridge-cell experiment got and why both are now closed. What the next attempt must do instead is *make the central clock mux part of the network*: the bridge cells have to become clock tiles whose pips are in `hclk_pips`, with the EPSILON/GAMMA chain joined to the spine, and the database's own `spine_select_wires` already puts SPINE17-23 at rows 27/81, columns 92-94 -- the same column as the two bridge cells -- so the spine and the hub are co-located in the vendor's own data. Until `HCLK_MUX_EPSILON30` has a driver reaching it from the spine, `HCLK_MUX_GAMMA30` has no network feed and nextpnr must keep taking the fabric entry `L2HCLK` for the TMDS bit clock. The discipline that produced this result in minutes rather than a cycle is the project's own: `tools/chipdb-hclk-gaps.py` reports the spanning count, and `evidence/hclk-bridge-experiment.txt` established that a change which does not raise it cannot change any route. Nothing was left behind: the apicula fork was restored with `git checkout` and the chipdb from a copy taken before the rebuild, and both were verified rather than assumed -- source clean at `4281068` and the chipdb back to `57a1c2a5...` at 850,124 bytes, the documented baseline hash. No board action was taken and no bitstream was built, so all three statuses are not applicable. `evidence/hclk-table38-admission.txt` carries the numbers, the reframing and the limits, including that spanning is a necessary and not a sufficient condition and that a flat count proves only that this change added no cross-tile wire. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 64 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Make the central clock mux part of the clock model rather than adding pips inside cells it already treats as clock tiles, because that is what the two closed experiments establish the failure is not. Concretely: get the bridge cells `(54,88)` and `(54,93)` into `hclk_pips` as clock tiles, and join the EPSILON/GAMMA chain to the spine, whose selected wires the database already places at rows 27/81 and columns 92-94 in the same column as those cells; the acceptance before anything is routed is still `tools/chipdb-hclk-gaps.py`, whose spanning count must rise above 132, and the fork should be restored the same way if it does not. Only after that is it worth routing the desktop core (`Failed to route net 'hclk5'` to zero, `clk` falling from 1199), building, loading and having the user confirm HDMI with VGA still perfect. A second, independent gap is recorded so it is not mistaken for the same one: HCLK blocks 0 `(27,0)` and 1 `(27,181)` have no modelled clock escape at all, so a design placed in them has no modelled route onto the clock plane whatever else is fixed. Still open and untouched: the seed-19 discriminator in `build/clock-monitor/desktop.aa6b0f9d733b.bin`, the uncommitted TinyTang socket-retry fix, and the TinyTang active-log numbering non-conformance.

#### Files Modified:

- evidence/hclk-table38-admission.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 65 COMMIT Unreleased 2026-10-10T11:33:54-07:00

#### Coming From:

Unreleased 70084b1

#### Purpose:

Correct entry 64's evidence, which was measured on the wrong graph, and record what measuring the right one establishes about the clock model's two graphs.

#### Outcome:

Entry 64 is superseded in its evidence rather than in its conclusion. Its gate, `tools/chipdb-hclk-gaps.py`, reads **`hclk_pips` only**, but the change it was judging lives in **`clock_pips`**, which `fse_clock_pips_138` fills and which `himbaechel/uarch/gowin/gowin_arch_gen.py` reads into the routing graph at line 916, alongside `hclk_pips` at line 930 -- two different fields, so a change inside `fse_clock_pips_138` could not move the counts entry 64 quoted, and the flat 132/236/316 showed only that. Re-measured on the graph the change actually feeds, by dumping every tile's clock matrix: dest-entries 484 before and after, wire names **474 to 531**, cross-tile names **49 to 49**. The change therefore adds 57 names and no new cross-tile connection at all, so entry 64's conclusion stands -- admitting table 38's sources does not make the clock hub reachable -- and it now stands on a measurement of the right graph rather than on one that could not have disagreed. Two facts came out of the re-measurement and are the reason it was worth doing. First, **the model's two clock graphs share exactly one wire name, and it is `VCC`**: `hclk_pips` carries 876 names and `clock_pips` 531, with 875 and 530 of them exclusive, because they are drawn from different name tables. The join between the HCLK plane and the clock network is therefore a **node** statement and not a name one -- `gw5_make_hclk_to_clk_nodes`, driven by the measured `_gw5a_hclk_to_clk` map from block and lane to clock-network wire id -- which means any attempt to join the two by adding names to either graph is aimed at the wrong mechanism. Second, `HCLK_MUX_EPSILON30` is an `hclk_pips` name **only** and is absent from `clock_pips` entirely, so the driver it is missing has to be supplied inside the HCLK plane; that is where the next attempt should look, and it is a narrower target than \"the central clock mux\", which is what entry 64's Next Steps sent the next agent after. The fingerprint left on the toolchain is again nil: the apicula fork was restored with `git checkout` and the chipdb from the copy taken before the first rebuild, and both were verified rather than assumed -- source clean at `4281068` and the chipdb back to `57a1c2a5...` at 850,124 bytes. No board action was taken and no bitstream was built, so all three statuses are not applicable. `evidence/hclk-table38-admission.txt` carries the correction, the re-measured numbers, the two new facts and the limits, including that a shared wire name across tiles is necessary and not sufficient for a routable path. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 65 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Target the HCLK plane itself, because `HCLK_MUX_EPSILON30` is an `hclk_pips` name and the wire it feeds, `HCLK_MUX_GAMMA30`, is fed from that graph alone; the question to answer next is what should drive EPSILON30 and why the builder does not emit it, read from the vendor's own table 48 and the HCLK block cells rather than inferred. Gate any change in that graph with `tools/chipdb-hclk-gaps.py`, whose counts are the right measure for it, and require `spanning` to rise above 132 with the fork restored if it does not -- the same test that has now correctly closed three attempts. Do not try to join the HCLK plane to the clock network by adding names to either graph: they share only `VCC`, and the join this model already has is a node statement from the measured `_gw5a_hclk_to_clk` map. Keep in view that HCLK blocks 0 `(27,0)` and 1 `(27,181)` have no modelled clock escape at all, and that even a router-level success has to be confirmed on the board with VGA still perfect. Still open and untouched: the seed-19 discriminator in `build/clock-monitor/desktop.aa6b0f9d733b.bin`, the uncommitted TinyTang socket-retry fix, and the TinyTang active-log numbering non-conformance.

#### Files Modified:

- evidence/hclk-table38-admission.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 66 COMMIT Unreleased 2026-10-10T11:36:17-07:00

#### Coming From:

Unreleased d7fbc03

#### Purpose:

Find what should drive `HCLK_MUX_EPSILON30`, the undriven wire that leaves the clock hub's network input unreachable, so the HDMI defect's modelling work has a real target instead of a guessed one.

#### Outcome:

The target turned out to be a placeholder, and that is the finding. `HCLK_MUX_EPSILON30` is not a device wire and not a name from any table: it is a string the builder invents in a hand-written "default PIPs" block in `apicula/chipdb.py` around lines 1618-1634, whose own comment says the GW5A tables "do not include descriptions of the default PIPs.  So we add them manually by placing them in cell (0, 0)". Inside that block every use of `EPSILON` is as the **source** argument of `mk_hclk_pip`, and a grep of the whole package finds it in those lines and nowhere else, never as a destination -- so the wire is undriven **by construction**, and there is no vendor row being dropped. The consequence is that the previous two attempts were both aimed at the wrong mechanism: `HCLK_MUX_BETA*` is driven from the real table-48 walk, while `EPSILON`, `GAMMA` and `HUB` live in a parallel synthetic namespace the walk never touches, with the same block writing `GAMMA -> HUB` as the default hub connection. The synthetic chain is still in the model, because the arch generator reads `hclk_pips`, so nextpnr sees a clock path with a dead input -- which is consistent with everything measured so far and with the divider taking the fabric entry `L2HCLK`. What this does not license is a fix by admission, and that is the second half of the answer: the driver cannot be read from the vendor's `.fse` because the builder's own comment says the default pips are absent from the tables, and `.ai/core.md` forbids inventing chipdb entries -- so the driver has to be **measured**, by the method this project already used once for the CLKDIV escape wires in P1.T08d, pinning one CLKDIV with the vendor's own `INS_LOC "<inst>" {LEFT,RIGHT,BOTTOM}SIDE[0~7]`, decoding the lit table-48 rows at the block cell, and reading which real wire the GAMMA/HUB path takes its input from; twenty-four single-CLKDIV runs answered the lane question that way and this is the same shape of question. Nothing was modified in either repository: the apicula fork was read, not written, and remains clean at `4281068` with its chipdb at `57a1c2a5...` at 850,124 bytes, and no board action was taken and no bitstream built, so all three statuses are not applicable. `evidence/hclk-epsilon-undriven.txt` carries the finding, the quoted code, what it rules out and the limits, including that the claim is about what the *code* drives and that whether the real die routes something into that mux under a fuse the tables do not describe is exactly what the measurement has to settle. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 66 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Measure the GAMMA/HUB input rather than admitting or inventing it, because the placeholder cannot be fixed from the vendor's tables and `.ai/core.md` forbids inventing entries: repeat the P1.T08d method -- one CLKDIV pinned per vendor run with `INS_LOC "<inst>" {LEFT,RIGHT,BOTTOM}SIDE[0~7]`, the lit table-48 rows decoded at the block cell -- and read which real HCLK wire feeds the synthetic hub path, then encode what was measured and no more. Gate any change that follows with `tools/chipdb-hclk-gaps.py` on `hclk_pips`, requiring `spanning` to rise above 132, and restore the fork if it does not; that gate has now correctly closed three attempts and is the cheapest half of this loop at about twelve seconds per chipdb rebuild. Before spending the runs, decide with the user whether this is the right cycle at all, because the vendor-bitstream measurements are the project's most expensive instrument and the same afternoon could instead answer whether seed 17's perfect image is understood or lucky via `build/clock-monitor/desktop.aa6b0f9d733b.bin`. The symptom that motivates the work is unchanged and still has no workaround: the open build drives VGA perfectly and produces no HDMI, with the bit clock on fabric at all four sinks. Still open and untouched: the TinyTang socket-retry fix and the TinyTang active-log numbering non-conformance.

#### Files Modified:

- evidence/hclk-epsilon-undriven.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---
## 67 COMMIT Unreleased 2026-10-10T11:43:11-07:00

#### Coming From:

Unreleased 0753799

#### Purpose:

Run the seed-19 discriminator, which was built for exactly one question: whether a placement's `clk` skew explains the VGA vertical lines, and whether seed 17's perfect image is understood or merely lucky.

#### Outcome:

The discriminator answered both questions, and the answer is that skew has nothing to do with it. `build/clock-monitor/desktop.aa6b0f9d733b.bin` -- seed 19, the only other violation-free placement with `pll_nes` at `PLL_R[0]`, its `clk` skew measured at 4.657 ns -- was staged to `/cores/console138k/desktop-seed19.aa6b0f9d733b.bin` and loaded with `tangload`, which reported `core loaded` against that path, with the boot core deliberately left alone so a power cycle reverts. The user reports **VGA perfect and HDMI blank**.  Both tests were then redone with the HDMI monitor confirmed powered on and input-selected, because the first readings had left its state in doubt: on seed 17 VGA came up on every boot with HDMI never coming up and the monitor staying asleep, and on seed 19 VGA was perfect with HDMI off again.  The results are unchanged, so the monitor-off explanation is closed and the defect is confirmed by eye rather than assumed. One caveat is recorded rather than glossed: both seed builds carry the same monitor stamp and the same register map and are the same 4,463,286 bytes, so there is no way to read back which one is in SRAM and the evidence is the `tangload` command and its result -- which is precisely the `PROT-010` limitation about a build having no identity on the link. With that disclaimed, the three placements now on record are seed 17 at 4.077 ns of `clk` skew and perfect, the baseline at 4.389 ns and lined, and seed 19 at 4.657 ns and perfect. That is non-monotone, so skew neither predicts nor orders the display outcome; the lead recorded in entry 59, and the framing entry 60 gave it, are dropped as explanations rather than left standing, and entry 55's withdrawal of the skew theory is reinforced by a placement rather than by an argument. The second answer is that a perfect image is **not unique**: two of the three clean placements tested render perfectly, and the third differs from both by its netlist as well as its seed, having been built from roughly 75 fewer cells before the desktop host grew. So the question the discriminator was built to settle -- understood or lucky -- comes back as **neither**, because seed 17 appears ordinary and the lined baseline is the one that looks like the outlier; the configuration shipping today is not resting on a lucky placement, which is a better position than the question assumed. HDMI is blank again, and that matters as a negative of its own: every open-flow build tested fails HDMI, now including two clean placements, while at least two of them render VGA, one lined and one perfect. The VGA lines are placement-dependent and the HDMI defect is not in the same sense, and the bit clock fails dedicated routing at all four of its sinks in both clean placements, which is consistent with the mechanism already located and gives no support to the idea that a better placement alone brings HDMI up. Both bitstreams already existed and were content-stamped, so nothing was built, no source and no chipdb was touched, the apicula fork is still clean at `4281068`, and the card's boot default is still seed 17. `evidence/clock-monitor.txt` carries the tally and the reasoning. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 67 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

HDMI is now the only open engineering item, and this result narrows the route to it rather than widening it: do not spend placement sweeps on it, because two clean placements have been tested and both fail on the bit clock while a Gowin-built core drives the same board's HDMI, so the missing piece is in the model and not in the choice of seed. That leaves the decision this cycle deliberately did not take -- whether to spend the vendor-bitstream oracle runs that entry 66 established are the only way to learn what feeds the synthetic GAMMA/HUB path, since the placeholder cannot be admitted from the tables and `.ai/core.md` forbids inventing it -- and the user should choose it knowing it is the project's most expensive instrument. Meanwhile the VGA half needs no further work: the lines are placement-dependent, skew does not explain them, seed 17 is ordinary and the open build renders VGA perfectly on every boot tested. Also still open: the uncommitted TinyTang socket-retry fix, the TinyTang active-log numbering non-conformance, and the observation that seed 19 is now staged on the card while `desktop.bin` remains seed 17.

#### Files Modified:

- evidence/clock-monitor.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: PASS

---
## 68 COMMIT Unreleased 2026-10-10T12:07:16-07:00

#### Coming From:

Unreleased 66bb5d2

#### Purpose:

Validate the HDMI instrument with a known-good control before believing anything else it says, and settle with a measurement whether the desktop build's HDMI delivers a picture.

#### Outcome:

The control was run and it changed the answer: the instrument is sound, the desktop build's HDMI delivers no picture, and two of my own earlier readings were wrong. The user connected the Tang's HDMI to the MACROSILICON capture card and asked the question that started this, whether what we were calling a picture was only the card's own no-signal overlay. A control was therefore captured first: `/cores/console138k/phosphortang.bin` loaded and playing a track, through the same board, cable, card and PC, gives **colour** video -- 22 distinct chroma values against the monochrome the desktop build produces -- and the user confirms seeing the console in the frame, and the card's USB audio input, recorded as 5 s of 48 kHz stereo, measures peak 0.0 dBFS and rms -11.0 dBFS with the level varying from 5,041 to 11,389 across 100 ms windows, which the user then listened to and confirmed as perfect music. So the card, the cable and this PC are proven good end to end, for video and for audio, and the board drives them when the right core is loaded. Against that, the desktop build on a fresh boot -- seed 17, HDMI into the card, 120 frames -- is **monochrome in every frame**: chroma is pinned at 128 throughout, 59 frames flat at luma 16 and 61 carrying an overlay, both of which are the card's own idle behaviour rather than anything the Tang sent. The discriminator is chroma, because a real picture varies in it while the card's monochrome overlay and its flat idle field both sit at exactly 128, and that one number separates the cases the project's own tool could not. Two readings are withdrawn rather than left standing. The first is that the Tang's HDMI emits a valid TMDS signal carrying legal black, which was the card's idle field wearing a legal-black label from `tools/hdmi-frames.py`; it was never written into an entry and is withdrawn here so it is not inherited. The second is that the same tool's label was trusted for the seed-19 reading. Entries 62 and 67 concluded "no signal" and "HDMI blank" for this core and both are correct, so what was wrong was my reading of a capture and not those conclusions, and the user's monitor behaving as it does -- staying asleep -- is consistent with both. The instrument's own defect is recorded rather than fixed: `tools/hdmi-frames.py` classifies any frame with a dark background and bright pixels as `CARD LOGO`, and in this session it labelled Phosphor's colourful visualizer exactly that way, because a real dark-background picture has the same luma signature as the card's OSD. Nothing was built for this cycle -- both cores already existed and were loaded with `tangload` -- and no source, chipdb or bitstream was changed, so the apicula fork remains clean at `4281068`. `evidence/hdmi-instrument-control.txt` carries the control, the 120-frame measurement, the discriminator and both withdrawals. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 68 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Fix `tools/hdmi-frames.py` so it decides by chroma and not by a luma signature, because it has now mislabelled a real picture once and been trusted into two wrong conclusions, and its own docstring already warns that a frame's kind must be established before anything is concluded; that is a change to a tool and wants the user's approval like any other. With the instrument trustworthy, the HDMI work itself is unchanged in shape: the desktop core's bit clock fails dedicated routing at all four of its sinks, the model's clock hub has a synthetic GAMMA/HUB path whose input `HCLK_MUX_EPSILON30` is never driven by any code, and entry 66 established that learning what should drive it requires the vendor-bitstream oracle runs rather than an admission or an invention -- still the user's decision to spend. Nothing about the VGA half needs work: it renders perfectly on this build and the user sees the console on it. The board is running seed 17 again after a power cycle, with seed 19 staged beside it on the card, and the ~220 MB of raw captures are in `/tmp` and intentionally not committed.

#### Files Modified:

- evidence/hdmi-instrument-control.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: PASS

---
## 69 COMMIT Unreleased 2026-10-10T12:19:51-07:00

#### Coming From:

Unreleased 54c06ee

#### Purpose:

Isolate the HDMI defect with the design held constant -- the same RTL through the vendor flow and the open flow -- because Phosphor working where the desktop core does not confounds the toolchain with the design and settles nothing.

#### Outcome:

The experiment is controlled and the answer is that it is the flow. The confound had to be removed first: Phosphor driving HDMI where the desktop core does not is two differences at once, the flow and the design, so it reads as a toolchain result without isolating one. The same RTL was therefore taken through both flows -- `desktop.90d3fa3a84fa.bin`, seed 17 of the open flow, and `/tmp/vendor-monitor/place2/desktop.bin`, `95e9b3e1...`, built the same day by `tools/build_desktop_core.sh 2` from the same sources including the clock monitor, timing PASS -- and each was put on the card with `tangput`, loaded with `tangload`, and captured from the MACROSILICON card as 120 frames of 1280x720 YUYV. Classified by chroma, which is the discriminator the earlier instrument work established: the open build shows **max chroma distinct 1 across all 120 frames**, 59 flat and 61 bearing an overlay, both of which are the card's own monochrome idle behaviour, while the Gowin build of the same design shows **max chroma distinct 24 with 119 of 120 frames carrying colour**, the remaining one a transition. Phosphor, also Gowin-built, behaves like the Gowin desktop build at chroma 22. So with the design held constant the vendor flow produces working HDMI and the open flow produces none, which **confirms the mechanism the project had already located rather than replacing it**: the vendor's place-and-route selects the HCLK network's GAMMA input at the divider for the 371.25 MHz TMDS bit clock where nextpnr selects ALPHA/BETA, fed by `L2HCLK`, the fabric entry, because the chipdb's network input is unconnected, and in the open build `hclk5` fails dedicated routing at all four of its sinks with 2.759 ns of skew on a 2.6936 ns bit period. It also answers the question that prompted the test in the user's own terms: **an open-built Phosphor would very likely lose HDMI the same way**, because the mechanism is the flow's treatment of a 371.25 MHz clock on its way to the serialisers and would apply to any design that flow places, Phosphor included -- Phosphor only works on HDMI today because Gowin placed it. What follows is that the project's remaining gap is precise and correctly aimed: the open flow cannot route the TMDS bit clock to the serialisers, the fix is the chipdb's clock network, and the design, seating, cable, monitor, firmware and capture path are each excluded by experiment rather than argument. Nothing was modified in any repository for this cycle -- both bitstreams already existed, one of them built earlier the same day -- and the apicula fork remains clean at `4281068`. The board is left running the Gowin build, so a power cycle returns it to seed 17. `evidence/hdmi-flow-controlled.txt` carries the two artifacts, the measurement, what it establishes and its limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 69 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The HDMI question is answered and the remaining work is the chipdb's clock network, which entries 64 to 66 narrowed to the synthetic GAMMA/HUB path whose input `HCLK_MUX_EPSILON30` no code drives, and which entry 66 established can only be resolved by measuring what feeds it with the vendor-bitstream oracle method rather than by admitting or inventing entries; that spend remains the user's decision, and this cycle does not change its cost. Two consequences are worth recording next: an open-built core that needs HDMI has a known, located reason to fail, so nothing should be built expecting otherwise until the clock network is modelled; and the project's own instrument, `tools/hdmi-frames.py`, still decides a frame's kind by a luma signature that mislabels a real dark-background picture as the card's logo, which has now produced two wrong conclusions and should be changed to use chroma. Also still open and untouched: the TinyTang socket-retry fix, the TinyTang active-log numbering non-conformance, and the HDMI connector's pin map, which the reference does not record and which any future DDC or EDID work would need. The ~440 MB of raw captures are in `/tmp` and deliberately not committed.

#### Files Modified:

- evidence/hdmi-flow-controlled.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: PASS

---

## 70 COMMIT Unreleased 2026-10-10T12:22:56-07:00

#### Coming From:

Unreleased 1d7799e

#### Purpose:

Make the project's HDMI capture classifier decide a frame's kind by chroma instead of by a luma signature that mislabels a real dark-background picture, because it has now mislabelled a working capture once and been trusted into two wrong conclusions.

#### Outcome:

The instrument now decides a frame's kind by chroma, and the change is verified against the three captures this project already holds. The defect was that `tools/hdmi-frames.py` classified by luma alone, so any frame with a dark background and bright pixels was labelled the capture card's own logo, a signature a real dark-background picture shares, and Phosphor's colourful visualiser was called the card's logo and two readings were drawn from that label before the chroma was checked by hand: that the Tang's HDMI emitted a valid signal carrying legal black, and that a monochrome capture was a picture. The tool had been printing the chroma it measured and not using it. It now tests chroma first, because a real picture varies in it while the card's flat idle field, its "No Video" overlay and a source's legal black are all monochrome with chroma pinned at 128, and only then describes the luma, separating the card's flat field from its overlay from plain monochrome; the docstring records why, and that the old rule mislabelled a working capture, so the mistake is not inherited. Verified against two known-good captures and one known-bad: `/tmp/hdmi-phosphor.yuv`, Phosphor through the Gowin flow at 60 frames, and `/tmp/hdmi-vendor.yuv`, the desktop core through the Gowin flow at 120 frames, both classify as PICTURE in every non-transition frame, while `/tmp/hdmi-desktop-now.yuv`, the open flow's seed 17 at 120 frames, classifies as NO PICTURE throughout, which is the separation the old rule could not make and which agrees with entry 69's controlled result that the vendor flow delivers colour and the open flow does not. `evidence/hdmi-chroma-classifier.txt` carries the defect, the rule and the full output. The project's position is unchanged by this cycle and is now fully stated: the purpose, TinyTang building and running fully open-source, is met on every count but one -- the open flow places, routes, packs, loads and runs, the VGA path renders perfectly on silicon, the clocks measure correct, Phosphor runs with video and audio, and the fs-to-bin path is validated -- and the single gap is that the open flow cannot route the 371.25 MHz TMDS bit clock to the serialisers, because nextpnr selects the fabric-fed ALPHA/BETA input where the vendor selects the HCLK network's GAMMA input at the divider, with the chipdb's network input unconnected. Nothing was built, loaded or changed on the board this cycle, no source, chipdb or bitstream changed, and the apicula fork remains clean at `4281068`. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 70 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The one remaining gap has a located cause and a single next move, and both are already costed: the open flow's failure to route the TMDS bit clock is a defect in the chipdb's clock network and not in the design, and entries 64 to 66 narrowed it to the model's synthetic GAMMA/HUB path whose input `HCLK_MUX_EPSILON30` no code ever drives, so it can neither be admitted nor invented, and entry 66 established that the only way to learn what should drive it is the vendor-bitstream oracle method, pinning one CLKDIV instance per vendor run with an `INS_LOC` side and bracket and decoding the lit table-48 rows, which remains the user's decision to spend. Any chipdb change must then be gated by `tools/chipdb-hclk-gaps.py` on `hclk5` and `hclk_pips`, where the spanning count must rise above 132 or the fork is restored, a gate that has correctly closed three attempts. Until the clock network is modelled, no core that needs HDMI should be built expecting it to work, and the two 2026-10-10 HDMI experiments already say so: same RTL through both flows gives colour on one and none on the other. Also open and untouched: the TinyTang socket-retry fix, which sits uncommitted in that repository; the TinyTang active-log numbering non-conformance; and the HDMI connector's pin map, which this repository's reference does not record and which any future DDC or EDID work would need. The capture instrument needs no further work for now, because it is now verified against known-good and known-bad controls and can be trusted for the next measurement.

#### Files Modified:

- tools/hdmi-frames.py
- evidence/hdmi-chroma-classifier.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 71 COMMIT Unreleased 2026-10-10T12:27:24-07:00

#### Coming From:

Unreleased c769040

#### Purpose:

Correct this repository's public description of the display, which now understates the project, and audit the technical reference against the build's current state so neither document sends the next agent after a question that has been answered.

#### Outcome:

The README's picture of the display was wrong in one direction and incomplete in the other, and both are corrected. Its opening paragraph still described the HDMI reason as the packer dropping an unencodable IOLOGIC lane and closed with the display "still to be confirmed on the board", and its Status list never mentioned VGA at all, so a reader would conclude the open-built core displays nothing; in fact the same core drives the PmodVGA output and the TinyDesk console holds on the monitor, which the user has confirmed repeatedly and which four power cycles established. The opening paragraph and the Status list now say that: VGA is marked done, with `evidence/desktop-vga-display.txt` and `evidence/clock-monitor.txt` behind it, and HDMI remains open with its cause stated as the controlled result it is -- the same RTL through both flows gives colour on one and none on the other, so the flow is the variable -- and its mechanism located in the clock model, where the vendor takes the 371.25 MHz TMDS bit clock off the dedicated HCLK network and the open flow's model leaves that network input undriven, so `hclk5` fails dedicated routing at all four serialiser sinks and at some placements cannot be routed at all. The "what wasn't verified" section's display bullet was rewritten on the same lines, and it now carries `evidence/hdmi-flow-controlled.txt` and `evidence/hclk-epsilon-undriven.txt` beside the older `evidence/desktop-clock-routing.txt` rather than pointing only at a file whose early sections are superseded. The reference audit found no settled record incorrect: every one bearing on this ground was read against the current state and stands, namely the PLL macro set and its row-108 gaps (DEV-010), the main clock's fabric fallback and the finding that skew does not order the display outcome (DEV-011), the model's clock data (TOOL-024), the placement macros (TOOL-026), the SDC dialect (TOOL-027), the seeds that fail outright on the bit clock (TOOL-028) and the silicon clock frequencies (BRD-009). Two records were added because the build earned them and nothing recorded them: **TOOL-029**, the clock model's hub input `HCLK_MUX_EPSILON30` is written by a hand-written default-PIP block in `apycula/chipdb.py` whose own comment says the GW5A tables do not describe the default PIPs so they are placed in cell (0, 0), and there it is only ever a *source* and never a destination, so it is undriven by construction and no vendor row is being dropped -- which is why admission cannot fix it and the driver must be measured from the vendor's bitstream, and which also records that `hclk_pips` and `clock_pips` share exactly one name, `VCC`, so their join is a node statement and not a name one; and **TOOL-030**, the bench's USB3 HDMI capture card emits frames with nothing driving it -- a flat field at luma 16 and its own `No Video` overlay, both monochrome at chroma 128 -- so chroma rather than a luma signature is what separates a picture from the card's own output, which is the instrument fact that cost this project two withdrawn readings. Both are sourced first-hand rather than transcribed: the `EPSILON` claim was read this session from the fork's `chipdb.py` at `4281068`, where all six uses of it are source arguments inside that block and it appears nowhere else in the package, and the card is identified by its own USB descriptors as `345f:2133 MACROSILICON Guermuk USB3 Video`, its behaviour verified against three captures with the corrected tool. The reference now holds 168 records with the index covering all of them, its routing table and review date are current, and its last_reviewed date needed no change because it is already 2026-10-10. Nothing was built, loaded or changed on the board, no source, chipdb or bitstream changed, and the apicula fork remains clean at `4281068` and in sync with its aquasock remote. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only `core-reference.md` changed among the control files under `.ai/` besides this appended entry, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 71 of the active log and a count within the 100-entry limit; the reference's own records were checked for unique identifiers, the full key set, allowed statuses and index coverage, and no conformance failure was found needing correction. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

The remaining work is unchanged and is the clock model, not the design: measure what should drive the hub's input with the vendor-bitstream oracle method, one CLKDIV pinned per vendor run with `INS_LOC "<inst>" {LEFT,RIGHT,BOTTOM}SIDE[0~7]` and the lit table-48 rows decoded at the block cell, because the placeholder cannot be admitted from the vendor's tables and `.ai/core.md` forbids inventing an entry, and gate any change that follows with `tools/chipdb-hclk-gaps.py` on `hclk_pips`, requiring `spanning` to rise above 132 and restoring the fork if it does not. That spend is still the user's decision, and it is now the only thing standing between this project and the purpose it was started for, since every other half is met: the open flow places, routes, packs, loads and runs, the clocks measure correct on silicon, VGA renders perfectly, Phosphor plays with video and audio, and the `.bin` conversion is validated. Both documents are now honest about that division, so the next cycle should either spend the oracle runs or take up one of the smaller open items rather than re-deriving the display's state: the TinyTang socket-retry fix, which sits uncommitted in that repository; the TinyTang active-log numbering non-conformance, which is a mechanical renumber; and the HDMI connector's pin map, which the reference still does not record and which any future DDC or EDID work would need. Nothing in the README's remaining "not verified" list is closed by this cycle: the core's OLED and audio paths are still unexercised, and the UART capture still drops the occasional byte.

#### Files Modified:

- README.md

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 72 COMMIT Unreleased 2026-10-10T12:43:31-07:00

#### Coming From:

Unreleased 3177ae5

#### Purpose:

Spend the vendor-bitstream oracle runs the last three cycles costed, or establish cheaply that they cannot answer the question they were costed for, before paying for them.

#### Outcome:

The instrument was prepared, the cheap half of the work was done first, and it changed the question: the oracle runs as specified cannot recover the driver they were aimed at, and the target is now a single named wire. The cycle began by validating its own instrument, because nothing here can be separated from the toolchain without it: a copy of the fork's `apycula` was rebuilt with the recorded command and reproduced the fork's own chipdb byte for byte, `57a1c2a5...` at 850,124 bytes, so a change to the generator is attributable to the change. Reading the generator then found a real defect that the previous three cycles had not: the branch of `gw5_make_hclk_pips` that builds the inter-HCLK pips tests `srcid in range(hclk_off, ...)` but is nested inside `if srcid < hclk_off:`, so it is unreachable, confirmed both by reading the source with indentation made explicit and by parsing the function with `ast` and dumping the chain; and the five inter-HCLK bridge cells `(63,0) (63,181) (108,0) (108,118) (108,181)` are never walked at all because `gw5_hclk_idx` returns -1 there. The vendor's inter-HCLK rows are therefore dropped twice, and the model's only inter-HCLK pips are the hand-written ones at `(0,0)` whose endpoints are string literals rather than table names. That defect was fixed in a sandbox copy -- branch dedented, bridges admitted -- and measured rather than assumed: the database grew to 850,964 bytes at `9ed2b1b9...`, and the gate is flat, `spanning` 132 to 132 with undriven 236 to 272 and dead-end 316 to 404, while the tile graph splits from one component into six with the five bridges as islands. The gate's rule is that spanning must rise above 132, so this attempt is closed, the fourth it has correctly closed, and the result independently corroborates the earlier note that those rows are intra-cell muxes by showing that under the `+5*hclk_off` naming their endpoints are consumed by nothing else. What the built model actually contains was then read out, and it is the finding: at `(81,181)`, the block that serves two of this design's three TMDS serialisers and the `CLKDIV` that divides the bit clock, every input of every mux except the fabric entry traces to a wire that is driven nowhere -- `HCLK_MUX_ALPHA30` from `BUF_AO30` (whose own input is the undriven `HCLK_MUX_EPSILON30`), `BUF_BO30` and the constant tie-offs, `HCLK_MUX_GAMMA30` from `HCLK_UNK563`, `571` and `581`, and `HCLK_MUX_BETA30` from `VSS`, `VCC`, block-local 16 and `L2HCLK30`, of which only `L2HCLK30` is driven and it is driven by nextpnr's fabric entry rather than by any pip; across the die, `HCLK_GCLK_MUX` is driven nowhere and `HCLK_MUX_DELTA` drives nothing, so the inter-HCLK ring is closed at both ends. The model therefore offers **no dedicated entry into any HCLK block**, which is the graph-level fact behind the three `Failed to route net 'hclk5' ... using dedicated routing` warnings and the reason every open-flow bitstream carries the bit clock on fabric. The vendor's own data then names the wire: decoding the vendor's desktop bitstream with the unpacker's own `parse_hclk_block` gives exactly one lit HCLK block out of 18,122 visits, `(81,181)`, reading `CLKDIV_0`, `HCLK_MUX_ALPHA30 = HCLK_BUF_BO30` and `HCLK_MUX_GAMMA30 = HCLK_UNK581`; and the vendor's table 48 at that cell, ttyp 276 with 165 rows, carries `(16,20) (16,34) (16,35) (16,36) (16,37) (20,24)` -- block-local 16 into all four BETA muxes and into `HCLK_MUX_GAMMA30` through local 20, which is the same chain the model already builds. **Block-local wire 16 is the block's clock entry**, and nothing in table 48 drives it, so its driver is a fuse-less default or an off-table edge. That is what changes the plan: the perturbation oracle works by decoding lit table-48 fuses, and a fuse-less default emits no fuses, so the instrument the last three cycles costed cannot recover this driver. No repository was modified and nothing was built or loaded for the board; the fork is clean at `4281068` with its chipdb byte-identical, and every probe ran against copies in `/tmp`. `evidence/hclk-entry-path.txt` carries the control, the unreachable branch, the measured gate result, the model read-out, the vendor decode and the limits, including that the routing consequence is stated as a graph fact rather than measured. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 72 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Decide with the user which instrument measures a fuse-less default, because the one the last three cycles costed cannot and this cycle should not be spent pressing it. Two are named and both are cheaper than a perturbation sweep. The first is to attack the routing directly rather than the fuse: the model already contains the vendor's own chain at `(81,181)` -- block-local 16 into the BETA muxes and through local 20 into `HCLK_MUX_GAMMA30` -- and the only thing absent is a driver for local 16, so the candidate is to join that wire to a source the project has already measured, rebuild, and let the *router* be the judge, which means accepting that `tools/chipdb-hclk-gaps.py`'s spanning count is the wrong gate for an entry that is a node statement rather than a pip: the measured clock-plane escape of TOOL-029 is exactly such a join, and it did not move any pip count either. The second is a vendor run that moves the *design* rather than the pin -- place the vendor core so a different HCLK block serves the divider, or add a second CLKDIV on another lane, and decode which block lights: if local 16 is driven in every placement the driver is a device default, and if it appears only where a PLL-adjacent block serves the clock then the entry is the block-to-block path this model is missing. Both are consequences of this cycle's finding and neither is authorized yet, so the cycle ends here rather than choosing for the user. Independently of which is taken: an open-flow build that needs HDMI should still not be expected to work, the VGA half still renders perfectly and needs no work, and the smaller open items are unchanged -- the TinyTang socket-retry fix, the TinyTang active-log numbering non-conformance, and the HDMI connector's pin map the reference does not record.

#### Files Modified:

- evidence/hclk-entry-path.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 73 COMMIT Unreleased 2026-10-10T13:00:57-07:00

#### Coming From:

Unreleased def409f

#### Purpose:

Measure what drives the HCLK block's clock entry, so the model can be given the dedicated path from the PLL to the TMDS serialisers that the last four cycles have been working toward.

#### Outcome:

The entry wire was searched for in every place it could be, and it is in none of them -- and on the way the cycle found two real generator defects, closed one candidate by measurement, and produced a gate pass that it then proved to be an artifact. Both instruments were controlled before anything was concluded from them: the sandbox database rebuild reproduces the fork's chipdb byte for byte at `57a1c2a5...` and 850,124 bytes, and the architecture rebuild was controlled the same way, its `chipdb-lanefix.bba` coming out at 93,487,534 bytes, the recorded size, with the routing of the verifytree netlist reproducing the recorded baseline exactly at four `hclk5` failures, 1199 `clk` failures and 1204 in total. The generator defects are these. The branch of `gw5_make_hclk_pips` that builds the inter-HCLK pips tests `srcid in range(hclk_off, ...)` but is nested inside `if srcid < hclk_off:`, so it can never fire -- confirmed by reading the source with indentation made explicit and by parsing the function with `ast` and dumping the chain -- and the five inter-HCLK bridge cells `(63,0) (63,181) (108,0) (108,118) (108,181)` are never walked at all because `gw5_hclk_idx` returns -1 there, though the vendor's data gives each eight table-48 rows, all inter-HCLK. Both were fixed in a sandbox copy and measured. Under the naming the branch was written to use, `hclknames[srcid + 5 * hclk_off]`, the gate fails: spanning 132 to 132 with the five bridges isolated as five new components. Under the vendor's own ids it passes -- spanning 132 to 178, one component, the first rise any attempt has produced -- so the architecture was built from it and the netlist routed, and **the route is untouched: four `hclk5` failures, 1199 `clk`, 1204 total, identical to the control and to the recorded baseline.** The rise is an aliasing artifact and the mechanism is visible: `hclknames` is banded by block at a stride of 187, so naming an inter-HCLK row's endpoint `hclknames[195]` makes it the same wire as block 1's local 8, and the bridge rows do carry block-1-band ids, so they join block 1's own wires -- a real graph connection with no counterpart on the die. That is what the `+ 5 * hclk_off` naming exists to prevent, and it is the strongest statement yet of something the gate tool says about itself: spanning is necessary and not sufficient, and it can be raised by a naming accident, while the routing run is the acceptance test. The search that the whole cycle was for then came back empty, which is the finding. Every tile type in the device's `.fse` was scanned in both tables that could carry the edge, and nothing drives the entry locals of block 3, the block that serves two of this design's three TMDS serialisers and its divider. Table 48's only cross-band rows anywhere on the die drive block 1's locals 8-11 from ids 187-194 and do not touch block 3; table 38's low-id rows are clock-network rows and not block entries, `clknames[8]` being `SPINE8` and `clknames[81]` being `TLPLL0CLK0`, so a row `81 -> 8` at the central bridge is the ordinary PLL-clock-to-SPINE entry and the shared numbering with block 0's locals is a collision rather than a connection. The block's driver is therefore a fuse-less default or an edge from a structure these tables do not describe, and that changes the plan again in a way the user should decide: a fuse cannot show a fuse-less connection, so neither the perturbation oracle nor any decode of a bitstream can recover it, and the instrument four cycles have been costed cannot answer this question. Nor is the alternative free: `tools/desktop-clock-distribution.py` already forced the PLL clock onto the modelled network through a static DCS, it made the clock route in the model, and the bitstream it produced did not boot on hardware on 2026-10-09, which is why it is off by default -- the same shape as joining the entry to a chosen source and letting the router judge, and it failed on the board rather than in the report. Nothing was modified in any repository: both defects remain unfixed in the fork deliberately, every database and architecture was built from copies in `/tmp`, and the fork is clean at `4281068` with its chipdb byte-identical. `evidence/hclk-inter-hclk-admission.txt` carries both controls, the two defects, both tests with their gate and routing results, the aliasing mechanism, the empty scan and its limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 73 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Decide with the user which instrument can measure a fuse-less default, because this cycle establishes that no bitstream can, and that the model-side alternative has already been tried once and produced a bitstream that did not boot. Three are named and each is honest about what it costs. The one with the best evidence behind it is silicon: the entry path is a connection inside one block, and a design that routes a clock into that block and reports it through the 0x10 register channel -- the instrument this project already built for the clock monitor -- would measure it where it actually exists rather than infer it. The second is to accept an unmeasured join as an experiment and judge it by whether the board boots, which is what the static-DCS attempt did and it did not, so repeating it should be done knowing that the last one failed on hardware and with the failing bitstream kept for comparison. The third is to leave the HDMI half alone, since every other part of the purpose is met and the gap is now characterised as one wire inside one block rather than as an unmeasured idea, and spend the time on the smaller open items instead. Whichever is chosen, two things should not be left standing: the two generator defects are real and unfixed, and the spanning gate must not be used alone again -- a change that raises it can change no route, so any future chipdb change should be routed before it is believed. The board is untouched and still holds seed 17, VGA renders perfectly and HDMI is still dark, and the smaller items are unchanged: the TinyTang socket-retry fix, the TinyTang active-log numbering non-conformance, and the HDMI connector's pin map the reference does not record.

#### Files Modified:

- evidence/hclk-inter-hclk-admission.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 74 COMMIT Unreleased 2026-10-10T13:07:38-07:00

#### Coming From:

Unreleased 5deb24d

#### Purpose:

Prepare the silicon measurement the user chose -- a counter on the bit clock read back through the 0x10 register channel -- and establish whether it can answer the question before it is built.

#### Outcome:

Preparing the chosen instrument refuted it, and looking for one that could found the missing edge in the vendor's own tables. The refutation first, because it retracts this project's own recommendation: `hclk` is the divider's output and `hclk5` its input, so a fabric-routed 371.25 MHz arriving at the divider correctly is already established on silicon, since `hclk` measures 74.2496 to 74.2501 MHz over four power cycles and 74.250 times five is 371.25; a counter on `hclk5` would read that same rate and add nothing. Nor can a counter see what is actually unmeasured, which is the last hop into the IOLOGIC's `FCLKA` and the serialiser's own 5:1 gearbox, because a single flop has one clock pin and therefore cannot express the inter-sink skew -- 2.759 ns on a 2.6936 ns period -- that would break a gearbox, and a fabric flop is not an OSER10 either. And the wire in question is inside the HCLK block primitive, not in the netlist, so neither a host-side instrument nor an on-chip analyser reading design nets can reach it. The instrument would have returned a correct rate and left the question where it was. What the search found instead is that the generator never wires the HCLK block's connection to the global clock at all. Read out of the built database, each block has eight global-clock pins which the wirename table gives real names -- `HCLK_GCLK30` is id 684 and the file's own comment calls them the GCLK pins -- and in `hclk_pips` not one pip mentions any of them: driven nowhere and driving nothing, eight per block, and with them the inter-HCLK ring's input, which the same dump shows is fed by `HCLK_GCLK_MUX30`, itself undriven. The asymmetry is the tell: the outbound direction is fully modelled and table-driven, `HCLK_TO_GCLK30` driven at `(81,181)` by `HCLK_UNK564`, `572` and `582` and driving the four BETA muxes, built by `gw5_make_hclk_to_clk_gates` from real table-48 rows with their fuses, while the inbound gate has no counterpart in the generator. The vendor's own data does carry it: scanning every tile type in the device's `.fse` for rows whose destination is one of the forty-eight GCLK pin ids finds table 38 driving `HCLK_GCLK06` from ids 113 to 120 at tile types 200 and 212, `HCLK_GCLK07` from the same range at 205 and 217, and `HCLK_GCLK10` from 311 to 318 at tile type 84, plus a table-48 row into the same pin at tile type 274. Block 1's appearing in both tables is the cross-namespace shape: table 38 is the clock-mux table and its ids are clock-network ids, while the destination is an HCLK pin. The generator loses them for a reason that is now measured rather than argued -- `fse_clock_pips_138` names both ends of a table-38 row from `clknames`, and the clock name table has no entry at those ids, `clknames[684]` through `clknames[691]` all being `None` while `hclknames[684..691]` are the GCLK pins -- so a row whose destination is an HCLK pin is named out of a table that does not contain it and never becomes an edge into the block. It is the same boundary the earlier cycles kept meeting from the other side, that `hclk_pips` and `clock_pips` share only `VCC` as a name because an id in the two tables means two different wires, and these rows cross it deliberately. The consequence is the first candidate this project has had for the HDMI gap that needs nothing invented: the missing edge is clock network to the block's global-clock pin, it is written in the vendor's tables, and the model loses it by namespace. It also explains the model's defect without a fuse-less default, since the block's muxes are fed from wires whose driver is the GCLK pin and the GCLK pin has no edge in either direction. Nothing was implemented or tested: the change belongs in `fse_clock_pips_138`, needs the destination id resolved against the HCLK namespace with the block offset for the tile types that carry the rows, and then the database and the architecture must be rebuilt and the desktop core **routed**, because the previous cycle established that a raising gate is not a result. Nothing was modified in any repository, no database or architecture was built, and the fork remains clean at `4281068` with its chipdb byte-identical. `evidence/hclk-gclk-pins.txt` carries the refutation, the unconnected pins, the vendor's rows, the namespace mechanism and the limits. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 74 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Implement the inbound gate and route it, because that is now a measured target rather than a guess and it has a stated acceptance test. The change is in `fse_clock_pips_138`: for a table-38 row whose destination id is an HCLK-namespace id -- the GCLK pins, ids 684 to 691 for block 3 and 123 plus 187 times the block for the rest -- name the destination from `hclknames` with the block's offset instead of from `clknames`, and let the source stay a clock-network wire, which produces the edge from the clock plane into the block that the model has never had; the tile types known to carry the rows are 200, 205, 212, 217, 84 and 274, and every tile type should be scanned for more before the change is written. Rebuild the database and the architecture from copies in `/tmp`, then **route** the desktop core and require `Failed to route net 'hclk5'` to fall below four with `clk` falling from 1199, because a rising `spanning` count is necessary and not sufficient and the previous cycle showed it can be raised by a naming accident. If the route improves, build, pack, convert and load, and have the user look at HDMI with VGA still perfect; if it does not, the model-side avenue is closed and the honest position is that the HDMI half is characterised but not repairable with what is known, which is worth recording as plainly as the rest. Two things stay open regardless: the two generator defects of entry 73 remain unfixed in the fork, and the smaller items are unchanged -- the TinyTang socket-retry fix, the TinyTang active-log numbering non-conformance, and the HDMI connector's pin map the reference does not record. The board is untouched and still holds seed 17, VGA perfect and HDMI dark.

#### Files Modified:

- evidence/hclk-gclk-pins.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 75 COMMIT Unreleased 2026-10-10T13:16:54-07:00

#### Coming From:

Unreleased 766c0c2

#### Purpose:

Implement the inbound global-clock gate in the generator and test it by routing the desktop core, since entry 74 found the edge in the vendor's own tables and the acceptance test for a chipdb change is the route and not the gate.

#### Outcome:

The gate was implemented, refined on evidence, and found inert -- and the measurement that makes it inert also closes the avenue. The change is in the CLOCK_MUX loop of `fse_clock_pips_138`, resolving each endpoint against the namespace its own name belongs to instead of always naming it from `clknames`, and letting a row whose destination lands in the HCLK plane past the source filters that would otherwise drop it. The first form preferred any HCLK-ish name and was a measured regression: the database grew to 857,092 bytes at `c2858174...`, and routing the desktop core turned `desktop_sockets.pixel_clk` from zero unrouted arcs into 1068, with the total rising from 1204 to 2272 while `hclk5` stayed at four and `clk` at 1199. The mechanism is the id-means-two-wires boundary this whole series has been circling, and it is visible in the name tables: id 113 is `UNK113` in `clknames`, which is a real clock wire, and `HCLK_UNK113` in `hclknames`, which is a different wire in the HCLK plane, so preferring the HCLK name wherever one exists renames the clock plane's own wires and the pixel clock loses its routes. The second form therefore prefers an HCLK name only when it is *structural* -- `HCLK_GCLK*`, `HCLK_MUX_*`, `HCLK_BUF_*`, `CLKDIV_*`, `L2HCLK*` -- and never the generic `HCLK_UNK*` filler. That one is inert: the database is 852,240 bytes at `c69325c1...` and the architecture 34,238,920 bytes against the control's 34,221,966, so the edges were added and the architecture changed, and **the route is identical to the baseline on every count, `hclk5` four, `clk` 1199, `desktop_sockets.pixel_clk` zero and 1204 in total**. The gate is unchanged at 132, 236 and 316, which is expected because the change is in `clock_pips` and `tools/chipdb-hclk-gaps.py` reads `hclk_pips`; routing is the whole of the evidence for this change. Why it is inert is the finding: the inbound GCLK rows the vendor's tables carry are at tile types 200, 205, 212, 217, 84 and 274, and they drive `HCLK_GCLK06`, `HCLK_GCLK07` and `HCLK_GCLK10`, which belong to blocks 0 and 1, while this design's serialisers and its divider are served by block 3 at `(81,181)`, whose tile type is 276 and which carries no inbound GCLK row at all. The fix is right in kind and lands on blocks the design does not use. Put beside the previous cycle's scan, the position is closed on every side: block 3's entry locals are driven by no row in table 48 at any tile type, the inbound GCLK rows in table 38 exist only for other blocks' tile types, the broad namespace fix is a measured regression on the clock plane and the narrow one is measured inert, so every model-side change available closes either to nothing or to worse. Nothing was landed: both variants exist only in `/tmp`, the fork is clean at `4281068` with its chipdb byte-identical, and no architecture or database was installed anywhere. `evidence/hclk-gclk-inbound-gate.txt` carries the change, both variants with their routing results, the aliasing mechanism that made the first a regression, why the second is inert, and the limits, including that this is one netlist at one seed on one device and that the control reproduced the recorded baseline exactly so the null result is attributable to the architecture. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that only this appended entry changed under `.ai/`, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 75 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

Choose between the two things that remain, because the model-side avenue is now closed by measurement rather than by opinion. The first is to force the connection the model cannot derive and judge it on the board, which the project has done once: `tools/desktop-clock-distribution.py` forces the main clock onto the modelled network through a static DCS, it made the clock route in the model, and its bitstream did not boot on 2026-10-09, so repeating that shape should be done knowing the last attempt failed on hardware and with the failing bitstream kept beside the new one for comparison. The second is to stop here, and it is the better-founded choice: every other part of the purpose is met, the gap is characterised down to a wire inside one primitive that the vendor's own tables do not describe for the block this design uses, and the remaining work is a guess whose one previous trial did not boot. If the second is taken, the honest record is a README line and a reference record, not a fix, and the smaller open items are where the time should go: the TinyTang socket-retry fix, the TinyTang active-log numbering non-conformance, and the HDMI connector's pin map the reference does not record. Either way, two things should not be left standing: the two generator defects of entry 73 -- the unreachable inter-HCLK branch and the unwalked bridge cells -- are real and unfixed, and the broad namespace preference measured this cycle must not be re-tried, because preferring `HCLK_UNK<n>` over `UNK<n>` costs the clock plane 1068 routes. The board is untouched and still holds seed 17, VGA perfect and HDMI dark.

#### Files Modified:

- evidence/hclk-gclk-inbound-gate.txt

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 76 COMMIT Unreleased 2026-10-10T13:18:53-07:00

#### Coming From:

Unreleased a1eaf84

#### Purpose:

Close the HDMI and clock-model issue at the user's direction, recording the position in the repository's public documents rather than leaving it to the log.

#### Outcome:

The issue is closed as characterised rather than fixed, and the closure is now in the documents a reader starts from. The README says it in the three places that matter: the opening paragraph ends on the finding that the HCLK block serving this core has no clock entry anywhere in the vendor's own device tables and that every change this project can make to the generated model either moves no route or costs the pixel clock a thousand of them, the HDMI status item ends on the same statement with the note that HDMI on the open flow is out of scope until a measured clock entry exists, and the not-verified section's HDMI bullet was re-pointed from "a device database job" to the closure so that a future reader is not sent to work the log has already carried to a measured end. The reference gained **TOOL-031**, which records the whole finding in one place: the modelled HCLK network has no entry into any block, with each block's eight global-clock pins named by the wirename table and appearing in no pip at all, the inter-HCLK ring closed at both ends, and the block that serves this project's design driven by a wire nothing drives; that the vendor's own data carries an inbound gate but only for blocks 0 and 1, at tile types 200, 205, 212, 217, 84 and 274, while the block this design uses is tile type 276 and carries none; that implementing the fix was measured both ways and that preferring any HCLK-ish name is a regression costing the pixel clock 1068 routes while preferring only structural names is inert; and that the two generator defects remain known and unfixed, the unreachable inter-HCLK branch and the five unwalked bridge cells. It also carries the lesson the last three cycles paid for: the acceptance test for a change in this area is the route, not the spanning count, which a naming accident can raise without moving any route. One correction is recorded here rather than left to stand, and it is this project's own error: TOOL-029's consequence clause asserted that `.ai/core.md` forbids inventing chipdb entries, and that file carries no such rule -- its licence section asks only that licensing and attribution be respected and that the user be told when intellectual property is used -- so the clause now names the rule that actually binds, this reference's own, that a project or diagnostic choice is never recorded as a device limit and nothing is recorded that has not been looked up. The same unsupported attribution appears in settled log entries 64 to 66 and 70, which cannot be rewritten and are left as the record of what was believed at the time. Nothing was built, loaded or changed on the board, no source, chipdb or bitstream changed, and the apicula fork remains clean at `4281068` with its chipdb byte-identical; the two generator defects are recorded rather than fixed, deliberately, so that whoever takes them up starts from a clean fork. The reference audits clean at 169 records with the index covering all of them, unique identifiers, the full key set and allowed statuses, and its review date is unchanged at 2026-10-10. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai` diff, confirmed that `core.md` and settled history are intact and that `core-reference.md` and this appended entry are the only `.ai` changes, and validated the four-field header, six canonical sections, prose in Outcome and Next Steps, an allowed Status set, sequential numbering as entry 76 of the active log and a count within the 100-entry limit. No part of this repository, TinyTang or Tang-Phosphor was found to use intellectual property beyond what `THIRD_PARTY.md` already records.

#### Next Steps:

No work remains on the HDMI or clock-model question, and the way back in is recorded rather than remembered: TOOL-031 names the finding, the defects and the acceptance test, and the four evidence files behind it are `hclk-entry-path.txt`, `hclk-inter-hclk-admission.txt`, `hclk-gclk-pins.txt` and `hclk-gclk-inbound-gate.txt`. If anyone returns, the two things not to repeat are the broad namespace preference, which costs the clock plane 1068 routes, and treating a rising spanning count as a result. The purpose this project was started for is otherwise met and should be read that way: the open flow places, routes, packs, loads and runs, the clocks measure correct on silicon, VGA renders perfectly, Phosphor plays with video and audio, and the `.fs` to `.bin` path is validated; the one gap is characterised to a wire inside one primitive and is out of scope until a measured clock entry exists. What is left is the smaller work, and it is real rather than cosmetic: the TinyTang socket-retry fix, which sits uncommitted in that repository; the TinyTang active-log numbering non-conformance, which is a mechanical renumber; and the HDMI connector's pin map, which this repository's reference does not record and which any future DDC or EDID work would need. The desktop core's OLED and audio paths also remain unexercised, and the UART capture still drops the occasional byte.

#### Files Modified:

- README.md

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 77 COMMIT Unreleased 2026-10-10T16:22:52-07:00

#### Coming From:

Unreleased 6c20df9

#### Purpose:

Record the result of reopening the HDMI and clock-model question on the user's direction, testing two modelled database defaults against a reproduced hardware-proven bitstream.

#### Outcome:

Entry 76 closed this question as characterised and unfixable from the vendor's data; the user then directed that a MODELLED PROJECT DEFAULT be added anyway and judged by the routing run and then by hardware, explicitly reversing TOOL-029's "nor by invention", and decided that this repository owns the resulting cycles. The ground truth the question needed was built first, because none of the earlier work had one: a `prepare-only` reconstruction of the design tree (the tree in hand predated `clock_monitor.sv` and failed synthesis outright with `ERROR: 'src/desktop/clock_monitor.sv': No such file or directory`), then `patches/0001-open-toolchain-portability.patch` applied to it, then `scripts/build-desktop-core.sh`. At `NEXTPNR_SEED=17` that flow produced, from these sources, a bitstream byte-identical to the hardware-proven one: `s17.core.bin`, sha256 `90d3fa3a84fa8cf80ca2d7d107fde9e00ac15b4362f34bba0d8ddeef53155718`, 4,463,286 bytes, matching the recorded `desktop-monitor.90d3fa3a84fa.bin`; loaded on the board it declared its sockets and answered `core 0x54 (ABI 1.1) has 0xc0 = 0x0230`. That run passes gate 2b with setup 0 and hold 0, and regresses gate 2c only in `clk` fabric fallbacks, 943 to 1199 -- exactly the 256 `clk`-domain flops the clock monitor adds, measured against a profile that predates it. Three errors of the agent's own were caught by this repository's instruments rather than by inspection, and are recorded so they cost nothing next time: skipping gate 2b, which packed a netlist with hold violations and made the user's VGA console render dark green and orange -- a build running by luck, not a core with wrong colours; routing at nextpnr's default seed instead of the flow's 23 or 17, which is what produced those violations; and routing a stale netlist from an earlier tree. Two modelled defaults were then built, each in a copy under `/tmp` with the fork left clean at `4281068`, and each tested through the same flow at seed 17: pips from every PLL cell's `MPLLCLKOUT0..6` into `HCLK_MUX_EPSILON<block><lane>`, and into `HCLK_TO_GCLK<block><lane>`, the latter chosen because the vendor's own bitstream at this block records `HCLK_MUX_ALPHA30 = HCLK_BUF_BO30` and the buffer's input chain is `HCLK_BUF_BI <- HCLK_MUX_BETA <- {L2HCLK, HCLK_TO_GCLK}`, so BETA is the entry the vendor uses. Both are refuted. Neither moves `hclk5` off fabric -- the clock topology of both is identical to the control's, `hclk5` fabric 4 sinks and `clk` fabric 1199 -- and both fail gate 2b, hold 3 and hold 2 respectively against the control's 0. The mechanism is now named rather than guessed: `create_hclk_switch_matrix` calls `create_reuse_wire(tt, src, "HCLK")` on every pip source, and `create_reuse_wire` OVERWRITES an existing wire's type, so a modelled pip from a PLL output is only taken by the clock router once the PLL's own output wire has been re-typed from `PLL_O` to `HCLK` -- and that re-typing destroys the PLL, yielding a core that configures and then answers nothing, which is exactly what the board showed. Sparing `PLL_O` keeps the PLL alive and makes the pips inert. No configuration of this idea wins, and the fix that spares `PLL_O` was separately verified inert for the control, whose architecture rebuilds byte-identically with and without it. No repository was modified by any of this; every build, database and bitstream lived under `/tmp`, and the board was returned to its working core.

#### Next Steps:

HDMI stands characterised as entry 76 concluded, and should be read that way: an open-flow build carries no HDMI, the configuration that rides `clk` and `hclk5` on general fabric is the one that passes the timing gate and reproduces the hardware-proven image byte for byte, and nothing should be chosen in the expectation that a build brings the display up. What is new is the record rather than the verdict: a reproduced ground truth, two refuted candidates with a named mechanism, and three methodology errors that the gates caught. A future attempt must use a different mechanism than a pip out of a PLL's clock output; a candidate that re-types a PLL's own wire cannot work, and one that does not will not be taken. Two smaller things are worth knowing: `create_reuse_wire`'s overwrite of an existing wire type is a hazard for any future modelled default, and the flow's seed, not nextpnr's default, is what decides whether a placement is timing-clean. The HDMI connector's pin map remains unrecorded in this reference, which any DDC or EDID work would need; the desktop core's OLED and audio paths remain unexercised; and the UART capture still drops the occasional byte.

#### Files Modified:

None.

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 78 COMMIT Unreleased 2026-10-13T18:28:35-07:00

#### Coming From:

Unreleased 737ddb4

#### Purpose:

Correct this repository where later work in the TinyTang tree overtook it, and give it the licence it never had.

#### Outcome:

Later work overtook three of this repository's conclusions, and all three were corrected in place. The README's opening said the desktop core's HDMI "is the one thing that does not work" and closed by saying an open-flow build carries no HDMI, and its status list kept an unchecked "...and over HDMI" item; each now records that the operative fault was not the clock model's entry into an HCLK block but the fork's chipdb splitting each long side between its HCLK blocks at the row-63 inter-HCLK bridge instead of at the block midpoint, so `io2hclk` served the TMDS serialiser's row from the wrong block, and that apicula `93761f4` moves the split to the midpoint while the packer corrections in `1c2b6cb` do the rest. The desktop core drives HDMI on hardware, and TinyTang's serial-clock PLL move and OSER10 clock lane held the picture to 60 C, which TinyTang's core-log entries 52 and 55 and its `THIRD_PARTY.md` record. `TOOL-031` drew the same wrong conclusion in its consequence and was revised in place, its statement flagged as not re-measured. The README also now states that this repository is a reference and not a build input, which TinyTang's `deps.conf` records. Finally, the repository had no `LICENSE` at all; it now carries MIT, and because the files under `patches/` are modifications to upstream sources the licence names their terms rather than leaving them implied: `0001-open-toolchain-portability.patch` patches nestang's `src/iosys/iosys_bl616.v` and so reproduces lines of GPL-3.0 code, while `0002` and `0003` patch apicula, which is MIT. No build, deployment or hardware test applies. The core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai/` diff, confirmed `.ai/core.md` was not changed and no settled log entry was rewritten, and validated this entry's six sections, sequential number, prose, Status values and the log's 100-entry limit.

#### Next Steps:

`THIRD_PARTY.md` records the components this repository uses but does not mention the `patches/` directory at all, which the licence now points at; a future cycle should give the patches their own entry there. Beyond that this repository stays as it is: its conclusions are history, its corrections point at TinyTang for the current record, and nothing in a release links against it.

#### Files Modified:

- LICENSE
- README.md

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 79 COMMIT Unreleased 2026-11-03T21:00:29-07:00

#### Coming From:

Unreleased 3501e26

#### Purpose:

Correct this repository's licensing record where it claimed the device database this flow generates is apicula's MIT work, which it is not.

#### Outcome:

`THIRD_PARTY.md`'s Project Apicula section said the device databases this whole flow rests on, "including `GW5AST-138C.msgpack.xz`", are apicula's and MIT. That is true of the databases apicula publishes for devices it has documentation for and false of the one this flow uses: `apycula.chipdb_builder` parses Gowin's proprietary device files under `$GOWINHOME/IDE/share/device/GW5AST-138C/` -- `GW5AST-138C.fse`, `.dat` and `.tm` -- and writes the database from them, so the builder is MIT and what it emits is derived from vendor data whose terms are Gowin's. `TOOLCHAIN.md` already said the database is "regenerated locally, never fetched, and a clone alone cannot produce a bitstream"; the licence record contradicted it, and the record is what anyone redistributing a release would read. The section now separates the tooling, which is apicula's and MIT, from the generated database, which is vendor-derived, and says why this repository ships the recipe and a digest rather than the file. The correction is dated in place rather than silently rewritten, because the previous claim could have been relied on. Nothing else was found to be affected: the rest of the file's attributions were re-read against what each component actually is, and the other three entries -- nextpnr ISC, yosys ISC, and the not-redistributed section covering Sipeed's and Gowin's bundles -- are accurate as written. This was a documentation-only cycle: no tool, script, finding or evidence file changed, no build was made and no hardware was involved, so all three statuses are not applicable. The required core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai/` diff and confirmed it touches only this log, that `.ai/core.md` was not changed and no settled entry was rewritten, and validated this entry as number 79 of the active log with exactly six sections, one-sentence Purpose, prose in Outcome and Next Steps, allowed Status values and only eligible paths in Files Modified. Numbering did not land where it was first written: this entry was begun as 78 against local `737ddb4`, and the push was refused because `3501e26` -- itself entry 78 -- had landed upstream while the working copy sat one commit behind. The work was moved onto that tip and renumbered rather than forced over it, so the upstream entry 78 keeps its number and this one follows it.

#### Next Steps:

The open licensing question is unchanged and is the user's to decide, not this file's to answer: `deps.conf` in TinyTang records the database's digest and the recipe to regenerate it, and a release for a machine without the vendor install would need the database shipped, which is a redistribution decision about vendor-derived data before it is an engineering one. The same applies to the Gowin EDA install the generator needs, already listed as an unpinned vendor gap. Nothing else in this repository depends on the corrected wording; the claims in `TOOLCHAIN.md` and `FINDINGS.md` were checked against it and agree. A working copy that sits behind `origin` costs a cycle to notice, so keeping it fetched before starting a cycle is worth doing rather than discovering at push time.

#### Files Modified:

- THIRD_PARTY.md

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 80 COMMIT Unreleased 2026-11-30T16:48:41-07:00

#### Coming From:

Unreleased 14bfbd7

#### Purpose:

Move this project's toolchains from `/home/vash` into a gitignored `toolchain/` beside the repository, at the operator's direction that nothing TinyTang builds from a home directory.

#### Outcome:

Tang-Build's toolchains now live in `toolchain/` and every script resolves them from there, which makes this repository the one place that documents and names the set the sibling projects share. `scripts/env.sh` is new and is the single source: it derives `TANG_TOOLS` from its own location, names `OSS_CAD_SUITE`, `NEXTPNR_BUILD`, `APICULA_FORK`, `GOWINHOME`, `PYDEPS`, `PY` and `TANG_BUILD_OUT`, exports `PYTHONHOME` for nextpnr's embedded interpreter, and fails with a message naming the missing path when the tools are absent, so a checkout moved anywhere still finds its tools and a half-installed set cannot be mistaken for a working one. It also settles a hazard this file already recorded twice: build outputs go under the gitignored `build/`, not into `toolchain/` and not into `/tmp`, which had cost this project a bitstream to a reboot. `scripts/build-clock-smoke.sh`, `scripts/build-desktop-core.sh` and `scripts/pnr-desktop.sh` now source it instead of naming `/home/vash/tools/nextpnr-mathieufro`, `/home/vash/oss-cad-suite/py3bin/python3` and `/home/vash/tools/pydeps`, and `build-clock-smoke.sh` writes to `$TANG_BUILD_OUT/clock-smoke` rather than `/home/vash/tools/clock-smoke`; all three parse. Four sweep scripts under `tools/` were missed by this entry's first inventory and are corrected here rather than left: `sweep-desktop-bins.sh`, `sweep-hclk5-parallel.sh`, `sweep-hclk5-seeds.sh` and `sweep-timing-parallel.sh` named `/home/vash/oss-cad-suite` and `/home/vash/tools/pydeps`; each now sources `scripts/env.sh` beside its existing root computation and takes `$OSS_CAD_SUITE` and `$PYDEPS`, and all four parse. `TOOLCHAIN.md` now extracts the bundle into `toolchain/`, names `toolchain/nextpnr-mathieufro/nextpnr-himbaechel` and `toolchain/pydeps`, and says `scripts/env.sh` is the one place that names paths, while `FINDINGS.md`'s two references follow. `toolchain/` is gitignored, and nothing was tracked under it before it was created, which was checked with `git ls-files` rather than assumed: the directory holds 9.7 GB — oss-cad-suite, the Gowin IDE, both cross toolchains, `pydeps` and the nextpnr builds — copied from `/home/vash` with apparent byte size and file count verified per directory. The originals were left in place because eight other repositories still name them; that removal belongs to the cycle that migrates the last of them. `.ai/core.md` was not changed. The core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai/` diff, confirmed `.ai/core.md` unchanged and that no settled log entry was altered, checked this entry's six sections and their canonical order, prose in Outcome and Next Steps, allowed Status values, and that the active log holds 80 of 100 entries.

#### Next Steps:

Migrate the sibling repositories to `scripts/env.sh`'s convention — TinyVCMI, Tang-Phosphor, TinyTang, Tang-PSX, TinyMaps, Tiny89, TinyPhosphor and MiSTer-DCSS still name `/home/vash/tools` and `/home/vash/oss-cad-suite` — and only then delete those two paths, which is what actually completes the operator's directive. Two matters this cycle did not settle: Tang-Phosphor's `scripts/flash-pico.sh` names `/home/vash/tools/oss-cad-suite-20260925`, a bundle version that does not exist on this machine, so that script has been pointing at nothing and wants deciding rather than renaming; and this entry's predecessor's advice to "keep `/home/vash/tools` as the durable home for builds" is now superseded by `toolchain/`, which should be read wherever entry 33 says otherwise. The clock-panel and display work is unchanged and still waits on the desktop core.

#### Files Modified:

- .gitignore
- FINDINGS.md
- TOOLCHAIN.md
- scripts/build-clock-smoke.sh
- scripts/build-desktop-core.sh
- scripts/env.sh
- scripts/pnr-desktop.sh

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---

## 81 COMMIT Unreleased 2026-11-30T17:05:47-07:00

#### Coming From:

Unreleased c9cdceb

#### Purpose:

Repair the suite fallbacks that entry 80 missed, which named `$HOME/oss-cad-suite` and so broke when that bundle was deleted.

#### Outcome:

Entry 80 searched for `/home/vash` and not for `$HOME`, so five scripts still fell back to `$HOME/oss-cad-suite` and could find neither the suite nor its environment file once the bundle was deleted: `build-clock-smoke.sh`, `build-desktop-core.sh`, `build-desktop-core.sh`'s sibling `synth-desktop.sh`, `pnr-desktop.sh` and `build-open-bitstream.sh`. Each now sources `scripts/env.sh` before it reasons about the suite and takes `$OSS_CAD_SUITE` from it, `pnr-desktop.sh`'s `PYTHONHOME` default follows the same variable, and `build-open-bitstream.sh`'s `APICULA` default now names the fork beside the repository instead of `$HOME/apicula`. One ordering fault was found while doing it and is worth recording because reading the file would not show it: `pnr-desktop.sh` sourced `env.sh` after the line that already used `$OSS_CAD_SUITE`, so the variable was empty where it was needed; the sourcing was moved above it and the line numbers checked afterwards. All scripts parse, and sourcing `scripts/env.sh` from `tools/` resolves `OSS_CAD_SUITE` and `PYDEPS` to the shared directory with no environment inherited. `.ai/core.md` was not changed. The core-syntax audit re-read `.ai/core.md` and `.ai/core-syntax.md`, inspected the complete `.ai/` diff, confirmed `.ai/core.md` unchanged and that no settled log entry was altered, checked this entry's six sections and their canonical order, prose in Outcome and Next Steps, allowed Status values, and that the active log holds 81 of the 100 entries the ring buffer allows.

#### Next Steps:

The clock-panel and display work is unchanged and still waits on the desktop core. Five repositories in this ecosystem remain broken by the same deletion and await the operator's decision: TinyNES, TinyGBC, TinyGBA, TinySNES and TinyPhosphor.

#### Files Modified:

- scripts/build-clock-smoke.sh
- scripts/build-desktop-core.sh
- scripts/build-open-bitstream.sh
- scripts/pnr-desktop.sh
- scripts/synth-desktop.sh

#### Status:

- Build: N/A
- Deployment: N/A
- User Test: N/A

---
