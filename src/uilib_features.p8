; nk's copy of uilib's switches, for both machines: as uilib's own (at
; b79b75d; it has to have every constant of that file), with half the
; file picker's buffer, for the room in main memory.
%import xmem
%import keyboard

uilib_features {
    %option ignore_unused

    ; ---- extended memory ----

    ; Keep the screen under menus, dialogs and lists in extended memory
    ; (the REU on the C64 and the C128, the banked RAM of the X16, the
    ; MEGA65's, through the compiler's xmem) instead of the SAVE_SIZE buffer in main memory, and the text
    ; buffers opened with textbuf_open().  The default is on when the
    ; program has overlays in extended memory (xmem.OVERLAYS): it needs the
    ; REU then anyway, and has xmem's code already.  Set it to true to use
    ; the REU without overlays; then the program checks with xmem.require()
    ; after uilib.init() and stops when it says no.  On a machine whose
    ; library has no extended memory (xmem.AVAILABLE false) it does nothing.
    const bool USE_XMEM = xmem.OVERLAYS

    ; bytes of extended memory for the screen under menus and dialogs:
    ; two for each character cell, and 12 more for each window
    const long XMEM_SAVE_SIZE = 16384

    ; ---- the keyboard ----

    ; read the keyboard with the compiler's scanner (keyboard) instead of
    ; the KERNAL, where the machine has one (keyboard.AVAILABLE: the C64
    ; for now): then the two shift keys are apart, so on the two cursor
    ; keys right shift gives the other direction and left shift selects,
    ; the modifiers are those held when the key went down, and CTRL-S
    ; comes through.  About 1 KB.  uilib.init() turns it on and
    ; uilib.done() off: a program calls done() before it ends.
    const bool USE_KEYBOARD = keyboard.AVAILABLE

    ; ---- parts that can be left out ----
    ; (the defaults leave out what the VIC-20, with 24 KB, can least spare)

    ; menus show the program's key commands beside their items
    ; (menu_set_shortcuts()): about 300 bytes of code
    const bool USE_SHORTCUTS = sys.target != 20

    ; input fields have the edit keys (C=-X/C/V/Z) and the clipboard:
    ; about 400 bytes of code, and CLIPBOARD_SIZE bytes
    const bool USE_CLIPBOARD = true
    const ubyte CLIPBOARD_SIZE = if sys.target == 20 64 else 128     ; with its 0

    ; the editor reads a file's line ends as they are (CR, LF, or CR LF,
    ; which is CR in the text) and writes them back so (edit_line_end):
    ; about 1 KB of code.  Off, a text's lines end with '\n' (CR),
    ; and a file with other line ends shows as one long line.
    const bool USE_LINE_ENDS = sys.target != 20 and sys.target != 32

    ; the editor translates a file in the other character set (ASCII in a
    ; PETSCII program, PETSCII in an ISO one) when the program says so
    ; (uilib.edit_foreign): about 210 bytes of code
    const bool USE_CHARSET = sys.target != 20 and sys.target != 32
    ; the program shows ASCII's _ | ~ (and ` { }) at their ASCII codes, as
    ; the OSCII font on the C64 does: the translation changes the letters
    ; only, not _ | ~ into the PETSCII codes typed for them ($a4 $dd $de)
    ; (nk: the C64 has that font; the X16 is in ISO, where the other
    ; character set is a real PETSCII file's)
    const bool CHARSET_OSCII = sys.target == 64

    ; the editor's Tab inserts spaces to the next stop, every this many
    ; columns, and shift-Tab deletes them back to the stop before
    ; (uilib_edit); 0 leaves Tab to the program (edit_run() returns it)
    const ubyte EDIT_TAB_WIDTH = 4

    ; the editor's selection: shift with the cursor keys selects (where
    ; the platform's SHIFT_SELECTS: on the C64 with USE_KEYBOARD, left
    ; shift), typing or DEL replaces it, and the program has
    ; edit_selection(), edit_select(), edit_delete_selection() and
    ; edit_insert() for its clipboard (uilib_edit)
    const bool USE_EDIT_SELECT = sys.target != 20 and sys.target != 32

    ; getkey() calls the program's uilib.idle_routine while it waits
    ; for a key (a program that reads the keys itself uses pollkey()):
    ; about 60 bytes of code
    ; (nk: off; it has no idle routine)
    const bool USE_IDLE = false

    ; ---- buffer sizes ----

    ; the file picker's names (each with a 0), and how many it shows
    ; (nk: half of uilib's; the X16's SD card has many more files in a
    ; directory than a disk has, and its names are in extended memory)
    const uword FILES_BUFFER_SIZE = if sys.target == 16 4096 else 1024
    const ubyte FILES_MAX = if sys.target == 16 240 else 64

    ; the save stack in main memory, for the screen under menus and
    ; dialogs; not used with USE_XMEM (uilib's: the machine's size)
    const uword SAVE_SIZE = uilib.SAVE_SIZE

    ; an input field's text as it was, for STOP and C=-Z (uilib's)
    const uword INPUT_UNDO_SIZE = 256

    ; a dialog's values as they were when it opened, for Cancel (uilib's)
    const uword DIALOG_UNDO_SIZE = 256
}
