#!/bin/sh
#
# make test-nk-rp6502: nk on a Picocomputer 6502 (build/rp6502/nk.rp6502)
# builds a program against nkd on this machine, and the program it wrote
# there is run.
#
#   RP6502_HOST   the machine's address (telnet; required), or its serial port
#   RP6502_KEY    its passkey
#   RP6502_PY     the SDK's rp6502.py (rp6502.py in the path)
#   RP6502_DIR    the directory there, made if it is not there (nk)
#   NKD_DIR       ../prog8nkd
#   NK_HOST       this machine's address (en0's); NK_PORT (8056)
#
# The files go with rp6502.py's upload, the lines of the monitor with
# tools/rpterm.py.  There is no way to fetch a file, so what says yes is
# the length of hello.rp6502 in the directory's list, which has to be the
# server's, and the line the program prints.  The machine's current
# directory is its root afterwards.
#
# make test-nk-rp6502-emu (the argument emu): in rp6502-emu, which has
# no network: nk reads nk.conf, and the file named behind it, and says
# that there is no network device.
#
ROM=build/rp6502/nk.rp6502
OUT=build/rpnk
SOURCE=${SOURCE:-test/auto/hello.p8}
mkdir -p "$OUT"

if [ "$1" = emu ]; then
    cp "$ROM" "$OUT/nk.rp6502"
    cd "$OUT" || exit 1
    printf 'host=first.example\nmain=hello.p8\n' > nk.conf
    printf 'host=second.example\nport=1234\nmain=hello.p8\n' > other.conf
    rp6502-emu --headless nk.rp6502 < /dev/null > emu1.txt 2>&1
    rp6502-emu --headless nk.rp6502 -- other.conf < /dev/null > emu2.txt 2>&1
    rp6502-emu --headless nk.rp6502 -- none.conf < /dev/null > emu3.txt 2>&1
    cat emu1.txt emu2.txt emu3.txt
    grep -q "connecting to first.example:8056" emu1.txt &&
        grep -q "no network device" emu1.txt &&
        grep -q "connecting to second.example:1234" emu2.txt &&
        grep -q "no none.conf" emu3.txt || { echo "nk in the emulator: not as expected"; exit 1; }
    echo "ok: nk in the emulator read its settings"
    exit 0
fi

NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
RP6502_PY=${RP6502_PY:-$(command -v rp6502.py)}
RP6502_DIR=${RP6502_DIR:-nk}
LOG=$OUT/nkd.log
[ -n "$RP6502_HOST" ] || { echo "set RP6502_HOST to the machine's address"; exit 1; }
[ -f "$RP6502_PY" ] || { echo "set RP6502_PY to the SDK's rp6502.py"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }

printf 'host=%s\nport=%s\nclient=rp6502\nmain=hello.p8\n' "$NK_HOST" "$NK_PORT" > "$OUT/nk.conf"
cp "$SOURCE" "$OUT/hello.p8"
cp "$ROM" "$OUT/nk.rp6502"

term() {
    python3 tools/rpterm.py "$RP6502_PY" "$RP6502_HOST" "$RP6502_KEY" "$@" | tr -d '\r' |
        sed -e 's/'"$(printf '\033')"'[^a-zA-Z]*[a-zA-Z]//g'
}

# the directory, without what an earlier run left
term "cd /|2" "mkdir $RP6502_DIR|2" "unlink $RP6502_DIR/hello.rp6502|2" > "$OUT/term0.txt"
( cd "$OUT" && python3 "$RP6502_PY" upload -d "$RP6502_HOST" -k "$RP6502_KEY" -w "$RP6502_DIR" nk.conf hello.p8 nk.rp6502 ) || exit 1

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

term "cd /$RP6502_DIR|2" "load nk.rp6502|20" "dir|3" "load hello.rp6502|4" "cd /|2" > "$OUT/term.txt"
sed -n '/^connecting/,$p' "$OUT/term.txt"
sed 1d "$LOG" | grep -v "^nkd: target"
grep -q "built," "$LOG" || { echo "no build"; exit 1; }

SIZE=$(wc -c < "$(ls "$OUT"/work/*/hello.rp6502)" | tr -d ' ')
if grep -q "^ *$SIZE hello.rp6502" "$OUT/term.txt" && grep -q "^built by nk" "$OUT/term.txt"; then
    echo "ok: hello.rp6502 on the machine has the server's $SIZE bytes, and runs"
    exit 0
fi
echo "hello.rp6502 on the machine is not the server's, or did not run"
exit 1
