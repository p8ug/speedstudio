# SpeedStudio: The Network Kompiler

*Edit here, compile there.*

SpeedStudio is a small integrated development environment for the
Commodore 64 (a C64 Ultimate or Ultimate 64) and the Commander X16.

SpeedStudio combines:

- An editor with standard menus
    - The text is kept in expanded memory (the REU; the X16's banked
      RAM, up to 64 KB of text)
    - Selection, cut, copy, paste, undo, Find, Replace, Go to line
    - Syntax highlighting for Prog8 (`.p8`), C (`.c`, `.h`) and
      assembler (`.asm`, `.s`, `.a`)
    - Three selectable color schemes
    - An OSCII font on the C64, ISO on the X16
- A simple project tool to manage multiple source files
    - Each project has a main file (which also names the binary)
    - Extra files are sent to the remote compiler with it
- A network layer that connects to a remote compiler service
    - The compiler's messages are returned
    - The built program (and its overlay file, if it has one) is
      written to disk
- A build output viewer for the compiler's messages
    - F6 jumps to each error's file, line and column
- A log of build activity for the whole session
- A program launcher that loads and runs what was built

The two main actions are **Build**, which sends the project's sources
over the network to a modern computer, runs the compiler or assembler
there, and then saves the built program or shows the compiler's errors;
and **Run**, which launches the program that came back.

