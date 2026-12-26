; p8asm in the F256's test build: the names and the macros' lines are in
; extended memory (nk_asm_platform gives the region), as main memory
; has no room for them.
p8asm_features {
    %option ignore_unused

    const bool XMEM_NAMES = true

    ; the 45GS02's instructions: the MEGA65's build only
    const bool CPU_45GS02 = false

    ; the 65816's instructions, after .cpu "65816" in a source: the
    ; machine can have that processor
    const bool CPU_65816 = true
}
