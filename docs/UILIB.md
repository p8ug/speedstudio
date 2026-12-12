# nk and uilib

uilib's documentation is its README: `p8lib docs uilib` prints it (every
widget, with examples), and `p8lib docs` says where uilib's clone is.
This file has only what is not there: how nk uses uilib, and notes from
building nk with it.

## Which version

`p8lib.lock` pins uilib at `0be2218`.  nk's block `search` uses the
editor's position (`edit_line()`, `edit_col()`, `edit_on_move`),
`edit_goto()` and `edit_find()` (uilib's README, "The cursor's
position, go to, find"): the position
on the menu bar, Find (CTRL-F), Find next (CTRL-G), Go to line (CTRL-L) and the
build's errors one after the other (F6).

nk's keys: C= (Alt on the X16) and a letter opens a menu, CTRL and a
letter is a command (`main.key_commands`, with `MOD_CTRL`), so the two
may share a letter: C=-F is the File menu, CTRL-F is Find.  C= with cursor
up or down moves a page (`search.page()`: the editor gives those keys
back), and so do the X16's Page up and Page down; not CTRL with them,
because cursor down with CTRL is the code of CTRL-Q.  STOP in the
editor asks before it ends nk.  F1 shows the keys (the block `help`,
with its text in its overlay: `%option overlay_data`); F8 opens the
menus without a modifier, which the agent's scripts need on the X16.
F8 closes them again (`uilib.menu_close_key`), and so does C= with the
open menu's own letter.  uilib takes CTRL-I and CTRL-X as Tab and back-Tab.

A later uilib comes with `p8lib update`.

## The editor and its store

- nk's C64 build keeps the text in the page store, in the REU:
  `src/c64/uilib_editstore.p8` is the one line `%import uilib_pagestore`.
  The region's name is `uilib_pagemem.region_name` ("nk_text", set in
  `nk_platform.text_setup()` before `edit_init()`).
- A module of this project in place of a library's (such as that file,
  or a copy of `uilib_features.p8`): `p8lib srcdirs -own` takes it when
  the library's `p8lib.toml` says the module may be replaced, and stops
  with "the module ... is there twice" otherwise.
- For other files kept in the REU (a "ramdisk" of sources and binaries):
  `xmem.keep(name, size)` regions, with the text copied out of the editor
  with `uilib_store.chunk_read()` (as `edit_save()` does) and back with
  `read_room()` / `read_done()` (as `edit_load()` does).
- The text goes in the memory after the program:
  `uilib.edit_init(sys.progend(), uilib.ram_top())`.  `ram_top()` is the
  top of usable main memory ($cfe0 on the C64, $c000 with overlays,
  $a000 while BASIC's ROM is in, as with floats; $9f00 on the X16).

## Memory

### nk's own numbers (2026-12-09)

`make` prints them (`-meminfo`).  C64: the main program ends at $a4ff,
below the font at $b000, which leaves four pages for the text's cache;
twelve overlays (`src/c64/nk_platform.p8` has the list and says what is in
each), 34 KB in `nkc64.non`.  X16: six overlays (RAM banks 1 to 6, 8 KB
each; `src/cx16/nk_platform.p8`), the page store with its pages in banked
RAM, used where they are (up to 64 KB of text; about 5.1 KB of main memory
are left).  The page store and what reads or writes a file through a
page's address stay in main memory there.  Without overlays neither fits.
Besides uilib's widgets, the overlays have the socket library (its two
parts in two overlays: together they are over 4 KB), `diskio`, `xrects`,
`xstream`, the font and the page store's setup.

Only public subroutines can be named in an `%overlay` list: most of the
page store's undo code is private and stays in main memory.  A size for
each block and subroutine comes from `p8c -overlayinfo` when the program
builds; when it is too long to build, from the labels file of an assembly
without the size check.

## Things to watch

- **p8c's `defer` bug** (fixed in p8c, 2026-12-09): with two or more
  `defer`s in a program (nk has `defer socket.close_all()` and `defer
  uilib.done()`), an older p8c kept every unused subroutine that had a
  `defer`.  If a build is larger than it should be with an older p8c,
  look for `prog8_invoke_defers` of unused subs in the `.asm`.
- **The interrupt**: a routine of nk's own (the socket driver's) sets
  it after `uilib.init()` and calls `keyboard.step()` from it (uilib's
  README, "The keyboard scanner").
- **The REU**: uilib keeps saved screens there in an REU build
  (`USE_XMEM`, on when the program has overlays) through p8c's `xmem`,
  which shares the REU between whoever uses it.  Not yet checked: that
  the socket library takes its REU space through `xmem` too (its
  `docs/reu-requirements.md` and `docs/overlays.md`).
- **Overlays and the screen**: on the C64 the overlay window is
  $c000-$cfdf.  A program that moves the screen (for a font) cannot put
  it at $c800 then; uilib's `demo/oscii.p8` uses the VIC-II's bank 2
  instead (font at $b000, screen at $b800) and stops the build if they
  are in the window.  The overlays are in a second file, `<name>.non`,
  which has to be on the disk the program is loaded from.
