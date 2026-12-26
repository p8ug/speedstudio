;
; SpeedStudio on the MEGA65: 80 by 25 in PETSCII, the text in the attic
; RAM (uilib's page store, src/mega65/uilib_editstore.p8), the network
; through mega-ip (the socket library's ETHML.BIN on the SD card).
; First built 2026-12-14; its screen was seen in Xemu, nothing more.
;
; Main memory is $2001 to $a000, 32 KB (the C64 has 41), and the overlays'
; window is $a000-$bfff, 8 KB, of which there may be sixteen.  So what can
; be in an overlay is in one, but for what is called all the time from
; several of them (drawing a character, a label; the page store's way to
; a page: xpages.map and what it calls, uilib_pagemem, uilib_fastmem) and
; what is no longer than its own stub in main memory (about 47 bytes).
; A call from one overlay into another copies 8 KB in and 8 KB back.
;
; The lists were grouped with "p8analyze overlays" (p8c -map), from the
; calls that crossed in a first layout of sixteen: 1 the build, the disk
; and the files' texts; 2 main's own, xmem and what uilib has of small
; things; 3 dialogs and windows; 4 fields, lists, the highlighter and the
; editor's drawing; 5 menus; 6 the log's text (and the control agent); 7 the page store (the
; block, with its private subroutines, which %overlay does not take by
; name); 8 the network; 9 Find and nk's dialogs; 10 the store's public
; subroutines that the editor calls from outside, and xpages' rest.
;
%import uilib

%overlay 1, xdev.say_needs, xrects, diskio, uilib.write_file_open, build, uilib.edit_load, uilib.edit_save, uilib.edit_write_pieces, uilib.edit_find_line_end, uilib.edit_drop_first, uilib_charset, wire, agent
%overlay 2, uilib.init, xmem.claim, xmem.free, xmem.init, xmem.lookup, xmem.new_entry, xmem.pages_of, xmem.region_values, xmem.require, xmem.store_entry, xmem.want, xmem.write_header, main.log_line, main.reopen, uilib.edit_column, uilib.edit_draw_row, uilib.edit_init, uilib.edit_key, uilib.edit_new, uilib.edit_note_move, uilib.edit_run, uilib.input_revert, uilib.read_file_bytes, uilib.restore_rect_copy, uilib.save_rect_copy, uilib.write_file_close
%overlay 3, uilib.dialog_run, uilib.control_draw, uilib.dialog_next, uilib.control_focus, uilib.control_field, uilib.control_list, uilib.radio_count, uilib.control_key, uilib.dialog_hotkey, uilib.dialog_undo, uilib.dialog_default, uilib.msg_box, uilib.ask_save_changes, uilib.ask_replace, uilib.window, uilib.widget_open, uilib.window_title, uilib.window_outline, uilib.window_shadow, uilib.window_clear
%overlay 4, uilib.input_key, uilib.input_draw, uilib.input_command, uilib.input_swap_undo, uilib.input_insert, uilib.clipboard_put, uilib.input_delete, uilib.input_start, uilib.input_delete_selection, uilib.input_changing, uilib.input_selection, uilib.input_run, uilib.input_step, uilib.list_run, uilib.list_open, uilib.list_step, uilib.list_key, uilib.list_draw, uilib.file_save, uilib.files_read, uilib.file_pick, uilib.save_files, uilib_highlight.row, uilib_highlight.wanted, uilib_highlight.is_hex, highlight_words, speedstudio_platform.theme_set, uilib.edit_hl_skip, uilib.edit_hl_top_state, uilib.edit_hl_follow, uilib.edit_show, uilib.edit_draw, uilib.save_rect, uilib.save_rect_xmem, uilib.restore_rect, uilib.key_command, uilib.statusline_command
%overlay 5, uilib.menu_run, uilib.menu_draw_item, uilib.menubar_run, uilib.shortcut_text, uilib.menubar_title, uilib.menubar_draw, uilib.menu_width, uilib.menu_next, uilib.menubar_find, uilib.menu_popup, uilib.statusline_draw
%overlay 6, uilib.textbuf_drop, uilib.textview_run, uilib.textview_open, uilib.textview_step, uilib.text_view_use, uilib.textview_draw, uilib.textbuf_add, uilib.textbuf_append, uilib.text_byte, uilib.textbuf_open, uilib.text_write, uilib.text_line_next, uilib.text_line_prev, uilib.textview_down, uilib.textview_end, uilib.textview_up, uilib.textbuf_line
%overlay 7, uilib_highlight.sync, uilib.edit_undo, uilib_store
%overlay 8, socket, xstream
%overlay 9, search, uilib.edit_find, uilib.edit_find_set, uilib.edit_find_on, uilib.edit_replace, uilib.edit_page, uilib.edit_find_forward, uilib.edit_find_backward, uilib.edit_match, uilib.edit_goto, uilib.edit_place, uilib.edit_line, uilib.edit_col, uilib.edit_count_lines, help, files, config, project, uilib.drive_choose, main.launch
%overlay 10, xpages.make, uilib_store.undo, uilib_store.read_room, uilib_store.read_done, uilib_store.init, uilib_store.clear, uilib_store.line_offset, uilib_store.line_number, uilib_store.loaded, uilib_store.delete_nchar, uilib_store.set
; the control agent of the builds for tests (src/nk_agent.p8)
%overlay 6, agent, agent_platform.install, agent_platform.remove, agent_keys.install, agent_keys.remove

; the file picker's sorting, beside the picker
%overlay 5, uilib.files_sort, uilib.files_compare

; the text and its line into nk.conf (overlay 9, config's, is full)
%overlay 6, config.remember

; About, where there is room
%overlay 6, about

speedstudio_platform {
    %option ignore_unused

    ; the room for the files that come back from a build (build.setup())
    const long OUT_SIZE = 262144

    ; the server's target: programs for the C64 (GO64), until nkd has a
    ; target for the MEGA65 (nk.conf: target=)
    const uword TARGET = "c64p8c"
    ; the character set, for the server: PETSCII
    const ubyte CHARSET = 1

    ; first thing in start(): the drive for nk.conf and the files is the
    ; one nk was loaded from, which the KERNAL keeps at $ba (drive 8 when
    ; that is no disk drive: a program sent with etherload)
    const uword LOAD_DEVICE = $ba
    sub load_setup() {
        if @(LOAD_DEVICE) >= 8
            diskio.drivenumber = @(LOAD_DEVICE)
    }

    ; before uilib.edit_init(): the name of the text's region in the attic RAM
    sub text_setup() {
        uilib_pagemem.region_name = "nk_text"
    }

    ; where the memory for the text ends
    sub text_top() -> uword {
        return uilib.ram_top()
    }

    ; the sets of colours (the menu Options, Colours; nk.conf: theme):
    ; dark, light, and blue.  The highlighter has its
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

    ; before socket.init(), and after xmem.init(): nothing here (mega-ip
    ; has bank 1 from $12000, where neither xmem nor the overlays are)
    sub net_setup() {
    }

    ; Run: not done on this machine yet.  A program built for the C64
    ; (the server's c64p8c, for GO64) needs the machine in its C64 mode,
    ; and one for the MEGA65 a loader below $2001 that finds the SYS of a
    ; BASIC 65 line.  For now nk ends as Quit does, with the machine's
    ; reset.
    sub launch(str name, ubyte device) {
        sys.reset_system()
    }

    ; a row of the screen, as screen codes (for the control agent)
    sub screen_row(ubyte row, uword dest) {
        ubyte col
        for col in 0 to uilib.screen_width - 1 {
            dest[col] = txt.getchr(col, row)
        }
    }

    ; the modifier keys of the control agent's keys: not on this machine
    ; yet (uilib asks the KERNAL for them here)
    sub key_modifiers(ubyte mods) {
    }

    sub screen_stop() {
    }
}
