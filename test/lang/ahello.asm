; make test-lang-c64: an assembler program through nkd (64tass, tmpx)
; and back.  A BASIC line with SYS 2061, then the text through CHROUT.
        * = $0801
        .word next, 10
        .byte $9e
        .text "2061"
        .byte 0
next    .word 0

start   ldx #0
loop    lda message,x
        beq done
        jsr $ffd2
        inx
        bne loop
done    rts

; the text as bytes: 64tass and tmpx translate a string each in its way
; ("HELLO FROM THE ASSEMBLER")
message .byte 72, 69, 76, 76, 79, 32, 70, 82, 79, 77, 32, 84
        .byte 72, 69, 32, 65, 83, 83, 69, 77, 66, 76, 69, 82
        .byte 13, 0
