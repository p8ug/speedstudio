;
; nk on the Commander X16 with a Calypso: the screen at any size, in ISO
; (the Makefile builds it with -encoding iso, and uilib.ISO is true then;
; without, it is PETSCII), and the text in banked RAM (uilib's page store,
; src/cx16/uilib_editstore.p8: up to 64 KB).
; In ISO the texts, nk.conf and the file names are ISO too.
; The ISO font gets box lines of nk's own (screen_start()).
;
; Overlay n is RAM bank n, and the banks behind the overlays are xmem's
; (the built files, nk_out).  The Calypso's net.bin is loaded into the
; bank socket_calypso_hw.netbank and called there by the socket library,
; whatever bank is chosen: net_setup() asks xmem for that bank, as the
; library's own choice, the top bank, is where xmem has what programs
; keep.  What chooses a bank itself (socket_calypso_hw, and diskio, which
; loads net.bin to $a000) cannot be in an overlay, which is at $a000 too.
; Run on an X16 with a Calypso (2026-12-10).
;
; The text's pages are used where they are: the page store chooses a
; page's bank and hands out addresses at $a000.  So it (uilib_store,
; uilib_pagemem, xpages) and what reads and writes a file through such
; an address (uilib.edit_load, edit_save, read_file_bytes,
; write_file_bytes) stay in main memory.  That leaves about 2.4 KB of main
; memory free (1.7 KB in the build with the control agent; the
; highlighter, src/uilib_highlight.p8, is in overlay 6 beside the
; editor's drawing); the page
; store wants 1 KB of it, though it has no use for it here.  A text of
; 16 KB typed, saved, opened, changed and saved again was the same on
; the host (2026-12-10).
;
; src/uilib_features.p8 has a smaller buffer for the file picker,
; for the room in main memory.
;
; uilib keeps the screen under windows in banked RAM here (uilib
; 65a8f2b), so nk's log, as large as the screen, is put back too.
;
%import uilib
%import nk_net

; nk's own commands, menus and the status line
%overlay 1, speedstudio_platform, nk_net, files, config, project, uilib.menu_run, uilib.menu_draw_item, uilib.menubar_run, uilib.shortcut_text, uilib.menubar_title, uilib.menubar_draw, uilib.menu_width, uilib.menu_next, uilib.menubar_find, uilib.menu_item_selectable, uilib.menu_set_shortcuts, uilib.menu_popup, uilib.statusline_draw, uilib.init, uilib.init_platform, uilib_pagemem.init, xpages.make
; dialogs and message boxes (and the control agent of the builds for tests)
%overlay 2, agent, agent_platform.install, uilib.widget_window_open, uilib.edit_select_key, uilib.edit_cut_selection, agent_platform.remove, agent_keys.install, agent_keys.remove, help, uilib.dialog_run, uilib.control_draw, uilib.dialog_next, uilib.control_focus, uilib.control_field, uilib.control_list, uilib.radio_count, uilib.control_focusable, uilib.control_key, uilib.dialog_hotkey, uilib.dialog_undo, uilib.dialog_default, uilib.msg_box, uilib.ask_save_changes, uilib.ask_replace, uilib.button_width
; input fields, lists, the file picker, the log and its view
%overlay 3, uilib.input_key, uilib.list_far, uilib.input_draw, uilib.input_command, uilib.input_swap_undo, uilib.input_insert, uilib.clipboard_put, uilib.input_delete, uilib.input_start, uilib.input_delete_selection, uilib.input_changing, uilib.input_selection, uilib.input_run, uilib.input_step, uilib.widget_open, uilib.list_run, uilib.list_open, uilib.list_step, uilib.list_close, uilib.list_key, uilib.list_draw, uilib.drive_choose, uilib.file_save, uilib.files_read, uilib.file_pick, uilib.save_files, uilib.textbuf_drop, uilib.textview_run, uilib.textview_open, uilib.textview_step, uilib.textview_close, uilib.text_view_use, uilib.text_view_keep, uilib.textview_draw, uilib.textbuf_add, uilib.textbuf_append, uilib.text_byte, uilib.textbuf_open, uilib.text_write, uilib.text_line_next, uilib.text_line_prev, uilib.textview_down, uilib.textview_end, uilib.textview_up, uilib.textbuf_line, uilib.text_has_lines, uilib.text_cache_drop, uilib.textbuf_clear, uilib.text_use; building: the protocol (and the network's driver: nk_net.p8 says where)
%overlay 4, build, wire
; the stream of banked RAM for the built files, xmem's regions (its
; copies are in xdev, in main memory), and Find, Go
; to line and the build's errors (search; the store's part of them is in
; main memory), and drawing a window.  (Not conv:
; the library's assembly, txt.print_uw, jumps into it.)
%overlay 5, uilib.window, uilib.window_title, uilib.window_outline, uilib.window_shadow, uilib.window_clear, xstream, uilib.list_files_far, uilib.write_file_open, uilib.draw_text, xmem, search, uilib.edit_find, uilib.edit_find_set, uilib.edit_find_on, uilib.edit_replace, uilib.edit_page, uilib.edit_find_forward, uilib.edit_match, uilib.edit_fold, uilib.edit_goto, uilib.edit_place, uilib.edit_line, uilib.edit_col, uilib.edit_count_lines, uilib.edit_find_backward
; the editor's keys and drawing
%overlay 6, uilib.edit_run, uilib.edit_key, uilib.edit_show, uilib.edit_draw, uilib.edit_draw_row, uilib.save_rect, uilib.restore_rect, uilib.edit_init, uilib.edit_undo, uilib.statusline_command, uilib.key_command, uilib.draw_label, uilib.write_file_close, uilib.save_rect_copy, uilib.restore_rect_copy, uilib_highlight.row, uilib_highlight.wanted, uilib_highlight.is_letter, uilib_highlight.is_word, uilib_highlight.is_hex, highlight_words, uilib.edit_hl_skip, uilib.edit_hl_top_state, uilib_highlight.sync, uilib.edit_hl_follow
; main's own subroutines that are not called all the time (from
; "p8analyze overlays --suggest".  What it would move of the page store,
; of diskio and of the files' reading is left in main memory, see above;
; with xdev's and the keyboard's start in overlay 1 as well nk did not
; start)
%overlay 1, main.colours
%overlay 3, main.log_line, main.show_log
%overlay 5, main.message
; (overlay 7: the serial card's driver has room there, the assembler's
; part too, and with a Calypso it is an overlay of its own; the others
; are full in one build or another)
%overlay 7, main.reopen

