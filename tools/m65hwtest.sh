#!/bin/sh
#
# tools/m65hwtest.sh: SpeedStudio on a real MEGA65, through its
# Ethernet (mega65-tools' etherload and mega65_ftp; ETHML.BIN of the
# socket library on the SD card).  Two runs, each with a D81 put on the
# SD card and mounted by etherload:
#
#   the build with the control agent (build/mega65-agent): nkctl types
#   a program, which nkd here builds (test/agent/build.nkctl); agent.prg
#   on the D81 must be the server's;
#
#   the assembler's build with the agent (build/mega65-asm-agent): a
#   source with the 45GS02's instructions is typed and assembled on the
#   machine (test/mega65/asm.nkctl); hello.prg on the D81 must be
#   64tass's (--m45gs02) of the same lines.
#
# etherload and mega65_ftp reset the machine, each time.
#
#   ETHERLOAD   etherload (etherload in the path)
#   M65_IP      the machine's IPv6 address and interface (found by
#               etherload -D)
#   NKD_DIR     ../prog8nkd
#   NK_HOST     this machine's address (en0's); NK_PORT (8056)
#   RUNS        "agent asm"
#
ETHERLOAD=${ETHERLOAD:-$(command -v etherload)}
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-120}
RUNS=${RUNS:-agent asm}
OUT=$PWD/build/m65hw
LOG=$OUT/nkd.log

[ -x "$ETHERLOAD" ] || { echo "set ETHERLOAD to mega65-tools' etherload"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
M65_IP=${M65_IP:-$("$ETHERLOAD" -D 2>&1 | sed -n 's/^MEGA65 found at //p')}
[ -n "$M65_IP" ] || { echo "no MEGA65 found (set M65_IP)"; exit 1; }
mkdir -p "$OUT"

python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
conf = f"host={sys.argv[3]}\nport={sys.argv[4]}\nclient=m65\ntarget=c64p8c\n.asm=local\n"
open(sys.argv[2] + "/nk.seq", "wb").write(nkproto.to_client(conf.encode(), nkproto.CHARSET_PETSCII))
PY

rm -rf "$OUT/work"
python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

# run BUILD DISK SCRIPT: the D81 with the build's overlays and nk.conf
# on the SD card, the program loaded with it mounted, the script, and
# the D81 fetched as DISK.back
run() {
    c1541 -format "ss,01" d81 "$OUT/$2" -write "$1/speedstudio.non" speedstudio.non \
        -write "$OUT/nk.seq" "nk.conf,s" > /dev/null || return 1
    ( cd "$OUT" && mega65_ftp -e -c "put $2" -c exit ) > "$OUT/ftp.log" 2>&1 ||
        { echo "mega65_ftp: put failed"; tail -5 "$OUT/ftp.log"; return 1; }
    sleep 8
    "$ETHERLOAD" -i "$M65_IP" -m "$2" -r "$1/speedstudio.prg" > "$OUT/etherload.log" 2>&1 ||
        { echo "etherload failed"; tail -5 "$OUT/etherload.log"; return 1; }
    python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" "$3"
    rc=$?
    sleep 3
    rm -f "$OUT/get/$2"; mkdir -p "$OUT/get"
    ( cd "$OUT/get" && mega65_ftp -e -c "get $2" -c exit ) >> "$OUT/ftp.log" 2>&1
    return $rc
}

FAILED=0
for r in $RUNS; do
    case $r in
    agent)
        run build/mega65-agent SSM65.D81 test/agent/build.nkctl > "$OUT/agent.txt" 2>&1 ||
            { echo "FAILED: the agent's script"; tail -30 "$OUT/agent.txt"; FAILED=1; continue; }
        c1541 "$OUT/get/SSM65.D81" -read agent.prg "$OUT/agent.prg" > /dev/null 2>&1
        if cmp -s "$OUT/agent.prg" "$OUT"/work/*/agent.prg; then
            echo "ok: agent.prg on the MEGA65's disk is the server's ($(wc -c < "$OUT/agent.prg" | tr -d ' ') bytes)"
        else
            echo "FAILED: agent.prg on the MEGA65's disk is not the server's"; FAILED=1
        fi ;;
    asm)
        run build/mega65-asm-agent SSASM.D81 test/mega65/asm.nkctl > "$OUT/asm.txt" 2>&1 ||
            { echo "FAILED: the assembler's script"; tail -30 "$OUT/asm.txt"; FAILED=1; continue; }
        sed -n 's/^line //p' test/mega65/asm.nkctl > "$OUT/hello.asm"
        64tass --m45gs02 -q -o "$OUT/hello.tass.prg" "$OUT/hello.asm" || exit 1
        c1541 "$OUT/get/SSASM.D81" -read hello.prg "$OUT/hello.prg" > /dev/null 2>&1
        if cmp -s "$OUT/hello.prg" "$OUT/hello.tass.prg"; then
            echo "ok: hello.prg, assembled on the MEGA65, is 64tass's ($(wc -c < "$OUT/hello.prg" | tr -d ' ') bytes)"
        else
            echo "FAILED: hello.prg on the MEGA65's disk is not 64tass's"; FAILED=1
        fi ;;
    esac
done
sed 1d "$LOG" | grep -v "^nkd: target"
exit $FAILED
