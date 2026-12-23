; The built-in assembler: not in this build.  A test build has its own
; module of this name (test/asm/nk_asm.p8, with the p8asm library), and
; Build then assembles a source whose target is "local" (nk.conf:
; target=local, or .asm=local) on the machine itself, without the
; server.  Here such a target goes to the server like any other.
nk_asm {
    %option ignore_unused

    const bool AVAILABLE = false
    bool local                      ; the last build was the assembler's
    const ubyte XRAM_PAGES = 0      ; pages of the text's that such a build takes

    sub setup() {
    }

    sub wants() -> bool {
        return false
    }

    sub session() -> bool {
        return false
    }
}
