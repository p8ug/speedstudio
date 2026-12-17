;
; xmem for the Picocomputer 6502, in SpeedStudio's own directory until
; the compiler's library has one: the names and routines of the
; library's xmem that SpeedStudio (and xstream) use, on XRAM.  It comes
; before the library's (which has none for this machine: nothing behind
; its routines) because src/rp6502 is first in -srcdirs.
;
; XRAM is 64 KB.  uilib's screen has $0000-$12bf and $ff00-$ff2f
; (uilib.SCREEN_XRAM, CONFIG_XRAM, PALETTE_XRAM); the regions are handed
; out from FIRST up to LAST, one after the other, and never given back.
; A region's address is a long, $10000 and the address in XRAM (as the
; compiler has XRAM for far memory), so 0 is "none".
;
; AVAILABLE is true, OVERLAYS false (the overlays are files in the ROM):
; uilib keeps what it saves of the screen in main memory.
;
%import textio
%import rp6502_xram

xmem {
    %option ignore_unused

    const bool AVAILABLE = true
    const bool OVERLAYS = false
    const bool ALWAYS = true
    const bool MAPPED = false
    const uword FIRST = $1400
    const uword LAST = $ff00

    uword next = FIRST
    bool ready = true
    bool failed
    bool found = false

    sub init() -> bool {
        failed = false
        return true
    }

    sub present() -> bool {
        return true
    }

    sub size_kb() -> uword {
        return (LAST - FIRST) / 1024
    }

    sub free() -> long {
        return LAST - next
    }

    ; a region of this size, or 0 (the name is not kept: nothing here
    ; finds a region again)
    sub reserve(str name, long size) -> long {
        if size > LAST - next {
            failed = true
            return 0
        }
        long at = $10000 + next
        next += lsw(size)
        return at
    }

    sub require() -> bool {
        if not failed
            return true
        txt.print("not enough extended memory (XRAM)")
        txt.nl()
        return false
    }

    ; (nothing is kept from one run to the next here: keep() gives a
    ; new region, and found stays false)
    long region_size = 0
    long region_used = 0
    uword region_id = 0

    sub keep(str name, long size) -> long {
        return reserve(name, size)
    }

    sub find(str name) -> long {
        return 0
    }

    sub set_used(str name, long used, uword id) {
    }

    sub release(str name) {
    }

    ; count bytes of main memory into a region, and back
    sub stash(uword address, long at, uword count) {
        xdev.stash(address, at, count)
    }

    sub fetch(uword address, long at, uword count) {
        xdev.fetch(address, at, count)
    }

    sub fill(long at, long count, ubyte value) {
        rp6502_xram.fill(lsw(at), value, lsw(count))
    }

    ; (XRAM is not in the 6502's addresses)
    sub map(long at) -> uword {
        return 0
    }

    sub map_room(long at) -> uword {
        return 0
    }
}

; (the library's containers, xstream and xrects, call the device)
xdev {
    %option ignore_unused

    const bool ALWAYS = true
    const bool MAPPED = false

    sub stash(uword address, long at, uword count) {
        rp6502_xram.write(lsw(at), address, count)
    }

    sub fetch(uword address, long at, uword count) {
        rp6502_xram.read(address, lsw(at), count)
    }

    ; a rectangle of rows that are stride apart in main memory, row after
    ; row in the region
    sub stash_rect(uword address, ubyte width, ubyte height, uword stride, long at) {
        uword dest = lsw(at)
        repeat height {
            rp6502_xram.write(dest, address, width)
            dest += width
            address += stride
        }
    }

    sub fetch_rect(uword address, ubyte width, ubyte height, uword stride, long at) {
        uword source = lsw(at)
        repeat height {
            rp6502_xram.read(address, source, width)
            source += width
            address += stride
        }
    }

    sub map(long at) -> uword {
        return 0
    }

    sub pages() -> uword {
        return (xmem.LAST - xmem.FIRST) / 256
    }
}
