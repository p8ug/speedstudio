; The built-in assembler (a test build: make rp6502-asm, make cx16-asm).
; Build assembles a source whose target is "local" (nk.conf:
; target=local, or .asm=local for the sources of that ending) with the
; p8asm library, on the machine itself: the source is the editor's text
; (and files of the disk that it includes), the errors go to the build's
; list, and the program's bytes to the build's stream in extended
; memory, from where they are written as a file.
;
; What differs by machine is in nk_asm_platform (test/asm/<target>): the
; overlays, where the names are kept, and the file that is written.
%import p8asm
%import nk_asm_platform

nk_asm {
    %option ignore_unused

    const bool AVAILABLE = true
    bool local                      ; the last build was the assembler's
    const ubyte XRAM_PAGES = nk_asm_platform.XRAM_PAGES

    ; at the program's start, before xmem.require()
    sub setup() {
        nk_asm_platform.setup()
    }

    ; the source of a build: the main file, or the text
    sub source() -> uword {
        if main.main_file[0] != 0
            return main.main_file
        return main.name
    }

    ; is this build the assembler's?  When the source's target is
    ; "local": target=local in nk.conf (the settings' Target) for every
    ; build, or a line for an ending, as .asm=local, which leaves the
    ; other sources to the server (config.target_of())
    sub wants() -> bool {
        ; (a build without the network: every build is this one)
        if not nk_features.NETWORK {
            local = true
            return true
        }
        local = strings.compare(config.target_of(source()), "local") == 0
        return local
    }

    ; the build, in place of build.session(); true: it ran, and
    ; build.status says how
    sub session() -> bool {
        uword name = source()
        build.say2("assemble ", name)
        bool good = nk_asm_platform.names()
        if not good
            build.say("no memory for the names")
        else {
            p8asm.start_65c02 = true
            ; (the MEGA65's build: its own processor from the start, as
            ; p8c has 64tass assemble for it)
            p8asm.start_45gs02 = p8asm_features.CPU_45GS02
            good = p8asm.assemble(name)
            if good and not p8asm.any_output {
                build.say("the source makes no bytes")
                good = false
            }
        }
        if good {
            void strings.copy("passes: ", main.text)
            void strings.append(main.text, conv.str_ub(p8asm.passes))
            void strings.append(main.text, ", from $")
            void strings.append(main.text, conv.str_uwhex(p8asm.first_address))
            build.say(main.text)
            good = nk_asm_platform.write(name)
        }
        build.status = 1
        if good
            build.status = build.STATUS_OK
        return true
    }
}
