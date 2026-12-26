; The built-in assembler on the Picocomputer 6502 (make rp6502-asm): the
; overlays, the memory for the names, and the file that is written, its
; ROM file (chunks of bytes, each with its address, length and CRC-32 in
; a line of text before it, and the reset vector, which is the
; program's first address).  First built 2026-12-17.
;
; The overlays (8 KB each, read from the ROM file when another one is
; called, and again for the one that waits when the call returns: 12 ms
; each).  8 has the pass's loop over the lines and what a line of code
; or of data needs: the statement, the operand, the directives' choice,
; .byte, .word and .text, name = value, and most of the expressions.
; The loop has to be there: called from main memory with another
; overlay waiting above it (assemble's), each line read both.  What
; they all call is in main memory, which an overlay calls as it is:
; emit, the labels' definitions (and macro_call, which a line with a
; label alone asks first), the names' table, the line's own
; routines, the instructions' table and the expressions' numbers,
; texts and names (their texts made the overlay too long).  p8asm's
; blocks have "%option overlay_data": a message is in the overlay of
; the code that names it, and travels as a copy in p8asm_line.  9 has
; the other directives (.if, .fill, .include ...), 10 blocks, macros,
; sections and what runs once a pass: a line of those reads two
; overlays.
%import p8asm
%import math
%import diskio

%overlay 2, nk_asm, nk_asm_platform.setup, nk_asm_platform.names, nk_asm_platform.write, nk_asm_platform.chunk, p8asm_io.report
; out of main memory in this build, for the assembler's room there (the
; names' table, its variables and texts, and the editor's page slots):
%overlay 2, uilib_pagemem.init, uilib.init_platform, uilib_store.init, uilib_store.read_room, uilib_store.read_done
; (what only one overlay calls, by p8analyze: no call crosses for them)
%overlay 2, p8asm_sym.init, math.crc32, uilib_store.set_text_max, uilib_highlight.use, uilib_store.loaded
%overlay 3, uilib.control_at, uilib.label_next, uilib.out_mark
%overlay 6, uilib.text_byte
; (what runs once for a file or a pass)
%overlay 10, p8asm_io.begin, p8asm_io.resume, p8asm_out.begin
; what only overlay 10 or 9 calls, beside it (p8analyze overlays): the
; room for the page store's third slot
%overlay 10, p8asm_out.end, p8asm_sym.first, p8asm_sym.kept_len, p8asm_sym.section_of, p8asm.find_start
%overlay 9, p8asm_io.binary_read
%overlay 8, p8asm.directive_ahead, p8asm.emit_word, p8asm_io.close
; (and of uilib, for the same slot, after p8asm aaffedf)
%overlay 5, uilib.menu_item, uilib.menu_item_selectable
%overlay 6, uilib.text_use, uilib.text_view_keep, uilib.textview_close
%overlay 10, p8asm_sym.keep_line, p8asm_sym.keep_end, p8asm_sym.kept_char, p8asm_sym.next
%overlay 4, uilib.edit_select_key, uilib_store.undo
%overlay 6, uilib.textbuf_drop
%overlay 8, p8asm_expr.put, p8asm_expr.put_op, p8asm_expr.lookup, p8asm_expr.used, p8asm_expr.apply, p8asm_expr.eval, p8asm.run_pass, p8asm.next_line, p8asm.statement, p8asm.instruction_named, p8asm.operand, p8asm.byte_or_word, p8asm.one_byte, p8asm.indirect_here, p8asm.index_register, p8asm.rest_of_line, p8asm.directive, p8asm.data_list, p8asm.text_here, p8asm.text_item, p8asm.assignment, p8asm.set_address
%overlay 9, p8asm.no_such_operand, p8asm.counted_text, p8asm.fill, p8asm.align, p8asm.filename_here, p8asm.include, p8asm.binary, p8asm.cpu, p8asm.encoding, p8asm.text_to_name, p8asm.inner_definition, p8asm.if_begin, p8asm.condition_value, p8asm.if_else, p8asm.if_end, p8asm.label_passed, p8asm.skipped_line, p8asm.format_here, p8asm.format_item, p8asm.decimal, p8asm.conditional_error
%overlay 10, p8asm.assemble, p8asm.procs_used, p8asm.block_begin, p8asm.struct_begin, p8asm.struct_end, p8asm.block_end, p8asm.hidden, p8asm.proc_begin, p8asm.proc_end, p8asm.omitted_line, p8asm.no_macro, p8asm.macro_define, p8asm.keep, p8asm.capture_line, p8asm.end_expansion, p8asm.parameter_named, p8asm.macro_line, p8asm.section_named, p8asm.section_begin, p8asm.section_end, p8asm.section_place, p8asm.sections_end

