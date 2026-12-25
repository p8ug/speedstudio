; p8asm's output for SpeedStudio: the program's bytes go to the build's
; stream in extended memory (build.out, "nk_out"), in the order of their
; addresses; nk_asm writes the file from there.  (The stream's own
; routines are in an overlay with the build: this one writes to the
; region itself, from main memory.)
%import xmem
%import xstream
%import p8asm_pgz

p8asm_out {
    %option ignore_unused

    const bool RANDOM = false       ; bytes come in the order of their addresses, without gaps

    ubyte[128] buffer
    ubyte have
    bool ok
    long base
    long length
    uword first                     ; (a .pgz) the first byte's address

    sub begin(uword address) -> bool {
        have = 0
        length = 0
        base = peekl(&build.out + xstream.S_BASE)
        ok = build.out_ready
        if nk_asm_platform.PRG {
            ; a program file: its address before its bytes
            buffer[0] = lsb(address)
            buffer[1] = msb(address)
            have = 2
        }
        if nk_asm_platform.PGZ {
            ; a .pgz (the F256): its first byte and the six in front of
            ; the one segment, whose length end() writes
            first = address
            have = 1 + p8asm_pgz.HEAD
        }
        return ok
    }

    sub put(uword address, ubyte value) {
        buffer[have] = value
        have++
        if have == len(buffer)
            flush()
    }

    sub flush() {
        if ok and have != 0 {
            if length + have > build.OUT_SIZE
                ok = false
            else {
                xmem.stash(buffer, base + length, have)
                length += have
            }
        }
        have = 0
    }

    ; the program is complete; false when it did not fit
    sub end() -> bool {
        flush()
        if nk_asm_platform.PGZ and ok {
            ; the segment's six bytes, now that its length is known, and
            ; the six that end the file: where the program starts
            buffer[0] = p8asm_pgz.SIGNATURE
            p8asm_pgz.segment(&buffer + 1, first, lsw(length) - (1 + p8asm_pgz.HEAD))
            xmem.stash(buffer, base, 1 + p8asm_pgz.HEAD)
            p8asm_pgz.start(buffer, p8asm.start_address)
            have = p8asm_pgz.HEAD
            flush()
        }
        pokel(&build.out + xstream.S_LENGTH, length)
        return ok
    }
}
