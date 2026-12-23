# Notes for p8analyze

What `p8analyze overlays` did not find or did not say in SpeedStudio's
builds, written down on 2026-12-17 for the tool's author.  The builds
are `build/cx16/speedstudio.asm` and `build/rp6502-asm/speedstudio.asm`
(each with its `.p8map`, from `p8c -map`), at commit 62ce9ef, with p8p8
0.13.1-dev.  "Measured" means timed in `rp6502-emu`, in frames of
1/60 s; the bytes are the map's.

## Things that could move, which the tool does not suggest

1. **A program that fits gets no suggestion.**  For the X16
   (`--suggest`) the suggested layout is the one it has: 1982 bytes of
   main memory are free, so it fits, and nothing is proposed.  The
   question there was "what more could leave main memory", to make
   room for something new.  An option for the room that is wanted (so
   many bytes free in main memory) would answer it: the moves in the
   order the tool already has, until that much is free.

2. **`main.start`** (1007 bytes on the X16, the largest subroutine in
   main memory after the page store).  The map says "stays: the
   program begins here", and that is the end of it for the tool.
   Nearly all of it is the setup and the key loop, which can be two
   subroutines in overlays, with a `start` of a few lines.  The tool
   could say of a subroutine that stays how many bytes it has, as a
   hint that splitting it is where the room is.

3. **Where calls are cheap, anything may move for its way in.**  On
   the X16 a call into another overlay is a change of bank.  The list
   "only one overlay calls these" is the right one for the C64, the
   MEGA65 and the Picocomputer, where a crossing call copies or reads
   an overlay; on the X16 it leaves out routines that several overlays
   call and that would still be a gain (bytes less the way in, 36
   there, plus the 9 of a way out that goes).  Candidates there:
   `conv.str_l` (173), `uilib.out_mark` (110), `uilib.label_next` (85),
   `uilib.out_label` (82), `uilib.control_at` (80).

4. **Strings.**  The report counts the strings that only one overlay's
   code names (X16: 1215 bytes in 98 strings) and names the blocks.
   It does not say which of them are handed on to code that is neither
   the library nor `overlay_safe`, and those are the ones that break:
   `build.say("...")` gives its text to `main.log_line` and
   `uilib.textbuf_add`, which are in other overlays.  For each block,
   the bytes that could move as they are, and the bytes that need a
   copy first, would be the useful numbers.  (p8asm f2e4fd5 did the
   second: a message is copied into a block in main memory before it
   goes anywhere.)

## Costs that the tool has, but ranks or labels wrongly

5. **A call from main memory, in a loop, with an overlay waiting
   above.**  These were the two real mistakes of the Picocomputer's
   test build, and both are in the list "calls from main memory into
   an overlay that run in a loop", labelled `(main)`, not in "calls
   from one overlay into another" with "overlay N waits":

   - `uilib_store.line_end (main) -> uilib_store.find_next (overlay 7)`,
     10081 runs.  `line_end` is called by `line_offset` and
     `line_number` in main memory, and those by the editor in overlay
     4: two subroutines of main memory between the overlay and the
     call.  Measured: a cursor key took 10 frames at line 2 and 19 at
     line 7, where it takes 2.
   - `p8asm.run_pass (main) -> p8asm.statement (overlay 8)`, 2176 runs,
     in a loop.  `run_pass` is called by `p8asm.assemble` in overlay
     10, one subroutine above.  Measured: 24 ms for each line of
     source, 1.7 ms without it.

   The tool does mark `p8asm.error (main, overlay 8 waits)`, so it
   follows a waiting overlay through one caller in some cases.  Here
   it did not.  A call from main memory costs nothing only when no
   overlay waits anywhere above it; these two read two overlays every
   time.

