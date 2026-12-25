; The switches of the build without the network (make cx16-asm-only): the
; editor and the assembler of its own, nothing else.
; Switches for optional features of nk.  They are constants: the code of
; a feature that is off is left out of the program.
nk_features {
    %option ignore_unused

    ; for tests on hardware: at its start the program opens the main file
    ; of nk.conf and builds it, with no key pressed
    const bool AUTOSTART = false

    ; for tests: a second connection, to a control program (nkctl.py of
    ; prog8nkd) that types keys into nk and reads its screen: src/nk_agent.p8
    const bool AGENT = false

    ; the network: the builds through a server.  Off (a test build with
    ; the assembler of its own, test/asmonly): every build is the
    ; assembler's, and the socket library's code is left out
    const bool NETWORK = false
}
