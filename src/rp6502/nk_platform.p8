;
; nk on the Picocomputer 6502: the arguments are the ROM's
; (load nk other.conf), the console is ASCII as it is, and the files are
; those of the current directory.
;
%import args

nk_platform {
    %option ignore_unused

    ; the server's target for programs of this machine
    sub target() -> uword {
        return "rp6502p8c"
    }

    ; the settings file named behind the program, 0: none
    sub conf_arg() -> uword {
        if args.parse() and args.argc != 0 and @(args.argv[0]) != 0
            return args.argv[0]
        return 0
    }

    sub setup(bool iso) {
    }

    ; when nk is done: nothing here
    sub done() {
    }
}
