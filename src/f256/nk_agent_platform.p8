;
; The control agent's way to the keys on the F256: uilib asks a routine
; of the program for a key before it looks at the keyboard
; (uilib.key_routine; uilib_features.USE_KEY_ROUTINE is on in the build
; with the agent).  The agent's hook was written for the KERNAL's GETIN:
; it returns its key in A, and jumps to the routine that was there
; before when it has none, which is none() here.  In main memory.
;
agent_platform {
    %option ignore_unused

    ; puts hook where uilib asks; what the hook goes on to without a key
    sub install(uword hook) -> uword {
        uilib.key_routine = hook
        return &none
    }

    sub remove(uword old) {
        uilib.key_routine = 0
    }

    ; no key
    asmsub none() -> ubyte @A {
        %asm {{
            lda  #0
            rts
        }}
    }

    ; the count of frames, its low byte
    sub jiffy() -> ubyte {
        f256.clock_update()
        return lsb(f256.jiffies)
    }
}
