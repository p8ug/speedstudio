; The built-in assembler on the MEGA65 (make mega65-asm-only), first
; built 2026-12-25 as a trial: a build without the network
; (test/asmonly), since main memory has no room for the assembler beside
; mega-ip's part.  The file that is written is a program file: the
; address of its first byte and the bytes.  The 45GS02's instructions
; are in this build (p8asm_features.p8 here).
;
; The text's store is in overlays here already and extended memory (the
; attic RAM) is copied, never used in place, so nothing of the compiler's
; library is changed.  The names are in extended memory
; (p8asm_features.p8 here).  The assembler's overlays are 11 to 16; a
; call from one overlay into another copies 8 KB in and 8 KB back.
%import p8asm
%import diskio
%import xmem

; the assembler's own overlays (banks; a call from one into another is
; a copy).  11: SpeedStudio's part
%overlay 11, nk_asm, nk_asm_platform, p8asm_io.report, p8asm_sym.init_xmem
; 12: the pass's loop, a line of code or data, most of the expressions
%overlay 12, p8asm_expr.put, p8asm_expr.put_op, p8asm_expr.lookup, p8asm_expr.used, p8asm_expr.apply, p8asm_expr.eval, p8asm.run_pass, p8asm.next_line, p8asm.statement, p8asm.instruction_named, p8asm.operand, p8asm.byte_or_word, p8asm.one_byte, p8asm.indirect_here, p8asm.index_register, p8asm.rest_of_line, p8asm.assignment, p8asm.set_address
; 13: the other directives
%overlay 13, p8asm.directive, p8asm.data_list, p8asm.text_here, p8asm.text_item, p8asm.no_such_operand, p8asm.counted_text, p8asm.fill, p8asm.align, p8asm.filename_here, p8asm.include, p8asm.binary, p8asm.cpu, p8asm.encoding, p8asm.text_to_name, p8asm.inner_definition, p8asm.if_begin, p8asm.condition_value, p8asm.if_else, p8asm.if_end, p8asm.label_passed, p8asm.skipped_line, p8asm.format_here, p8asm.format_item, p8asm.decimal, p8asm.conditional_error
; 14: blocks, macros, sections, what runs once a pass
%overlay 14, p8asm_sym.keep_line, p8asm_sym.keep_end, p8asm_sym.kept_char, p8asm_sym.next, p8asm.assemble, p8asm.procs_used, p8asm.block_begin, p8asm.struct_begin, p8asm.struct_end, p8asm.block_end, p8asm.hidden, p8asm.proc_begin, p8asm.proc_end, p8asm.omitted_line, p8asm.no_macro, p8asm.macro_define, p8asm.keep, p8asm.capture_line, p8asm.end_expansion, p8asm.parameter_named, p8asm.macro_line, p8asm.section_named, p8asm.section_begin, p8asm.section_end, p8asm.section_place, p8asm.sections_end
; 15: what they all call (in main memory on the Picocomputer): emit, the
; labels, the names' table, the expressions' numbers and names, the
; source's lines and the program's bytes
%overlay 15, p8asm, p8asm_expr, p8asm_sym
; 16: the instructions' table, the source's lines and the program's bytes
%overlay 16, p8asm_ops, p8asm_io, p8asm_out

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
