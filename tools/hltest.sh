#!/bin/sh
#
# make test-hl-c64: the colours of C and assembler sources on the C64
# Ultimate (the build with the control agent).  SpeedStudio opens a
# source; the colour RAM of some of its rows is read and compared with
# what the highlighter gives in the dark theme: comments 12 (c), strings
# 5, numbers 14 (e), keywords 8, types 3, directives 4, the rest 15 (f).
#
# Environment: as tools/agenttest.sh (NKD_DIR, NK_HOST, NK_PORT, TIMEOUT).
# It leaves /USB0/nkhl.d81 mounted on drive A.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-120}
OUT=build/hl
PROGRAM=build/c64-agent/speedstudio

[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
mkdir -p "$OUT"

# $1 the source here, $2 its name on the disk, $3 a text to wait for;
# then pairs of a row of the text (from 1) and the colours of its first
# characters, a hexadecimal digit each
one() {
    source=$1 name=$2 wait=$3
    shift 3
    python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" "$source" "$name" <<'PY' || return 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
out = sys.argv[2]
conf = f"host={sys.argv[3]}\nport={sys.argv[4]}\nclient=c64\ntarget=c64p8c\nmain={sys.argv[6]}\nopen={sys.argv[6]}\ntheme=0\n"
open(out + "/nk.conf", "wb").write(nkproto.to_client(conf.encode(), nkproto.CHARSET_OSCII))
open(out + "/source.seq", "wb").write(nkproto.to_client(open(sys.argv[5], "rb").read(), nkproto.CHARSET_OSCII))
PY
    c1541 -format "nkhl,01" d81 "$OUT/nkhl.d81" -write $PROGRAM.prg speedstudio -write $PROGRAM.non speedstudio.non \
        -write "$OUT/nk.conf" "nk.conf,s" -write "$OUT/source.seq" "$name,s" > /dev/null || return 1
    c64u drives unmount a > /dev/null 2>&1
    c64u fs upload "$OUT/nkhl.d81" /USB0/nkhl.d81 > /dev/null || return 1
    c64u drives mount a /USB0/nkhl.d81 --type d81 --mode readwrite > /dev/null || return 1
    sleep 3
    c64u runners run-prg-upload $PROGRAM.prg > /dev/null || return 1
    printf 'wait %s\nscreen\n' "$wait" > "$OUT/script.nkctl"
    python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" "$OUT/script.nkctl" > "$OUT/screen.txt" || return 1
    sleep 1
    # the colour RAM: 25 rows of 40, the low four bits of each byte
    for part in 0 1 2 3 4 5 6 7; do
        c64u machine read-mem "$(printf '%04x' $((0xd800 + part * 128)))" --length 128 2>/dev/null
    done | python3 -c '
import re, sys
nibbles = ""
for line in sys.stdin:
    m = re.match(r"[0-9A-Fa-f]{4}:((?: +[0-9A-Fa-f]{2})+)", line)
    if m:
        nibbles += "".join(x[1].lower() for x in m.group(1).split())
for row in range(25):
    print(nibbles[row * 40:row * 40 + 40])
' > "$OUT/colours.txt"
    failed=0
    while [ $# -ge 2 ]; do
        # (the text's first row is the screen's third, its first column the second)
        got=$(sed -n "$(($1 + 2))p" "$OUT/colours.txt" | cut -c2-$((1 + ${#2})))
        if [ "$got" = "$2" ]; then
            echo "ok: $name row $1: $2"
        else
            echo "FAILED: $name row $1: $got, not $2"
            failed=1
        fi
        shift 2
    done
    return $failed
}

FAILED=0
# chello.c: row 1 a comment (its first cell is the cursor's); row 2 "#include <stdio.h>"; row 4 "static
# const char *who[] = { "cc65", ...": keyword, type, type, plain, string;
# row 6 "int main(void)"; row 10 "    for (i = 0; i < 2; ++i) {"
one test/lang/chello.c chello.c "int main" \
    1 fccccccc \
    2 44444444f \
    4 888888f33333f3333f \
    6 333f \
    10 ffff888ff \
    || FAILED=1
# ahello.asm: row 2 a comment; row 3 "        * = $0801": a number; row 4
# "        .word next, 10"; row 10 "start   ldx #0"
one test/lang/ahello.asm ahello.asm "start   ldx" \
    2 cccccccc \
    3 ffffffffffffeeeee \
    4 ffffffff44444fffff \
    10 ffffffff888ffe \
    || FAILED=1
[ $FAILED -eq 0 ] && echo "ok: the colours" || { echo "FAILED"; cat "$OUT/colours.txt"; }
exit $FAILED
