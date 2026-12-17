; mistakes, for the list of errors
        * = $0200
start   lda #1
        sta nowhere
        lda (start,y)
        bogus 12
        rts
