; Times uilib's text store on the Picocomputer 6502, in frames (1/60 s),
; on the console: the gap buffer in main memory (-srcdirs with
; test/rp6502/bench/gap first) or the page store with its pages in XRAM
; (.../paged).  tools/rpbench.sh builds and runs both.
%import textio
%import uilib
%import uilib_edit
%import xmem
%zeropage basicsafe

main {
    const uword LINE = 40
    str line = "    txt.print(\"0123456789 abcdefghij\")  ;\n"
    uword frames
    ubyte last

    sub clock_start() {
        frames = 0
        last = rp6502.ria_vsync
    }

    ; (call it at least every 4 seconds)
    sub clock() {
        ubyte now = rp6502.ria_vsync
        frames += now - last
        last = now
    }

    sub report(str what) {
        clock()
        txt.print(what)
        txt.print(": ")
        txt.print_uw(frames)
        txt.nl()
        clock_start()
    }

    sub fill(uword kb) -> bool {
        uilib_store.clear()
        uword lines = kb * 1024 / LINE
        ubyte n = lsb(strings.length(line))
        repeat lines {
            if not uilib_store.insert_bytes(line, n, uilib_store.length())
                return false
            clock()
        }
        return true
    }

    sub typing(uword at) {
        repeat 200 {
            void uilib_store.insert_char('x', at)
            at++
            ; what the editor asks for a key: the line's start and end
            uword start = uilib_store.line_start(at)
            void uilib_store.next_line(start)
            clock()
        }
    }

    sub run(uword kb) {
        txt.print("-- ")
        txt.print_uw(kb)
        txt.print(" KB\n")
        clock_start()
        if not fill(kb) {
            txt.print("no room\n")
            return
        }
        report("fill")
        uword length = uilib_store.length()
        typing(length)
        report("type 200 at the end")
        typing(length / 2)
        report("type 200 in the middle")
        typing(0)
        report("type 200 at the start")
        ; a key at each end in turn: the worst for both stores
        repeat 20 {
            void uilib_store.insert_char('y', 0)
            clock()
            void uilib_store.insert_char('y', uilib_store.length())
            clock()
        }
        report("40 keys, start and end in turn")
        ; every line from the start (Go to line, Find, the line count)
        uword at = 0
        uword count = 0
        while at < uilib_store.length() {
            uword next = uilib_store.next_line(at)
            if next <= at
                break
            at = next
            count++
            if lsb(count) == 0
                clock()
        }
        report("walk the lines")
        ; a screen's worth of rows read (30 rows of 80), 20 times, down the text
        ubyte[80] row
        uword top = 0
        repeat 20 {
            at = top
            repeat 30 {
                void uilib_store.copy_out(at, 80, &row)
                at = uilib_store.next_line(at)
            }
            top += length / 20
            clock()
        }
        report("draw 20 screens down the text")
    }

    sub start() {
        txt.print(if uilib_store.PAGED "page store (XRAM)\n" else "gap buffer (main memory)\n")
        uilib_store.yank_size = if uilib_store.PAGED $ffff else 0
        uilib_store.undo_size = 0
        uilib_store.init(sys.progend(), $fe00)
        if not uilib_store.usable {
            txt.print("no store\n")
            return
        }
        uilib_store.eol = $0a
        run(4)
        run(12)
        if uilib_store.PAGED
            run(36)
        ; (the page store's region is a kept one: it would stay in XRAM)
        if uilib_store.PAGED
            xmem.release("uilib_text")
        txt.print("done\n")
    }
}
