# Ideas for SpeedStudio

What could make it a more complete editor for writing and building
programs on the machine, noted 2026-12-16 so that none is lost.  Nothing
here is promised.  `docs/SPEEDSTUDIO.md` has what is done and how.

The room is the limit, so each idea says where it would live.  As of
this date the C64's main program has under 1 KB left below $ac00 (256
bytes in the build with the control agent) and an
overlay holds 4 KB; the X16 has about 2 KB of main memory and 8 KB
overlays that cost a change of bank; the MEGA65 has about 3.5 KB of main
memory and six of its sixteen overlays unused.

## Done

- **Other languages** (2026-12-16): C with cl65 and oscar64, 64tass, tmpx
  and acme build, run and show their errors' lines on the C64
  (`make test-lang-c64`).
- **Find and replace** (2026-12-16): Edit, Replace (CTRL-E), from the
  cursor to the text's end, asked at each place; one Undo for all of it.
- **Colours by the file's ending** (2026-12-16): Prog8, C and assembler.
- **The target by the file's ending** (2026-12-16): `.c=c64cl65` in
  nk.conf.
- **Errors of every toolchain** (2026-12-16, in nkd): tmpx's, acme's and
  oscar64's lines are read too.
- **An error in another file of the project** opens that file (F6).
- **Run with the restart record** on the C64: a program that ends with
  `restart.go()` comes back to SpeedStudio.

## Small, and they close gaps

1. **Replace: the whole text, and a word only.**  Replace goes from the
   cursor to the end; "from the start" and "whole words" are two
   questions more.
2. **The endings' targets in Settings.**  The lines `.c=c64cl65` are
   typed into nk.conf now.
3. **Go to a definition, simply.**  Find the line that starts with `sub
   name` (or a label in the first column, or a C function's name at the
   start of a line) for the word under the cursor: Find with a pattern
   that is made up.
4. **Back to where I was.**  A few remembered lines for each text; the
   project's list keeps one already.
5. **Indenting.**  RETURN keeps the line's indent; a selection is moved
   in or out by a step.  Small, and it matters for C.
6. **The matching bracket.**  A jump from `{` `(` `[` to its partner: a
   walk through the text, no data of its own.
7. **The Keys window by machine.**  It says "c=" where the MEGA65 has
   its MEGA key, and CTRL-S, which never reaches a program there.
8. **More colours.**  The registers and the 45GS02's instructions in
   assembler; C's preprocessor lines as a whole; a language of its own
   for BASIC.  On the C64 the highlighter's overlay has 59 bytes left:
   a language more means an overlay for each.

## Moderate

9. **Run and come back, without work.**  The restart record does it for
   a program that calls `restart.go()`.  nkd could have the restart
   library on its side, so that a Prog8 program only imports it (its
   files' names are too long for a project of the disk); or the
   compiler's library could look for the record when a program ends.
10. **The restart record on the X16 and the MEGA65.**  The X16's loader
    of the library has to set the screen back (SpeedStudio is in ISO with
    box characters of its own); the MEGA65 needs a place for the record
    ($1F00-$1FDF is free of the socket driver's stub and the compiler's
    registers; the user's guide is said to give $1800-$1EFF to programs,
    which the stub at $1E00 is in) and a loader for BASIC 65's line.  A
    C64 program started from the MEGA65 would look for the record at the
    C64's address in C64 mode: a loader there that goes back to MEGA65
    mode is the hard part.
11. **A device of its own for the program to run.**  The record has one
    device for the program and for SpeedStudio: it comes back only when
    both are on the same drive.  For the library.
12. **A quick change to the program and back, through the REU** (C64).
    Main memory ($0801-$cfff, about 50 KB) and the zero page go to the
    REU, the program is loaded and run, and the record's loader copies it
    all back instead of loading SpeedStudio from the disk: a fraction of
    a second, as the overlays are in the REU already.  The program must
    leave that part of the REU alone, and what is in the chips (VIC, CIA,
    the Ultimate's network) has to be set up again, not copied.  To try on
    the C64 first.
13. **Disk commands.**  Rename, delete, a directory with sizes, a change
    of directory on an SD card.  The file picker has most of the parts.
14. **Files from the server.**  A font, a sprite, a table: fetched from
    the project's folder on the server to the disk.  A new record of the
    protocol.
15. **Several targets at once.**  "Build for the C64 and the X16" from
    one machine, both programs kept.
16. **Any target of the server from any machine.**  nkd has a target for
    each of p8c's (2026-12-16): a C64 can build for a C128, a MEGA65 for
    a C64, either for the server's own machine.  SpeedStudio only needs
    the target's name in Settings; a list to choose from (asked of the
    server) would spare the typing, and a program too large for the disk
    or of no use on the machine could stay on the server.

## Larger, or for some machines

17. **Two texts on the screen** where it has 80 columns (the X16, the
    MEGA65): a second file, or the log, beside the text.  uilib's widgets
    that stay on the screen were made for it; the cost is the main memory
    of a second editor's state.
18. **The log beside the text while it builds**, on 80 columns.
19. **80 by 50 on the MEGA65.**
20. **A viewer of memory or of a file in hexadecimal**: for a built
    program, or for memory after a run; it goes with idea 12.
21. **A list of the text's subroutines** to jump to.  The server could
    make it (it has the compiler) and send it; the machine shows a list.

## Not on these machines

Completion of words, a debugger, anything that needs a table of symbols
in memory.  What the server can work out and send as a short list (idea
21) is the way round.

## For nkd, noted with these

- A line of p8c's for a file that is not the project's (a library's
  module) names a file that the machine does not have: F6 shows the
  message and stays.
- cl65 and tmpx write the program under the project's name without an
  ending (`-o {{output}}`): `chello`, not `chello.prg`.