6. **How often a call runs.**  The paths that run least were at the
   top: `p8asm.error -> p8asm_io.report` at "max" (an error), then
   `uilib.drive_choose -> uilib.list_run` at 712 and `uilib.file_save
   -> uilib.dialog_run` at 704 (a dialog that waits for a key).  The
   two calls of point 5, which run for every line of text, were at
   10081 and 2176, below them.  The estimate cannot know what is an
   error path or a wait for a key.  A list from the program's author
   would settle it: names that are cold (errors, dialogs) and names
   that are hot (the key loop, a redraw), given as options or in a
   file, to weigh the counts.

7. **Calls through an address.**  `uilib.edit_on_move =
   &search.show_position` makes the editor (overlay 4 on the
   Picocomputer) call `search.show_position` (overlay 7) at every move
   of the cursor.  The report says "2 calls through an address" are
   not seen, and the JSON has `calls_through_address: 2` and an empty
   `address_taken`: neither names the subroutines or the places.  The
   names of the subroutines whose address is taken, where it is taken
   and where a call through a pointer is, would let the reader join
   them.  (This one costs two reads a key and is still there: the
   position on the frame is drawn from overlay 7.)

## Estimates

8. **Free bytes move in steps of a page.**  The variables start at a
   page's border here (the memory slabs), so main memory's free bytes
   changed by 256 or not at all: moving about 1 KB of routines left
   3007 bytes free as before, and 118 bytes more made it 3263.  The
   tool's "with those moved" counts bytes; the build's number is what
   decides (on the Picocomputer a page slot of the editor is 1024
   bytes of what is free).

9. **A way in is not one size.**  The report says about 47 bytes each
   on the Picocomputer and 36 on the X16; the compiler's
   `docs/OVERLAYS.md` says nine bytes for a subroutine on the X16.
   Which one a move is charged with decides whether a small routine is
   worth moving.

## What worked

- The list "only one overlay calls these" gave the test build its room
  back without a call that crosses: `p8asm_sym.init`, `math.crc32`,
  `uilib.control_at`, `uilib.label_next`, `uilib.out_mark`,
  `uilib.text_byte`, four of `p8asm_sym`'s routines for macros.
