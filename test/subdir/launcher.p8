; For tools/subdirtest.sh (make test-subdir-x16): changes to the directory
; nksub of the X16's SD card and starts SpeedStudio from there, as
; DOS"CD:NKSUB" and LOAD"SPEEDSTUDIO" would.  The launch code is a copy of
; speedstudio_platform.launch() of src/cx16/speedstudio_platform.p8, which says how it works.
%import diskio
%import textio
main {
    const uword LAUNCH = $0400
    const uword LAUNCH_LENGTH = LAUNCH + $b0
    const uword LAUNCH_DEVICE = LAUNCH + $b1
    const uword LAUNCH_NAME = LAUNCH + $b2      ; 17 bytes
    sub launch(str name, ubyte device) {
        @(LAUNCH_LENGTH) = strings.copy(name, LAUNCH_NAME)
        @(LAUNCH_DEVICE) = device
        %asm {{
            ldx  #0
-           lda  _code,x
            sta  p8b_main.p8c_LAUNCH,x
            inx
            cpx  #_end-_start
            bne  -
            jmp  p8b_main.p8c_LAUNCH
_code       .logical p8b_main.p8c_LAUNCH
_start      sei
            jsr  $ff8a          ; RESTOR: the KERNAL's vectors
            jsr  $ff81          ; CINT: the screen
            lda  #$8f
            jsr  $ffd2          ; and PETSCII, not ISO
            cli
            lda  p8b_main.p8c_LAUNCH_LENGTH
            ldx  #<p8b_main.p8c_LAUNCH_NAME
            ldy  #>p8b_main.p8c_LAUNCH_NAME
            jsr  $ffbd          ; SETNAM
            lda  #1
            ldx  p8b_main.p8c_LAUNCH_DEVICE
            ldy  #1             ; to the file's own address
            jsr  $ffba          ; SETLFS
            lda  #0
            jsr  $ffd5          ; LOAD
            bcs  _fail

            ; the BASIC line of the program: SYS and its number
            lda  $0805
            cmp  #$9e
            bne  _fail
            lda  #0
            sta  _addr
            sta  _addr+1
            tax
_space      inx
            lda  $0805,x
            cmp  #$20
            beq  _space
_digit      sec
            sbc  #$30
            cmp  #10
            bcs  _go
            pha
            ; ten times what there is, and the digit
            asl  _addr
            rol  _addr+1
            lda  _addr
            sta  _twice
            lda  _addr+1
            sta  _twice+1
            asl  _addr
            rol  _addr+1
            asl  _addr
            rol  _addr+1
            clc
            lda  _addr
            adc  _twice
            sta  _addr
            lda  _addr+1
            adc  _twice+1
            sta  _addr+1
            pla
            clc
            adc  _addr
            sta  _addr
            bcc  +
            inc  _addr+1
+           inx
            lda  $0805,x
            jmp  _digit
_go         lda  _addr
            ora  _addr+1
            beq  _fail
            lda  #4             ; BASIC's ROM bank, as with SYS
            sta  $01
            jsr  _run
_fail
            stz  $01            ; the KERNAL's bank, for its reset
            jmp  ($fffc)
_run        jmp  (_addr)
_addr       .word 0
_twice      .word 0
_end        .cerror _end > p8b_main.p8c_LAUNCH_LENGTH, "the launch code is too long"
            .here
        }}
    }

    sub start() {
        diskio.chdir("nksub")
        launch("speedstudio", 8)
    }
}