; the file picker's sorting, beside the picker
%overlay 3, uilib.files_sort, uilib.files_compare

; About, where there is room
%overlay 4, about

; what only one overlay calls, beside it (p8analyze overlays): the room
; in main memory that uilib d3cdb0f took (the build with the control
; agent had less than the page store's 1 KB left)
%overlay 3, uilib.input_revert, uilib.drive_present
%overlay 4, conv.str_l
; (room in main memory after uilib dc73dba: what one overlay alone calls)
%overlay 1, uilib.menu_item, uilib_highlight.use, strings.find
%overlay 2, uilib.control_at, uilib.label_next

speedstudio_platform {
    %option ignore_unused

    ; the room for the files that come back from a build (build.setup())
    const long OUT_SIZE = 262144

    ; the server's target for programs of this machine
    const uword TARGET = "cx16p8c"
    ; the character set, for the server: ISO (0), or PETSCII
    const ubyte CHARSET = if uilib.ISO 0 else 1

    ; first thing in start(): the drive for nk.conf and the files is the
    ; one nk was loaded from, which the KERNAL keeps at $0292 (drive 8
    ; when that is no disk drive).  p8p8's loader has read the whole
    ; program before nk runs: there is nothing to say meanwhile.
    const uword LOAD_DEVICE = $0292
    sub load_setup() {
        if @(LOAD_DEVICE) >= 8
            diskio.drivenumber = @(LOAD_DEVICE)
    }

    ; before uilib.edit_init(): the name of the text's region in banked RAM
    sub text_setup() {
        uilib_pagemem.region_name = "nk_text"
    }

    ; where the memory for the text ends
    sub text_top() -> uword {
        return uilib.ram_top()
    }

    ; The ISO font has no lines for boxes, and the codes $80-$9f no
    ; characters at all: screen_start() draws box lines into the first of
    ; them, in the font that the video chip shows, and makes them uilib's
    ; theme.  A character is 8 bytes, a byte a row; the lines are two
    ; dots wide, in the middle, as PETSCII's are.
    const ubyte BOX = $80
    const ubyte UP = 1
    const ubyte DOWN = 2
    const ubyte LEFT = 4
    const ubyte RIGHT = 8
    ; which ways the line of each character goes: the corners (upper
    ; left, upper right, lower left, lower right), the two lines, the
    ; tees (facing down, up, right, left) and the cross
    ubyte[] box_ways = [DOWN | RIGHT, DOWN | LEFT, UP | RIGHT, UP | LEFT, LEFT | RIGHT, UP | DOWN,
                        LEFT | RIGHT | DOWN, LEFT | RIGHT | UP, UP | DOWN | RIGHT, UP | DOWN | LEFT,
                        UP | DOWN | LEFT | RIGHT]
    ; what the control agent says for them
    ubyte[] box_plain = ['+', '+', '+', '+', '-', '|', '+', '+', '+', '+', '+']
    uilib.Theme theme = [BOX, BOX + 1, BOX + 2, BOX + 3, BOX + 4, BOX + 4, BOX + 5, BOX + 5,
                         BOX + 6, BOX + 7, BOX + 8, BOX + 9, BOX + 10]

    ; the sets of colours (the menu Options, Colours; nk.conf: theme):
    ; dark, light, and the X16's own blue.  The highlighter has its
    ; colours for each (src/uilib_highlight.p8).
    const ubyte THEMES = 3
    ;                                dark  light  blue
    ubyte[THEMES] theme_back =      [0,    15,    6]    ; black, light grey, blue
    ubyte[THEMES] theme_text =      [15,   0,     15]   ; light grey, black, light grey
    ubyte[THEMES] theme_hot =       [14,   2,     10]   ; light blue, red, light red
    ubyte[THEMES] theme_off =       [11,   12,    11]   ; dark grey, grey, dark grey

    ; the screen cleared in a set's colours, and uilib and the
    ; highlighter told of them
    sub theme_set(ubyte number) {
        uilib.background = theme_back[number]
        uilib.text_color = theme_text[number]
        main.style.color = theme_text[number]
        main.style.hot_color = theme_hot[number]
        main.style.disabled_color = theme_off[number]
        uilib_highlight.use(number)
        ubyte row
        for row in 0 to uilib.screen_height - 1
            uilib.fill(0, row, uilib.screen_width, uilib.SPACE, theme_text[number], false)
    }

    ; no turbo to choose here (the setting is left out of the dialog)
    const bool TURBO = false
    ; (the C64 Ultimate's: fast, and no way to slow down for the disk)
    sub disk_unsafe() -> bool {
        return false
    }
    sub turbo(bool on) {
    }

    sub screen_start() {
        if not uilib.ISO
            return
        ; the font's place in the video memory: the layer's tile base has
        ; the address's bits 16 to 11
        ubyte base = cx16.VERA_L1_TILEBASE
        ubyte bank = base >> 7
        uword at = mkword((base & $7c) << 1, 0) + (BOX as uword) * 8
        ubyte n, row
        for n in 0 to len(box_ways) - 1 {
            ubyte ways = box_ways[n]
            for row in 0 to 7 {
                ubyte dots = 0
                when row {
                    3, 4 -> {
                        if ways & LEFT != 0
                            dots = $f8
                        if ways & RIGHT != 0
                            dots |= $1f
                        if ways & (UP | DOWN) != 0
                            dots |= $18
                    }
                    0, 1, 2 -> {
                        if ways & UP != 0
                            dots = $18
                    }
                    else -> {
                        if ways & DOWN != 0
                            dots = $18
                    }
                }
                cx16.vpoke(bank, at, dots)
                at++
            }
        }
        main.style.theme = &&theme
    }

    ; before socket.init(), and after xmem.init(): what the network's
    ; driver needs (nk_net.p8: the Calypso's in this directory, the
    ; serial card's in src/cx16zi)
    sub net_setup() {
        nk_net.setup()
    }

    ; Run: leaves nk and starts a program of the disk, as LOAD and RUN
    ; would.  A piece of code at LAUNCH, where the program does not come
    ; to lie, puts the machine's screen and vectors back, loads the file
    ; to its own address and jumps to the number of the SYS in its BASIC
    ; line.  The machine is reset when there is no such line, when the
    ; file cannot be loaded, and when the program returns.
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
            sta  p8b_speedstudio_platform.p8c_LAUNCH,x
            inx
            cpx  #_end-_start
            bne  -
            jmp  p8b_speedstudio_platform.p8c_LAUNCH
_code       .logical p8b_speedstudio_platform.p8c_LAUNCH
_start      sei
            jsr  $ff8a          ; RESTOR: the KERNAL's vectors
            jsr  $ff81          ; CINT: the screen
            lda  #$8f
            jsr  $ffd2          ; and PETSCII, not ISO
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
            lda  #4             ; BASIC's ROM bank, as with SYS
            sta  $01
            jsr  _run
_fail
            stz  $01            ; the KERNAL's bank, for its reset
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
        ubyte col
        for col in 0 to uilib.screen_width - 1 {
            ubyte char = txt.getchr(col, row)
            ; (the box lines of screen_start(): as characters of the text)
            if uilib.ISO and char >= BOX and char < BOX + len(box_plain)
                char = box_plain[char - BOX]
            dest[col] = char
        }
    }

    ; the modifier keys of the control agent's keys: not on this machine
    ; yet (uilib asks the KERNAL for them here)
    sub key_modifiers(ubyte mods) {
    }

    sub screen_stop() {
    }
}
