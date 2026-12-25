; The built-in assembler on the C64 (make c64-asm, make c64-asm-only),
; first built 2026-12-25.  It needs p8c's -ovsmall: a way into an
; overlay is 9 bytes of main memory then, not 47, which is what makes
; the room.  The file that is written is a program file: the address of
; its first byte and the bytes.
;
; An overlay holds 4064 bytes here, and a call from one overlay into
; another copies 4 KB from the REU and 4 KB back (some 8 ms), so the
; assembler's 27 KB are grouped by what a line of the source runs:
;   17  a line: the statement, the instruction's table, the operand
;   18  an expression: its evaluation and its numbers
;   19  the names: looking one up, defining one
; with what they all call again and again in main memory (the pass's
; loop, emit and the output's bytes, the entry to an expression, the
; names' bytes in extended memory, an error): these are not in a list
; below.  A line of code crosses two or three times.  The rest runs once
; a line at most, or once a file:
;   16  SpeedStudio's part, the source's files
;   20  the directives' table and data, labels of a kind, a macro's call
;   21  the other directives
;   22  blocks and macros
;   23  sections, and the end of a pass
; The names are in extended memory (p8asm_features.p8 here), and the
; text's store is in overlays already.
%import p8asm
%import diskio
%import xmem

%overlay 16, nk_asm, nk_asm_platform, p8asm_io.report, p8asm_sym.init_xmem, p8asm_io.begin, p8asm_io.shut, p8asm_io.open, p8asm_io.include, p8asm_io.resume, p8asm_io.close, p8asm_io.binary_open, p8asm_io.binary_read, p8asm_io.binary_close, p8asm_out.begin, p8asm_out.end, p8asm.assemble, p8asm.find_start
%overlay 17, p8asm.next_line, p8asm.statement, p8asm.instruction_named, p8asm.operand, p8asm.byte_or_word, p8asm.one_byte, p8asm.indirect_here, p8asm.index_register, p8asm.rest_of_line, p8asm.emit_word, p8asm.emit_value, p8asm_ops, p8asm_io.readline, p8asm_io.store_line
%overlay 18, p8asm_expr.eval, p8asm_expr.apply, p8asm_expr.put, p8asm_expr.put_op, p8asm_expr.lookup, p8asm_expr.used, p8asm_expr.number, p8asm_expr.converted, p8asm_expr.digit_of, p8asm_expr.quoted, p8asm_expr.anonymous, p8asm_expr.anonymous_name
%overlay 19, p8asm_expr.named, p8asm_expr.symbol, p8asm_sym.find, p8asm_sym.hash, p8asm_sym.value, p8asm_sym.load, p8asm_sym.save, p8asm_sym.pass_of, p8asm_sym.set_pass, p8asm_sym.set_value, p8asm_sym.add, p8asm_sym.start, p8asm.define_label, p8asm.define_begin, p8asm.define_end
%overlay 20, p8asm.directive, p8asm.data_list, p8asm.assignment, p8asm.set_address, p8asm.in_proc_unsaid, p8asm.directive_ahead, p8asm.macro_call, p8asm.anonymous_label, p8asm_sym.get_name, p8asm_sym.child, p8asm_sym.set_child, p8asm_sym.section_of, p8asm_sym.set_section, p8asm_sym.kept_len, p8asm_sym.kept_next, p8asm_sym.first
%overlay 21, p8asm.inner_definition, p8asm.no_such_operand, p8asm.text_here, p8asm.text_item, p8asm.counted_text, p8asm.fill, p8asm.align, p8asm.filename_here, p8asm.include, p8asm.binary, p8asm.cpu, p8asm.encoding, p8asm.text_to_name, p8asm.if_begin, p8asm.condition_value, p8asm.if_else, p8asm.if_end, p8asm.label_passed, p8asm.skipped_line, p8asm.format_here, p8asm.format_item, p8asm.decimal, p8asm.conditional_error
%overlay 22, p8asm.procs_used, p8asm.block_begin, p8asm.struct_begin, p8asm.struct_end, p8asm.block_end, p8asm.hidden, p8asm.proc_begin, p8asm.proc_end, p8asm.omitted_line, p8asm.no_macro, p8asm.macro_define, p8asm.keep, p8asm.capture_line, p8asm.end_expansion, p8asm.parameter_named, p8asm.macro_line, p8asm_sym.keep_line, p8asm_sym.keep_end, p8asm_sym.kept_char, p8asm_sym.next
%overlay 23, p8asm.section_named, p8asm.section_begin, p8asm.section_end, p8asm.section_place, p8asm.sections_end

nk_asm_platform {
    %option ignore_unused

    const ubyte XRAM_PAGES = 0      ; (the Picocomputer's: the text has its own memory here)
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
