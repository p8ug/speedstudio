;
; SpeedStudio on the Foenix F256K2: uilib's screen of 80 by 60, the text
; in the RAM beyond the program's (uilib's page store,
; src/f256/uilib_editstore.p8), the network through the W6100, the wired
; Ethernet (the socket library's driver).  First built 2026-12-25.
;
; The machine is laid out as the Commander X16 is: overlay n is RAM block
; 7+n, put at $a000-$bfff while its code runs, and the blocks behind the
; overlays are xmem's, used through that same window.  So the lists are
; the X16's (src/cx16/speedstudio_platform.p8 says why what is where):
; the text's pages are used where they are, and the page store
; (uilib_store, uilib_pagemem, xpages) and what reads and writes a file
; through such an address stay in main memory, which ends below $a000.
; Of diskio, f_read and f_write stay there too (they move bytes of the
; window); what opens, lists and deletes is beside its callers.
; Run in MAME's F256K only (2026-12-25), which has no W6100: nothing was
; built through the network yet.
;
%import uilib

; nk's own commands, menus and the status line
%overlay 1, speedstudio_platform, files, config, project, uilib.menu_run, uilib.menu_draw_item, uilib.menubar_run, uilib.shortcut_text, uilib.menubar_title, uilib.menubar_draw, uilib.menu_width, uilib.menu_next, uilib.menubar_find, uilib.menu_item_selectable, uilib.menu_set_shortcuts, uilib.menu_popup, uilib.statusline_draw, uilib.init, uilib.init_platform, uilib_pagemem.init, xpages.make
; dialogs and message boxes (and the control agent of the builds for tests)
%overlay 2, agent, uilib.widget_window_open, uilib.edit_select_key, uilib.edit_cut_selection, help, uilib.dialog_run, uilib.control_draw, uilib.dialog_next, uilib.control_focus, uilib.control_field, uilib.control_list, uilib.radio_count, uilib.control_focusable, uilib.control_key, uilib.dialog_hotkey, uilib.dialog_undo, uilib.dialog_default, uilib.msg_box, uilib.ask_save_changes, uilib.ask_replace, uilib.button_width
; input fields, lists, the file picker, the log and its view
%overlay 3, uilib.input_key, uilib.list_far, uilib.input_draw, uilib.input_command, uilib.input_swap_undo, uilib.input_insert, uilib.clipboard_put, uilib.input_delete, uilib.input_start, uilib.input_delete_selection, uilib.input_changing, uilib.input_selection, uilib.input_run, uilib.input_step, uilib.widget_open, uilib.list_run, uilib.list_open, uilib.list_step, uilib.list_close, uilib.list_key, uilib.list_draw, uilib.drive_choose, uilib.file_save, uilib.files_read, uilib.file_pick, uilib.save_files, uilib.textbuf_drop, uilib.textview_run, uilib.textview_open, uilib.textview_step, uilib.textview_close, uilib.text_view_use, uilib.text_view_keep, uilib.textview_draw, uilib.textbuf_add, uilib.textbuf_append, uilib.text_byte, uilib.textbuf_open, uilib.text_write, uilib.text_line_next, uilib.text_line_prev, uilib.textview_down, uilib.textview_end, uilib.textview_up, uilib.textbuf_line, uilib.text_has_lines, uilib.text_cache_drop, uilib.textbuf_clear, uilib.text_use; building: the protocol
%overlay 4, build, wire
; the network's driver (the W6100's, with its DHCP and DNS: 7 KB) and its
; way to the chip, which is in the I/O area and not in the window
%overlay 7, socket, socket_w6100_port
; the stream of banked RAM for the built files, xmem's regions (its
; copies are in xdev, in main memory), and Find, Go
; to line and the build's errors (search; the store's part of them is in
; main memory), and drawing a window.  (Not conv:
; the library's assembly, txt.print_uw, jumps into it.)
%overlay 5, uilib.window, uilib.window_title, uilib.window_outline, uilib.window_shadow, uilib.window_clear, xstream, uilib.write_file_open, uilib.draw_text, xmem, search, uilib.edit_find, uilib.edit_find_set, uilib.edit_find_on, uilib.edit_replace, uilib.edit_page, uilib.edit_find_forward, uilib.edit_match, uilib.edit_fold, uilib.edit_goto, uilib.edit_place, uilib.edit_line, uilib.edit_col, uilib.edit_count_lines, uilib.edit_find_backward
; the editor's keys and drawing
%overlay 6, uilib.edit_run, uilib.edit_key, uilib.edit_show, uilib.edit_draw, uilib.edit_draw_row, uilib.save_rect, uilib.restore_rect, uilib.edit_init, uilib.edit_undo, uilib.statusline_command, uilib.key_command, uilib.draw_label, uilib.write_file_close, uilib.save_rect_copy, uilib.restore_rect_copy, uilib_highlight.row, uilib_highlight.wanted, uilib_highlight.is_letter, uilib_highlight.is_word, uilib_highlight.is_hex, highlight_words, uilib.edit_hl_skip, uilib.edit_hl_top_state, uilib_highlight.sync, uilib.edit_hl_follow
; main's own subroutines that are not called all the time (from
; "p8analyze overlays --suggest".  What it would move of the page store,
; of diskio and of the files' reading is left in main memory, see above;
; with xdev's and the keyboard's start in overlay 1 as well nk did not
; start)
; what only one overlay calls, beside it (p8analyze overlays), for the
; room in main memory, which is 3 KB less than the X16's (the kernel's
; events and the files through them): of diskio what opens, lists and
; deletes (not f_read and f_write, which move bytes of the window)
%overlay 1, strings.find, strings.rfind, txt.width, txt.height, uilib.file_error, uilib.menu_item
%overlay 2, uilib.control_at, uilib.label_next, uilib.out_mark
%overlay 3, uilib.input_revert, uilib.drive_present
%overlay 4, conv.str_l, conv.str2uword, diskio.delete, diskio.f_open_w, diskio.name_answer, diskio.name_request, main.host_to_ascii, uilib.list_files_far, diskio.lf_start_list, diskio.lf_end_list, diskio.lf_next_entry
%overlay 7, socket_clock.jiffies
; (more of them, for the build with the control agent)
%overlay 1, uilib_highlight.use, uilib.ram_top
%overlay 2, agent_keys.install, agent_keys.remove, agent_platform.install, agent_platform.remove
%overlay 4, strings.pattern_match, diskio.has_types
%overlay 6, txt.getclr, uilib.ink_of
%overlay 1, main.colours
%overlay 3, main.log_line, main.show_log
%overlay 5, main.message, main.reopen

