;
; SpeedStudio on the Picocomputer 6502: uilib's screen of 80 by 30 in
; the video's character mode, the keys from the console, the text in XRAM
; (uilib's page store, with its slots below the overlays' window),
; the network through the RIA W's modems (the socket library).
; First built 2026-12-16.
;
; Main memory is $0200 to $df00, and the overlays' window $df00-$feff,
; 8 KB; an overlay is a file inside the ROM, read in when it is called
; (5 ms and more: a call from one overlay into another reads two).  So
; what calls each other in a loop is in one overlay: 4 is the editor,
; with its drawing and the highlighter (a row drawn across two overlays
; took a second for the window).  1 the build, the network, the log's
; lines and the build's memory, 2 main's own and the files' texts and
; dialogs, 3 dialogs, fields and lists, 5 menus, 6 the log's window (and
; the control agent), 7 Find and nk's dialogs.  In main memory is what is
; called all the time, windows and the saved screen among it, and the
; store of the text.  A call into another overlay must not come between
; a system call's arguments and the call (the compiler's
; docs/OVERLAYS.md): diskio stays in main memory.
;
; The files that come back from a build, and the build's errors, are in
; XRAM, in regions of the compiler's xmem, as uilib's screen is.  xmem's
; catalog (init, reserve and what they call) is used at the start only
; and is with uilib.init in overlay 2; its copies (stash, fetch, xdev)
; are in main memory, for the build, the errors and uilib.
;
%import uilib
%import rp6502_process

%overlay 1, build, wire, socket, xstream, main.log_line, uilib.textbuf_add, uilib.textbuf_append, uilib.text_write, uilib.textbuf_line
%overlay 2, uilib.init, xmem.present, xdev.alternative, xdev.detect, xdev.first, xdev.forced, xdev.pages, xdev.prefers_alternative, xdev.reserved, xmem.init, xmem.reserve, xmem.claim, xmem.pages_of, xmem.long_of, xmem.want, xmem.signed, xmem.read_header, xmem.write_header, xmem.ensure, xmem.load_entry, xmem.store_entry, xmem.lookup, xmem.new_entry, xmem.entry_page, xmem.region_values, xmem.drop_scratch, xmem.find, xmem.release, uilib.edit_init, uilib.edit_new, uilib.write_file_close, uilib.file_save, uilib.files_read, uilib.file_pick, uilib.save_files, speedstudio_platform.theme_set, uilib.write_file_open, uilib.edit_load, uilib.edit_save, uilib.edit_write_pieces, uilib.edit_find_line_end, uilib.edit_drop_first
%overlay 3, uilib.dialog_run, uilib.control_draw, uilib.dialog_next, uilib.control_focus, uilib.control_field, uilib.control_list, uilib.radio_count, uilib.control_key, uilib.dialog_hotkey, uilib.dialog_undo, uilib.dialog_default, uilib.msg_box, uilib.ask_save_changes, uilib.ask_replace, uilib.input_revert, uilib.input_key, uilib.input_draw, uilib.input_command, uilib.input_swap_undo, uilib.input_insert, uilib.clipboard_put, uilib.input_delete, uilib.input_start, uilib.input_delete_selection, uilib.input_changing, uilib.input_selection, uilib.input_run, uilib.input_step, uilib.list_run, uilib.list_open, uilib.list_step, uilib.list_key, uilib.list_draw
%overlay 4, uilib.edit_page, uilib_highlight.row, uilib_highlight.wanted, uilib_highlight.is_hex, highlight_words, uilib.edit_hl_skip, uilib.edit_hl_top_state, uilib.edit_hl_follow, uilib.edit_show, uilib.edit_draw, uilib.statusline_command, uilib.edit_column, uilib.edit_draw_row, uilib.edit_key, uilib.edit_note_move, uilib.edit_run, uilib_highlight.sync, uilib.edit_undo, uilib.edit_place
%overlay 5, uilib.menu_run, uilib.menu_draw_item, uilib.menubar_run, uilib.shortcut_text, uilib.menubar_title, uilib.menubar_draw, uilib.menu_width, uilib.menu_next, uilib.menubar_find, uilib.menu_popup, uilib.statusline_draw
%overlay 6, uilib.textview_run, uilib.textview_open, uilib.textview_step, uilib.text_view_use, uilib.textview_draw, uilib.textbuf_open, uilib.text_line_next, uilib.text_line_prev, uilib.textview_down, uilib.textview_end, uilib.textview_up, uilib.text_has_lines
%overlay 7, search, uilib.edit_find, uilib.edit_find_set, uilib.edit_find_on, uilib.edit_replace, uilib.edit_find_forward, uilib.edit_find_backward, uilib.edit_match, uilib.edit_goto, uilib.edit_line, uilib.edit_col, uilib.edit_count_lines, help, files, config, project, uilib.drive_choose, main.launch
; the control agent of the builds for tests (src/nk_agent.p8)
%overlay 6, agent

