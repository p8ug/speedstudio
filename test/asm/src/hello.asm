; A program for the Picocomputer 6502, assembled by SpeedStudio's own
; assembler: a line on the console, and back to the monitor.
        * = $0200

ready   = $ffe0                 ; bit 7: the console takes a byte
tx      = $ffe1
ria_a   = $fff4
ria_op  = $ffef
exit    = $ff

start   ldx #0
-       lda message,x
        beq done
        jsr chrout
        inx
        bne -
done    stz ria_a               ; the exit code
        lda #exit
        sta ria_op
        stp

chrout  bit ready
        bpl chrout
        sta tx
        rts

message .text "assembled on the machine", 13, 10, 0
