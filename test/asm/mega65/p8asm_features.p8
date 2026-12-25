; p8asm in the MEGA65's test build: the names and the macros' lines are in
; extended memory (nk_asm_platform gives the region), as main memory
; has no room for them.
p8asm_features {
    %option ignore_unused

    const bool XMEM_NAMES = true
}
