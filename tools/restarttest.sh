#!/bin/sh
#
# make test-restart-c64: Run and the way back on the C64 Ultimate.
# SpeedStudio (the build with the control agent) has test/restart/back.p8
# open; Run builds it through nkd and starts it with the restart library's
# loader.  The program marks a byte of memory, waits two seconds and goes
# back by the restart record: SpeedStudio is loaded again, its agent
# connects a second time, and the text is there again.
#
# Environment: as tools/agenttest.sh (NKD_DIR, NK_HOST, NK_PORT, TIMEOUT).
# It leaves /USB0/nkrestart.d81 mounted on drive A.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-120}
OUT=build/restart
PROGRAM=build/c64-agent/speedstudio
DISK=$OUT/nkrestart.d81
LOG=$OUT/nkd.log
MARK=02a7

[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
mkdir -p "$OUT"

python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
out = sys.argv[2]
conf = f"host={sys.argv[3]}\nport={sys.argv[4]}\nclient=c64\ntarget=c64p8c\nmain=back.p8\nopen=back.p8\n"
open(out + "/nk.conf", "wb").write(nkproto.to_client(conf.encode(), nkproto.CHARSET_OSCII))
open(out + "/back.seq", "wb").write(nkproto.to_client(open("test/restart/back.p8", "rb").read(), nkproto.CHARSET_OSCII))
PY

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

c1541 -format "nkrestart,01" d81 "$DISK" -write $PROGRAM.prg speedstudio -write $PROGRAM.non speedstudio.non \
    -write "$OUT/nk.conf" "nk.conf,s" -write "$OUT/back.seq" "back.p8,s" > /dev/null || exit 1
c64u drives unmount a > /dev/null 2>&1
c64u fs upload "$DISK" /USB0/nkrestart.d81 > /dev/null || exit 1
c64u drives mount a /USB0/nkrestart.d81 --type d81 --mode readwrite > /dev/null || exit 1
sleep 3                         # the drive needs a moment after the mount
c64u machine write-mem $MARK 00 > /dev/null 2>&1
c64u runners run-prg-upload $PROGRAM.prg > /dev/null || exit 1

# Run: the script ends when SpeedStudio does
python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" test/restart/run.nkctl
sed 1d "$LOG" | grep -v "^nkd: target"
grep -q "built," "$LOG" || { echo "back.p8 was not built"; exit 1; }

# the way back: the agent of the SpeedStudio that the program loaded
python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" test/restart/back.nkctl ||
    { echo "SpeedStudio did not come back"; exit 1; }
# (not while a file loads: the read stops the machine)
case "$(c64u machine read-mem $MARK --length 1 2>/dev/null)" in
*42*) echo "ok: back.prg ran and went back to SpeedStudio by the restart record" ;;
*) echo "SpeedStudio is back, but the program's mark is not there"; exit 1 ;;
esac
