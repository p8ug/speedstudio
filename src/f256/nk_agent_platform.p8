;
; The control agent on the F256: not there yet.  uilib reads the keys
; from the kernel's events itself here, with no vector between, so the
; agent has no way to hand it a key.
;
agent_platform {
    %option ignore_unused

    sub install(uword hook) -> uword {
        return 0
    }

    sub remove(uword old) {
    }

    ; the count of frames
    sub jiffy() -> ubyte {
        f256.clock_update()
        return lsb(f256.jiffies)
    }
}