- "`uilib.edit_select_key (main, overlay 4 waits) -> uilib.edit_place
  (overlay 7)`" was right, and `edit_place` is in overlay 4 since.
- The map of a program that does not fit ("as it would be") made it
  possible to plan a layout before one built.

## The second round (2026-12-17, the updated tool)

Run on the C64, X16, MEGA65 and Picocomputer builds, and on a copy of
the assembler test build with the two mistakes of note 5 put back.

What is settled:

- Notes 1, 2, 3, 4, 7 and 9 are answered as the tool's author says.
- Note 5: both calls are marked now (`uilib_store.line_end (main,
  overlay 4 waits) -> uilib_store.find_next (overlay 7)` and
  `p8asm.run_pass (main, overlay 10 waits) -> p8asm.statement
  (overlay 8)`).
- The estimate holds.  The X16's suggested layout, built as it was
  written: main memory 4030 free for 4080 estimated, overlays 3, 4 and 5
  to the byte, the others within 43 bytes.
- **It found a real one on the C64.**  `%overlay 8, uilib_pagemem` had
  the whole block there, with `map` (63 bytes) and `changed` (7), which
  the text store in main memory calls for every page.  The report's top
  five rows were these.  With `uilib_pagemem.init` alone in the overlay
  main memory is no larger (two ways in of 47 bytes went away), and the
  agent's tests run in 57.4 s for 59.9 and 34.6 s for 38.2.

What is left:

10. **A map older than the assembly is used without a word.**  The
    Picocomputer's map was from an earlier build, and the report
    showed a call that was gone.  The places in the assembly and in the
    map could be compared.
11. **Every branch of a dispatcher counts in full.**
    `p8asm.directive` is one `when` with some twenty calls, of which one
    runs per line; each of them is listed with all of `directive`'s
    runs.  The same in `main.start`'s menu commands.  Calls in the arms
    of one `when` or if-else chain could share the count.
12. **A row with a waiting overlay has all of the caller's runs.**
    `p8asm.expr (main, overlay 9 waits) -> p8asm_expr.eval (overlay 8)`
    is at "max", but nearly all calls of `expr` come from overlay 8,
    where nothing is copied.  Only the runs that come by way of the
    waiting overlay should count.
13. **A layout with nothing to spare.**  The X16's suggestion fills
    overlay 5 to 8192 of 8192 (and it did build so).  `--margin` could
    hold for overlays too.
14. **`--hot` and a call back into the overlay that waits.**
    `uilib.edit_select_key (main) -> uilib.edit_place (overlay 4)` is at
    the top of the calls from main memory at 4096, though overlay 4 is
    the caller's and nothing is copied.  "(overlay 4 is there)" would
    say so.
15. **What the map does not know to keep.**  The X16's free moves have
    `diskio.f_write`, `diskio.delete`, `socket_calypso_hw.net_poll_safe`
    and `kdev.hook` in overlays.  The map only keeps what chooses a bank
    with `cx16.getrambank`; whether these are safe at $a000 (a buffer
    in a bank, an interrupt in between) was built here, not run.
16. **On the C64 it offers `uilib.edit_key` for overlay 15 with "calls
    across +0".**  `edit_run` in main memory calls it at every key, with
    no overlay waiting, so no call crosses; but it brings overlay 15 in
    where overlay 14 (the drawing) was, at each key.  A call from main
    memory that changes which overlay is in the window is a cost too.

### The X16's top rows, measured

The X16 report's top rows were `xmem.fetch` and `xmem.stash` (51 bytes
each, in overlay 5), called from overlays 3 and 6: 2149k estimated runs
for `uilib.list_far`, 213k for the saved screens under windows.  Both
were put in main memory and timed on a Calypso with the agent
(`test/agent/bench.nkctl`: 160 menus opened, the log's view 20 times,
the file picker 10 times; three runs each way, in seconds):

|               | menus | log   | picker | all   |
|---------------|-------|-------|--------|-------|
| in overlay 5  | 13.85 | 22.64 | 12.09  | 48.58 |
| in main memory| 13.76 | 22.18 | 12.25  | 48.20 |

(means; one picker run of 15.41 s with the change is left out as the
network's.)  The runs of one kind differ by 0.6 s among themselves, so
there is no difference to see.  In bytes: main memory 95 larger (102 of
code, two ways in of 26 gone, five ways out of 9 more), overlay 5 102
smaller; the build for the serial card lost a page of 256 for it.  The
change was not kept.

17. **On a machine with banks the run counts are not a cost.**  The
    list is headed "two changes of bank each", and that is all they
    are: some tens of cycles.  The same 2149k on the C64 would be the
    program's worst fault.  The report could weigh a row by what the
    machine pays (a copy of an overlay, a file read, a change of bank),
    or leave the list out of the "look here first" places where it is
    cheap.

## The third round (2026-12-22): a program that does not fit

SpeedStudio for the X16 with p8asm (debfb08, its names in extended
memory) in overlays of its own was 4162 bytes too long.  `--free 1024
--overlays 13` gave a layout with 1119 bytes free by estimate; built, it
has 958.  Two things had to be mended by hand first:

18. **The lines name things that are not subroutines.**  For blocks with
    `%option overlay_data` the lines had 108 names like
    `prog8_interned_strings.string_229` and ten arrays
    (`p8asm_expr.ops`, `p8asm_io.names`), which p8c refuses ("this is
    not the name of a block or of a subroutine").
19. **An overlay that is too big as it comes stays so.**  Overlay 11
    was 661 bytes over in the build the tool read and in its
    suggestion ("TOO BIG by 661"), with overlays 12 and 13 empty.

That layout could not be used, though: 4.2 KB of the 5.5 KB it moved
out of main memory were the text's store, which works on pages at
$a000 and has to stay (note 15: the map does not know this, and
`--keep uilib_store` would have said it).  The build that runs has the
store in overlays by another change (docs/SPEEDSTUDIO.md, "On the
Commander X16").
