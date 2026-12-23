; A program for the Commander X16, assembled by SpeedStudio's own
; assembler: a BASIC line that starts it, a line on the screen, and the
; same line saved as the file "asmran" (which the test fetches: the
; machine has no screenshot).
        * = $0801

chrout  = $ffd2
setlfs  = $ffba
setnam  = $ffbd
save    = $ffd8

        .word next, 10          ; 10 SYS 2061
        .byte $9e
        .text "2061", 0
next    .word 0

start   ldx #0
-       lda message,x
        beq done
        jsr chrout
        inx
        bne -
done    lda #name_end - name
        ldx #<name
        ldy #>name
        jsr setnam
        lda #1
        ldx #8
        ldy #0
        jsr setlfs
        lda #<message
        sta $22
        lda #>message
        sta $23
        lda #$22
        ldx #<message_end
        ldy #>message_end
        jsr save
        rts

name    .text "@:asmran"
name_end
message .text "assembled on the machine", 13
message_end
        .byte 0
