# SpeedStudio: notes on how it is built

(The editor was called nk until 2026-12-13, and "nk" in these notes
means it; the name is now that of the command line program,
`src/nk.p8`.  Its files were `build/nkc64.prg` with `nkc64.non`,
`build/nkcx16.prg` and `build/nkcx16zi.prg`: they are
`speedstudio.prg` and `speedstudio.non` in `build/c64`, `build/cx16`
and `build/cx16zi` now.)

How nk is put together, and what was learned building it.  The
libraries' own documentation is not repeated here: `p8lib docs` lists
the libraries and where their documentation is (`p8lib docs uilib`
prints uilib's README, which has every widget with examples).
`p8lib.lock` says which commit of each library nk is built with; a
later one comes with `p8lib update`.

## Keys

- C= (Alt on the X16) and a letter opens a menu, CTRL and a letter is a
  command (`main.key_commands`, with `MOD_CTRL`), so the two may share a
  letter: C=-F is the File menu, CTRL-F is Find.
- CTRL-F is Find, CTRL-G Find next, CTRL-L Go to line, F6 the build's
  next error (the block `search`, which also shows the cursor's
  position on the menu bar).
- C= with cursor up or down moves a page (`search.page()`: the editor
  gives those keys back), and so do the X16's Page up and Page down.
  Not CTRL with them: cursor down with CTRL is the code of CTRL-Q.
- STOP in the editor asks before it ends nk.
- F1 shows the keys (the block `help`, with its text in its overlay:
  `%option overlay_data`).
- F8 opens the menus without a modifier, which the agent's scripts need
  on the X16.  F8 closes them again (`uilib.menu_close_key`), and so
  does C= with the open menu's own letter.
- uilib takes CTRL-I and CTRL-X as Tab and back-Tab.

## The text

- The C64 build keeps the text in the page store, in the REU:
  `src/c64/uilib_editstore.p8` is the one line `%import uilib_pagestore`.
  The region's name is `uilib_pagemem.region_name` ("nk_text", set in
  `speedstudio_platform.text_setup()` before `edit_init()`).
- The X16 build has the page store with its pages in banked RAM, used
  where they are (up to 64 KB of text).
- A module of this project in place of a library's (that file,
  `src/uilib_features.p8`, `src/cx16/uilib_highlight.p8`): `p8lib
  srcdirs -own` takes it when the library's `p8lib.toml` says the module
  may be replaced, and stops with "the module ... is there twice"
  otherwise.  nk's `uilib_features.p8` and `socket_features.p8` must
  have every constant of the library's file: after `p8lib update`,
  compare them.
- `src/socket_features.p8` is nk's copy of the socket library's
  switches with `UDP = false`: nk uses TCP only, and without UDP the
  X16's driver has no datagram buffer, 1.7 KB of main memory.
- For other files kept in the REU (a "ramdisk" of sources and binaries):
  `xmem.keep(name, size)` regions, with the text copied out of the editor
  with `uilib_store.chunk_read()` (as `edit_save()` does) and back with
  `read_room()` / `read_done()` (as `edit_load()` does).  To send
  such a file: `xstream.read()` into a buffer in main memory, then
  `socket.send_all()`.

## Line ends and the character set