- On a C64 Ultimate the editor has run (typing, Save as, saving to a
  disk image); the drive chooser has only run in VICE.  A disk image
  uploaded to the Ultimate is mounted write protected: save to one
  mounted from USB (uilib's sessions use `/USB0/test.d64` on drive 8).

## Testing

uilib's demos run in VICE with keys typed by `-keybuf`; its `AGENTS.md`,
"Testing Prog8 source code changes", has the command line.  Give VICE
`-keymap 1` on every launch.  A build with overlays starts from a disk
image that has its `.non` file (uilib's `make emu-c64reu DEMO=oscii`).  The network parts need the C64 Ultimate (see
`docs/SOCKETS.md`); the user loads builds onto it.

Since `45145fc` a key from the KERNAL's buffer takes its modifiers from
SHFLAG ($028d) while the scanner runs (uilib's README, "Keys from a test
(C64, VIC-20)"): so C=-S or shift with a cursor key can be typed from
outside.  nk's control agent does it that way (`src/nk_agent.p8` hands
the key out at the KERNAL's GETIN vector and `nk_platform.key_modifiers()`
writes SHFLAG): `key c=-s shift-left` in a script of `nkctl.py`, see
`make test-agent` in `AGENTS.md`.  The key goes out through the GETIN
vector, not through the KERNAL's buffer at $0277/$c6, so the README's
ten-key limit does not apply (the agent takes 64 keys per record).
Right shift cannot be given; cursor left and up are their own codes.

## The Commander X16

nk first ran on an X16 on 2026-12-10.

- **Box lines in ISO**: the ISO font has none, and uilib's ISO themes
  are of `+`, `-` and `|`.  nk draws its own into the font in the video
  memory (`nk_platform.screen_start()`: the codes $80 to $8a, which ISO
  leaves empty; 8 bytes a character at the layer's tile base, $1f000)
  and makes them its theme.  The control agent's screen has `+`, `-` and
  `|` for them.  Not copied from the ROM's PETSCII font: its place there
  is not a fixed one, and the lines are easily made.  Seen in the
  emulator and run on the X16 (2026-12-10).
- **Line ends and the character set** (uilib `16c9058` and `5b2ac51`, its README,
  "Line ends and the character set"): `USE_LINE_ENDS` and `USE_CHARSET`
  are on in `src/uilib_features.p8`.  A file with LF or CR LF line ends
  opens with its lines and is saved as it was (an LF file from the Mac,
  opened, changed and saved on the X16, came back the same,
  2026-12-12).  The character set is a setting, for all the texts' files of the
  directory with its nk.conf: `charset=ascii` or `charset=petscii`
  (Settings, "ASCII files"; a new nk.conf has the machine's own).  When
  it is not the machine's, `config.apply()` sets `uilib.edit_foreign`
  and the editor translates.  What goes to the server is always in the
  machine's set (the block `wire`): a file sent from the disk is
  translated, and for PETSCII, LF and CR LF become CR.  On the C64 an
  ASCII module with LF line ends on the disk was built with, and its
  error opened it at the right place (2026-12-12).
  **`_ | ~` on the C64** (uilib `5b2ac51`): nk's OSCII font has them
  at their ASCII codes ($5f, $7c, $7e; `` ` { } `` too), so
  `CHARSET_OSCII` is on for the C64 in `src/uilib_features.p8`: the
  translation changes the letters only.  Typed in an ASCII directory
  they are saved as ASCII, and an ASCII module with them was shown and
  sent to the server right (2026-12-12).  The switch is off on the X16:
  nk is in ISO there, and the other character set is a real PETSCII
  file's, where `_` is $a4.  p8vi with the same font writes `` ` { | } ~ ``
  as $c0 and $db-$de in a PETSCII file, nk $60 and $7b-$7e: the font
  shows both the same, and the server takes both (PROTOCOL.md of nkd).
  The code took over 1 KB of main memory on both machines:
  the C64 has the reading and writing in overlay 13 now, the X16 the
  highlighter's `sync()` in overlay 6 (it gets the text copied by the
  store and maps nothing itself).
- **Syntax highlighting**: `src/cx16/uilib_highlight.p8` is nk's
  highlighter for Prog8 (uilib's README, "Syntax highlighting"), so only
  the X16's nk has one.  It colours comments (`;`, `/* */`), strings and
  characters, numbers, `%` directives and `@` tags, keywords and types,
  and only a text whose name ends in `.p8`.  `row()` and its helpers
  are in overlay 6 with the editor's drawing; `sync()` too since `16c9058`.  With all of it in main memory the agent's
  build had under 1 KB left, no room for the text's pages, and nk did
  not start.  At 8 MHz a whole window of 56 rows drawn again takes
  about 0.15 s more than without (2026-12-11).
  The colours are a set for each of nk's themes: dark (black), light
  (light grey) and blue, of the stock palette.  The menu Options,
  Colors goes to the next one (`nk_platform.theme_set()`, which also
  sets `uilib.background`), and nk.conf keeps it (`theme=`).  The C64
  has one set and no menu item (`nk_platform.THEMES`).
- **ISO**: nk is built with `p8c -encoding iso` for the X16 (the
  Makefile's `X16_ENCODING`; empty for PETSCII; uilib's README, "ISO on
  the Commander X16"): no `txt.lowercase()`, character set 0 to the
  server, the host name as it is.  Its texts, `nk.conf` and file names
  are ISO.
- The agent's keys and their modifiers: since uilib `56f22ae` the X16
  reads the keyboard with p8c's scanner, and a key from the KERNAL's
  buffer takes its modifiers from the KERNAL's modifier byte (`$a80c`
  in RAM bank 0), which the scanner leaves alone: the agent should be
  able to write it, as `SHFLAG` on the C64.  Not tried yet.
