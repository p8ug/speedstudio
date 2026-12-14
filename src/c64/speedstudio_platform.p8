;
; nk on the C64 (a C64 Ultimate, or an Ultimate 64): overlays in the REU,
; the editor's text in the REU (src/c64/uilib_editstore.p8), and the OSCII
; font, which has the ASCII characters that PETSCII lacks.
;
%import textio
%import uilib
%import p8c_build

; What is where.  An overlay is 4 KB ($c000-$cfdf); what follows each other
; in time is apart, and what calls each other often is together.  The main
; program keeps uilib's drawing, the editor and the text store's moving
; and inserting; it has to end below the font at $b000 with a page or more
; to spare for the text's cache (see `make` and its -meminfo).
; nk's own commands, the saved screens under windows, and the disk
%overlay 1, xdev.say_needs, xpages.make, xrects, diskio, xmem.init, xmem.claim, uilib.write_file_open, uilib_store.loaded
; the network: the Ultimate's command interface; and the font, which is
; put in place once
%overlay 2, socket_uci_hw, font, uilib.init, xmem.require
; dialogs: drawing and running them
%overlay 3, uilib.dialog_run, uilib.control_draw, uilib.dialog_next, uilib.control_focus, uilib.control_field, uilib.control_list, uilib.radio_count, uilib.control_focusable
; dialogs: keys, the message boxes, and drawing a window
%overlay 4, uilib.control_key, uilib.dialog_hotkey, uilib.dialog_undo, uilib.dialog_default, uilib.msg_box, uilib.ask_save_changes, uilib.ask_replace, uilib.button_width, uilib.window, uilib.widget_open, uilib.window_title, uilib.window_outline, uilib.window_shadow, uilib.window_clear
; input fields, lists and the file picker
%overlay 5, uilib.input_key, uilib.input_draw, uilib.input_command, uilib.input_swap_undo, uilib.input_insert, uilib.clipboard_put, uilib.input_delete, uilib.input_start, uilib.input_delete_selection, uilib.input_changing, uilib.input_selection, uilib.input_run, uilib.input_step, uilib.list_run, uilib.list_open, uilib.list_step, uilib.list_close, uilib.list_key, uilib.list_draw, uilib.file_save, uilib.files_read, uilib.file_pick, uilib.save_files
; menus and the status line
%overlay 6, uilib.menu_run, uilib.menu_draw_item, uilib.menubar_run, uilib.shortcut_text, uilib.menubar_title, uilib.menubar_draw, uilib.menu_width, uilib.menu_next, uilib.menubar_find, uilib.menu_item_selectable, uilib.menu_set_shortcuts, uilib.menu_popup, uilib.statusline_draw
; the log and its view
%overlay 7, uilib.textbuf_drop, uilib.textview_run, uilib.textview_open, uilib.textview_step, uilib.textview_close, uilib.text_view_use, uilib.text_view_keep, uilib.textview_draw, uilib.textbuf_add, uilib.textbuf_append, uilib.text_byte, uilib.textbuf_open, uilib.text_write, uilib.text_line_next, uilib.text_line_prev, uilib.textview_down, uilib.textview_end, uilib.textview_up, uilib.textbuf_line, uilib.text_has_lines, uilib.text_cache_drop, uilib.textbuf_clear, uilib.text_use
; building: the protocol
%overlay 9, build
; the network's portable part (its hardware part is overlay 2), and the
; stream of extended memory that the built files are kept in
%overlay 10, socket, xstream
; the text store: undo, and reading and writing a file; and the
; highlighter's sync(), which reads the text with copy_out()
%overlay 8, uilib_store.undo, uilib_store.read_room, uilib_store.read_done, uilib_store.init, uilib_store.copy_out, uilib_pagemem, uilib_highlight.sync, uilib_store.clear, uilib.edit_undo
; Find, Go to line, the build's errors and the cursor's position, with
; the editor's and the store's subroutines that only they use
%overlay 11, search, uilib.edit_find, uilib.edit_find_forward, uilib.edit_find_backward, uilib.edit_match, uilib.edit_fold, uilib.edit_goto, uilib.edit_place, uilib.edit_line, uilib.edit_col, uilib.edit_count_lines, uilib_store.line_offset, uilib_store.line_number, uilib_store.prev_line
; the file commands with the drive's dialog, the settings, the project's
; files and Run's way out (which call
; each other: a call from one overlay into another costs 47 bytes of
; main memory for each subroutine that is called so)
%overlay 12, help, files, config, project, speedstudio_platform.turbo, speedstudio_platform.disk_unhook, uilib.drive_choose, main.launch, speedstudio_platform.launch
; reading and writing a text's file, with its line ends and character set
%overlay 13, uilib.edit_load, uilib.edit_save, uilib.edit_write_pieces, uilib.edit_find_line_end, uilib.edit_drop_first, uilib_charset, wire
; the control agent of the builds for tests (src/nk_agent.p8): its
; connection and commands; agent_keys, which the editor asks for every
; key, stays in main memory
%overlay 13, agent
; the highlighter (src/uilib_highlight.p8) and the editor's part of it:
; called for every row that is drawn, from the main program, which
; copies nothing as long as no other overlay comes between.  With it the
; editor's drawing of the window (the rows themselves are drawn in the
; main program), the colours' setting, and the saved screens
%overlay 14, uilib_highlight.row, uilib_highlight.wanted, uilib_highlight.is_letter, uilib_highlight.is_word, uilib_highlight.is_hex, highlight_words, speedstudio_platform.theme_set, uilib_highlight.use, uilib.edit_hl_skip, uilib.edit_hl_top_state, uilib.edit_hl_follow, uilib.edit_show, uilib.edit_draw, uilib.save_rect, uilib.save_rect_xmem, uilib.restore_rect, uilib.key_command, uilib.command_letter, uilib.statusline_command
speedstudio_platform {
    %option ignore_unused

    ; the server's target for programs of this machine
    const uword TARGET = "c64p8c"
    ; the character set, for the server: PETSCII with the OSCII font
    const ubyte CHARSET = 2

    ; C64 OS's check boxes (off, on), radio buttons (off, on) and check mark
    uilib.Marks marks = [$6a, $6b, $6c, $6d, $71]
    ; the box lines in the font's custom characters: see font.BOX
    uilib.Theme theme = [$77, $78, $79, $7a, $7b, $7b, $7c, $7c, $7f, $7f, $7d, $7e, $7f]

    ; first thing in start(): the drive for nk.conf and the files is the
    ; one nk was loaded from (a program put into memory another way has
    ; no such device: drive 8 then), and a word for the screen, since
    ; the first call into an overlay reads them all from the disk when
    ; the REU does not have them yet, which takes half a minute
    sub load_setup() {
        if @($ba) >= 8
            diskio.drivenumber = @($ba)
        txt.print("loading...")
    }

    ; before uilib.edit_init(): the name of the text's region in the REU
    sub text_setup() {
        uilib_pagemem.region_name = "nk_text"
    }

    ; where the memory for the text ends: below the font, when that is in
    ; main memory
    sub text_top() -> uword {
        return min(uilib.ram_top(), font.CHARS)
    }

    ; the sets of colours (the menu Options, Colors; nk.conf: theme):
    ; dark, light, and blue.  The highlighter has its colours for each
    ; (src/uilib_highlight.p8).
    const ubyte THEMES = 3
    ;                                dark  light  blue
    ubyte[THEMES] theme_back =      [0,    15,    6]    ; black, light grey, blue
    ubyte[THEMES] theme_text =      [15,   0,     15]   ; light grey, black, light grey
    ubyte[THEMES] theme_hot =       [14,   2,     10]   ; light blue, red, light red
    ubyte[THEMES] theme_off =       [11,   12,    11]   ; dark grey, grey, dark grey

    ; the screen cleared in a set's colours, and uilib and the
    ; highlighter told of them
    sub theme_set(ubyte number) {
        c64.BGCOL0 = theme_back[number]
        c64.EXTCOL = theme_back[number]
        uilib.text_color = theme_text[number]
        main.style.color = theme_text[number]
        main.style.hot_color = theme_hot[number]
        main.style.disabled_color = theme_off[number]
        uilib_highlight.use(number)
        ubyte row
        for row in 0 to uilib.screen_height - 1
            uilib.fill(0, row, uilib.screen_width, uilib.SPACE, theme_text[number], false)
    }

    ; Turbo (a C64 Ultimate or an Ultimate 64): where the machine lets the
    ; program choose the speed, its register at $d031 has it, 0 (1 MHz) to
    ; 15 (the fastest); it reads $ff where there is none, and when the
    ; machine's Turbo Control is Off or Manual.
    const bool TURBO = true
    const uword SPEED = $d031
    const ubyte FASTEST = 15
    ubyte speed_before = $ff        ; as nk found it

    ; the setting: on, the fastest; off, as nk found it
    sub turbo(bool on) {
        if @(SPEED) > FASTEST
            return
        if speed_before == $ff
            speed_before = @(SPEED)
        @(SPEED) = if on FASTEST else speed_before
    }

    ; The disk at 1 MHz: with turbo the first byte of a file that was
    ; written came out wrong on the emulated drive, one save in three
    ; (docs/NK.md).  So the KERNAL's OPEN, CLOSE, LOAD and SAVE go through
    ; here: the speed is taken away before each, and given back after a
    ; CLOSE, LOAD or SAVE that leaves no file open.  Whoever does the
    ; disk's work (uilib, diskio, nk) needs to know nothing of it.  Only
    ; where the register is there; in main memory, as the KERNAL calls it.
    ; (install: true to take the vectors, false to give them back, with
    ; the speed as it was)
    asmsub disk_hooks(bool install @Pc) clobbers(A, X) {
        %asm {{
            bcc  _remove
            php
            sei
            ldx  #1
-           lda  cbm.IOPEN,x
            sta  _go_open+1,x
            lda  cbm.ICLOSE,x
            sta  _go_close+1,x
            lda  cbm.ILOAD,x
            sta  _go_load+1,x
            lda  cbm.ISAVE,x
            sta  _go_save+1,x
            lda  _new_open,x
            sta  cbm.IOPEN,x
            lda  _new_close,x
            sta  cbm.ICLOSE,x
            lda  _new_load,x
            sta  cbm.ILOAD,x
            lda  _new_save,x
            sta  cbm.ISAVE,x
            dex
            bpl  -
            plp
            rts
_remove     lda  _go_open+2
            cmp  #$ff
            beq  +              ; never taken
            php
            sei
            ldx  #1
-           lda  _go_open+1,x
            sta  cbm.IOPEN,x
            lda  _go_close+1,x
            sta  cbm.ICLOSE,x
            lda  _go_load+1,x
            sta  cbm.ILOAD,x
            lda  _go_save+1,x
            sta  cbm.ISAVE,x
            dex
            bpl  -
            plp
+           rts
_new_open   .word  _open
_new_close  .word  _close
_new_load   .word  _load
_new_save   .word  _save
_speed      .byte  0            ; the speed taken away, 0 for none
_open       jsr  _slow
_go_open    jmp  $ffff
_close      jsr  _slow
            jsr  _go_close
            jmp  _fast
_go_close   jmp  $ffff
_load       jsr  _slow
            jsr  _go_load
            jmp  _fast
_go_load    jmp  $ffff
_save       jsr  _slow
            jsr  _go_save
            jmp  _fast
_go_save    jmp  $ffff
            ; to 1 MHz, if the program runs faster (A, X, Y stay)
_slow       pha
            lda  p8c_SPEED
            beq  +
            cmp  #p8c_FASTEST+1
            bcs  +
            sta  _speed
            lda  #0
            sta  p8c_SPEED
+           pla
            rts
            ; and back, when no file is open (the KERNAL's count of them);
            ; A, X, Y and the flags stay
_fast       php
            pha
            lda  $98
            bne  +
            lda  _speed
            beq  +
            sta  p8c_SPEED
            lda  #0
            sta  _speed
+           pla
            plp
            rts
            ; !notreached!
        }}
    }

    ; the KERNAL's vectors as they were, and the speed as nk found it
    sub disk_unhook() {
        disk_hooks(false)
        if speed_before != $ff
            @(SPEED) = speed_before
    }

    ; the font, the screen moved for it, and uilib's theme and marks of it
    sub screen_start() {
        disk_hooks(true)
        font.start()
        uilib.SCREEN_RAM = font.SCREEN
        uilib.marks = &&marks
        main.style.theme = &&theme
    }

    sub screen_stop() {
        disk_unhook()
        font.stop()
    }

    ; Run: leaves nk and starts a program of the disk, as LOAD and RUN
    ; would.  A piece of code at LAUNCH, where the program does not come
    ; to lie, puts the machine's screen and vectors back, loads the file
    ; to its own address and jumps to the number of the SYS in its BASIC
    ; line.  The machine is reset when there is no such line, when the
    ; file cannot be loaded, and when the program returns.
    const uword LAUNCH = $0334
    const uword LAUNCH_LENGTH = LAUNCH + $b0
    const uword LAUNCH_DEVICE = LAUNCH + $b1
    const uword LAUNCH_NAME = LAUNCH + $b2      ; 17 bytes
    sub launch(str name, ubyte device) {
        @(LAUNCH_LENGTH) = strings.copy(name, LAUNCH_NAME)
        @(LAUNCH_DEVICE) = device
        %asm {{
            ldx  #0
-           lda  _code,x
            sta  p8b_speedstudio_platform.p8c_LAUNCH,x
            inx
            cpx  #_end-_start
            bne  -
            jmp  p8b_speedstudio_platform.p8c_LAUNCH
_code       .logical p8b_speedstudio_platform.p8c_LAUNCH
_start      sei
            jsr  $ff8a          ; RESTOR: the KERNAL's vectors
            jsr  $ff84          ; IOINIT: the CIAs, as the KERNAL reads the keyboard
            jsr  $ff81          ; CINT: the screen
            cli
            lda  p8b_speedstudio_platform.p8c_LAUNCH_LENGTH
            ldx  #<p8b_speedstudio_platform.p8c_LAUNCH_NAME
            ldy  #>p8b_speedstudio_platform.p8c_LAUNCH_NAME
            jsr  $ffbd          ; SETNAM
            lda  #1
            ldx  p8b_speedstudio_platform.p8c_LAUNCH_DEVICE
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
            jsr  _run
_fail
            jmp  ($fffc)
_run        jmp  (_addr)
_addr       .word 0
_twice      .word 0
_end        .cerror _end > p8b_speedstudio_platform.p8c_LAUNCH_LENGTH, "the launch code is too long"
            .here
        }}
    }

    ; a row of the screen, as screen codes (for the control agent)
    sub screen_row(ubyte row, uword dest) {
        sys.memcopy(uilib.SCREEN_RAM + (row as uword) * 40, dest, 40)
    }

    ; the modifier keys (uilib's MOD_ bits) of the keys that the control
    ; agent hands out next: uilib reads those of a key from the KERNAL in
    ; SHFLAG, which nothing else writes while its keyboard scanner runs
    sub key_modifiers(ubyte mods) {
        cbm.SHFLAG = mods
    }

    ; at the program's start, for socket.init() later: nothing
    sub net_setup() {
    }
}

; The OSCII font and the screen moved for it, from uilib's demo/oscii.p8
; (there from p8vi's src/c64/font.p8).  Without overlays both are in the
; VIC-II's bank 3: the font in the RAM under the KERNAL at $f800 and the
; screen at $c800.  With overlays $c000-$cfdf is their window, and the
; rest of bank 3 has no room for a screen, so both go to bank 2: the font
; at $b000 and the screen at $b800.  The program and the text's pages end
; below CHARS then (speedstudio_platform.text_top()).
font {
    const bool BANK2 = p8c_build.OVERLAYS
    const uword SCREEN = if BANK2 $b800 else $c800
    const uword CHARS = if BANK2 $b000 else $f800
    ; the VIC-II's memory pointers (screen and characters, in the bank):
    ; $3800 and $3000 in bank 2, $0800 and $3800 in bank 3
    const ubyte VMCSB_FONT = if BANK2 $ec else $2e
    ; CIA 2 port A bits 0 and 1, inverted: %01 is bank 2, %00 bank 3
    const ubyte BANK_BITS = if BANK2 %01 else %00
    ; how far the screen rows move
    const ubyte MOVE = msb(SCREEN) - $04
    ; the first custom character, and its reversed one
    const ubyte CUSTOM = $77

    ; the box lines, in the custom characters $77-$7f:
    ; corners (upper left, upper right, lower left, lower right), the
    ; horizontal line, the vertical line, the tees facing right and left,
    ; and a cross
    ubyte[9 * 8] BOX = [
        $00, $00, $00, $1f, $1f, $18, $18, $18,
        $00, $00, $00, $f8, $f8, $18, $18, $18,
        $18, $18, $18, $1f, $1f, $00, $00, $00,
        $18, $18, $18, $f8, $f8, $00, $00, $00,
        $00, $00, $00, $ff, $ff, $00, $00, $00,
        $18, $18, $18, $18, $18, $18, $18, $18,
        $18, $18, $18, $1f, $1f, $18, $18, $18,
        $18, $18, $18, $f8, $f8, $18, $18, $18,
        $18, $18, $18, $ff, $ff, $18, $18, $18
    ]

    ubyte old_vmcsb

    ; puts the font in place and shows it on the moved screen
    sub start() {
        ; (in bank 3 writes go to the RAM under the KERNAL ROM; reads would
        ; get the ROM, so the reversed half is made from the program's copy)
        sys.memcopy(&data, CHARS, 1024)
        uword src = &data
        uword dst = CHARS + 1024
        repeat 1024 {
            @(dst) = ~@(src)
            src++
            dst++
        }
        ; the three upper characters that are not the reverse of their lower
        ; ones: the clock ($e6), the memory chip ($ee) and shift ($ef)
        sys.memcopy(&data_e6, CHARS + $e6 * 8, 8)
        sys.memcopy(&data_ee, CHARS + $ee * 8, 16)
        uword custom = CHARS + (CUSTOM as uword) * 8
        ubyte i
        for i in 0 to len(BOX) - 1 {
            @(custom + i) = BOX[i]
            @(custom + $400 + i) = ~BOX[i]      ; $f7-$ff, reversed
        }
        old_vmcsb = c64.VMCSB
        set_bank(BANK_BITS)
        c64.VMCSB = VMCSB_FONT
        cbm.HIBASE = msb(SCREEN)
        move_rows(MOVE)
    }

    ; back to the screen at $0400 and the C64's font
    sub stop() {
        set_bank(%11)
        c64.VMCSB = old_vmcsb
        cbm.HIBASE = $04
        move_rows(256 - MOVE)       ; (back, modulo 256)
    }

    ; the VIC-II bank is CIA 2 port A bits 0 and 1, inverted: %11 is bank 0
    sub set_bank(ubyte bits) {
        c64.CIA2DDRA |= %00000011
        c64.CIA2PRA = (c64.CIA2PRA & %11111100) | bits
    }

    ; adds delta to the high byte of each of the 25 screen row addresses
    asmsub move_rows(ubyte delta @A) clobbers(A, X) {
        %asm {{
            sta  P8ZP_SCRATCH_B1
            ldx  #2*24+1
-           lda  txt.setchr._screenrows,x
            clc
            adc  P8ZP_SCRATCH_B1
            sta  txt.setchr._screenrows,x
            dex
            dex
            bpl  -
            rts
        }}
    }

    ; with overlays neither the screen nor the font may be in their window
    ; ($c000-$cfdf): the build stops if they are
    %asm {{
        .cerror p8_overlay_count > 0 && p8c_SCREEN < $cfe0 && p8c_SCREEN + $400 > $c000, "font: the screen is in the overlay window"
        .cerror p8_overlay_count > 0 && p8c_CHARS < $cfe0 && p8c_CHARS + $800 > $c000, "font: the characters are in the overlay window"
    }}

    ; oscii.fnt (after its 2-byte load address): the C64 OS character set
    ; with PETSCII's (no licence restrictions, its author's word,
    ; 2026-10-30).  The lower half, and the upper characters $e6, $ee and $ef.
data:
    %asmbinary "oscii.fnt", 2, 1024
data_e6:
    %asmbinary "oscii.fnt", 1842, 8        ; 2 + $e6 * 8
data_ee:
    %asmbinary "oscii.fnt", 1906, 16       ; 2 + $ee * 8
}