`USE_LINE_ENDS` and `USE_CHARSET` are on in `src/uilib_features.p8`
(uilib's README, "Line ends and the character set").

- A file with LF or CR LF line ends opens with its lines and is saved
  as it was (an LF file from the Mac, opened, changed and saved on the
  X16, came back the same, 2026-12-12).
- The character set is a setting, for all the text files of the
  directory with its nk.conf: `charset=ascii` or `charset=petscii`
  (Settings, "ASCII files"; a new nk.conf has the machine's own).  When
  it is not the machine's, `config.apply()` sets `uilib.edit_foreign`
  and the editor translates.  nk.conf itself is always in the machine's
  own set.
- What goes to the server is always in the machine's set (the block
  `wire`): a file sent from the disk is translated, and for PETSCII, LF
  and CR LF become CR.  On the C64 an ASCII module with LF line ends on
  the disk was built with, and its error opened it at the right place
  (2026-12-12).
- **`_ | ~` on the C64**: nk's OSCII font has them at their ASCII codes
  ($5f, $7c, $7e; `` ` { } `` too), so `CHARSET_OSCII` is on for the
  C64: the translation changes the letters only.  Typed in an ASCII
  directory they are saved as ASCII, and an ASCII module with them was
  shown and sent to the server right (2026-12-12).  The switch is off
  on the X16: nk is in ISO there, and the other character set is a real
  PETSCII file's, where `_` is $a4.  p8vi with the same font writes
  `` ` { | } ~ `` as $c0 and $db-$de in a PETSCII file, nk $60 and
  $7b-$7e: the font shows both the same, and the server takes both
  (PROTOCOL.md of nkd).
- Not tried yet: `charset=petscii` on the X16, and CR LF files.

## Syntax highlighting and colors

- `src/uilib_highlight.p8` is nk's highlighter for Prog8 (uilib's
  README, "Syntax highlighting"), for both machines.  It colours
  comments (`;`, `/* */`), strings and characters, numbers, `%`
  directives and `@` tags, keywords and types, and only a text whose
  name ends in `.p8`.  `%asm` blocks are not treated differently.  `_`
  and `\` are numbers in it ($5f, $5c): where ISO and the C64's OSCII
  font have them, not where PETSCII does.
- The lists of words are in a block of their own, `highlight_words`,
  wholly in an overlay with `%option overlay_data`, so that they take
  no main memory.
- **X16**, 8 MHz: a whole window of 56 rows drawn again takes about
  0.15 s more than without (2026-12-11).
- **C64** (2026-12-12), a page down or up in a text of 278 lines
  (9.7 KB), from 65 of them: at 1 MHz (turbo off) 1.4 s plain and 1.9 s
  coloured; with turbo (64 MHz) 0.21 s and 0.22 s.  Of the 0.5 s more
  at 1 MHz, 0.4 s is `row()` for the window's 20 rows and 0.1 s is
  `sync()`.  Not measured yet: typing in a line.
- `sync()` keeps marks: the state at each whole kilobyte of the text
  (63 bytes for the X16's 64 KB), right as long as
  `uilib_store.changes` is the same, so it reads a kilobyte at most
  after the first time.  Without them it read from the text's start at
  every page, 0.5 s on average in that text at 1 MHz (2.3 s a page).
  A comment of 150 lines stays one when paged back into (seen on the
  C64).
- The colours are a set for each of nk's themes: dark (black), light
  (light grey) and blue, of the C64's sixteen colours, which are the
  first of the X16's palette.  The menu Options, Colors goes to the
  next one (`speedstudio_platform.theme_set()`: on the X16 it sets
  `uilib.background`, on the C64 the VIC-II's background and border),
  and nk.conf keeps it (`theme=`).

## Memory

`make` prints the numbers (`-meminfo`).  On 2026-12-12:

- **C64**: the main program ends at $a5ff ($abff in the agent's build,
  which is the most it may be), below the font at $b000; the pages
  between are the text's cache.  Fifteen overlays of 4064 bytes (`src/c64/speedstudio_platform.p8` has the
  list and says what is in each), 47 KB in `speedstudio.non`.
- **X16**: six overlays (RAM banks 1 to 6, 8 KB each;
  `src/cx16/speedstudio_platform.p8`).  About 2.4 KB of main memory are left
  (1.7 KB in the agent's build): that is the room for the text's pages'
  bookkeeping, and under about 1 KB nk does not start.
- Without overlays neither fits.  Besides uilib's widgets, the overlays
  have the socket library (on the C64 its two parts in two overlays:
  together they are over 4 KB), `diskio`, `xrects`, `xstream`, the font
  and the page store's setup.
- On the X16 the page store, and what reads or writes a file through a
  page's address, stay in main memory.  A routine that only gets the
  text copied by the store and maps nothing itself can be in an overlay:
  the highlighter's `row()` and `sync()` are in overlay 6 with the
  editor's drawing.
- On the C64 the highlighter is in overlay 14 with the editor's drawing
  of the window (`edit_show()`, `edit_draw()`) and the saved screens
  (`save_rect()`, `restore_rect()`), which made the room for it in main
  memory.  The rows themselves are drawn in main memory
  (`edit_draw_row()`) and call `row()` for each: a call from the main
  program into the overlay that is in the window copies nothing.
  `sync()` is in overlay 8 with the store's `copy_out()`, which it
  calls for every 64 bytes.
- More that left the C64's main memory for the disk's hooks and the
  settings (2026-12-12): `uilib.init()` and `xmem.require()` (once, at
  the start) to overlay 2; `xdev.say_needs()` and `xpages.make()` to
  overlay 1; `uilib_store.clear()` and `uilib.edit_undo()` to overlay 8;
  `uilib.key_command()`, `command_letter()` and `statusline_command()`
  to overlay 14, the one that is in the window while the editor runs.
- The line ends and character set code took over 1 KB: the C64 has the
  editor's reading and writing in overlay 13 for it.
- Only public subroutines can be named in an `%overlay` list: most of
  the page store's undo code is private and stays in main memory.  A
  size for each block and subroutine comes from `p8c -overlayinfo` when
  the program builds; when it is too long to build, from the labels
  file of an assembly without the size check.
- `make` builds again after `p8lib update` (the Makefile has
  `p8lib.lock` as a dependency).

## The network

nk speaks to the server with the `socket` library (`p8lib docs socket`):
UCI on the C64 Ultimate, the Calypso on the X16.

- Loops that wait for data use the jiffy clock (`cbm.RDTIM16()`), never
  a count of reads: an empty read takes about 40 ms on the Ultimate.
- Timeouts are several seconds: the C64 Ultimate here is on WiFi, where
  TCP stalls for 1.2-1.9 s about once or twice a minute.
- On the C64 `socket` and `socket_uci_hw` are in two overlays (together
  they do not fit in one), which costs up to a third of the throughput.
- On the X16 `socket` is in an overlay with `build`;
  `socket_calypso_hw`, which chooses the RAM bank `net.bin` is loaded
  to, stays in main memory.  Left alone the library takes the top bank,
  which is where xmem puts kept regions, and nk uses xmem (the built
  files): `speedstudio_platform.net_setup()` reserves two banks of xmem's
  ("nk_net", a region for this run) and gives the first whole bank in
  them as `socket_calypso_hw.netbank`.  The overlays are in the banks
  from 1.
- Four sockets on the X16: the build's and the control agent's work at
  once.
- `speedstudio_platform.p8` (C64) sets `diskio.drivenumber` from `$BA`, the
  device the program was loaded from.  A program uploaded with the REST
  API's `run_prg` has `$BA` = 8.
- The user saw a problem reading a file (a font) from the Ultimate's
  software IEC device (#11) where the emulated drive (#8) worked; not
  investigated yet, possibly on p8p8's side.

## Turbo and the disk (C64 Ultimate)

### What was found (2026-12-12)

With the machine at 64 MHz (Turbo Control: Manual, CPU Speed: 64) the
first byte of a file that nk saves is sometimes wrong on the disk (the
emulated 1581, a D81 mounted from USB on drive 8):

- `%` ($25) became $a3, every time it was wrong; a `;` ($3b) once
  became $ff.  Letters and digits as the first byte were never seen
  wrong, in few tries.  The rest of the file is right.
- The text in memory is right: the screen shows `%` after it is typed,
  and a build sends `%` to the server.  When nk reads the file again it
  shows the wrong byte (in the OSCII font $a3 is a heart).
- How often: 3 of 10 and 4 of 10 saves with turbo, 0 of 10 at 1 MHz
  (Turbo Control: Off), 0 of 20 with nk's drop to 1 MHz for the disk
  (below).
- Not the cause: the keyboard scanner's interrupt routine (it uses A, X
  and Y only, not the pointer of `uilib.write_file_bytes()`'s loop, and
  nothing of the KERNAL's serial bus).
- Not found: whether it is the KERNAL's serial bus timing at that speed,
  the Ultimate's drive, or how uilib opens the file (it scratches the
  old one on the command channel, opens the file, CHKOUT, and writes the
  bytes with CHROUT).  The Ultimate may slow down by itself for real IEC
  devices and not for the emulated drive.  To be tried with uilib alone,
  with the stock KERNAL, and with the other Turbo Control modes.

### How it was tested

- `st.nkctl`-style script of the agent (`nkctl.py`): ten times File,
  New; three lines typed, the first `%import xN`; F3, Save as `tN.p8`;
  `expect saved`.  One run of `tools/agenttest.sh c64` with it as
  `SCRIPTS`, which fetches the disk image back
  (`build/agent/back.d81`).
- Each file read out of the image: `c1541 build/agent/back.d81 -read
  "t3.p8,s" out` and `xxd -l 8 out`: the first byte is $25 or not.
- A `screen` after the first line in the script shows what the text has
  (it had `%` in every one).
- The speed: `c64u config set "U64 Specific Settings" "Turbo Control"
  Off` (or `Manual`, `"C64U Turbo Registers"`, `"TurboEnable Bit"`),
  `c64u config show "U64 Specific Settings"` to see it.  Put it back as
  found.
- First seen as a `%import` shown with a heart at the end of
  `test/agent/project.nkctl`, and before that as a byte $a3 in a disk
  image that was taken for a fault of the download.  One run says
  little: the same script was right twice and wrong once.

### The speed's register

A small program that counts a loop for half a second, in each mode:

| Turbo Control | $d030 | $d031 |
|---|---|---|
| Off, Manual | reads $ff, writes do nothing | reads $ff, writes do nothing |
| TurboEnable Bit | bit 0: turbo on | the speed, 0 (1 MHz) to 15 (64 MHz); writing 0 clears $d030's bit, writing more sets it |
| C64U Turbo Registers | reads $ff, not used | the speed, 0 to 15; 0 when a program starts |

So `$d031` is the one to use in both modes that let a program choose:
it reads below 16 there and $ff otherwise (and on a C64 without it).
The values are the steps of the machine's CPU Speed setting (8 was
about 14 MHz).  After a program is started over the network the
machine runs at 1 MHz for about 2.4 s whatever the setting.

### What nk does

- **The disk at 1 MHz** (`speedstudio_platform.disk_hooks()`, C64): the KERNAL's
  OPEN, CLOSE, LOAD and SAVE vectors go through a piece of code in main
  memory that writes 0 to `$d031` before each, and the speed that was
  there after a CLOSE, LOAD or SAVE that leaves no file open (the
  KERNAL's count at $98).  So it holds for uilib's file routines,
  `diskio` and nk's own alike, and the directory.  A file that is left
  open keeps the machine slow until the next close.  The vectors are
  given back when nk ends.
- **Only where the register is there.**  With Turbo Control at Manual
  nk cannot change the speed, and the wrong first byte stays: set it to
  "C64U Turbo Registers" (or "TurboEnable Bit") for nk.
- **A warning at the start** when that is so and the machine is fast
  (`speedstudio_platform.disk_unsafe()`: no register, and a loop of 11
  cycles runs more than 2200 times in a jiffy, some 1400 at 1 MHz): a
  message box, before nk.conf is read.  Seen with Manual at CPU Speed 8;
  none with Turbo Control Off, nor with "C64U Turbo Registers"
  (2026-12-25).  The wrong first byte was seen on **reading** too that
  day: a text shown with another first character, and an nk.conf read
  without its `host=`, the file on the disk being right.
- **The setting Turbo** (Settings; nk.conf: `turbo=1` or `0`, 1 in a
  new one): on, nk sets `$d031` to 15 when it starts, since in that
  mode a program starts at 1 MHz; off, it leaves the speed as it found
  it.  When nk ends the speed is as it was.  The X16 has no such
  setting (`speedstudio_platform.TURBO`).
- **The setting Syntax colors** (nk.conf: `highlight=1` or `0`): off,
  every text stays plain (`uilib_highlight.on`), for when the time is
  not worth it at 1 MHz.
- Tried (2026-12-12, "C64U Turbo Registers"): 20 of 20 saves right; 65
  pages of the coloured text in 15 s, as with Manual at 64 MHz; the
  project script's file right.

## Things to watch

- **p8c's `defer` bug** (fixed in p8c, 2026-12-09): with two or more
  `defer`s in a program (nk has `defer socket.close_all()` and `defer
  uilib.done()`), an older p8c kept every unused subroutine that had a
  `defer`.  If a build is larger than it should be with an older p8c,
  look for `prog8_invoke_defers` of unused subs in the `.asm`.
- **The interrupt**: a routine of nk's own (the socket driver's) sets
  it after `uilib.init()` and calls `keyboard.step()` from it (uilib's
  README, "The keyboard scanner").
- **The REU**: uilib keeps saved screens there (`USE_XMEM`, on when the
  program has overlays) through p8c's `xmem`, which shares the REU
  between whoever uses it.  Not yet checked: that the socket library
  takes its REU space through `xmem` too (its `docs/reu-requirements.md`
  and `docs/overlays.md`).
- **Overlays and the screen**: on the C64 the overlay window is
  $c000-$cfdf, so the moved screen and the font are in the VIC-II's
  bank 2 (font at $b000, screen at $b800); the build stops if they are
  in the window.  The overlays are in a second file, `<name>.non`,
  which has to be on the disk the program is loaded from.
- **Not used yet: the overlay file's name and where it is looked for**
  (noted 2026-12-13, p8p8 after 0.12.0; `docs/OVERLAYS.md` of p8p8).
  `-ovname FILE` gives the overlay file a name of its own, so the
  program's name no longer decides it: `p8c -target cx16 -o
  speedstudio-x16.prg -ovname speedstudio.non ...` would let the builds
  have different program names in one folder.  `-ovpath DIR` (X16 only,
  an error for the C64; up to eight) names directories of the machine
  where the loader looks when the file is not in the current one, such
  as `-ovpath //apps/speedstudio`.  Without either option an X16
  program built with the newer p8p8 already looks in the root next and
  then asks for the file's place.  The workflow builds with p8p8
  0.15.0 since 2027-01-01 (0.14.0 before it: the socket library's
  F256 driver names `p8_f256_native`, which 0.14.0 does not have).
- A disk image uploaded to the Ultimate is mounted write protected:
  save to one mounted from USB (the tests use `/USB0/nktest.d81`).
- The Open dialog's letter key goes to the next file with that first
  letter: a script types it again for the second one.

## Testing on the machines

`AGENTS.md` has the make targets.  About the two machines here:

- **C64 Ultimate** (192.168.70.80), reached with `c64u`: normally at
  Manual / 64 MHz turbo; change it freely for a test, and put it back
  as found.  A program started over the network runs at 1 MHz for about
  2.4 s before turbo takes effect.  It is set to NTSC (60 Hz jiffies).
- **Commander X16 with a Calypso** (192.168.70.81), reached with
  `caly`: `caly run --hard build/cx16/speedstudio.prg` runs a program, `caly
  upload FILE` puts a file on the SD card (the program's `.non` file
  and `nk.conf` have to be there).  A newer caly (kept as `caly.new`
  here) stopped with an error of its own on `download` for every file
  that was there (2026-12-10); `caly` is the older one, which fetches
  them.  The Calypso has the patched firmware (the socket library's
  `docs/calypso.md`).
- **The X16's SD card without caly**: the Calypso serves the card with
  WebDAV at `http://<its address>/`, so curl does what caly cannot:
  `-X MKCOL` makes a directory (`caly upload --into dir` says it
  uploaded but makes none), `-T file` puts a file, a plain GET fetches
  one out of a directory (`caly download dir/file` stops with
  "NoRootNode"), `-X DELETE` removes one, and `-X PROPFIND -H "Depth:
  1"` lists.
- **nk in a directory** (X16, 2026-12-12, `make test-subdir-x16`):
  started in `nksub` after a change of directory, nk reads that
  directory's nk.conf and overlays, the Open dialog lists its files,
  and a text, the built program and nk.conf are written there; the
  root's files of the same names stay as they were.  Not tried: Run, a
  project's other files, a directory in a directory.
- **The C64 Ultimate's software IEC drive** (device 11, 2026-12-12,
  `make test-subdir-c64`): its root is a directory of the USB stick
  (`/USB0/C64OS`), and it shows a file by its name without the last
  extension, which is the type: `NK.prg` is "nk", `NKC64.NON.prg`
  "nkc64.non", `NK.CONF.seq` "nk.conf".  A name that ends in a type
  already it keeps with braces: nk's `subt.prg` is `SUBT.PRG{}.prg` on
  the stick.  `OPEN15,11,15,"CD:NKSUB"` changes the directory, `"CD//"`
  goes back to the root; a reset leaves the drive where it is.  nk
  loaded from it uses it for nk.conf and the files
  (`speedstudio_platform.load_setup()`: `$ba` on the C64, `$0292` on the X16),
  and the same test as on the X16 holds in `NKSUB`.  Reading the
  overlays (48 KB) from it takes 35 seconds, with "loading..." on the
  screen; a run with the same overlays in the REU already does not
  read the file at all, so the test reboots the Ultimate first.
