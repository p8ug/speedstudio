;
; nk's syntax highlighter for the editor (uilib's README, "Syntax
; highlighting"): Prog8, C and assembler, for every machine.  The text's
; name says which (wanted()): .p8; .c and .h; .asm, .s and .a.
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
; The colours are a set for each of nk's themes (speedstudio_platform.theme_set()
; calls use()): comments are the quiet ones.
;
; In C a comment is // to the end of the line (and /* */), not ";";
; #include and its kind are directives; $ and % begin no number.  In
; assembler .byte and !byte (acme) are directives, the instructions the
; keywords (in either case), and a, x, y after a comma stay plain.
;
; Only a text whose name ends so is coloured (main.name): nk.conf and
; other texts stay plain, and every text when the setting is off (on).
;
; The editor gives a line in pieces (left of the window, in it, right of
; it).  A word or a number that a piece cuts in two stays plain in its
; second half; the rest goes on from the state.
;
uilib_highlight {
    %option ignore_unused

    const bool ENABLED = true

    ; the setting (nk.conf: highlight): off, every text stays plain
    bool on = true

    ; the colours (the C64's sixteen, which are the X16's first) of each
    ; theme: on black, on light grey, on blue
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

    ; the text's language, from its name (wanted())
    const ubyte PLAIN = 0
    const ubyte PROG8 = 1
    const ubyte C = 2
    const ubyte ASM = 3
    ubyte language

    ; the state.  Only IN_BLOCK lasts past the end of a line.
    const ubyte IN_BLOCK = $01      ; in a /* comment
    const ubyte IN_LINE = $02       ; in a ; comment
    const ubyte IN_STRING = $04     ; in a string, or
    const ubyte IN_CHAR = $08       ; in a character ('), with IN_STRING
    const ubyte IN_WORD = $10       ; in a word that the piece before began
    const ubyte STAR = $20          ; in a /* comment, after a *
    const ubyte SLASH = $40         ; after a / that ended the piece before

    ; _ and \ as the text has them: at their ASCII codes in ISO and with
    ; the C64's OSCII font, which is not where PETSCII has them
    const ubyte UNDERSCORE = $5f
    const ubyte BACKSLASH = $5c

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
                if c == BACKSLASH and i + 1 < n {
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
                    if language != C {
                        state |= IN_LINE
                        continue
                    }
                }
                '#', '.', '!' -> {
                    ; C's #include, the assemblers' .byte and !byte
                    if j < n and is_letter(text[j]) and ((c == '#' and language == C) or (c != '#' and language == ASM)) {
                        colour = DIRECTIVE
                        while j < n and is_word(text[j])
                            j++
                    }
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
                    } else if text[j] == '/' and language == C {
                        state |= IN_LINE
                        continue
                    }
                }
                '$' -> {
                    if language != C and j < n and is_hex(text[j]) {
                        colour = NUMBER
                        while j < n and (is_hex(text[j]) or text[j] == UNDERSCORE)
                            j++
                    }
                }
                '%', '@' -> {
                    if j < n and language != C {
                        if c == '%' and (text[j] == '0' or text[j] == '1') {
                            colour = NUMBER
                            while j < n and (text[j] == '0' or text[j] == '1' or text[j] == UNDERSCORE)
                                j++
                        } else if is_letter(text[j]) and language == PROG8 {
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
                            colour = highlight_words.colour(text + i, j - i)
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

    ; sync()'s marks: the state at each whole kilobyte of the text, so
    ; that it reads a kilobyte at most as long as the text is the one of
    ; marks_changes (uilib_store.changes counts every change, also a
    ; text that is read).  A mark has the state in its low four bits and
    ; the character before in the next two (BEFORE_...).
    const ubyte MARKS = 63              ; a text of up to 64 KB
    ubyte[MARKS] marks
    ubyte marks_count                   ; how many are right
    uword marks_changes = $ffff
    const ubyte BEFORE_SLASH = $10
    const ubyte BEFORE_STAR = $20
    const ubyte BEFORE_BACKSLASH = $30

    ; the state the line at position starts in: whether it is in a /*
    ; comment, from the text before it: read from the last mark before
    ; position that is right, and from the start after a change.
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
        if marks_changes != uilib_store.changes {
            marks_count = 0
            marks_changes = uilib_store.changes
        }
        i = min(msb(position) >> 2, marks_count)
        if i != 0 {
            at = mkword(i << 2, 0)
            c = marks[i - 1]
            state = c & $0f
            when c & $30 {
                BEFORE_SLASH -> before = '/'
                BEFORE_STAR -> before = '*'
                BEFORE_BACKSLASH -> before = BACKSLASH
            }
        }
        while at < position {
            if lsb(at) == 0 and msb(at) & 3 == 0 and msb(at) >> 2 > marks_count {
                ; a kilobyte further than the marks go
                c = state
                when before {
                    '/' -> c |= BEFORE_SLASH
                    '*' -> c |= BEFORE_STAR
                    BACKSLASH -> c |= BEFORE_BACKSLASH
                }
                marks[marks_count] = c
                marks_count++
            }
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
                        ';' -> {
                            if language != C
                                state = IN_LINE
                        }
                        '/' -> {
                            if before == '/' and language == C
                                state = IN_LINE
                        }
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
                    if before == BACKSLASH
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

    ; whether the text is one to colour, and its language: by the ending
    ; of its name, in either case
    sub wanted() -> bool {
        language = PLAIN
        if not on
            return false
        ubyte length = strings.length(main.name)
        ubyte dot = length
        while dot != 0 and main.name[dot - 1] != '.'
            dot--
        if dot == 0
            return false
        ubyte a = uilib.fold_case(main.name[dot])
        when length - dot {
            1 -> {
                if a == 'c' or a == 'h'
                    language = C
                else if a == 's' or a == 'a'
                    language = ASM
            }
            2 -> {
                if a == 'p' and main.name[dot + 1] == '8'
                    language = PROG8
            }
            3 -> {
                if a == 'a' and uilib.fold_case(main.name[dot + 1]) == 's' and uilib.fold_case(main.name[dot + 2]) == 'm'
                    language = ASM
            }
        }
        return language != PLAIN
    }

    sub is_letter(ubyte c) -> bool {
        return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or c == UNDERSCORE
    }

    sub is_word(ubyte c) -> bool {
        return is_letter(c) or (c >= '0' and c <= '9')
    }

    sub is_hex(ubyte c) -> bool {
        return (c >= '0' and c <= '9') or (c >= 'a' and c <= 'f') or (c >= 'A' and c <= 'F')
    }
}

; The words that get a colour.  A block of its own, wholly in an overlay
; with the lists themselves (overlay_data): only its own code reads them.
highlight_words {
    %option ignore_unused
    %option overlay_data

    ; each word ends with a space
    str keywords = "sub asmsub extsub inline if else when for in to downto step while do until repeat unroll break continue return goto defer and or not xor as void alias struct true false "
    str types = "ubyte byte uword word long float bool str pointer const "
    str c_keywords = "if else for while do switch case default break continue return goto sizeof typedef struct union enum static extern register "
    str c_types = "void char short int long unsigned signed float double const volatile "
    ; the 6502's instructions, and the 65C02's
    str instructions = "adc and asl bcc bcs beq bit bmi bne bpl brk bvc bvs clc cld cli clv cmp cpx cpy dec dex dey eor inc inx iny jmp jsr lda ldx ldy lsr nop ora pha php pla plp rol ror rti rts sbc sec sed sei sta stx sty tax tay tsx txa txs tya "
    str instructions_c02 = "bra phx phy plx ply stz trb tsb "
    const ubyte LONGEST = 8         ; (continue, unsigned, volatile, register)

    ; the colour of a word: a keyword's, a type's, or plain
    ubyte[LONGEST] folded
    sub colour(pointer name, ubyte length) -> ubyte {
        if length > LONGEST
            return uilib.edit_plain
        when uilib_highlight.language {
            uilib_highlight.C -> {
                if listed(c_keywords, name, length)
                    return uilib_highlight.KEYWORD
                if listed(c_types, name, length)
                    return uilib_highlight.TYPE
            }
            uilib_highlight.ASM -> {
                ; in either case
                if length == 3 {
                    folded[0] = uilib.fold_case(name[0])
                    folded[1] = uilib.fold_case(name[1])
                    folded[2] = uilib.fold_case(name[2])
                    if listed(instructions, &folded, 3) or listed(instructions_c02, &folded, 3)
                        return uilib_highlight.KEYWORD
                }
            }
            else -> {
                if listed(keywords, name, length)
                    return uilib_highlight.KEYWORD
                if listed(types, name, length)
                    return uilib_highlight.TYPE
            }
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
