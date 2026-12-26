; p8asm in the C64's test build: the names and the macros' lines are in
; extended memory (nk_asm_platform gives the region), as main memory
; has no room for them.
p8asm_features {
    %option ignore_unused

    const bool XMEM_NAMES = true

    ; the 45GS02's instructions: the MEGA65's build only
    const bool CPU_45GS02 = false

    ; the 65816's instructions: the X16's and the F256's builds only
    const bool CPU_65816 = false
}