- The first run of a Python server makes macOS ask whether it may
  accept connections; until that is answered the machines' connections
  stall.
- nk has also been run against `prog8nkd` on another machine, not only
  a local server.

## The control agent's keys

The agent (`src/nk_agent.p8`; `make test-agent` in `AGENTS.md`) hands a
key out at the KERNAL's GETIN vector, and on the C64
`speedstudio_platform.key_modifiers()` writes SHFLAG ($028d), from which uilib
takes a buffered key's modifiers while the scanner runs (uilib's README,
"Keys from a test (C64, VIC-20)"): `key c=-s shift-left` in a script of
`nkctl.py`.  The key does not go through the KERNAL's buffer, so the
README's ten-key limit does not apply (the agent takes 64 keys per
record).  Right shift cannot be given; cursor left and up are their own
codes.

On the X16 the agent cannot give modifiers yet.  uilib reads the
keyboard with p8c's scanner there, and a key from the KERNAL's buffer
takes its modifiers from the KERNAL's modifier byte (`$a80c` in RAM
bank 0), which the scanner leaves alone: the agent should be able to
write it, as SHFLAG on the C64.  Not tried yet.

## The Commander X16

nk first ran on an X16 on 2026-12-10.

- **Two builds, one for each network device**: `build/cx16/speedstudio.prg` for
  the Calypso and `build/cx16zi/speedstudio.prg` for the serial / WiFi card (an
  ESP32 with ZiModem behind a UART; the socket library's
  `docs/drivers.md`).  A program has one driver, chosen when it is
  compiled: `src/cx16zi`, which the Makefile puts before the other
  directories for the second build, has the `socket_platform.p8` that
  imports `socket_zimodem`.  What differs beside that is in `nk_net.p8`
  (`src/cx16`, `src/cx16zi`): the Calypso's bank for `net.bin`, and
  where the driver goes.  The ZiModem driver is larger than the
  Calypso's and keeps its receive rings in main memory (512 bytes a
  connection: `ZIMODEM_SOCKETS = 2` in `src/socket_features.p8`, one
  for the build and one for the control agent), so it and the card's
  UART have overlay 7 to themselves, and diskio goes into overlay 2,
  which it can there: with no `net.bin` it loads nothing to $a000.
  That leaves 2 KB of main memory free (1.5 KB with the agent); with
  the library's four connections the editor did not get the page it
  needs and nk did not start.  Run on the X16 at 192.168.70.82
  (2026-12-12; the card's UART found at $9F80, the modem at 230400
  baud): the agent's build, search and project scripts hold.
