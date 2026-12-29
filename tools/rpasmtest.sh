#!/bin/sh
#
# make test-rp6502-asm: SpeedStudio's test build with the assembler
# (build/rp6502-asm/speedstudio.rp6502) in rp6502-emu.  Each source of
# test/asm/src is opened (nk.conf's open=, and .asm=local for the
# assembler; target=local for wrong.asm) and built with F5, with no
# server; the ROM file it writes must have the bytes that 64tass makes
# of the source, and hello's must print its line when it is run.
# wrong.asm must give its errors (a name without a value is said only
# once the other mistakes are gone: p8asm's README).  Then sources of 500 lines are timed
# (code, labels, data): tools/rpasmtest.py prints the frames.
#
# tools/rpasmtest.sh hw: on a machine (RP6502_HOST, RP6502_KEY,
# RP6502_PY as for tools/rpsstest.sh; RP6502_ASMDIR, the directory
# there: nkasm).  hello.asm is opened by nk.conf, F5 builds it and
# CTRL-R builds it again and runs it: the ROM file's length in the
# directory's list and the program's line on the console say yes.  The
# sources stay there, to try by hand.
#
ROM=${ROM:-build/rp6502-asm/speedstudio.rp6502}
OUT=build/rpasm

if [ "$1" = hw ]; then
    RP6502_PY=${RP6502_PY:-$(command -v rp6502.py)}
    DIR=${RP6502_ASMDIR:-nkasm}
    [ -n "$RP6502_HOST" ] || { echo "set RP6502_HOST to the machine's address"; exit 1; }
    [ -f "$RP6502_PY" ] || { echo "set RP6502_PY to the SDK's rp6502.py"; exit 1; }
    mkdir -p "$OUT/hw"
    cp "$ROM" test/asm/src/* "$OUT/hw/"
    printf '.asm=local\nopen=hello.asm\n' > "$OUT/hw/nk.conf"
    term() {
        python3 tools/rpterm.py "$RP6502_PY" "$RP6502_HOST" "$RP6502_KEY" "$@" | tr -d '\r' |
            LC_ALL=C sed -e 's/'"$(printf '\033')"'[^a-zA-Z]*[a-zA-Z]//g'
    }
    term "cd /|2" "mkdir $DIR|2" "unlink $DIR/hello.rp6502|2" > "$OUT/hw/term0.txt"
    ( cd "$OUT/hw" && python3 "$RP6502_PY" upload -d "$RP6502_HOST" -k "$RP6502_KEY" -w "$DIR" \
        nk.conf hello.asm parts.asm defs.inc wrong.asm speedstudio.rp6502 ) || exit 1
    # F5, a key for "press a key"; CTRL-R
    term "cd /$DIR|2" "load speedstudio.rp6502|7" 'keys:\x1b[15~|6' 'keys:\r|3' 'keys:\x12|10' "dir|3" "cd /|2" > "$OUT/hw/term.txt"
    if grep -q "^ *116 hello.rp6502" "$OUT/hw/term.txt" && grep -q "assembled on the machine" "$OUT/hw/term.txt"; then
        echo "ok: the machine assembled hello.asm (hello.rp6502, 116 bytes), and Run started it"
        exit 0
    fi
    echo "hello.rp6502 was not written as expected, or Run did not start it:"
    sed -n '/load speedstudio/,$p' "$OUT/hw/term.txt" | LC_ALL=C cat -v
    exit 1
fi

UICTL=$(p8lib srcdirs -target rp6502 2>/dev/null | tr ':' '\n' | grep 'uilib.*/src$' | head -1)/../tools/uictl.py
[ -f "$UICTL" ] || { echo "no uictl.py in uilib's clone"; exit 1; }
mkdir -p "$OUT"
cp test/asm/src/* "$OUT/"

# sources of 500 lines: instructions; a label every ten; a line of data
# every other
python3 - "$OUT" <<'PY'
import random, sys
def gen(name, labels_every, data_every):
    random.seed(1)
    lines = ["        * = $0200", "start   ldx #0"]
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

# the bytes of the chunk at $0200 and what follows it, without the
# lines of text and the reset vector's chunk
image() {
    python3 - "$1" <<'PY'
import re, sys
data = open(sys.argv[1], "rb").read()
at = 0
out = b""
while at < len(data):
    end = data.index(b"\n", at)
    line = data[at:end].decode("latin1").strip()
    at = end + 1
    m = re.match(r"\$([0-9a-fA-F]+) \$([0-9a-fA-F]+) \$([0-9a-fA-F]+)$", line)
    if m:
        count = int(m.group(2), 16)
        if int(m.group(1), 16) != 0xFFFC:
            out += data[at:at + count]
        at += count
sys.stdout.buffer.write(out)
PY
}

FAILED=0
for name in hello parts code500 lab500 data500; do
    printf '.asm=local\nopen=%s.asm\n' $name > "$OUT/nk.conf"
    printf 'wait start\nkey f5\ntime press a key\nscreen\nkey return\n' > "$OUT/build.uictl"
    rm -f "$OUT/out/$name.rp6502"
    python3 tools/rpasmtest.py "$UICTL" "$ROM" "$OUT/build.uictl" --timeout 120 --out "$OUT/out" \
        "$OUT/nk.conf" "$OUT/$name.asm" "$OUT/defs.inc" > "$OUT/$name.txt" 2>&1
    64tass --mw65c02 --nostart -q -o "$OUT/$name.bin" "$OUT/$name.asm" || exit 1
    if [ -f "$OUT/out/$name.rp6502" ] && image "$OUT/out/$name.rp6502" | cmp -s - "$OUT/$name.bin"; then
        echo "ok: $name.asm, $(wc -c < "$OUT/$name.bin" | tr -d ' ') bytes as 64tass's; $(grep '^time' "$OUT/$name.txt" | sed 's/ to .*//')"
    else
        echo "FAILED: $name.asm"; grep -v '^|  *|$' "$OUT/$name.txt" | tail -12
        FAILED=1
    fi
done

SAYS=$(cd "$OUT/out" && rp6502-emu --headless hello.rp6502 < /dev/null | tr -d '\r')
if [ "$SAYS" = "assembled on the machine" ]; then
    echo "ok: hello.rp6502 runs"
else
    echo "FAILED: hello.rp6502 said: $SAYS"; FAILED=1
fi

# the errors: in the build's window, and the first on the message row
printf 'target=local\nopen=wrong.asm\n' > "$OUT/nk.conf"
cat > "$OUT/build.uictl" <<'UI'
wait start
key f5
wait press a key
expect wrong.asm:5: ) expected
expect wrong.asm:6:
screen
key return
wait 1/2 5: ) expected
screen
UI
if python3 tools/rpasmtest.py "$UICTL" "$ROM" "$OUT/build.uictl" "$OUT/nk.conf" "$OUT/wrong.asm" > "$OUT/wrong.txt" 2>&1; then
    echo "ok: wrong.asm's errors:"; grep 'wrong.asm:\|^[0-9]/[0-9]' "$OUT/wrong.txt" | sort -u | sed 's/  *|*$//'
else
    echo "FAILED: wrong.asm"; grep -v '^|  *|$' "$OUT/wrong.txt" | tail -30; FAILED=1
fi
exit $FAILED
