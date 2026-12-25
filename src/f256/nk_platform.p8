;
; nk on the Foenix F256K2 (its wired Ethernet, the socket library's W6100
; driver): the screen is ISO as it is, the files are those of the SD
; card's current directory.  There are no arguments: nk reads nk.conf.
;
nk_platform {
    %option ignore_unused

    ; the server's target for programs of this machine
    sub target() -> uword {
        return "f256p8c"
    }

    ; the settings file named behind the program, 0: none
    sub conf_arg() -> uword {
        return 0
    }

    sub setup(bool iso) {
    }

    ; when nk is done: the kernel starts the machine again when a program
    ; ends, and the screen is cleared, so what nk said is read first
    sub done() {
        txt.print("\npress a key")
        void txt.waitkey()
    }
}