With it comes **nk** (Network Kompile), the same build from the
command line: no editor, one small program that sends a project's
files as they are on the disk.  Both use the settings file `nk.conf`.
The server on the modern computer is
[nkd](https://github.com/gillham/prog8nkd), a separate project.

```
  File  Edit  Project  Build  Options
+-----------------------------------1:1+
|%import textio                        |
|main {                                |
|    sub start() {                     |
|        txt.print("hello")            |
|    }                                 |
|}                                     |
+--------------------------------------+
built
 F2 Files  F3 Save  F5 Build  F7 Log
```

## What you need

You will need a Commodore 64 Ultimate (C64U), an Ultimate 64, a C64
with a 1541 Ultimate II+, a Commander X16 or an OtterX.

**C64 Ultimate, Ultimate 64 or 1541 Ultimate II+**

- Wired or Wi-Fi networking connected, and the Command Interface
  enabled.
- The REU enabled (512 KB or more): SpeedStudio keeps its code overlays
  and the text there.
- Optional: Turbo Control set to "C64U Turbo Registers", to speed up
  the editor and the syntax highlighting.

**Commander X16 or OtterX**, with one of

- the Calypso network interface from [Joe's Retro Sto'](https://www.tindie.com/stores/wavicle/)
- the Serial & ESP32 Network Card from [texELEC](https://texelec.com/product/commander-x16-serial-network-card/)

Each X16 network interface has its own build of the programs:

| Device | Folder of a release |
|--------|-------|
| Calypso (via its built-in `net.bin`) | `x16-calypso` |
| Serial & ESP32 Network Card (ZiModem) | `x16-serial` |

**A modern computer**

- It has to be reachable by TCP, typically on the same network.
- The [nkd](https://github.com/gillham/prog8nkd) compile server: a
  Python 3 program, or its Windows release, which needs no Python.
- The toolchains you want to use: the Prog8 compiler (`prog8c`), the
  p8p8 compiler (`p8c`), cc65, 64tass.
- Start nkd with `--host 0.0.0.0` so that the retro computer can reach
  it.

## Getting it

A [release](https://github.com/p8ug/speedstudio/releases) is a ZIP file
with a folder for each machine:

| Folder | Files |
|--------|-------|
| `c64` | `speedstudio.d81`, a disk image with `speedstudio`, its overlays and `nk`; and the same files by themselves: `speedstudio.prg`, `speedstudio.non`, `nk.prg` |
| `x16-calypso` | `speedstudio.prg`, `speedstudio.non`, `nk.prg` |
| `x16-serial` | the same three, for the serial card |

The files have the same names for every machine, so take them from
your machine's folder.  `speedstudio.non` holds SpeedStudio's overlays
(on the X16, nearly all of the program).  It has to keep its name and
be beside the program, on the disk or in the directory the program is
loaded from.  The `.prg` file may be renamed; the `.non` file may not,
as the program asks for it by name.  `nk` is one file.

- **C64:** mount `speedstudio.d81`, then `LOAD"SPEEDSTUDIO",8` and
  `RUN`.  The first
  start after the machine was switched on reads the overlays from the
  disk into the REU, which takes a while ("loading...").  Later starts
  are quick as long as nothing else has used the REU (the Ultimate's
  menus can save and restore its contents).
- **X16:** copy the files for your network device to the SD card,
  then `LOAD"SPEEDSTUDIO.PRG"` and `RUN`.

SpeedStudio uses the drive and directory it was loaded from for its settings
and your files.

## Using it

The first start says `no nk.conf: see options, settings`.  **Options,
Settings** asks for:

| Setting | |
|---------|---|
| Host, Port | The computer that runs nkd (an address or a full name) and its port, 8056 unless nkd was told another. |
| Client | A name for this machine in nkd's log and build directories. |
| Target | The compiler and machine to build for, by the name nkd has for it: `c64p8c`, `cx16p8c`, `c64prog8`, `cx16prog8`, `c64cl65`, ... (nkd's `targets.json`). |
| Main | The project's main file, the one the compiler is given.  Empty: the text you are editing. |
| ASCII files | Read and write texts in ASCII instead of the machine's own character set. |
| Syntax colors | Color Prog8, C and assembler texts (by the name's ending). |
| Turbo (C64) | Use the Ultimate's turbo mode, when its "Turbo Control" lets programs set the speed.  SpeedStudio drops to 1 MHz for the disk by itself. |

Ok writes them to `nk.conf`, where SpeedStudio also keeps the project's files,
the text that was open and the set of colors.  **Build, Test
connection** tries the host and port.

SpeedStudio starts where it was left: Run and Quit write the open file's
name and the cursor's line to `nk.conf` (`open=`, `line=`), once there is
one.

On a C64 Ultimate, leave **Turbo Control** at "C64U Turbo Registers"
(or "TurboEnable Bit"): SpeedStudio then slows down for the disk by
itself.  With "Manual" and a fast CPU the first byte of a file can be
read or written wrong, and SpeedStudio says so when it starts.

Then type or open a text and press **F5**: SpeedStudio saves it, sends the
project, shows the compiler's output, and writes the program.  With
errors, **F6** goes from one to the next.  **Project, Add this file**
makes the text one of the project's files; **F2** lists them to go
from one to another.

The source can be in any language nkd has a target for: C (`c64cl65`,
`c64oscar`), assembler (`c64tass`, `c64tmpx`, `c64acme`), Prog8 for any
of p8c's machines (`mega65p8c`, `c128p8c`, ...).  To keep sources of
several kinds on one disk, add lines to `nk.conf` (open it in the
editor) that give a target by the main file's ending, up to three:

    .c=c64cl65
    .asm=c64tass

A file with another ending is built for the Target of the settings.

**Edit, Replace** asks for a text and what to put in its place, and
goes from the cursor to the end of the text: at each place `y` replaces
it, `n` leaves it, `a` replaces it and all that follow, any other key
stops.  Undo takes all of it back.

### Keys

| Key | |
|-----|---|
| C= (X16: Alt) with F, E, P, B, T | Opens a menu.  F8 opens the menus too. |
| CTRL-O, CTRL-S | Open, Save |
| CTRL-F, CTRL-G, CTRL-L | Find, Find next, Go to line |
| CTRL-E | Replace |
| CTRL-Z | Undo |
| CTRL-B, CTRL-R | Build, Run |
| C= (Alt) with cursor up or down | A page up or down (the X16's Page up and Page down too) |
| F1 | The keys |
| F2, F3, F5, F6, F7 | The project's files, Save, Build, Next error, the Log |
| CTRL-Q, STOP | Quit (STOP asks first) |

## nk, from the command line

`nk` builds a project without the editor: it reads `nk.conf`, sends
the main file and the project's other files as they are on the disk,
prints the compiler's lines, and writes what comes back.

    LOAD"NK",8
    RUN
    RUN:REM OTHER.CONF

The second form names another settings file.  `nk.conf` is the one
SpeedStudio writes; `nk` needs its `host=` and `main=` lines, and
sends each `file=` line's file too.  With the line `charset=ascii` the
files are taken as ASCII (or UTF-8) texts and sent untouched; without
it they are texts in the machine's own character set.

## Building it

SpeedStudio is written in [Prog8](https://github.com/irmen/prog8) and built
with [p8p8](https://github.com/gillham/p8p8) (`p8c`), which has the
overlays SpeedStudio needs.  You also need
[p8lib](https://github.com/p8ug/p8lib) for its libraries
([prog8socket](https://github.com/p8ug/prog8socket),
[prog8uilib](https://github.com/p8ug/prog8uilib) and
[prog8args](https://github.com/p8ug/prog8args)), 64tass, and `c1541`
of VICE for the disk image.

    p8lib install       # the libraries of p8lib.lock
    make                # build/c64, build/cx16, build/cx16zi: speedstudio.prg, speedstudio.non, nk.prg
    make disk           # build/speedstudio.d81

`.github/workflows/build.yml` does the same at every push, and makes
the release for a tag `v<version>`.

`docs/SPEEDSTUDIO.md` has the notes on how SpeedStudio is put together
and how it is tested on the machines; `AGENTS.md` is the guide for
coding agents.

## License

MIT: see `LICENSE`.
