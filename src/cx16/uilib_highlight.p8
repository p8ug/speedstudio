;
; nk's syntax highlighter for the editor (uilib's README, "Syntax
; highlighting"): Prog8.  It is in src/cx16, so only the X16's nk has it;
; the C64's gets uilib's own, which does nothing.
;
; What gets a colour:
;   ; ...            a comment to the end of the line
;   /* ... */        a comment over lines: the one thing that the state
;                    carries from a line to the next
;   "..." and 'x'    strings and characters (to the end of the line)
;   12  $ff  %1010   numbers
;   %import  @zp     directives and tags
;   sub if for ...   keywords, and the types (and const) in a colour of
;                    their own
;
; The colours are a set for each of nk's themes (nk_platform.theme_set()
; calls use()): comments are the quiet ones.
;
; Only a text whose name ends in ".p8" is coloured (main.name): nk.conf
; and other texts stay plain.
;
; The editor gives a line in pieces (left of the window, in it, right of
; it).  A word or a number that a piece cuts in two stays plain in its
; second half; the rest goes on from the state.
;
uilib_highlight {
    %option ignore_unused

    const bool ENABLED = true

    ; the colours (the X16's palette) of each theme: on black, on light
    ; grey, on blue
    ;                        dark  light  blue
    ubyte[3] comments =     [12,   12,    14]   ; grey, grey, light blue
    ubyte[3] strings_ =     [5,    5,     7]    ; green, green, yellow
    ubyte[3] numbers =      [14,   2,     3]    ; light blue, red, cyan
    ubyte[3] keywords_ =    [8,    6,     1]    ; orange, blue, white
    ubyte[3] types_ =       [3,    4,     13]   ; cyan, purple, light green
    ubyte[3] directives =   [4,    9,     10]   ; purple, brown, light red

    ; the ones in use
    ubyte COMMENT = 12
    ubyte STRING = 5
    ubyte NUMBER = 14
    ubyte KEYWORD = 8
    ubyte TYPE = 3
    ubyte DIRECTIVE = 4

    sub use(ubyte theme) {
        COMMENT = comments[theme]
        STRING = strings_[theme]
        NUMBER = numbers[theme]
        KEYWORD = keywords_[theme]
        TYPE = types_[theme]
        DIRECTIVE = directives[theme]
    }

    ; the state.  Only IN_BLOCK lasts past the end of a line.
    const ubyte IN_BLOCK = $01      ; in a /* comment
    const ubyte IN_LINE = $02       ; in a ; comment
    const ubyte IN_STRING = $04     ; in a string, or
    const ubyte IN_CHAR = $08       ; in a character ('), with IN_STRING
    const ubyte IN_WORD = $10       ; in a word that the piece before began
    const ubyte STAR = $20          ; in a /* comment, after a *
    const ubyte SLASH = $40         ; after a / that ended the piece before

    ; each word ends with a space
    str keywords = "sub asmsub extsub inline if else when for in to downto step while do until repeat unroll break continue return goto defer and or not xor as void alias struct true false "
    str types = "ubyte byte uword word long float bool str pointer const "
    const ubyte LONGEST = 8         ; (continue)

    sub row(ubyte state, pointer text, ubyte n, bool line_end, pointer colours) -> ubyte {
        ubyte i = 0
        ubyte j
        ubyte c
        ubyte colour
        if not wanted() {
            while i < n {
                colours[i] = uilib.edit_plain
                i++
            }
            return 0
        }
        while i < n {
            c = text[i]
            if state & IN_BLOCK != 0 {
                colours[i] = COMMENT
                if c == '/' and state & STAR != 0
                    state = 0
                else if c == '*'
                    state |= STAR
                else
                    state &= ~STAR
                i++
                continue
            }
            if state & IN_LINE != 0 {
                colours[i] = COMMENT
                i++
                continue
            }
            if state & IN_STRING != 0 {
                colours[i] = STRING
                if c == '\\' and i + 1 < n {
                    ; an escaped character, a quote too
                    i++
                    colours[i] = STRING
                } else if c == (if state & IN_CHAR != 0 '\'' else '"')
                    state &= ~(IN_STRING | IN_CHAR)
                i++
                continue
            }
            if state & SLASH != 0 {
                state &= ~SLASH
                if c == '*' {
                    colours[i] = COMMENT
                    state |= IN_BLOCK
                    i++
                    continue
                }
            }
            if state & IN_WORD != 0 {
                if is_word(c) {
                    colours[i] = uilib.edit_plain
                    i++
                    continue
                }
                state &= ~IN_WORD
            }

            ; nothing begun: what begins here?
            colour = uilib.edit_plain
            j = i + 1
            when c {
                ';' -> {
                    state |= IN_LINE
                    continue
                }
                '"' -> {
                    state |= IN_STRING
                    colour = STRING
                }
                '\'' -> {
                    state |= IN_STRING | IN_CHAR
                    colour = STRING
                }
                '/' -> {
                    if j == n {
                        if not line_end
                            state |= SLASH
                    } else if text[j] == '*' {
                        state |= IN_BLOCK
                        colour = COMMENT
                        j++
                    }
                }
                '$' -> {
                    if j < n and is_hex(text[j]) {
                        colour = NUMBER
                        while j < n and (is_hex(text[j]) or text[j] == '_')
                            j++
                    }
                }
                '%', '@' -> {
                    if j < n {
                        if c == '%' and (text[j] == '0' or text[j] == '1') {
                            colour = NUMBER
                            while j < n and (text[j] == '0' or text[j] == '1' or text[j] == '_')
                                j++
                        } else if is_letter(text[j]) {
                            colour = DIRECTIVE
                            while j < n and is_word(text[j])
                                j++
                        }
                    }
                }
                else -> {
                    if c >= '0' and c <= '9' {
                        colour = NUMBER
                        while j < n and (is_word(text[j]) or text[j] == '.')
                            j++
                    } else if is_letter(c) {
                        while j < n and is_word(text[j])
                            j++
                        if j == n and not line_end
                            state |= IN_WORD        ; cut: it stays plain
                        else
                            colour = word_colour(text + i, j - i)
                    }
                }
            }
            while i < j {
                colours[i] = colour
                i++
            }
        }
        if line_end
            state &= IN_BLOCK
        return state
    }

    ; the state the line at position starts in: whether it is in a /*
    ; comment, from all of the text before it
    sub sync(uword position) -> ubyte {
        ubyte[64] piece
        uword at = 0
        ubyte state = 0
        ubyte before = 0        ; the character before, 0 after a line's end
        ubyte count
        ubyte i
        ubyte c
        if not wanted()
            return 0
        while at < position {
            count = 64
            if position - at < 64
                count = lsb(position - at)
            void uilib_store.copy_out(at, count, &piece)
            for i in 0 to count - 1 {
                c = piece[i]
                if c == uilib_store.eol {
                    state &= IN_BLOCK
                    c = 0
                } else if state == 0 {
                    when c {
                        ';' -> state = IN_LINE
                        '"' -> state = IN_STRING
                        '\'' -> state = IN_STRING | IN_CHAR
                        '*' -> {
                            if before == '/'
                                state = IN_BLOCK
                            c = 0       ; (not the * of an end)
                        }
                    }
                } else if state == IN_BLOCK {
                    if c == '/' and before == '*'
                        state = 0
                } else if state & IN_STRING != 0 {
                    if before == '\\'
                        c = 0           ; an escaped character
                    else if c == (if state & IN_CHAR != 0 '\'' else '"')
                        state = 0
                }
                before = c
            }
            at += count
        }
        return state
    }

    ; whether the text is one to colour: its name ends in ".p8"
    sub wanted() -> bool {
        ubyte length = strings.length(main.name)
        if length < 3
            return false
        return main.name[length - 3] == '.' and main.name[length - 2] == 'p' and main.name[length - 1] == '8'
    }

    sub is_letter(ubyte c) -> bool {
        return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or c == '_'
    }

    sub is_word(ubyte c) -> bool {
        return is_letter(c) or (c >= '0' and c <= '9')
    }

    sub is_hex(ubyte c) -> bool {
        return (c >= '0' and c <= '9') or (c >= 'a' and c <= 'f') or (c >= 'A' and c <= 'F')
    }

    ; the colour of a word: a keyword's, a type's, or plain
    sub word_colour(pointer name, ubyte length) -> ubyte {
        if length <= LONGEST {
            if listed(keywords, name, length)
                return KEYWORD
            if listed(types, name, length)
                return TYPE
        }
        return uilib.edit_plain
    }

    ; whether the word is in a list of words that each end with a space
    sub listed(str list, pointer name, ubyte length) -> bool {
        ubyte at = 0
        ubyte k
        ubyte first = name[0]
        while list[at] != 0 {
            if list[at] == first {
                k = 1
                while k < length and list[at + k] == name[k]
                    k++
                if k == length and list[at + k] == ' '
                    return true
            }
            while list[at] != ' '
                at++
            at++
        }
        return false
    }
}
