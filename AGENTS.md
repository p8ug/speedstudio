# AGENTS

## Setup check

Before any Prog8 work, check that `.prog8-reference/VERSION` exists.  If it
does not, the reference files have not been downloaded yet: stop and ask
the user to run `python3 setup.py` (or `py setup.py` on Windows) from the
repository root, or offer to run it yourself.  Do not continue without
the reference files.

The programs are built with p8p8, the program `p8c` in the path.  Its
library is in `~/.local/lib/p8p8`, its documentation for writing programs
in `~/.local/share/doc/p8p8`.

This project gets its libraries with p8lib.  Run "p8lib docs" for a list of
libraries and the location of their documentation.

## Agent skills

The author of the Prog8 compiler has created agent skill files for writing
software with Prog8 and 6502 assembler.

Note that any file references in the skills files below are relative
to the `.prog8-reference` directory.

Read `.prog8-reference/.agents/skills/prog8-coder/SKILL.md` when writing or
reviewing Prog8 code (skip this if your tool already loaded it as a skill).

Only read `.prog8-reference/.agents/skills/asm6502-coder/SKILL.md`
when writing or debugging `%asm`, `asmsub`, `extsub`, or `.asm` code.

## Prog8 project

- This project is **SpeedStudio, the Network Kompiler**: an editor for
  the C64 (C64 Ultimate / Ultimate 64) and the Commander X16 (Calypso,
  or the serial card with ZiModem) that sends a project's source files
  to a compile server on a modern machine and receives the built
  program or the compiler's errors (`src/speedstudio.p8`); and **nk**,
  Network Kompile from the command line, which does the same for the
  files of a disk without an editor (`src/nk.p8`: one program, no
  overlays, no uilib).  Its machine's own code is `nk_platform`
  (`src/<target>/nk_platform.p8`; the Commodores share
  `src/nk_platform_cbm.p8`).  Both read `nk.conf`.  `README.md` is the users'
  guide.  (Before 2026-12-13 the editor was called nk, and many names
  still say so: `nk.conf`, `nk_features`, `nk_agent`, `nk_net`, the
  tests' disks.)
- The server is `nkd.py` in the separate `../prog8nkd` project (its own
  repository).  Its `PROTOCOL.md` is the protocol, version 2 (records
  with a type and a length; the server converts the character sets);
  `nkc/nkc.py` there is a client in Python and `test_nkd.py` its tests.
  SpeedStudio (the block `build`) and nk speak it, each with its own
  code: they share too little for one module.  `nkctl.py` there is the
  control program of SpeedStudio's agent (`PROTOCOL.md`, "The control
  agent").
- SpeedStudio has a user interface made with **uilib** (windows, menus,
  dialogs, lists, text views, an editor).  `docs/SPEEDSTUDIO.md` has the
  notes on how it is built: its keys, the text's store, the character
  set, the highlighter, memory and what to watch.
- Libraries come from **p8lib** (`p8lib.toml`, pinned in `p8lib.lock`):
  - `socket` (github.com/p8ug/prog8socket): the BSD socket style network
    library.  `p8lib docs socket` prints its documentation;
    `docs/SPEEDSTUDIO.md` here says how nk uses it.  The library's
    `docs/demos.md`, "Running on a C64 Ultimate", has the Ultimate's
    REST API, and `docs/drivers.md` its firmware's behaviour.
  - `uilib` (github.com/p8ug/prog8uilib): the text user interface
    library.  `p8lib docs uilib` prints its README; `docs/SPEEDSTUDIO.md` here
    says how nk uses it.
  - `restart` (github.com/p8ug/prog8restart): the restart record, a
    loader that a launcher leaves in memory.  SpeedStudio's Run on the
    C64 starts the built program with it, and a program that ends with
    `restart.go()` has SpeedStudio loaded again (`make test-restart-c64`,
    `tools/restarttest.sh`).  The X16 and the MEGA65 have their own
    launch code still.
  - `args` (github.com/p8ug/prog8args): the arguments of the BASIC
    line that started a program (`RUN:REM a:b`), for nk.
  - `p8asm` (github.com/p8ug/p8asm): a 6502 and 65C02 assembler as a
    module, in the test build with the built-in assembler only.
  - `p8lib srcdirs -target c64` prints the directories of the pinned
    clones (under `~/.local/share/p8lib/clones/`); each clone is the
    whole repository, so a library's `docs/` and `README.md` are next to
    its `src/`.  Read them there, never edit them: changes go to the
    library's own repository.
- This project uses `make` with the `Makefile`:
  - `make` builds both programs for each machine, in a folder of its
    own: `build/c64`, `build/cx16` (the X16 with a Calypso) and
    `build/cx16zi` (the X16 with the serial / WiFi card: `src/cx16zi`
    comes first in its `-srcdirs`; `docs/SPEEDSTUDIO.md`, "The Commander
    X16").  Each has `speedstudio.prg` with its overlays in
    `speedstudio.non` beside it, and `nk.prg`; `make` prints what they
    take of memory (`-meminfo`).  The names are the same in every
    folder: a program asks for its overlays by the name it was built
    with, and `speedstudio.non` fits a Commodore disk's 16 characters.
    The builds for tests are in `build/c64-agent`, `build/cx16-agent`,
    `build/cx16zi-agent` and `build/c64-auto`.
  - The `-srcdirs` come from `p8lib srcdirs -target <t> -own` (this
    project's `src` and `src/<t>` first, then the libraries').  A module
    here replaces a library's of the same name where the library allows
    it (`src/c64/uilib_editstore.p8`).
  - `make disk` writes `build/speedstudio.d81` (`speedstudio`,
    `speedstudio.non` and `nk`); `make emu-c64` runs it in VICE with an
    REU.  VICE has no
    network: Build then says so in the log.
  - `make test` puts the new program and overlays into the test disk of
    the C64 Ultimate (`/USB0/nktest.d81`, fetched, changed and sent back,
    so that what was saved on it stays) and mounts it on drive 8.
  - `make test-auto` (`tools/autotest.sh`) is a whole build on the C64
    Ultimate with no key pressed: nkd started here, the autostart build
    of nk (`test/auto/nk_features.p8`), and the program that nk wrote on
    its disk compared with the server's.  It needs `../prog8nkd` and
    leaves `/USB0/nkauto.d81` mounted.
  - `make test-agent` (`tools/agenttest.sh`) drives nk on the C64
    Ultimate through its control agent (`src/nk_agent.p8`, in the build
    with `test/agent/nk_features.p8`): `nkctl.py` of `../prog8nkd` runs
    `test/agent/build.nkctl`, which types a program, saves it and builds
    it, and prints nk's screen as text.  Write such a script to try a
    change of the user interface on the machine; the commands are at the
    top of `nkctl.py`.  It leaves `/USB0/nkagent.d81` mounted.
    `SCRIPTS=test/agent/search.nkctl tools/agenttest.sh c64` (or `x16`)
    runs another script in place of those: that one checks Find, Go to
    line, the cursor's position and the build's errors (its build fails
    on purpose, so the comparison at the end says no).
    `test/agent/project.nkctl` checks a project of two files the same
    way.
  - `make test-agent-x16` is the same on the Commander X16 (a Calypso,
    reached with `caly`): the program is run with `caly run --hard`, its
    overlays and `nk.conf` go to the SD card.  A newer caly (`caly.new` here) failed
    to download files that are there; with such a one the test does not
    compare.  The X16
    has no screenshot: `screen` in a script of `nkctl.py` is how to see
    it.
  - `CALY=<the Calypso's address> make test-agent-x16zi` is that test
    with the build for the serial / WiFi card, on an X16 that has the
    card beside its Calypso (192.168.70.82).  caly takes the machine
    from `CALY` in every one of these tests, and asks for
    `calypso.local` without it.
  - `X16_HOST=<the Calypso's address> make test-subdir-x16`
    (`tools/subdirtest.sh`) starts nk in a directory of the X16's SD
    card (`nksub`; `test/subdir/launcher.p8` changes to it and loads nk
    there) and checks that it reads that directory's `nk.conf` and
    overlays, lists and writes there, and leaves the root's files alone
    (`test/subdir/subdir.nkctl`).  The files go through the Calypso's
    WebDAV service with curl: caly makes no directory and fetches
    nothing out of one.
  - `make test-subdir-c64` (`tools/subdirtest64.sh`) is that test on
    the C64 Ultimate's software IEC drive (device 11, whose root is
    `/USB0/C64OS`), in its directory `NKSUB`.  It reboots the Ultimate,
    so that nk reads its overlays from the drive, and types the lines
    that change the directory and load nk into BASIC.
  - `make mega65` builds nk and SpeedStudio for the MEGA65 in
    `build/mega65` (`make` does too).  `XEMU_HOST=<a Linux host
    with Xemu> make test-nk-xemu` (`tools/m65nktest.sh`) runs nk there,
    with a static address, against nkd here and compares the program it
    wrote; `make test-xemu` (`tools/m65sstest.sh`) does the same with
    SpeedStudio, its keys typed by uilib's `uictl`
    (`test/mega65/build.uictl`).  `docs/SPEEDSTUDIO.md`, "The MEGA65", has what is known.
  - `make rp6502` builds nk and SpeedStudio for the Picocomputer 6502
    (`build/rp6502/nk.rp6502`, `speedstudio.rp6502`: the overlays are
    files inside the ROM, read at each call into another one, so its
    lists are grouped by who calls whom).  `make test-nk-rp6502-emu` and
    `make test-rp6502-emu` run them in `rp6502-emu` (no network there;
    SpeedStudio's keys by uilib's uictl, `test/rp6502/edit.uictl`), and
    `RP6502_HOST=<address> RP6502_KEY=<passkey> RP6502_PY=<rp6502.py>
    make test-nk-rp6502` / `make test-rp6502` (`tools/rpnktest.sh`,
    `tools/rpsstest.sh hw`) on a machine against nkd here.
    `docs/SPEEDSTUDIO.md`, "The Picocomputer 6502".
  - `make f256` builds nk and SpeedStudio for the Foenix F256K2
    (`build/f256/nk.pgz`, `speedstudio.pgz`, with the overlays as
    segments of the file; the socket library's W6100 driver).  `make`
    builds them too (since p8p8 0.14.0).  `make
    test-f256-emu` (`tools/f256sstest.sh`, `test/f256/edit.uictl`) runs
    SpeedStudio in MAME's F256K (no network there; `F256_DIR`, or
    `F256_MAME`, `F256_ROMS` and `F256_SDCARD`).  `make f256-asm` is its
    test build with the assembler (`test/asm/f256`, `build/f256-asm`)
    and `make test-f256-asm` (`test/f256/asm.uictl`) types a source
    there, assembles it and runs the `.pgz`.  `make test-agent-f256`
    (`tools/f256agenttest.sh`, `test/f256/agent.nkctl`) drives the
    build with the control agent on an F256K2 over its debug port
    (`FOENIXMGR`), against nkd here.  `docs/SPEEDSTUDIO.md`,
    "The Foenix F256".
  - `make f256flat` builds both for p8c's `f256flat` target (the
    F256K2 with the 65816 in native mode and flat memory: an overlay
    is a bank of 64 KB, the main program may reach $c000), from the
    F256's sources, in `build/f256flat`; `make f256flat-asm` is its
    build with the assembler.  No emulator has it: `make
    test-agent-f256flat` runs the agent's test on an F256K2.
    Assembly there runs in native mode (no `rti` as a jump).
    `docs/SPEEDSTUDIO.md`, "With flat memory".
  - `make rp6502-asm` builds a test version of SpeedStudio for the
    Picocomputer with an assembler of its own (the p8asm library;
    `test/asm`, `build/rp6502-asm`): Build assembles a source whose target
    is `local` (nk.conf: `target=local`, or `.asm=local`) on the
    machine, without the server.  `make
    test-rp6502-asm` (`tools/rpasmtest.sh`; `hw` for a machine) builds
    sources in the emulator and compares the programs with 64tass's.
    `docs/SPEEDSTUDIO.md`, "The built-in assembler".
  - `make cx16-asm` is that test version for the Commander X16
    (`test/asm/cx16`, `build/cx16-asm` and `build/cx16-asm-agent`): the
    text's store is in overlays there and its pages are copied into
    slots of main memory (a copy of the compiler's `xmem_device.p8`
    with `MAPPED` false, which the Makefile makes), the assembler's
    names are in extended memory, and the file written is a `.prg`.
    `CALY=<address> make test-cx16-asm` (`tools/x16asmtest.sh`) builds
    sources on the machine through the agent and compares the programs
    with 64tass's.
    `make cx16-asm-only` is that build without the network
    (`test/asmonly/nk_features.p8`: `NETWORK` false): the editor and
    the assembler, with no code of the socket library.
    `make cx16zi-asm` is the serial card's build with the assembler
    (not run on a machine yet), and `make f256-asm-only` and `make
    rp6502-asm-only` are the F256's and the Picocomputer's without
    the network (`test/f256/asmonly.uictl`; `ROM=... tools/rpasmtest.sh`).
    `make mega65-asm` and `make mega65-asm-only` are the MEGA65's
    (`test/asm/mega65`), built with p8c's `-ovsmall`, without which
    the main program is too long; `make test-asm-xemu` and `make
    test-xemu-asm` run them in Xemu (`XEMU_HOST`, `XMEGA65`), and
    `ETHERLOAD=<etherload> make test-mega65-hw` (`tools/m65hwtest.sh`)
    runs the agent's build and the assembler's on a real MEGA65, which
    it resets.
    `make c64-asm` and `make c64-asm-only` are the C64's
    (`test/asm/c64`, also with `-ovsmall`; the one with the network
    ends at $abff), and `make test-c64-asm` (`tools/c64asmtest.sh`)
    assembles a typed source on the C64 Ultimate with uilib's uictl.
  - `make test-lang-c64` (`tools/langtest.sh`) builds and runs C and
    assembler sources through SpeedStudio on the C64 Ultimate, with the
    toolchains nkd finds (cl65, oscar64, 64tass, tmpx, acme), and
    `make test-hl-c64` (`tools/hltest.sh`) reads their colours from the
    colour RAM.  `docs/IDEAS.md` has what could be added.
  - `.github/workflows/build.yml` builds nk on GitHub at every push
    (`make` and `make disk`, with the p8p8 release it names, p8lib and
    64tass) and keeps the programs as the run's artifact.  A tag
    `v<version>` also makes a release with `speedstudio-<version>.zip`: the C64's
    programs, overlays and disk, the X16's two builds, the MEGA65's and
    the Picocomputer's.  The
    machines' tests do not run there.
  - There is no `make check` yet.  For a quick check run `p8c -check` with
    the same `-target` and `-srcdirs` as the Makefile.
