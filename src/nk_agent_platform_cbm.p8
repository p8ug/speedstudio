;
; The control agent's way to the keys on the Commodores, the X16 and the
; MEGA65 (src/<target>/nk_agent_platform.p8 imports this): uilib asks the
; KERNAL for a key (GETIN), so the agent takes that vector.  In main
; memory: jiffy() runs for every look at the keys.
;
agent_platform {
    %option ignore_unused

    ; puts hook in GETIN's place; the routine that was there
    sub install(uword hook) -> uword {
        uword old = cbm.IGETIN
        cbm.IGETIN = hook
        return old
    }

    sub remove(uword old) {
        cbm.IGETIN = old
    }

    ; a clock of 60 a second, its low byte.  (The MEGA65's RDTIM is the
    ; time of day, a second at a time: its frame counter there.  Not
    ; socket.jiffies(), which is in the socket's overlay.)
    sub jiffy() -> ubyte {
        return if sys.target == 65 @($d7fa) else lsb(cbm.RDTIM16())
    }
}
