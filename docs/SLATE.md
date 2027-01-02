# SpeedStudio and Slate: research notes

Read-only research of 2027-01-01, and the direction chosen after it.
Nothing was built for `-target slate`: the figures come from Slate's
`docs/DESIGN.md` and `docs/RUNTIME.md` (`~/IdeaProjects/Slate`), p8p8's
`docs/SLATE.md` and its target file, and a size breakdown of the X16
build of that day.

Slate (Shale the kernel, Slate the graphics, windows and toolkit) is an
operating system for the Commander X16 with a 65816 that replaces the
machine's ROM: 640x480 in 4 colours, no text mode, event driven, its
own toolkit in ROM.  Nothing of the `cx16` target runs on it.

## The question

Is a port of SpeedStudio to Slate practical, or is it a new program;
and does it belong in this repository?

## Findings

**SpeedStudio as it is does not fit.**

| | SpeedStudio on the X16 | Slate with p8p8 (experimental overlays) |
|---|---|---|
| Main program | about 30 KB of code and data | under 4 KB, the library included, a copy in every bank |
| Overlays | 45.5 KB in 7 of 8 KB | 15 of 4 KB: 60 KB |
| Variables | 6.5 KB | from a pool of low memory, about 16 KB for all programs (10 KB in a debug build) |

- About 76 KB against some 64 KB.  The main program is the wall: the
  ways into and out of the overlays alone are 4.4 KB on the X16.  The
  split at `$b000` can be moved in a target file, but each byte of the
  main program is there 15 times.
- uilib is 25.5 KB of the overlays and much of the main program, and
  it assumes a screen of character cells, the screen under a window
  saved and put back, and loops that wait for a key.  Slate has no text
  mode, keeps nothing under a window (not under a menu either), lets a
  program draw only in answer to a redraw event, and its GUI programs
  take turns.  A layer that keeps uilib's interface would be a terminal
  in a window: all of uilib's size, none of Slate's menus, file dialog
  or scroll bars.
- The text has no place: `slate` has no `xmem` and no `diskio` yet, and
  a program's banks are at `$a000` one at a time, so text there is not
  visible to code of another bank.

**What carries over** is the build's side, not the editor's:

- the protocol with nkd (`build` and `wire`, about 4 KB), `nk.conf`
  (`config`, 1.7 KB), the project's files (`project`, 0.7 KB), the list
  of errors;
- the highlighter's rules (about 2.2 KB), as a description of what to
  colour, not as code;
- the network is simpler there: `tcp:HOST:PORT` is a file, so the
  socket library and its drivers are not needed.

**What Slate has in ROM already:** the file dialog (`tk_file`),
questions (`tk_ask`), forms, menus, lists, scroll bars, and an editor
(`src/apps/editor.s`, ROM bank 27, about 3200 lines: the text in chunks
of up to 255 bytes in RAM banks, 32-bit positions, Find, undo and redo,
a clipboard of 8 KB, line ends kept as the file had them).

## Constraints said afterwards

- **Slate's ROM is to be MIT licensed.**  Prog8's standard library
  comes from upstream Prog8, which is GPL, with an exception for
  compiled programs that has to be read closely before anything is
  counted on.  So Prog8 code with `%option romable` in Slate's ROM may
  not be practical; what goes into the ROM is 65816 assembly of
  Slate's own, in native mode, as all of it is now.
- A program in a file (`NAME.APP`, loaded from a card or a server) is
  not part of the ROM: nk in Prog8 is such a program.  (The licence of
  a Prog8 program that is distributed beside an MIT system is its own
  question, and a smaller one.)

## The direction: an IDE from the ROM editor

Not a port of SpeedStudio.  Slate's editor grows into an IDE, in
assembly, in parts that can be built in or left out, and it uses tools
outside the ROM, such as nk, for the building.

**Parts for the editor** (each one a module of its own, so that an IDE
is the plain editor plus parts):

- Go to line.
- Search and replace (Find is there; replace, replace all, a word or
  any case).
- Syntax highlighting, within the 4 colours of the desktop's mode:
  three inks on the paper, so for instance text, comments, and one
  more for strings and numbers or for keywords.  SpeedStudio's
  highlighter (`src/uilib_highlight.p8`, `highlight_words`) has the
  rules for Prog8, C and assembler and the way it keeps a state for
  each line; the code would be written again.
- The build's errors: a list, and the cursor put on an error's line.

**Building through a tool** (a kind of plugin):

- The editor saves the text (and the project's other files are on
  storage already), then starts the tool with `SHL_SWI_RUN`: it takes
  an argument string (`SPAWN_ARGS`, up to 127 bytes) and open files
  for the new task's handles 0 to 2 (`SPAWN_FILES`), so the tool's
  output can come back through a pipe.
- **nk for Slate** is the first tool: `src/nk.p8` is already a program
  without uilib and without overlays that sends a directory's files to
  nkd and writes what comes back.  With `tcp:` in place of the socket
  library it loses 3 KB and more; on the F256 it is 16.6 KB with the
  socket library in it, so two or three banks on Slate, not one.
- The tool's lines need a form the editor can read, above all the
  errors: file, line, column, text.  nkd's protocol has them as
  records already; nk would print them a line each.
- Other tools could take the same place: an assembler on the machine,
  a different server.

## Open

- The licence question above, for the ROM and for programs in files.
- How the editor and a tool agree: which tool for which file (Slate
  has a table of which program opens a file, `docs/DESIGN.md` 4.6),
  the arguments, the form of the lines that come back, how a running
  build is shown and stopped.
- Where the editor keeps a project: the files that belong together,
  the main file, the target.  `nk.conf` has this for nk.
- Run: starting what was built (`NAME.APP` with `RUN`), and what
  "built for another machine" means on Slate.
- Whether highlighting is fast enough drawn line by line in answer to
  redraw events, and what it costs in the editor's bank.
- `slate` in p8p8 has no `diskio`, no `xmem`, and its overlays are an
  experiment: nk for Slate depends on how far those are.

## Where the work goes

- The editor's parts and the tool interface: Slate's repository, in
  assembly.
- nk for Slate: this repository, as a target of `src/nk.p8`
  (`src/slate/nk_platform.p8`), beside the other machines'.
- SpeedStudio itself stays what it is, for the machines with a text
  screen.