- `prog8c` (the reference compiler) can be a second opinion on code that
  does not use p8p8's own features (overlays, `xmem`).

## Repository rules

- The programs go in `src/`: `src/speedstudio.p8` and `src/nk.p8`, and target specific code in a
  target directory, in a file named after the module with `_platform.p8`
  appended (`src/c64/speedstudio_platform.p8`, imported with `%import speedstudio_platform`).
  The platform file also has the target's list of overlays.
- After a change to nk, look at `make`'s memory lines: the C64's main
  program has to end below $ac00 (the font is at $b000, and the text's
  cache needs a page or more), and an overlay holds 4064 bytes.
- A feature for tests is a constant of `src/nk_features.p8`, which a
  test build replaces with its own file (`test/auto`, `test/agent`: each
  has every constant).  Check that the ordinary build's memory does not
  grow by it: a `defer` in an `if` of such a constant stays in the
  program.
- On the X16 an overlay is at $a000, as banked data and the Calypso's
  `net.bin` are: code that chooses a RAM bank itself
  (`socket_calypso_hw`), loads to $a000 (`diskio`) or uses mapped memory
  stays in main memory, whatever `p8c -overlayinfo` says.  `socket` can
  be in an overlay.  The banks behind the overlays are xmem's: ask it
  for memory there (`speedstudio_platform.net_setup()` does for `net.bin`).  The
  X16's main program has to end some kilobytes below $9f00: what is left
  is the room for the text.