; the file picker's sorting, beside the picker
%overlay 3, uilib.files_sort, uilib.files_compare

; About, where there is room
%overlay 2, about

speedstudio_platform {
    %option ignore_unused

    ; the room for the files that come back from a build (build.setup()):
    ; 128 KB.  A machine with 512 KB has 392 KB beyond the overlays (328
    ; in the build with the assembler), and the text, the screen under
    ; windows and the file list want some 100 KB of it: with the X16's
    ; 256 KB here the file list got no memory in MAME's F256K.
    const long OUT_SIZE = 131072

    ; the server's target for programs of this machine
    const uword TARGET = "f256p8c"
    ; the character set, for the server: ISO (ASCII)
    const ubyte CHARSET = 0

    ; first thing in start(): nothing here (the files are the SD card's,
    ; in its current directory)
    sub load_setup() {
    }

    ; before uilib.edit_init(): the name of the text's region in banked RAM
    sub text_setup() {
        uilib_pagemem.region_name = "nk_text"
    }

    ; where the memory for the text ends
    sub text_top() -> uword {
        return uilib.ram_top()
    }

    ; the sets of colours (the menu Options, Colours; nk.conf: theme):
    ; dark, light, and blue (the library's palette is the C64's).  A
    ; colour here is a cell's whole byte, the foreground in its high half
    ; and the background in its low half, so each has the set's
    ; background.  The highlighter has its colours for each
    ; (src/uilib_highlight.p8): foregrounds, which uilib's editor puts
    ; on the window's background.
    const ubyte THEMES = 3
    ;                                dark  light  blue
    ubyte[THEMES] theme_text =      [$f0,  $0f,   $f6]  ; light grey on black, black on light grey, light grey on blue
    ubyte[THEMES] theme_hot =       [$e0,  $2f,   $a6]  ; light blue, red, light red
    ubyte[THEMES] theme_off =       [$b0,  $cf,   $b6]  ; dark grey, grey, dark grey

    ; the screen cleared in a set's colours, and uilib and the
    ; highlighter told of them
    sub theme_set(ubyte number) {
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
    }

    ; before socket.init(): nothing here
    sub net_setup() {
    }

    ; Run: the kernel's pexec loads the built .pgz in place of this
    ; program, as SuperBASIC's "/- name" has it do: pexec's name in the
    ; kernel is "-", and it gets the arguments "-" and the file's name (a
    ; list of their addresses in args.ext, its bytes in args.extlen).  It
    ; comes back only when pexec could not be started.
    str pexec = "-"
    uword[2] @nosplit launch_args
    sub launch(str name, ubyte device) {
        launch_args[0] = &pexec
        launch_args[1] = name
        f256.args.ext = &launch_args
        f256.args.extlen = 4
        f256.args.buf = &pexec
        f256.args.buflen = 1
        void f256.RunNamed()
    }

    ; a row of the screen, as its characters (for the control agent): the
    ; font's box lines (uilib's themes) as + - and |
    sub screen_row(ubyte row, uword dest) {
        ubyte col
        for col in 0 to uilib.screen_width - 1 {
            ubyte char = uilib.get_char(col, row)
            if char >= $80 {
                when char {
                    $96, $ad -> char = '-'
                    $82, $ae -> char = '|'
                    else -> {
                        if char >= $9a and char <= $ac
                            char = '+'
                    }
                }
            }
            dest[col] = char
        }
    }

    ; the modifier keys of the control agent's next key: uilib takes them
    ; from the routine that hands out the key (uilib.key_routine)
    sub key_modifiers(ubyte mods) {
        uilib.key_mods = mods
    }

    sub screen_stop() {
    }
}
