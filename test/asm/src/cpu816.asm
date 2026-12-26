; make test-cx16-asm: the 65816's instructions, after .cpu (the X16's and
; the F256's builds have them; the program is only compared, not run)
        * = $0801
        .cpu "65816"
start   clc
        xce
        rep #$30
        .al
        .xl
        lda #$1234
        ldx #$5678
        sta $123456
        lda [$20],y
        lda 3,s
        pea start
        phb
        plb
        txy
        sep #$30
        .as
        .xs
        lda #$12
        jsl $123456
        rtl
