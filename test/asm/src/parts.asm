; More of what the assembler takes: an included file, a macro, a
; condition, a block, data.  (Compared with 64tass's program.)
        * = $0200
        .include "defs.inc"

print   .macro
        lda #\1
        jsr chrout
        .endm

start   #print 'o'
        #print 'k'
        .if wide
        #print '!'
        .else
        #print '.'
        .endif
        jsr tables.sum
        stz ria_a
        lda #exit
        sta ria_op
        stp

chrout  bit ready
        bpl chrout
        sta tx
        rts

tables  .block
sum     ldx #size - 1
        lda #0
        clc
-       adc values,x
        dex
        bpl -
        rts
values  .byte 1, 2, 3, 4, $10, %101
size    = * - values
words   .word start, chrout, sum
        .fill 5, $ea
        .null "text"
        .bend