nk_asm_platform {
    %option ignore_unused

    ; pages of XRAM that this build takes from the text's (uilib keeps
    ; the screen under menus and the log there, uilib_features.p8 here,
    ; which leaves main memory for the assembler)
    const ubyte XRAM_PAGES = 9
    ; the program's file has no address before its bytes
    const bool PRG = false
    ; (the F256's: a .pgz)
    const bool PGZ = false

    ; the memory for the names and the macros' lines
    const uword HEAP = 3328
    uword heap = memory("nk_asmheap", HEAP, 1)

    const uword CHUNK = 512         ; the bytes of one chunk of the ROM file

    ; at the program's start
    sub setup() {
    }

    ; before a build: the names' memory, empty
    sub names() -> bool {
        p8asm_sym.init(heap, HEAP)
        return true
    }

    ; a line of the open file of the disk into p8asm_line.text; false
    ; at its end (in main memory: p8asm_io calls it for every line)
    sub disk_line() -> bool {
        return not (diskio.f_readline(p8asm_line.text) == 0 and diskio.f_eof())
    }

    sub disk_opened() {
    }

    ; the program's bytes from the stream to the disk, as a ROM file of
    ; the source's name
    sub write(uword name) -> bool {
        ; (a name of the build's is OUT_NAME - 1 characters: 9 and .rp6502)
        uword file = build.out_names
        void strings.ncopy(name, file, 9)
        ubyte dot
        bool found
        dot, found = strings.rfind(file, '.')
        if found
            file[dot] = 0
        void strings.append(file, ".rp6502")
        long size = p8asm.end_address - p8asm.first_address
        build.say_size("writing ", file, size)
        if diskio.exists(file)
            diskio.delete(file)
        if not diskio.f_open_w(file) {
            build.say2("not written: ", diskio.status())
            return false
        }
        bool ok = diskio.f_write("#!RP6502\r\n", 10)
        uword address = p8asm.first_address
        long position = 0
        while ok and position < size {
            uword piece = CHUNK
            if size - position < CHUNK
                piece = lsw(size - position)
            void xstream.read(&build.out, position, build.payload, piece)
            ok = chunk(address, piece)
            address += piece
            position += piece
        }
        if ok {
            build.payload[0] = lsb(p8asm.first_address)
            build.payload[1] = msb(p8asm.first_address)
            ok = chunk($fffc, 2)
        }
        diskio.f_close_w()
        if not ok {
            build.say2("not written: ", diskio.status())
            return false
        }
        build.out_count = 1
        return true
    }

    ; count bytes of build.payload as a chunk for an address: the line
    ; "$address $length $crc" and the bytes
    sub chunk(uword address, uword count) -> bool {
        long crc = math.crc32(build.payload, count)
        void strings.copy("$", main.text)
        void strings.append(main.text, conv.str_uwhex(address))
        void strings.append(main.text, " $")
        void strings.append(main.text, conv.str_uwhex(count))
        void strings.append(main.text, " $")
        void strings.append(main.text, conv.str_ulhex(crc))
        void strings.append(main.text, "\r\n")
        if not diskio.f_write(main.text, strings.length(main.text))
            return false
        return diskio.f_write(build.payload, count)
    }
}