; the file picker's sorting, beside the picker
%overlay 5, uilib.files_sort, uilib.files_compare

; About, where there is room
%overlay 6, about

; the text of the last time, at the start (overlay 2 is full in the
; assembler's build)
%overlay 5, main.reopen

speedstudio_platform {
    %option ignore_unused

    ; the room for the files that come back from a build (build.setup()):
    ; of XRAM's 64 KB, less xmem's catalog (512 bytes), uilib's screen
    ; and its config (in pieces of 256 bytes) and the build's errors
    const long OUT_SIZE = 14336
    ; the text's pages of 1 KB in XRAM (the page store: text, undo, yank)
    ; (less what a build with the assembler takes: src/nk_asm.p8)
    const ubyte TEXT_PAGES = 40 - nk_asm.XRAM_PAGES

    ; the server's target
    const uword TARGET = "rp6502p8c"
    ; the character set, for the server: ISO (ASCII)
    const ubyte CHARSET = 0

    ; first thing in start().  XRAM is not cleared between programs, and
    ; what another program kept there (xmem.keep()) is left alone:
    ; SpeedStudio finds its own text region again ("nk_text"), and says
    ; that there is no memory when others have left too little.  A text
    ; region of another size is another build's of SpeedStudio (the test
    ; build with the assembler has fewer pages): it is given back, so
    ; that this build's regions have their room.
    sub load_setup() {
        if xmem.init() and xmem.find("nk_text") != 0 {
            long wanted = TEXT_PAGES + uilib_pagemem.HEADER_PAGES
            if xmem.region_size != wanted * uilib_pagemem.PAGE_SIZE
                xmem.release("nk_text")
        }
    }

    sub text_setup() {
        uilib_pagemem.region_name = "nk_text"
        uilib_pagemem.pages_wanted = TEXT_PAGES
    }

    ; where the memory for the text ends: the overlays' window
    sub text_top() -> uword {
        return uilib.ram_top()
    }

    ; the sets of colours (the menu Options, Colours; nk.conf: theme):
    ; dark, light, and blue (uilib's palette here is the C64's).  The
    ; highlighter has its colours for each (src/uilib_highlight.p8).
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
    }

    ; before socket.init(): nothing here
    sub net_setup() {
    }

    ; Run: the built ROM in place of this one (the console is back
    ; first: screen_stop()).  It comes back only when the ROM could not
    ; be started.
    sub launch(str name, ubyte device) {
        void rp6502_process.exec(name)
    }

    ; a row of the screen, as its characters (for the control agent)
    sub screen_row(ubyte row, uword dest) {
        ubyte col
        for col in 0 to uilib.screen_width - 1 {
            dest[col] = uilib.get_char(col, row)
        }
    }

    ; the modifier keys of the control agent's keys: not on this machine
    sub key_modifiers(ubyte mods) {
    }

    ; the console's terminal back on the canvas
    sub screen_stop() {
        uilib.done()
    }
}
