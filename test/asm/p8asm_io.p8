; p8asm's source and errors for SpeedStudio.  The file that is open in
; the editor is read from the editor's store (Build has saved it, so it
; is the disk's); another one (the main file when it is not the text, an
; included file) from the disk with diskio, which reads one file at a
; time: an included file closes the one that includes it, which is
; opened again afterwards and read up to the line where it was.  The
; store's text needs none of that: its place stays.
;
; An error goes to the build's list (build.error, kept in extended
; memory) and its log.
%import diskio
%import p8asm_line

p8asm_io {
    %option ignore_unused

    const ubyte DEPTH = 4           ; files inside each other
    const ubyte NAME_SIZE = 32
    ubyte[DEPTH * NAME_SIZE] names
    uword[DEPTH] lines              ; how many lines of each are read
    bool[DEPTH] stored              ; it is the editor's text
    ubyte depth
    bool ended                      ; the file that is read has no more lines
    bool disk_open

    ; the place in the editor's text
    ubyte s_chunk
    uword s_at
    bool s_cr                       ; the line before ended with a CR

    sub current() -> uword {
        return &names + depth * NAME_SIZE
    }

    ; the file of this depth from its start
    sub begin(str name) -> bool {
        void strings.ncopy(name, current(), NAME_SIZE - 1)
        lines[depth] = 0
        ended = false
        stored[depth] = strings.compare(name, main.name) == 0
        if stored[depth] {
            s_chunk = 0
            s_at = 0
            s_cr = false
            return true
        }
        disk_open = diskio.f_open(name)
        nk_asm_platform.disk_opened()
        return disk_open
    }

    sub shut() {
        if disk_open
            diskio.f_close()
        disk_open = false
    }

    ; Start to read a source file.  False when it cannot be read.
    sub open(str name) -> bool {
        shut()
        depth = 0
        return begin(name)
    }

    ; Go on with another file; at its end the lines of this one follow again.
    sub include(str name) -> bool {
        if depth == DEPTH - 1
            return false
        shut()
        depth++
        if begin(name)
            return true
        depth--
        resume()
        return false
    }

    ; the file of this depth again, at the line where it was left
    sub resume() {
        ended = false
        if stored[depth]
            return
        disk_open = diskio.f_open(current())
        nk_asm_platform.disk_opened()
        ended = not disk_open
        uword skip = lines[depth]
        while skip != 0 and not ended {
            if not nk_asm_platform.disk_line()
                ended = true
            skip--
        }
    }

    ; the next line of the editor's text; false at its end
    sub store_line() -> bool {
        ubyte length = 0
        bool any = false
        while s_chunk != uilib_store.chunks() {
            uword bytes
            uword count
            bytes, count = uilib_store.chunk_read(s_chunk)
            while s_at != count {
                ubyte c = @(bytes + s_at)
                s_at++
                if c == 10 and s_cr {
                    s_cr = false
                    continue
                }
                s_cr = c == 13
                if c == 10 or c == 13 {
                    p8asm_line.text[length] = 0
                    return true
                }
                any = true
                if length != 255 {
                    p8asm_line.text[length] = c
                    length++
                }
            }
            s_chunk++
            s_at = 0
        }
        p8asm_line.text[length] = 0
        return any
    }

    ; The next line into p8asm_line.text.  False when there is none.
    sub readline() -> bool {
        repeat {
            if ended {
                shut()
                if depth == 0
                    return false
                depth--
                resume()
                continue
            }
            if stored[depth] {
                if not store_line() {
                    ended = true
                    continue
                }
            } else {
                if not nk_asm_platform.disk_line() {
                    ended = true
                    continue
                }
            }
            lines[depth]++
            return true
        }
    }

    ; the pass is over
    sub close() {
        shut()
    }

    ; ---- a file of bytes (.binary) ----
    ubyte binary_byte
    ubyte[64] binary_buffer
    ubyte binary_have
    ubyte binary_at

    sub binary_open(str name) -> bool {
        shut()
        binary_have = 0
        binary_at = 0
        disk_open = diskio.f_open(name)
        if disk_open
            return true
        resume()
        return false
    }

    ; the next byte into binary_byte; false at the end
    sub binary_read() -> bool {
        if binary_at == binary_have {
            binary_have = lsb(diskio.f_read(binary_buffer, len(binary_buffer)))
            binary_at = 0
            if binary_have == 0
                return false
        }
        binary_byte = binary_buffer[binary_at]
        binary_at++
        return true
    }

    sub binary_close() {
        shut()
        resume()
    }

    ; ---- errors ----

    ; An error in the line that was read last: a line of the log
    ; ("name:line: message detail"), and one of the build's errors
    sub report(str message, str detail) {
        void strings.copy(current(), main.text)
        void strings.append(main.text, ":")
        void strings.append(main.text, conv.str_uw(lines[depth]))
        void strings.append(main.text, ": ")
        ubyte start = strings.length(main.text)
        ubyte length = start + strings.ncopy(message, &main.text + start, len(main.text) - start)
        if detail[0] != 0 and length < len(main.text) - 1 {
            main.text[length] = ' '
            length++
            void strings.ncopy(detail, &main.text + length, len(main.text) - length)
        }

        build.error_count++
        if build.error_kept < build.ERROR_MAX and (build.error_region != 0 or build.error_kept == 0) {
            build.error[0] = lsb(lines[depth])
            build.error[1] = msb(lines[depth])
            build.error[2] = 1
            void strings.ncopy(current(), build.error + build.ERROR_FILE, build.ERROR_TEXT - build.ERROR_FILE - 1)
            void strings.ncopy(&main.text + start, build.error + build.ERROR_TEXT, build.ERROR_SIZE - build.ERROR_TEXT - 1)
            if build.error_region != 0
                xmem.stash(build.error, build.error_region + build.error_kept as uword * build.ERROR_SIZE, build.ERROR_SIZE)
            build.error_kept++
        }
        build.say(main.text)
    }
}
