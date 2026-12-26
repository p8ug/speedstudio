#!/bin/sh
#
# make test-cx16-asm: SpeedStudio's test build with the assembler for
# the Commander X16 (build/cx16-asm-agent/speedstudio.prg), on a machine
# with a Calypso.  Each source is opened by nk.conf (open=, and
# .asm=local for the assembler) and built with F5 through the control
# agent, with no server; the program file it writes must be the one
# that 64tass makes of the source.  Sources of 500 lines are timed
# (code, labels, data).  wrong.asm must give its errors, and Run
# (the Build menu's) must start hello16.prg, which saves the file "asmran".
#
# Needs ../prog8nkd (NKD_DIR) for nkctl, caly (which takes the
# Calypso's address from CALY), and this machine's address in NK_HOST
# (default: that of en0), which the agent connects to.  The files go to
# the SD card's root and stay there, to try by hand.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-120}
PROGRAM=build/cx16-asm-agent/speedstudio
OUT=build/asm-x16

[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
mkdir -p "$OUT/src" "$OUT/got"
cp test/asm/src/hello16.asm test/asm/src/parts.asm test/asm/src/defs.inc test/asm/src/wrong.asm test/asm/src/cpu816.asm "$OUT/src/"

# sources of 500 lines: instructions; a label every ten; a line of data
# every other (as tools/rpasmtest.sh has them, at the X16's address)
python3 - "$OUT/src" <<'PY'
import random, sys
def gen(name, labels_every, data_every):
    random.seed(1)
    lines = ["        * = $0801", "start   ldx #0"]
    for i in range(500):
        if labels_every and i % labels_every == 0:
            lines.append(f"l{i}")
        if data_every and i % data_every == 0:
            lines.append("        .byte 1, 2, 3, 4")
        else:
            lines.append(random.choice(["        lda #$12", "        sta $1234,x", "        inx",
                "        adc ($20),y", "        jsr start", "        lda start+3", "        cmp #<start", "        tay"]))
    lines.append("        rts")
    open(f"{sys.argv[1]}/{name}", "w").write("\n".join(lines) + "\n")
gen("code500.asm", 0, 0)
gen("lab500.asm", 10, 0)
gen("data500.asm", 0, 2)
PY

# the card's copies end their lines with CR: the X16 reads a line of an
# included file up to there
mkdir -p "$OUT/card"
for f in "$OUT"/src/*; do
    tr '\n' '\r' < "$f" > "$OUT/card/$(basename "$f")"
done
caly upload $PROGRAM.non "$OUT"/card/* > /dev/null || exit 1

# run LINE SOURCE SCRIPT: a script of nkctl with the source that nk.conf
# opens and its line for the target; each line of the output with the
# seconds since the start before it
run() {
    printf 'host=%s\rport=%s\rclient=cx16\r%s\ropen=%s\rmain=\rextra=\r' \
        "$NK_HOST" "$NK_PORT" "$1" "$2" > "$OUT/nk.conf"
    caly upload "$OUT/nk.conf" > /dev/null || return 1
    (sleep 2; caly run --hard $PROGRAM.prg > /dev/null) &
    PYTHONUNBUFFERED=1 python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" "$3" 2>&1 |
        python3 -c '
import sys, time
start = time.time()
for line in sys.stdin:
    sys.stdout.write("%8.2f %s" % (time.time() - start, line))
    sys.stdout.flush()'
}

FAILED=0
for name in hello16 parts cpu816 code500 lab500 data500; do
    # ("info" prints a line: the build's time is between the two)
    printf 'wait F5 Build\ninfo\nkey f5\nwait press a key\ninfo\nscreen\nkey return\n' > "$OUT/build.nkctl"
    rm -f "$OUT/got/$name.prg"
    run .asm=local $name.asm "$OUT/build.nkctl" > "$OUT/$name.txt"
    sleep 2
    caly download $name.prg --into "$OUT/got/" > /dev/null 2>&1
    64tass --mw65c02 -q -o "$OUT/$name.prg" "$OUT/src/$name.asm" || exit 1
    if cmp -s "$OUT/got/$name.prg" "$OUT/$name.prg"; then
        SECONDS_=$(awk '/status/ { if (n++) printf "%.1f", $1 - first; else first = $1 }' "$OUT/$name.txt")
        echo "ok: $name.asm, $(wc -c < "$OUT/$name.prg" | tr -d ' ') bytes as 64tass's; $SECONDS_ s"
    else
        echo "FAILED: $name.asm"; grep -v '|  *|$' "$OUT/$name.txt" | tail -12
        FAILED=1
    fi
done

# the errors: in the build's window, and the first on the message row
cat > "$OUT/wrong.nkctl" <<'NK'
wait F5 Build
key f5
wait press a key
expect wrong.asm:5: ) expected
expect wrong.asm:6:
screen
key return
wait 1/2 5: ) expected
screen
NK
run target=local wrong.asm "$OUT/wrong.nkctl" > "$OUT/wrong.txt"
if ! grep -q "nkctl: .* line " "$OUT/wrong.txt" && grep -q "1/2 5: ) expected" "$OUT/wrong.txt"; then
    echo "ok: wrong.asm's errors:"; grep 'wrong.asm:[0-9]\| [0-9]/[0-9] ' "$OUT/wrong.txt" | cut -c10- | sort -u | sed 's/  *|*$//'
else
    echo "FAILED: wrong.asm"; grep -v '|  *|$' "$OUT/wrong.txt" | tail -30; FAILED=1
fi

# Run: built again and started; the program saves its line as "asmran"
# (through the menu: the agent's keys have no CTRL on the X16)
printf 'wait F5 Build\nkey f8 right right right r\n' > "$OUT/run.nkctl"
run .asm=local hello16.asm "$OUT/run.nkctl" > "$OUT/run.txt"
sleep 8
rm -f "$OUT/got/asmran"
caly download asmran --into "$OUT/got/" > /dev/null 2>&1
# (a saved file has two bytes of address first)
if [ "$(tail -c +3 "$OUT/got/asmran" 2>/dev/null | tr '\r' '\n')" = "assembled on the machine" ]; then
    echo "ok: Run started hello16.prg"
else
    echo "FAILED: Run: no file asmran with the program's line"; grep -v '|  *|$' "$OUT/run.txt" | tail -8; FAILED=1
fi
exit $FAILED
