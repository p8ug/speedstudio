;
; nk on the Picocomputer 6502: the arguments are the ROM's
; (load nk other.conf), the console is ASCII as it is, and the files are
; those of the current directory.
;
%import rp6502_process

nk_platform {
    %option ignore_unused

    ; the server's target for programs of this machine
    sub target() -> uword {
        return "rp6502p8c"
    }

    ; the settings file named behind the program, 0: none
    sub conf_arg() -> uword {
        if rp6502_process.args() > 1
            return rp6502_process.arg(1)
        return 0
    }

    sub setup(bool iso) {
    }
}
