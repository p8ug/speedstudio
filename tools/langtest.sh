#!/bin/sh
#
# make test-lang-c64: other languages than Prog8 through SpeedStudio on
# the C64 Ultimate (the build with the control agent).  For each case a
# disk with a source and an nk.conf that names its target: Build, and
# the program on the disk compared with the server's; Run, and the
# program's text looked for on the screen; then a source with an error,
# and the cursor at the error's line.
#
# The targets are nkd's own.  A toolchain that is not installed here skips
# its case.
#
# Environment: as tools/agenttest.sh (NKD_DIR, NK_HOST, NK_PORT, TIMEOUT);
# CASES (default "c tass tmpx acme oscar kind").  It leaves /USB0/nklang.d81 mounted.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-120}
CASES=${CASES:-c tass tmpx acme oscar kind}
OUT=build/lang
PROGRAM=build/c64-agent/speedstudio
LOG=$OUT/nkd.log

[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
mkdir -p "$OUT"

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

# start SpeedStudio with a disk of one source: $1 target, $2 the source
# here, $3 its name on the disk, $4 another line for nk.conf
start() {
    python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" "$1" "$2" "$3" "$4" <<'PY' || return 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
out = sys.argv[2]
conf = f"host={sys.argv[3]}\nport={sys.argv[4]}\nclient=c64\ntarget={sys.argv[5]}\nmain={sys.argv[7]}\nopen={sys.argv[7]}\n"
if sys.argv[8]:
    conf += sys.argv[8] + "\n"
open(out + "/nk.conf", "wb").write(nkproto.to_client(conf.encode(), nkproto.CHARSET_OSCII))
open(out + "/source.seq", "wb").write(nkproto.to_client(open(sys.argv[6], "rb").read(), nkproto.CHARSET_OSCII))
PY
    c1541 -format "nklang,01" d81 "$OUT/nklang.d81" -write $PROGRAM.prg speedstudio -write $PROGRAM.non speedstudio.non \
        -write "$OUT/nk.conf" "nk.conf,s" -write "$OUT/source.seq" "$3,s" > /dev/null || return 1
    c64u drives unmount a > /dev/null 2>&1
    c64u fs upload "$OUT/nklang.d81" /USB0/nklang.d81 > /dev/null || return 1
    c64u drives mount a /USB0/nklang.d81 --type d81 --mode readwrite > /dev/null || return 1
    sleep 3                     # the drive needs a moment after the mount
    c64u runners run-prg-upload $PROGRAM.prg > /dev/null || return 1
}

# a script of nkctl from the standard input
script() {
    cat > "$OUT/script.nkctl"
    python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" "$OUT/script.nkctl"
}

# the C64's screen as text (BASIC's, at $0400: after SpeedStudio)
screen() {
    c64u machine read-mem 0400 --length 480 2>/dev/null | python3 -c '
import re, sys
codes = []
for line in sys.stdin:
    m = re.match(r"[0-9A-Fa-f]{4}:((?: +[0-9A-Fa-f]{2})+)", line)
    if m:
        codes += [int(x, 16) for x in m.group(1).split()]
# (letters: the screen codes of both cases, in either character set)
text = "".join(chr(c + 96) if 1 <= c <= 26 else chr(c + 32) if 65 <= c <= 90 else chr(c) if 32 <= c < 64 else " " for c in codes)
for i in range(0, len(text), 40):
    if text[i:i + 40].strip():
        print(text[i:i + 40].rstrip())
'
}

# $1 the case, $2 target, $3 tool, $4 good source, $5 its name on the disk,
# $6 the program SpeedStudio writes, $7 a word of what the program prints,
# $8 the source with an error, $9 "line:" of the error (empty: not tried)
one() {
    command -v "$3" > /dev/null || { echo "skipped: $1 ($3 is not installed)"; return 0; }
    echo "== $1: $2, $5"
    : > "$OUT/built"
    start "$2" "$4" "$5" "" || { echo "FAILED: $1, the disk"; return 1; }
    # Build; then Run, which builds again and ends SpeedStudio (and the
    # script, with "nk closed the agent's connection"): the program
    # prints and ends in BASIC
    script <<EOF
wait $5
key f5
wait press a key
expect writing $6
screen
key return
absent not built
info
key ctrl-r
EOF
    sleep 25
    screen > "$OUT/screen.txt"
    if grep -qi "$7" "$OUT/screen.txt"; then
        echo "ok: Run, and the screen has \"$7\""
    else
        echo "FAILED: $1, Run: the screen has no \"$7\":"; cat "$OUT/screen.txt"; return 1
    fi
    c64u drives unmount a > /dev/null 2>&1
    c64u fs download /USB0/nklang.d81 "$OUT/back.d81" > /dev/null || return 1
    c1541 "$OUT/back.d81" -read "$6" "$OUT/built" > /dev/null 2>&1
    project=${5%.*}
    if cmp -s "$OUT/built" "$OUT/work"/*_"$2"_"$project"/"$6"; then
        echo "ok: $6 on the C64's disk is the server's ($(wc -c < "$OUT/built" | tr -d ' ') bytes)"
    else
        echo "FAILED: $1, $6 on the C64's disk is not the server's"; return 1
    fi

    # an error: the build fails, and the cursor goes to its line
    if [ -z "$9" ]; then
        echo "not tried: $1, the error's line "
        return 0
    fi
    start "$2" "$8" "$5" "" || { echo "FAILED: $1, the disk"; return 1; }
    script <<EOF || { echo "FAILED: $1, the error"; return 1; }
wait $5
key f5
wait press a key
screen
key return
expect 1/1 $9
screen
EOF
    echo "ok: $1, the error's line"
}

# the target by the file's ending: the settings say Prog8, a line of
# nk.conf says cl65 for .c; Run writes nk.conf again, with that line
kind() {
    command -v cl65 > /dev/null || { echo "skipped: the target by the ending (cl65 is not installed)"; return 0; }
    echo "== the target by the ending: c64p8c, .c=c64cl65, chello.c"
    start c64p8c test/lang/chello.c chello.c ".c=c64cl65" || { echo "FAILED: the disk"; return 1; }
    script <<EOF
wait chello.c
key f5
wait press a key
expect by cl65
key return
key ctrl-r
EOF
    grep -q "project chello for c64cl65" "$LOG" || { echo "FAILED: not built for c64cl65"; return 1; }
    sleep 25
    c64u drives unmount a > /dev/null 2>&1
    c64u fs download /USB0/nklang.d81 "$OUT/back.d81" > /dev/null || return 1
    c1541 "$OUT/back.d81" -read nk.conf,s "$OUT/conf.back" > /dev/null 2>&1
    if python3 -c "
import sys
sys.path.insert(0, '$NKD_DIR')
import nkproto
text = nkproto.to_host(open('$OUT/conf.back', 'rb').read(), nkproto.CHARSET_OSCII).decode()
sys.exit(0 if '.c=c64cl65' in text.split() else 1)"; then
        echo "ok: built for c64cl65, and nk.conf kept the line"
    else
        echo "FAILED: nk.conf lost the line .c=c64cl65"; return 1
    fi
}

FAILED=0
for case in $CASES; do
    case "$case" in
    c)    one "C (cl65)" c64cl65 cl65 test/lang/chello.c chello.c chello speedstudio test/lang/cbad.c 6: || FAILED=1 ;;
    tass) one "64tass" c64tass 64tass test/lang/ahello.asm ahello.asm ahello.prg assembler test/lang/abad.asm 5: || FAILED=1 ;;
    tmpx) one "tmpx" c64tmpx tmpx test/lang/ahello.asm ahello.asm ahello assembler test/lang/abad.asm 5: || FAILED=1 ;;
    acme) one "acme" c64acme acme test/lang/acme.a acme.a acme.prg assembler test/lang/acmebad.a 5: || FAILED=1 ;;
    oscar) one "C (oscar64)" c64oscar oscar64 test/lang/chello.c chello.c chello.prg speedstudio test/lang/cbad.c 6: || FAILED=1 ;;
    kind) kind || FAILED=1 ;;
    *)    echo "no such case: $case"; FAILED=1 ;;
    esac
done
sed 1d "$LOG" | grep -v "^nkd: target"
[ $FAILED -eq 0 ] && echo "ok: every case" || echo "FAILED"
exit $FAILED