- **caly and the machine**: `env CALY=<address> caly ...` chooses the
  Calypso; without it caly asks for `calypso.local`.

- **ISO**: nk is built with `p8c -encoding iso` for the X16 (the
  Makefile's `X16_ENCODING`; empty for PETSCII; uilib's README, "ISO on
  the Commander X16"): no `txt.lowercase()`, character set 0 to the
  server, the host name as it is.  Its texts, `nk.conf` and file names
  are ISO.
- **Box lines in ISO**: the ISO font has none, and uilib's ISO themes
  are of `+`, `-` and `|`.  nk draws its own into the font in the video
  memory (`speedstudio_platform.screen_start()`: the codes $80 to $8a, which ISO
  leaves empty; 8 bytes a character at the layer's tile base, $1f000)
  and makes them its theme.  The control agent's screen has `+`, `-` and
  `|` for them.  Not copied from the ROM's PETSCII font: its place there
  is not a fixed one, and the lines are easily made.

## Run and the restart record

On the C64 (2026-12-15) Run starts the built program with the restart
library's loader (`speedstudio_platform.launch()`: `restart.install()`
with SpeedStudio's own name, then `restart.launch()`).  The loader is in
the cassette buffer from $0349, behind the socket library's record of
open sockets ($033c, 13 bytes); nk's own launch code before it was copied
to $0334 and ran over that record.

- A program that ends with `restart.go()` (about 270 bytes) has
  SpeedStudio loaded and run again, which opens the text at the line it
  had (nk.conf: `open=`, `line=`, written before Run, and at Quit when
  there is an nk.conf and the text or its line is another than it has: SpeedStudio starts where it was left; the window
  is filled when that line is near the text's end).  `make
  test-restart-c64` does that on the C64 Ultimate: `test/restart/back.p8`
  marks a byte, waits and goes back, and the agent of the second
  SpeedStudio shows the text.
- A program that ends otherwise ends as after LOAD and RUN (tried with a
  `basicsafe` one: its text and READY.).  The record is still there
  then, valid, until a reset or the next SpeedStudio, which clears it at
  its start (`screen_start()`): a later program that calls
  `restart.go()` would load SpeedStudio.
- The loader runs the program as RUN does, so a BASIC program starts
  too; nk's own code jumped to the SYS of the first line and reset the
  machine when the program came back.
- The record has one device, for the program and for SpeedStudio: it
  comes back only when it was loaded from the drive the program is on.
- The X16 and the MEGA65 are not changed: the X16's loader of the
  library does not set the screen back (SpeedStudio is in ISO with box
  characters of its own), and the library has no MEGA65 target.

## Other languages

Nothing in SpeedStudio is Prog8's but the default target: the target
names what the server runs, and the main file can be any source.  `make
test-lang-c64` (`tools/langtest.sh`, `test/lang`; 2026-12-16, on the C64
Ultimate) does Build, Run and a build with an error, whose line the
cursor goes to, for each of:

| | Target | The program |
|---|---|---|
| C, cl65 | `c64cl65` | `chello`, 2824 bytes |
| C, oscar64 | `c64oscar` | `chello.prg`, 4822 bytes |
| 64tass | `c64tass` | `ahello.prg` |
| tmpx | `c64tmpx` | `ahello` |
| acme | `c64acme` | `acme.prg` |

- The program is written under the name the target gives it: without an
  ending for cl65 and tmpx (`-o {{output}}` in nkd's targets).
- Run starts them with the restart library's loader, as RUN does.
- A string in an assembler source is translated by the assembler, each
  in its way (the same `.text` printed as letters from 64tass and as
  graphics from tmpx): the test's sources have their text as bytes.
- **The target by the file's ending:** lines of nk.conf such as
  `.c=c64cl65` and `.asm=c64tass` (three of them, an ending of up to
  three characters, written as the name has it).  A main file with such
  an ending is built for that target, any other for `target=`
  (`config.target_of()`).  They are typed into nk.conf with the editor;
  Settings and Run write them back.  The test's last case builds
  `chello.c` with `target=c64p8c` and `.c=c64cl65`.
- **Colours** (`src/uilib_highlight.p8`): by the name's ending, `.p8`
  Prog8, `.c` and `.h` C, `.asm`, `.s` and `.a` assembler; any other
  text is plain.  C has `//` comments and no `;` ones, `#include` and
  its kind as directives, its own keywords and types.  Assembler has the
  6502's and 65C02's instructions as keywords in either case, `.byte`
  and `!byte` as directives, `$` and `%` numbers.  `make test-hl-c64`
  (`tools/hltest.sh`) reads the colour RAM for rows of the two test
  sources.
- Any target of nkd can be asked for from any machine: nkd has one for
  each of p8c's targets (`mega65p8c`, `c128p8c`, `hostp8c`, ...).  Only
  the C64's own were tried.
- Not tried: the X16 and the MEGA65 with these languages, a project of
  several C files, cc65's own target (`c64cc65`, the compiler alone).

## Find and replace

Edit, Replace (CTRL-E; `search.replace()`) asks for the text to find and
the one to put in its place, and goes from the cursor to the text's end:
at each place y replaces, n leaves it, a replaces it and all that
follow, and any other key ends.  Small and capital letters are the same,
as for Find.  One Undo takes all of it back.  An empty second text takes
the places out.  When the text is full it ends, and the place is as it
was.

It is uilib's (530412c): `edit_find_set()` takes the pattern in,
`edit_find_on(here)` finds the next place from the cursor and
`edit_replace(with)` replaces the one at the cursor; SpeedStudio has the
questions and the keys.  On the X16 the build with the agent has about
1.2 KB of main memory left with the socket library of 343fb4d
(`uilib.list_files_far` went into overlay 5 for it): look at it after an
update.  `test/agent/replace.nkctl` runs on
the three machines (through the menu: the agent has no CTRL on the X16
and the MEGA65).

## The MEGA65

Started 2026-12-14.  `make mega65` builds nk and SpeedStudio in
`build/mega65`.

- **nk** builds unchanged (`make mega65`, `build/mega65/nk.prg`, about
  10.5 KB) with the socket library's mega-ip driver.  `ETHML.BIN` of that
  library has to be on the SD card, in capitals; nk.conf and the sources
  are on the disk nk was loaded from.  Without `target=` in nk.conf it
  asks the server for a C64 program (`c64p8c`, for GO64): nkd has no
  MEGA65 target yet.
- **Tested in Xemu only** (`make test-nk-xemu`, on a Linux host: the
  socket library's `docs/mega65.md` says how Xemu gets its Ethernet): a
  program built by nkd and written to the D81 was the server's.  Xemu
  gets no address from DHCP, so that build has a static one, in a copy
  of `src/socket_features.p8` (`M65_ADDRESS`, `M65_GATEWAY` of the
  Makefile).  Not run on a real MEGA65 yet.
- `RUN:REM name` for another nk.conf (the args library) is not tried
  with nk on this machine.
- **In `make` and the workflow** since p8p8 0.13.0 (2026-12-17), as the
  Picocomputer's builds are.
- **nk on a real MEGA65** (2026-12-14): sent with etherload, with a D81
  of the SD card mounted (`etherload -m NKM65.D81 -r build/mega65/nk.prg`;
  `mega65_ftp -c 'put NKM65.D81' -c exit` puts it there, and resets the
  machine, which went on answering etherload).  DHCP gave it an address,
  and the program on the D81 was the server's.
- **SpeedStudio** (`src/mega65/speedstudio_platform.p8`, 80 by 25,
  PETSCII, the text in the attic RAM): built with everything that can
  move in 16 overlays, the main program ends at $943f of $a000.  A third
  of it are the stubs of the calls into overlays (372, about 29 bytes
  each).  The page store's private subroutines cannot be named in
  `%overlay`: the whole block is in one overlay and its public
  subroutines in another.
- **`make test-xemu`** (`tools/m65sstest.sh`, `test/mega65/build.uictl`):
  in Xemu a program was typed, saved, built by nkd and written, and was
  the server's; the log opened.  The keys come from uilib's `uictl`
  through Xemu's UART monitor, not from the control agent (mega-ip had
  one connection then).
- **The control agent** (socket a13a5f5: mega-ip has three connections):
  `make test-agent-xemu` (`tools/m65agenttest.sh`) passed with
  `build.nkctl`, and `search.nkctl` ran through; the build with the agent
  ends at $9240.  `build.nkctl`, `search.nkctl`, `project.nkctl` and
  `help.nkctl` run through there.  The agent's pause between two looks
  at its connection reads the frame counter ($d7fa) on this machine:
  `cbm.RDTIM16()` is the time of day here and changes once a second, so
  the agent looked every 6 seconds and a screen took 16 to 30 seconds
  (`test/mega65/screenfirst.nkctl`).
- **Not done:** Run (it resets the machine: see `launch()` there); the
  Keys window says "c=" for the MEGA key; CTRL-S does not reach a
  program on this machine (F3 saves); Find, the project's list, the file
  picker, a large text and undo are not tried.
- **On a real MEGA65 with mega-ip's three connections** (2026-12-16;
  `ETHML.BIN` on the SD card): nk built against nkd (`etherload -m
  NKM65.D81 -r build/mega65/nk.prg`), and SpeedStudio's build with the
  agent (`build/mega65-agent`, its `speedstudio.non` and `nk.conf` in
  `SSM65.D81`, put there with `mega65_ftp`) ran `build.nkctl`,
  `search.nkctl`, `replace.nkctl`, `project.nkctl` and `help.nkctl`
  through `nkctl.py`.  etherload resets the machine as it loads, as
  `mega65_ftp ... -c exit` does.  The files written to the D81 were not
  fetched and compared.

## The Picocomputer 6502

Started 2026-12-16.  `make rp6502` builds nk and SpeedStudio in
`build/rp6502`; both ran on a machine (a RIA W) that day.

- **SpeedStudio** (`build/rp6502/speedstudio.rp6502`, one file of 58 KB
  with its seven overlays in it): `src/rp6502/speedstudio_platform.p8`.
  uilib's screen of 80 by 30, the keys of the console (Alt for C=, F1
  to F8, End, Page Up and Page Down), ISO.  Main memory ends at $90b5
  and the overlays' window starts at $df00: 20 KB for the text, in
  uilib's gap buffer (there is no page store on XRAM yet).
- **Overlays are read from the ROM file** at each call into another
  one, 5 ms and more.  With the MEGA65's lists a row of the editor was
  drawn across two overlays (draw_row in one, the highlighter in the
  other): a second for the window, and keys that waited.  The lists are
  grouped by who calls whom (`p8analyze overlays`: "calls from one
  overlay into another" should have no loop in it), and windows, the
  saved screen, `text_byte`, `read_file_bytes` and the character sets
  are in main memory.
- **The text is in XRAM**: uilib's page store
  (`src/rp6502/uilib_editstore.p8`), 40 pages of 1 KB in xmem's region
  `nk_text` (`speedstudio_platform.TEXT_PAGES`: the text, the undo log
  and the yank buffer share them), with four pages of main memory for
  the ones in use.  A text of 29 KB opens in half a second and Go to
  line 900 takes as long; `tools/rpbench.sh` (and `hw`) times the store
  against the gap buffer: 200 keys in the middle of 36 KB take 16 frames,
  the same in the emulator and on the machine.  `tools/rpsamples.py`
  writes larger sources and a project of three files to try it with.
- **The build's files and errors are in XRAM** too, in regions of the
  compiler's `xmem` (p8p8 0.13.1 on), as uilib's screen is (`screen`,
  `screen.conf`).  `speedstudio_platform.OUT_SIZE` is the room for the
  files that come back: 14 KB here (256 KB elsewhere), which a larger
  program does not fit in; writing them to the disk as they come would
  take the limit away.  The catalog's code (`xmem.init`, `reserve` and
  what they call) runs at the start only and is in overlay 2 with
  `uilib.init`; the copies are in main memory.  uilib's `USE_XMEM` is
  off (`src/uilib_features.p8`): the screen under menus, the log and the
  file picker's names stay in main memory.
- **XRAM is not cleared between programs**, and SpeedStudio leaves
  what others keep there alone (a tool it starts could find the text):
  it finds its own `nk_text` again, and says "no memory for the text"
  when another program's kept regions leave too little.  The text is
  not recovered after a crash yet: the page store has p8vi's recovery
  (`sync()`, `recover()`, `clean()`, two header slots), which uilib's
  `uilib_pagemem` turns off (`persistent` false).
- **Run** is `rp6502_process.exec()` of the built ROM.  Nothing brings
  SpeedStudio back when the program ends (the restart library has no
  rp6502 target).
- **The control agent** has no way to the keys here (uilib reads the
  console itself): `agent_platform` (`src/<target>/nk_agent_platform.p8`,
  the Commodores' in `src/nk_agent_platform_cbm.p8`) has the KERNAL's
  vector for the others and nothing for this machine.  Its tests are
  `make test-rp6502-emu` (`tools/rpsstest.sh`: uilib's uictl types into
  the emulator's console and reads the screen from XRAM;
  `test/rp6502/edit.uictl`: a text typed, saved, replaced in, Build up
  to "no host", the help, a menu) and `RP6502_HOST=... make test-rp6502`
  on a machine: the keys go blind through telnet (CTRL-O and the name,
  F5, CTRL-R), and nkd's two builds, the file's length and the
  program's line on the console from Run say yes.
- Not done: the screen on a machine was not looked at (only the
  emulator's); Save as has no drives; a text over 20 KB; the colours'
  menu on a machine.  SpeedStudio prints a few bytes to the console as
  it starts (seen through telnet).
- **nk** (`make rp6502`, `build/rp6502/nk.rp6502`, about 9 KB at $0200):
  p8c's target `rp6502`, the socket library's driver for the RIA W's
  modems.  The program is ISO (`nk.ISO` is the encoding alone now), so
  the files go as they are.  It asks the server for `rp6502p8c`, and
  what comes back is `name.rp6502`, written to the current directory.
- What is the machine's own is in `nk_platform`: the settings file
  named behind the program (`load nk.rp6502 other.conf`:
  `rp6502_process`, where the others have the args library, which has
  no rp6502 target), the screen's character set and the drive (nothing
  here), the server's target.  The Commodores, the X16 and the MEGA65
  share `src/nk_platform_cbm.p8`, which each one's
  `src/<target>/nk_platform.p8` imports.
- `make test-nk-rp6502-emu`: in `rp6502-emu`, which has no network, nk
  reads its settings file and ends with "no network device".
- `RP6502_HOST=<address> RP6502_KEY=<passkey> RP6502_PY=<the SDK's
  rp6502.py> make test-nk-rp6502` (`tools/rpnktest.sh`): on a machine,
  against nkd here.  The files go with `rp6502.py upload` into the
  directory `nk` of the drive (`-w` of a directory that is not there
  writes to the current one: the script makes it first), the monitor's
  lines with `tools/rpterm.py`, which runs rp6502.py's terminal on a
  pty.  No file can be fetched: the length of `hello.rp6502` in `dir`
  and the line it prints say yes.  Run on a machine 2026-12-16.
- The machine's telnet takes one connection: a terminal that was killed
  left the next one with "Broken pipe" for some seconds.  `rpterm.py`
  ends with the terminal's own CTRL-A X.

## The Foenix F256

`make f256` builds nk and SpeedStudio for the Foenix F256K2
(`build/f256/nk.pgz`, `speedstudio.pgz`; `src/f256`), with the socket
library's driver for its W6100, the wired Ethernet (DHCP and DNS are
the driver's).  First built 2026-12-25.  In `make` and the workflow since
p8p8 0.14.0 (2026-12-26).  The server's target is `f256p8c`.

**The tests are in MAME's F256K**, which has no W6100:
`make test-f256-emu` (`tools/f256sstest.sh`, `test/f256/edit.uictl`;
uilib's uictl presses the keys of the keyboard's matrix and reads the
text screen) types a text, saves it to the SD card, opens it again from
the file list, replaces in it, and gets "no host" from Build.  nk says
"no nk.conf" there.  On an F256K2 it was used by hand (2026-12-25):
the editor and the file list, and nkd's log has a build of `hello.p8`
for `f256p8c` from the machine's address, with the `.pgz` sent back.
The assembler's build (below) assembled a source there and Run started
the program.

What is as on the Commander X16, whose layout the machine has:

- An overlay is 8 KB at `$a000` (RAM block 7+n, a segment of the
  program's own `.pgz`: one file), and the blocks behind the overlays
  are xmem's, used through the same window.  The lists in
  `src/f256/speedstudio_platform.p8` are the X16's: the text's pages
  are used where they are, so the page store and what reads and writes
  a file's bytes stay in main memory, which ends below `$a000`.
- The text is in uilib's page store (uilib's own choice for this
  machine), the built files in a region of 256 KB.

What differs:

- **Main memory** is 3 KB shorter of room than the X16's (the kernel's
  events, the files through them), so what only one overlay calls is
  beside it, of diskio too: what opens, lists and deletes, not `f_read`
  and `f_write`, which move bytes of the window.  1895 bytes are free.
- **The network's driver** is 7.5 KB and has an overlay of its own (7),
  with its way to the chip, which is in the I/O area.
  `socket_features.W6100_SOCKETS` is 2.
- **Colours**: a cell's byte is the foreground in its high half and the
  background in its low half, and uilib has no background of its own
  here, so the three sets of colours are whole bytes.
- **Syntax colours** are the highlighter's foregrounds on the window's
  background (uilib d3cdb0f puts them in the cell's high half here).
  Seen on an F256K2 with `.p8` and `.asm` texts (2026-12-25).
- **Keys** are uilib's for the machine: Alt or the Foenix key with a
  letter opens a menu, CTRL with up and down is a page.
- **nk waits for a key** when it is done (`nk_platform.done()`): the
  kernel starts the machine again when a program ends, and clears the
  screen.
- **Run** has the kernel's pexec load the built `.pgz`, as SuperBASIC's
  `/- name` does: `f256.RunNamed()` with pexec's name in the kernel,
  `-`, and the arguments `-` and the file's name (their addresses in
  `args.ext`).  A file's own name is not a program's name to the
  kernel.  Run in MAME with the assembler's build (below).
- **The built files' region is 128 KB**, not the X16's 256: a machine
  with 512 KB has 392 KB beyond the overlays, and with 256 KB of it
  taken the file list got no memory.  About shows what is free.
- **`make f256-asm`** is the test build with the assembler
  (`test/asm/f256`, the X16's arrangement: pages copied into slots, the
  store in overlays, the names in extended memory; 3687 bytes of main
  memory free).  It writes a `.pgz` of one segment (p8asm's
  `p8asm_pgz`).  `make test-f256-asm` (`test/f256/asm.uictl`) sets the
  target to `local` in the settings, types a source, assembles it and
  runs the program in MAME's F256K.
- **The control agent** hands its keys to uilib through
  `uilib.key_routine` (`uilib_features.USE_KEY_ROUTINE`, on in the
  build with the agent on this machine only): there is no KERNAL's
  GETIN to take.  `make test-agent-f256` (`tools/f256agenttest.sh`,
  `test/f256/agent.nkctl`) loads that build over the debug port and
  types, saves and builds a program on an F256K2 with nkctl, against
  nkd; the card's `nk.conf` has to name this machine already.  Run on
  an F256K2 (2026-12-25): `agent.pgz`, 3049 bytes, written.

On a machine: `foenixmgr run-pgz build/f256/speedstudio.pgz` over the
debug port (the compiler's `f256_hardware.md`), or the file on the SD
card and `/- speedstudio` in SuperBASIC, with `nk.conf` in the card's
current directory.
`foenixmgr copy speedstudio.pgz` puts a file on the card over the debug
port, on an F256K2 too (the tool says the F256 Jr.): the program (116 KB)
and sources went that way, and it was started from the card with
`/- speedstudio` (2026-12-25).

### With flat memory (`f256flat`)

`make f256flat` builds both programs for p8c's `f256flat` target: the
F256K2 (or Jr2) with the 65816 in native mode and the 2 MB as one flat
memory.  The sources and the overlay lists are the F256's (`src/f256`;
p8lib has no directory for this target and falls back to it).  What is
different:

- **An overlay is a bank of 64 KB**, 1 to 7, all there at once: a call
  into one is a long jump, nothing is switched or copied.  The seven
  lists use 6 to 9 KB of their banks each.
- **The main program may reach `$c000`**: 12135 bytes are free (1639
  on `f256`), 13671 in the build with the assembler (2919).
- **`uilib_features.USE_XMEM` is on for the F256 by its number**
  (`sys.target == 25`), not by `xmem.OVERLAYS` alone, which is false
  here: the overlays are not xmem's on this target.  (Turning it on
  wherever extended memory is always there freed 6 KB on the
  Picocomputer, whose build test then failed on the machine; not
  looked into.)
