; The built-in assembler on the Commander X16 (make cx16-asm), first
; built 2026-12-22.  The file that is written is a program file: the
; address of its first byte and the bytes.
;
; Main memory has no room for the assembler beside the text's store
; (9.5 KB), which is there because its pages are used where they are, in
; the window at $a000 that the overlays have too.  So this build copies
; pages instead: the Makefile makes a copy of the compiler's
; xmem_device.p8 with MAPPED false (build/cx16-asm-src), the page store
; then keeps pages in slots of main memory (as many KB as are free, up
; to 4) and the store can be in overlays.  The names are in extended
; memory too (p8asm_features.p8 here).  That leaves p8asm's variables,
; its line's routines and the ways into its overlays in main memory.
%import p8asm
%import diskio
%import xmem

; the assembler's own overlays (banks; a call from one into another is
; a change of bank).  7: SpeedStudio's part
%overlay 7, nk_asm, nk_asm_platform, p8asm_io.report, p8asm_sym.init_xmem
; 8: the pass's loop, a line of code or data, most of the expressions
%overlay 8, p8asm_expr.put, p8asm_expr.put_op, p8asm_expr.lookup, p8asm_expr.used, p8asm_expr.apply, p8asm_expr.eval, p8asm.run_pass, p8asm.next_line, p8asm.statement, p8asm.instruction_named, p8asm.operand, p8asm.byte_or_word, p8asm.one_byte, p8asm.indirect_here, p8asm.index_register, p8asm.rest_of_line, p8asm.text_here, p8asm.text_item, p8asm.assignment, p8asm.set_address
; 9: the other directives
%overlay 9, p8asm.directive, p8asm.data_list, p8asm.no_such_operand, p8asm.counted_text, p8asm.fill, p8asm.align, p8asm.filename_here, p8asm.include, p8asm.binary, p8asm.cpu, p8asm.encoding, p8asm.text_to_name, p8asm.inner_definition, p8asm.if_begin, p8asm.condition_value, p8asm.if_else, p8asm.if_end, p8asm.label_passed, p8asm.skipped_line, p8asm.format_here, p8asm.format_item, p8asm.decimal, p8asm.conditional_error
; 10: blocks, macros, sections, what runs once a pass
%overlay 10, p8asm_sym.keep_line, p8asm_sym.keep_end, p8asm_sym.kept_char, p8asm_sym.next, p8asm.assemble, p8asm.procs_used, p8asm.block_begin, p8asm.struct_begin, p8asm.struct_end, p8asm.block_end, p8asm.hidden, p8asm.proc_begin, p8asm.proc_end, p8asm.omitted_line, p8asm.no_macro, p8asm.macro_define, p8asm.keep, p8asm.capture_line, p8asm.end_expansion, p8asm.parameter_named, p8asm.macro_line, p8asm.section_named, p8asm.section_begin, p8asm.section_end, p8asm.section_place, p8asm.sections_end
; 11: what they all call (in main memory on the Picocomputer): emit, the
; labels, the names' table, the expressions' numbers and names, the
; source's lines and the program's bytes
%overlay 11, p8asm, p8asm_expr, p8asm_sym
; 12: the instructions' table, the source's lines and the program's bytes
%overlay 12, p8asm_ops, p8asm_io, p8asm_out
; 13, 14: the text's store, which is in main memory in the ordinary
; build (its pages are used in the overlays' window there)
%overlay 13, uilib_store.log_change, uilib_store.undo, uilib_store.undo_record, uilib_store.read_room, uilib_store.init, uilib_store.line_offset, uilib_store.log_text, uilib_store.find_next, uilib_store.note_change, uilib_store.set, uilib_store.find_prev, uilib_store.find_page, uilib_store.marks_deleted, uilib_store.merge, uilib_store.s_at, uilib_store.set_text_max, uilib_store.marks_inserted, uilib_store.s_pokew, uilib_store.delete_range, uilib_store.prev_line, uilib_store.delete_char, uilib_store.set_mark, uilib_store.s_poke, uilib_store.chunk_read, uilib_store.count_eol, uilib_store.can_undo, uilib_store.s_free, uilib_store.change_reset, uilib_store.stuck, uilib_store.chunks
%overlay 14, uilib_store.move_over, uilib_store.delete_nchar, uilib_store.insert_bytes, uilib_store.make_room, uilib_store.read_done, uilib_store.copy_out, uilib_store.s_size, uilib_store.line_number, uilib_store.s_copy, uilib_store.put_record, uilib_store.room_at, uilib_store.loaded, uilib_store.new_page, uilib_store.count_lines, uilib_store.drop_page, uilib_store.clear, uilib_store.grow, uilib_store.line_start, uilib_store.s_peekw, uilib_store.page_at, uilib_store.next_line, uilib_store.line_end, uilib_store.insert_char, uilib_store.get, uilib_store.s_peek, uilib_store.reserved, uilib_store.get_mark, uilib_store.forget_page, uilib_store.undo_mark, uilib_store.length

nk_asm_platform {
    %option ignore_unused

    const ubyte XRAM_PAGES = 0      ; (the Picocomputer's: the text has its own banks here)
    ; the program's file begins with its address
    const bool PRG = true
    ; (the F256's: a .pgz)
    const bool PGZ = false

    ; the names and the macros' lines, in extended memory
    const uword NAMES = 16384
    long region

    ; at the program's start, before xmem.require()
    sub setup() {
        region = xmem.reserve("p8asm", NAMES)
    }

    ; before a build: the names' memory, empty
    sub names() -> bool {
        if region == 0
            return false
        p8asm_sym.init_xmem(region, NAMES)
        return true
    }

    ; a line of the open file of the disk into p8asm_line.text; false
    ; at its end.  (The file's last line comes with the status of the
    ; end, so the end is said at the call after it.)
    bool disk_last
    sub disk_line() -> bool {
        if disk_last
            return false
        ubyte length
        ubyte status
        length, status = diskio.f_readline(p8asm_line.text)
        if status != 0 {
            disk_last = true
            return length != 0
        }
        return true
    }

    sub disk_opened() {
        disk_last = false
    }

    ; the program's bytes from the stream to the disk, as a program file
    ; of the source's name (the build's own writing of a file)
    sub write(uword name) -> bool {
        ; (a name of the build's is OUT_NAME - 1 characters: 12 and .prg)
        uword file = build.out_names
        void strings.ncopy(name, file, 12)
        ubyte dot
        bool found
        dot, found = strings.rfind(file, '.')
        if found
            file[dot] = 0
        void strings.append(file, ".prg")
        build.out_start[0] = 0
        build.out_size[0] = p8asm_out.length
        build.out_count = 1
        if not build.write_output(0) {
            build.out_count = 0
            return false
        }
        return true
    }
}
