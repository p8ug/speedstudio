; make test-restart-c64: a program that goes back to the program that
; started it, by the restart record (p8ug/prog8restart, docs/RESTART.md).
; Here by hand and without the record's check byte, as a project's files
; have names of 16 characters and the library's are longer: a program of
; one's own imports restart and calls restart.go().
%import textio
main {
    sub start() {
        txt.print("back in a moment\n")
        @($02a7) = $42          ; (for the test: this program ran)
        sys.wait(120)
        if @($0349) == $53 and @($034a) == $54 and @($034b) == $52 and @($034c) == $54 {
            @($0349) = 0        ; a load that fails ends in basic
            void call($0350)    ; the record's loader: does not come back
        }
        txt.print("no restart record\n")
    }
}