- **`socket_w6100_fifo` stays out of the overlays**, as the socket
  library's `docs/drivers.md` says: the chip's FIFO read from a bank
  other than 0 gives the byte before.  `socket` and `socket_w6100_port`
  are in bank 7.
- **`make f256flat-asm`** is the build with the assembler.  The F256's
  glue has overlays 8 to 15; the Makefile makes a copy with all of them
  in bank 6 (46 KB of it), and no `xmem_device` of its own is needed,
  since nothing is mapped.
- **Assembly must expect native mode.**  The agent's key hook went on
  to the next routine with `php` and `rti`, and in native mode an `rti`
  takes a bank from the stack as well: the program died at the agent's
  first look.  It pushes the address less one now and uses `rts`
  (`agent_keys.old_return`), on every machine.

No emulator has this machine (MAME's F256K is a 65C02).  `make
test-agent-f256flat` is `make test-agent-f256` with this build
(`tools/f256agenttest.sh` takes `PGZ` and `OUT`).  Run on an F256K2
(2026-12-29), loaded over the debug port: the agent's script (typed,
saved, built by nkd, `agent.pgz` written); Run of a built program that
wrote a file to the card, so the start through `pexec` works from
native mode; `test/agent/search.nkctl` and `project.nkctl`, with File,
New in place of their first line; and in the assembler's build with
the agent a typed source assembled and its `.pgz` written (not
compared with 64tass's, not run).

Do not use `foenixmgr stop` on the K2: with its FPGA core of that day
the machine locks up and needs its reset button.

## Page Up and Page Down

uilib 42c6ca7 has `edit_page()` and the X16's (and the Picocomputer's)
End, Page Up and Page Down keys in the editor itself (`PC_KEYS`).
SpeedStudio's C= with cursor up and down call it (`search.page()`), and
its own code for the X16's keys is gone.  `test/agent/page.nkctl` (C64,
X16).  The update put the C64's build with the agent at $abff and left
the X16's 702 bytes, with which it does not start; with `edit_page` in
the overlays of `search` they are as before ($aaff, 1214).

## Selection and Tab in the editor

uilib b79b75d has both in the editor itself (`uilib_features.p8` here:
`USE_EDIT_SELECT`, `EDIT_TAB_WIDTH` 4).  Shift with the cursor keys,
Home, End and the page keys selects (on the C64 the left shift, with the
keyboard's scanner), typing or DEL replaces the selection, Tab goes to
the next stop of four columns and shift-Tab back.  SpeedStudio has no
clipboard for the text yet: uilib's `edit_selection()`, `edit_select()`,
`edit_delete_selection()` and `edit_insert()` are there for one.

It took about 1 KB of main memory on every machine, more than the C64
and the X16 had:

- **C64**: a new overlay 15 has `edit_select_key` and
  `edit_cut_selection` (asked for every key: the key costs that
  overlay's copy from the REU and the highlighter's after it), and what
  is called now and then: the file picker's reading of the directory, a
  widget's window, the editor's start.  (Not xmem's catalog: the
  overlays' loader needs it, and the program stays at "loading...".)
  Main ends at $a8ff, $abff with the agent.
- **X16**: the two are in overlay 2 with `widget_window_open`, and
  `list_far` in overlay 3: 2048 bytes are left, 1214 with the agent.
- **MEGA65** and the **Picocomputer** keep it in main memory (2751 and
  18915 bytes left).

The agent's keys do not reach the selection on the C64 (it is the
scanner's left shift), so no script checks it there.


## The built-in assembler (a test build)

Started 2026-12-17: `make rp6502-asm` builds
`build/rp6502-asm/speedstudio.rp6502`, SpeedStudio for the Picocomputer
6502 with the p8asm library (a 6502 and 65C02 assembler for 64tass's
syntax) in it.  Build (and Run) of a source whose target is `local` assembles
it on the machine, with no server: `target=local` in nk.conf (the
settings' Target) for every build, or a line for an ending,
`.asm=local`, which leaves the other sources to nkd (the lines that
choose a target by the main file's ending).  A build without the
assembler sends such a target to the server, which does not know it.  The ordinary builds have none of it:
`src/nk_asm.p8` is an empty module there, and the test build's
directories `test/asm/<target>` and `test/asm` come first in its
`-srcdirs`: the module itself and p8asm's two replaceable ones in
`test/asm`, and what a machine has of its own in `nk_asm_platform`
(the overlays, where the names are kept, the file that is written).
There is one for the Picocomputer and, since 2026-12-22, one for the
Commander X16 (below).

- **`nk_asm`** (`test/asm/nk_asm.p8`): `wants()` says whether the build
  is the assembler's (the main file's name, or the text's), `session()`
  runs it in place of `build.session()`, and the Picocomputer's
  `nk_asm_platform.write()` writes the
  program as a ROM file of the source's name (`hello.asm` gives
  `hello.rp6502`): chunks of 512 bytes, each behind its line `$address
  $length $crc`, and the reset vector, which is the program's first
  address.  The 65C02's instructions are on from the start.
- **`p8asm_io`**: the file that is open in the editor is read from the
  editor's store (`uilib_store.chunk_read()`: Build has saved it, so it
  is the disk's), any other (an included file, the main file when it
  is not the text) from the disk.  An error is a line of the log
  (`name:line: message`) and one of the build's errors, so the first is
  on the message row with the cursor in its line, and the others come
  with the key for the next error.
- **`p8asm_out`**: the bytes go to the build's stream in XRAM
  (`nk_out`, 14 KB: the largest program), written to the region itself
  from main memory.
- **Memory**: the assembler is 21 KB of code in three overlays (8, 9,
  10) with its texts (p8asm f2e4fd5: its blocks have `%option
  overlay_data`, which took 2.3 KB of messages and directives' names
  out of main memory; a message travels as a copy in `p8asm_line`,
  which stays in main memory), and in main memory its variables
  (1.8 KB), the instructions' table, the names' table and what all
  overlays call (7 KB), and the heap for the names (`nk_asm_platform.HEAP`, 3328
  bytes: about 145 names of eight characters; "no memory left for
  names" beyond).  For that the test build has uilib's saved screens
  and the log in XRAM (`test/asm/rp6502/uilib_features.p8`: `USE_XMEM`), nine
  pages fewer for the text (31 of 1 KB, `nk_asm.XRAM_PAGES`), a log of
  2 KB, and more of SpeedStudio in overlays (the list is in
  `test/asm/rp6502/nk_asm_platform.p8`).  3.2 KB of main memory are left: three page slots for
  the editor, where the ordinary build has four.
- **Overlays and speed**: a call into another overlay reads it from the
  ROM file, and reads the caller's again afterwards: 12 ms each here.
  The pass's loop over the lines is in the overlay with the statement,
  the operand, the expressions, the directives' choice and `.byte`,
  `.word`, `.text`: called from main memory with `assemble`'s overlay
  waiting above it, every line read both (24 ms a line and pass).  As
  it is, 500 lines of code or data take 1.7 to 2 seconds for their two
  passes (in the emulator: 1.7 ms a line and pass); a line with `.if`,
  a macro, a block, `.include` or `.fill` reads two overlays.
- **What must not be in an overlay** (found 2026-12-17, with a cursor
  key that took 0.2 s and more the further down the text): the store's
  `find_next`, which looks like Find's and is the scanner for line
  ends, called for every line by `line_offset` and `line_number` in
  main memory while the editor's overlay waits.  `p8analyze overlays
  build/rp6502-asm/speedstudio.asm` (the build writes the map) lists
  the calls that cross and what only one overlay calls; its "free
  moves" are where the room came from instead.  A script that times
  keys in frames in the emulator showed it at once; uictl's waits hide
  it.  Since then `uilib.edit_place` is in the editor's overlay in both
  builds (a key with shift read two overlays for it).  A page of text
  is drawn in 12 frames (9 without the colours), and a window that
  closes takes 20: that is drawing, not overlays.
- **Tests**: `make test-rp6502-asm` (`tools/rpasmtest.sh`,
  `tools/rpasmtest.py`, which fills the emulator's directory before
  uictl starts it and times a wait in frames): `test/asm/src` and three
  generated sources of 500 lines are built with F5 in `rp6502-emu`, the
  programs must be 64tass's (`--mw65c02`), `hello.rp6502` must print
  its line, and `wrong.asm` must give its errors.  `tools/rpasmtest.sh
  hw` (with `RP6502_HOST`, `RP6502_KEY`, `RP6502_PY`) does hello on a
  machine, in the directory `nkasm`: assembled and run there
  2026-12-17.
- **XRAM and the other build**: the test build's text region is
  smaller than the ordinary build's, and a kept region keeps its size.
  So SpeedStudio on this machine gives back an `nk_text` of another
  size at its start (`speedstudio_platform.load_setup()`), in both
  builds.
- **Not done**: the names in extended memory here (p8asm debfb08 can,
  the X16's build does), the program's addresses or a list of labels in
  the log, `.binary` tried, an option for the 6502 alone.

### On the Commander X16

Since 2026-12-22: `make cx16-asm` builds `build/cx16-asm/speedstudio.prg`
and, with the control agent, `build/cx16-asm-agent/speedstudio.prg`
(`test/asm/cx16`).  A source `hello.asm` gives the program file
`hello.prg` (the address of its first byte and the bytes: p8asm_out
puts the address into the build's stream, and the build's own
`write_output()` writes the file), and Run starts it like a program
from the server, by the SYS of its BASIC line.

- **Why it did not fit, and how it does**: with p8asm in overlays of
  its own the ordinary layout was 4.2 KB too long for main memory.
  What p8asm needs there is about 5 KB: the ways into its overlays
  (93 of 26 bytes), its variables (1.5 KB), the line's routines
  (`p8asm_line`, 0.5 KB), the ways back.  The room is the text's
  store, 9.5 KB that the ordinary build has in main memory because the
  text's pages are used where they are, in the window at $a000 that
  the overlays have too.  This build copies pages instead: the
  Makefile makes `build/cx16-asm-src/xmem_device.p8` from the
  compiler's with `MAPPED` false, the page store then keeps pages in
  slots of main memory (1 KB each, as many as are free, up to four),
  and `uilib_store` is in two overlays (13, 14).  4.3 KB of main memory
  are free (four slots; 3.5 KB and three with the agent).  A switch
  for this in p8p8 would take the generated file away.
- **The names** are in extended memory (`p8asm_features.XMEM_NAMES`, a
  region `p8asm` of 16 KB, reserved at the start), so there is no
  heap's limit as on the Picocomputer.
- **Overlays**: 7 SpeedStudio's part, 8 to 12 p8asm (8 the pass's loop
  and a line of code or data, 9 the other directives, 10 blocks,
  macros and sections, 11 what they all call, 12 the instructions'
  table).  A call from one into another is a change of bank, so what
  is where matters for the bytes of the ways in, not for speed.
- **A file of the disk** (an included one) is read a line at a time up
  to a CR: the X16's `diskio.f_readline()`.  The text in the editor
  may end its lines either way.
- **Tests**: `CALY=<the Calypso's address> make test-cx16-asm`
  (`tools/x16asmtest.sh`): the sources are built with F5 through the
  agent, with no server, and the program files fetched with caly must
  be 64tass's; `wrong.asm` must give its errors; Run must start
  `hello16.prg`, which saves a file that the test fetches.  On an X16
  with a Calypso, 2026-12-22: `hello16.asm` (97 bytes) and `parts.asm`
  (an included file, a macro, a block; 72), and the three sources of
  500 lines in 2.2 s (code), 2.6 s (a label every ten lines) and 2.5 s
  (data) for their two passes, the agent's answer included.  A text of
  60 lines typed and saved there was the same on the host.
- **Not tried**: a long session of editing with the store in overlays
  and pages in slots (the ordinary build's layout is the tried one),
  the build for the serial card, a source larger than a few KB.

### Without the network

`make cx16-asm-only` (`build/cx16-asm-only`) is the X16's build with the
assembler and without the network: `nk_features.NETWORK` is false
(`test/asmonly/nk_features.p8`), every build is the assembler's whatever
the target says, and nothing of the socket library or the protocol is in
the program (two bytes of a variable are).  Main memory has 6590 bytes
free, 2.3 KB more than with the network.  The settings leave out the
server's four fields (the dialog begins with the main file), Test
connection says that there is no network, and About has `network none`.  It needs no Calypso and no `net.bin`.  First
built 2026-12-25, and used by hand on an X16: a source assembled and
the program run.  The control agent cannot be in it (it needs a
connection), so it has no test of its own yet.  (Since 2026-12-29 the
Build menu ends before Test connection in such a build.)

`make f256-asm-only` and `make rp6502-asm-only` (2026-12-29) are the
F256's and the Picocomputer's: 4967 bytes of main memory free on the
F256 (2919 with the network; a `.pgz` of 104 KB, and nothing of the
W6100's driver, so for an F256K or Jr. too) and 4287 on the
Picocomputer (3007).  The Picocomputer's passed `ROM=build/rp6502-asm-only/speedstudio.rp6502
tools/rpasmtest.sh` in the emulator.  The F256's types, saves and
assembles a source in MAME (`test/f256/asmonly.uictl`), but **Run
there starts pexec only after another key is pressed**; the build with
the network starts it at once.  Not explained, and not tried on an
F256K2.

`make cx16zi-asm` is the X16's build for the serial card with the
assembler: 3328 bytes of main memory free (the Calypso's 3262), overlay
6 with 31 bytes left.  Not run on a machine.

After uilib dc73dba (the drive's status after a file; about 500 bytes
more of main memory on every machine) subroutines that one overlay
alone calls went into that overlay on the C64 and the X16: the C64's
build with the agent ends at $aaff again, the X16's with the agent has
958 bytes free (the serial card's 1024).

### On the MEGA65, with the compiler's small ways in

On the MEGA65 (and the C64) a subroutine that is called from outside its
overlay takes about 47 bytes of main memory for its way in, where the
X16 has 9; the assembler's build has some 270 of them, 12 KB.  p8c's
`-ovsmall` (p8p8 0.14.0) makes them 9 bytes each, through code
they share, a call about 60 cycles slower.  With it:

| | main memory free |
|---|---|
| the ordinary build (without `-ovsmall`: 2495) | 8639 |
| `make mega65-asm`: the assembler and the network | 2239 |
| `make mega65-asm-only`: the assembler, no network | 4287 |

Without it the assembler's build was 4.4 KB too long, with the network
left out too.  The glue is `test/asm/mega65`: the assembler in overlays
11 to 16 (the text's store is in overlays here already, and extended
memory is copied, so nothing of the compiler's library is changed), the
names in extended memory, a program file written.  The MEGA65's build
has the 45GS02's instructions (p8asm 825ffc9, `p8asm_features.CPU_45GS02`
in `test/asm/mega65`), and a source has them from the start, as p8c has
64tass assemble for that machine; the other machines' builds leave them
out.

The X16's and the F256's builds have the 65816's instructions (p8asm
2d64371, `CPU_65816` in their `p8asm_features.p8`): a source asks for
them with `.cpu "65816"`, and starts as a 65C02's otherwise.  They take
0.5 KB of main memory on the X16 and 0.25 on the F256.  `make
test-cx16-asm` has such a source (`test/asm/src/cpu816.asm`: 35 bytes as
64tass's on an X16, compared and not run).  On an F256K2 with a 65816
(2026-12-25) `test/asm/src/hello816.asm` was assembled and run by hand:
it adds two 16 bit numbers in native mode and wrote their sum, $2345, on
the screen.

In Xemu (2026-12-25; `XEMU_HOST`, `XMEGA65`): `make test-asm-xemu`
(`tools/m65asmtest.sh`, `test/mega65/asm.uictl`) types a source into the
build without the network, with 45GS02 instructions among its lines,
saves and assembles it, and `hello.prg` on the disk is 64tass's
(`--m45gs02`) of the same lines; `make test-xemu-asm` is `make
test-xemu` with the assembler's build, a program built through the
server.

On a real MEGA65 (2026-12-26): `ETHERLOAD=<etherload> make
test-mega65-hw` (`tools/m65hwtest.sh`) puts a D81 with the overlays and
nk.conf on the SD card (`mega65_ftp -e`), loads the program with
etherload and drives it with nkctl; both reset the machine.  The build
with the agent built `agent.prg` through nkd (276 bytes, the server's,
read back from the D81), and the assembler's build with the agent
(`build/mega65-asm-agent`, 1471 bytes of main memory free) assembled
`test/mega65/asm.nkctl`'s source, 45GS02 instructions among its lines:
`hello.prg` on the D81 was 64tass's, 36 bytes.  (macOS asks once
whether mega65_ftp may take connections; until that is answered it
says "No response from MEGA65".)  The ordinary builds do not use
`-ovsmall`; what the slower calls cost was not measured.

### On the C64

`make c64-asm` and `make c64-asm-only` (`test/asm/c64`), with
`-ovsmall` as on the MEGA65: the build with the network ends at $abff,
the most there is (no control agent beside it), the one without at
$a5ff.  An overlay holds 4064 bytes, and a call from one overlay into
another copies 4 KB from the REU and 4 KB back, so the assembler's 27 KB
are eight overlays grouped by what a line of the source runs: one for
the statement, the instructions' table and the operand, one for an
expression, one for the names; the pass's loop, emit, the output's
bytes, the way into an expression, the names' bytes in extended memory
and an error are in main memory, 1.7 KB of them.  A line of code crosses
two or three times.  The directives, blocks and macros, sections and
SpeedStudio's own part are the other five.

On a C64 Ultimate (2026-12-25; `make test-c64-asm`,
`tools/c64asmtest.sh`: uilib's uictl types through the Ultimate's memory
writes, as the agent has no room): a source typed, saved and assembled
with either build, `hello.prg` as 64tass's.  Sources of 500 lines read
from the disk, with the build without the network, from F5 to "press a
key": 13.2 s (instructions), 15.9 s (a label every ten), 18.1 s (half
data), two passes each; the last one's program compared, 1541 bytes as
64tass's.  (What speed the Ultimate ran at for those times was not
noted.)  By hand at 64 MHz it was very fast, at 8 MHz good, and at
1 MHz slow but usable (the REU's copies do not get faster with the
processor, the code between them does): 8 MHz or more is what to
recommend.  Run of an assembled program was not tried, nor a build
through the server with the assembler's build.
