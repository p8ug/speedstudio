;
; The control agent on the Picocomputer 6502: not there yet.  uilib reads
; the keys from the RIA's console itself here, with no vector between,
; so the agent has no way to hand it a key (the tests type into the
; console: uilib's uictl in the emulator, telnet on a machine).
;
agent_platform {
    %option ignore_unused

    sub install(uword hook) -> uword {
        return 0
    }

    sub remove(uword old) {
    }

    ; the RIA's counter of frames
    sub jiffy() -> ubyte {
        return rp6502.ria_vsync
    }
}
