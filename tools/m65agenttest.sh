#!/bin/sh
#
# make test-agent-xemu: SpeedStudio for the MEGA65 with the control agent
# (build/mega65-xemu-agent, with a static address) in Xemu on another
# host, against nkd and nkctl on this machine, as tools/agenttest.sh
# does on the other machines.  The agent's connection and the build's are
# two of mega-ip's three.
#
#   XEMU_HOST   the Linux host with Xemu (required; see tools/m65nktest.sh
#               for XMEGA65, XEMU_TAP, ETH_BIN, NKD_DIR, NK_HOST, NK_PORT)
#   XEMU_DIR    the directory for the files there (nk_m65)
#   SCRIPTS     test/agent/build.nkctl
#   TIMEOUT     nkctl's seconds for a wait (120)
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
SCRIPTS=${SCRIPTS:-test/agent/build.nkctl}
TIMEOUT=${TIMEOUT:-120}
ETH_BIN=${ETH_BIN:-../libnet_uci/build/ETHML.BIN}
XMEGA65=${XMEGA65:-xmega65}
XEMU_TAP=${XEMU_TAP:-tap0}
XEMU_DIR=${XEMU_DIR:-nk_m65}
BUILD=build/mega65-xemu-agent
OUT=build/m65agent
LOG=$OUT/nkd.log

[ -n "$XEMU_HOST" ] || { echo "set XEMU_HOST to the Linux host with Xemu"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
[ -f "$ETH_BIN" ] || { echo "no $ETH_BIN (set ETH_BIN)"; exit 1; }
mkdir -p "$OUT"
: > "$OUT/agent.prg"

python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
conf = f"host={sys.argv[3]}\nport={sys.argv[4]}\nclient=m65\ntarget=c64p8c\n"
open(sys.argv[2] + "/nk.seq", "wb").write(nkproto.to_client(conf.encode(), nkproto.CHARSET_PETSCII))
PY
c1541 -format "ssm65,01" d81 "$OUT/ss.d81" -write "$BUILD/speedstudio.non" speedstudio.non \
    -write "$OUT/nk.seq" "nk.conf,s" > /dev/null || exit 1

ssh "$XEMU_HOST" "mkdir -p $XEMU_DIR/sd" || exit 1
scp -q "$BUILD/speedstudio.prg" "$OUT/ss.d81" "$XEMU_HOST:$XEMU_DIR/" &&
    scp -q "$ETH_BIN" "$XEMU_HOST:$XEMU_DIR/sd/ETHML.BIN" || exit 1

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

# (the remote login shell may not be sh-like; Xemu is ended from here)
ssh "$XEMU_HOST" bash -s <<EOF
cd $XEMU_DIR
nohup $XMEGA65 -headless -besure -model 5 -videostd 1 -prgmode 65 -ethertap $XEMU_TAP \
    -8 ss.d81 -prg speedstudio.prg -hdosvirt -hdosdir sd > xemu.log 2>&1 &
echo \$! > xemu.pid
EOF
python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" $SCRIPTS
rc=$?
sleep 2
ssh "$XEMU_HOST" "bash -c 'kill \$(cat $XEMU_DIR/xemu.pid)'"
scp -q "$XEMU_HOST:$XEMU_DIR/ss.d81" "$OUT/back.d81"
scp -q "$XEMU_HOST:$XEMU_DIR/xemu.log" "$OUT/xemu.log"
sed 1d "$LOG" | grep -v "^nkd: target"
[ $rc -eq 0 ] || { echo "the script failed ($rc; Xemu's log: $OUT/xemu.log)"; exit 1; }

c1541 "$OUT/back.d81" -read agent.prg "$OUT/agent.prg" > /dev/null 2>&1
if cmp -s "$OUT/agent.prg" "$OUT"/work/*/agent.prg; then
    echo "ok: agent.prg on the MEGA65's disk is the server's ($(wc -c < "$OUT/agent.prg" | tr -d ' ') bytes)"
    exit 0
fi
echo "agent.prg on the MEGA65's disk is not the server's"
exit 1
