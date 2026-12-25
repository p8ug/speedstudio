;
; nk on the Commodores, the Commander X16 and the MEGA65: what the
; machine has of its own (src/<target>/nk_platform.p8 imports this; the
; Picocomputer 6502 has its own in src/rp6502).
;
%import textio
%import diskio
%import args

nk_platform {
    %option ignore_unused

    ; the server's target for programs of this machine
    sub target() -> uword {
        return if sys.target == 16 "cx16p8c" else "c64p8c"
    }

    ; where the KERNAL keeps the device the program was loaded from
    const uword LOAD_DEVICE = if sys.target == 16 $0292 else $ba

    ; the settings file named after RUN (RUN:REM other.conf), 0: none.
    ; First in the program: the arguments are in BASIC's input buffer.
    sub conf_arg() -> uword {
        if args.parse() and args.argc != 0 and @(args.argv[0]) != 0
            return args.argv[0]
        return 0
    }

    ; the screen's character set, and the drive nk was loaded from
    sub setup(bool iso) {
        if iso
            txt.chrout($0f)     ; (the X16's code for the ISO character set)
        else
            txt.lowercase()
        if @(LOAD_DEVICE) >= 8
            diskio.drivenumber = @(LOAD_DEVICE)
    }

    ; when nk is done: nothing here
    sub done() {
    }
}
