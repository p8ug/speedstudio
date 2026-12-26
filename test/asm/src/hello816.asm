; hello816.asm: a 65816 sample for SpeedStudio's built-in assembler on the
; F256.  F5 assembles it to hello816.pgz.
;
; Run it only on a machine whose processor is a 65816: on a 65C02 these
; are other instructions.  It adds two 16 bit numbers in native mode
; ($1234 + $1111) and writes the sum, 2345, on the text screen (I/O page
; 2, row 20); then it stays.

        * = $2000
        .cpu "65816"

start   sei                 ; the kernel's interrupts are the emulation mode's
        clc
        xce                 ; native mode
        rep #$30            ; the accumulator and x, y: 16 bits
        .al
        .xl
        lda #$1234
        clc
        adc #$1111
        sta sum
        sep #$30            ; 8 bits again
        .as
        .xs
        sec
        xce                 ; emulation mode
        cli

        lda #2              ; the text screen's characters at $c000
        sta $01
        ldx #0
loop    lda text,x
        beq number
        sta $c640,x         ; row 20, column 0
        inx
        bne loop
number  lda sum+1
        jsr hex
        lda sum
        jsr hex
        stz $01
forever jmp forever

; the byte in a as two hexadecimal digits, at column x
hex     pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr digit
        pla
        and #$0f
digit   cmp #10
        bcc +
        adc #6              ; (the carry is set: 7 more, to the letters)
+       adc #'0'
        sta $c640,x
        inx
        rts

sum     .word 0
text    .text "the 65816 says $1234 + $1111 = $"
        .byte 0