- Run (`build.run_program()`, `speedstudio_platform.launch()`) ends nk: a piece
  of code in low memory ($0334 on the C64, $0400 on the X16) loads the
  built program and jumps to the address of the SYS in its BASIC line.
  A script of `nkctl.py` that uses it ends with "nk closed the agent's
  connection": look at the machine (the C64's screen; on the X16 let the
  program write a file and fetch it with `caly download`).
- Try to keep code portable between the C64 and the X16; ask when unsure.
- Change the `Makefile` with edits of the lines concerned, never by
  writing the whole file: its `clean` target has `rm` of `build/*`,
  and a command that carries that text triggers the safety check.
- Commit only when the user asks.

# Agent context

## Prog8 language overview

The `.prog8-reference` directory holds the Prog8 and 6502 assembler portions
of the upstream Prog8 compiler repository: agent skills, docs, the grammar,
the standard library and example code.  It is generated by `setup.py` to
match the installed `prog8c` version, which is recorded in
`.prog8-reference/VERSION`.

The syntax of the Prog8 language is documented in an ANTLR4 grammar file.
If a syntax question isn't answered by an existing skill file or a `-check`
message, grep `.prog8-reference/parser/src/main/antlr/Prog8ANTLR.g4` for the rule.

There is documentation in `.prog8-reference/docs/source` and below is a
table of the most relevant files to view.
Do not blindly read all of the files.  Use the command below, replacing `libraries.rst`
with the appropriate file, to see the section headers.

