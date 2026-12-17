#!/bin/sh
#
# make test-rp6502-emu: SpeedStudio for the Picocomputer 6502
# (build/rp6502/speedstudio.rp6502) in rp6502-emu, its keys typed and its
# screen read by uilib's uictl (test/rp6502/edit.uictl).  The emulator
# has no network, so nothing is built.
#
#   SCRIPT      test/rp6502/edit.uictl
#   TIMEOUT     uictl's seconds for a wait (30)
#
# make test-rp6502 (the argument hw): on a machine, against nkd here.
# The keys go to the machine's console through telnet, as a terminal
# sends them (tools/rpterm.py); the screen is the video's and cannot be
# read from here.  So the keys are sent blind, with pauses: CTRL-O and
# the name open hello.p8, F5 builds it, CTRL-R builds it again and runs
# it, which ends SpeedStudio.  What says yes: nkd built twice, the
# length of hello.rp6502 in the directory's list is the server's, and
# the program's line came to the console from Run.
#
#   RP6502_HOST   the machine's address (telnet; required), or its serial port
#   RP6502_KEY    its passkey
#   RP6502_PY     the SDK's rp6502.py (rp6502.py in the path)
#   RP6502_DIR    the directory there, made if it is not there (nk)
#   NKD_DIR       ../prog8nkd
#   NK_HOST       this machine's address (en0's); NK_PORT (8056)
#
ROM=build/rp6502/speedstudio.rp6502

if [ "$1" != hw ]; then
    SCRIPT=${SCRIPT:-test/rp6502/edit.uictl}
    TIMEOUT=${TIMEOUT:-30}
    UICTL=$(p8lib srcdirs -target rp6502 2>/dev/null | tr ':' '\n' | grep 'uilib.*/src$' | head -1)/../tools/uictl.py
    [ -f "$UICTL" ] || { echo "no uictl.py in uilib's clone"; exit 1; }
    python3 "$UICTL" rp6502 --rom "$ROM" --timeout "$TIMEOUT" "$SCRIPT" || { echo "the script failed"; exit 1; }
    echo "ok: $SCRIPT"
    exit 0
fi

OUT=build/rpss
SOURCE=${SOURCE:-test/auto/hello.p8}
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
RP6502_PY=${RP6502_PY:-$(command -v rp6502.py)}
RP6502_DIR=${RP6502_DIR:-nk}
LOG=$OUT/nkd.log
[ -n "$RP6502_HOST" ] || { echo "set RP6502_HOST to the machine's address"; exit 1; }
[ -f "$RP6502_PY" ] || { echo "set RP6502_PY to the SDK's rp6502.py"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
mkdir -p "$OUT"

printf 'host=%s\nport=%s\nclient=rpss\nmain=hello.p8\n' "$NK_HOST" "$NK_PORT" > "$OUT/nk.conf"
cp "$SOURCE" "$OUT/hello.p8"
cp "$ROM" "$OUT/speedstudio.rp6502"

term() {
    python3 tools/rpterm.py "$RP6502_PY" "$RP6502_HOST" "$RP6502_KEY" "$@" | tr -d '\r' |
        sed -e 's/'"$(printf '\033')"'[^a-zA-Z]*[a-zA-Z]//g'
}

term "cd /|2" "mkdir $RP6502_DIR|2" "unlink $RP6502_DIR/hello.rp6502|2" > "$OUT/term0.txt"
( cd "$OUT" && python3 "$RP6502_PY" upload -d "$RP6502_HOST" -k "$RP6502_KEY" -w "$RP6502_DIR" nk.conf hello.p8 speedstudio.rp6502 ) || exit 1

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

# CTRL-O, the name; F5, a key for "press a key"; CTRL-R
term "cd /$RP6502_DIR|2" "load speedstudio.rp6502|6" 'keys:\x0f|3' 'keys:hello.p8\r|4' \
    'keys:\x1b[15~|20' 'keys:\r|3' 'keys:\x12|25' "dir|3" "cd /|2" > "$OUT/term.txt"
sed -n '/^.load speedstudio/,$p' "$OUT/term.txt" | cat -v
sed 1d "$LOG" | grep -v "^nkd: target"
BUILDS=$(grep -c "built," "$LOG")
[ "$BUILDS" = 2 ] || { echo "nkd built $BUILDS times, not twice (F5, and Run)"; exit 1; }

SIZE=$(wc -c < "$(ls "$OUT"/work/*/hello.rp6502)" | tr -d ' ')
if grep -q "^ *$SIZE hello.rp6502" "$OUT/term.txt" && grep -q "built by nk" "$OUT/term.txt"; then
    echo "ok: SpeedStudio built hello.rp6502 ($SIZE bytes, the server's), and Run started it"
    exit 0
fi
echo "hello.rp6502 on the machine is not the server's, or Run did not start it"
exit 1