`awk 'NR>1 && /^[\^\*=~-]+$/ && prev ~ /^[A-Za-z]/ {print (NR-1) ": " prev} {prev=$0}' .prog8-reference/docs/source/libraries.rst`

|Filename|
|--------|
|`compiling.rst`|
|`libraries.rst`|
|`programming.rst`|
|`structpointers.rst`|
|`targetsystem.rst`|
|`variables.rst`|


## Prog8 context files

These files in `.context/` must only add what the upstream skills don't
already cover.

| Filename                       |Status|Description|
|--------------------------------|------|-----------|
| `modules.md`         |partial|Prog8 standard library modules|
| `versions.md`         |partial|Prog8 compiler versions and their features|

Only look in `.context/versions.md` if there is a possible compiler bug.

### Finding context
- When grepping in `.prog8-reference` add `--include=*.p8` to limit the
searches to only Prog8 source code.
- A compact list of every library module, subroutine and signature for
each target is in
`.prog8-reference/docs/source/_static/symboldumps/skeletons-<target>.txt`.
Grep it rather than reading it whole.

## Prog8 standard library code

The preferred way to search the standard library is `prog8c -libsearch`
with a quoted regex:
- `prog8c -libsearch 'sub\s+print\s?\('` finds the definitions of `print`.
- `prog8c -libsearch 'txt\.print_ub'` finds uses of `txt.print_ub`.

Normally it is not necessary, but `prog8c -libdump build/` dumps the
library source for the exact compiler in use into `build/prog8lib-*`.
Run `make clean` first if a different compiler version was used before,
so only one matching directory exists.

The library source is also in `.prog8-reference/compiler/res/prog8lib/`
(never read whole files), but it may not match the `prog8c` binary if
the compiler was changed after `setup.py` was run, so trust `-libsearch`
and `-libdump` results over it.

When using versions of `prog8c` older than v12.2, warn the user and ask if they
want to proceed with the older version of the compiler.

## Prog8 sample code
Do not blindly read whole example files.  Use `grep`.

Directories with some example code written in Prog8:
- `.prog8-reference/examples/`
- `.prog8-reference/benchmark-program/`
- `.prog8-reference/benchmark-c/`
- `.prog8-reference/compiler/test/arithmetic/`
- `.prog8-reference/compiler/test/comparisons/`

## Testing on hardware

See `docs/SPEEDSTUDIO.md`, "Testing on the machines".  Ask before changing
any existing tests.
