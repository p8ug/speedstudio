#!/bin/sh
#
# make test-xemu: SpeedStudio for the MEGA65 (build/mega65-xemu, with a
# static address) in Xemu on another host, against nkd on this machine.
# uilib's uictl types the keys of a script through Xemu's UART monitor
# and reads the screen; the program SpeedStudio wrote on its disk is
# compared with the server's.
#
#   XEMU_HOST   the Linux host with Xemu (required; see tools/m65nktest.sh
#               for XMEGA65, XEMU_TAP, ETH_BIN, NKD_DIR, NK_HOST, NK_PORT)
#   XEMU_DIR    the directory for the files there (nk_m65)
#   SCRIPT      test/mega65/build.uictl
#   TIMEOUT     uictl's seconds for a wait (60)
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
SCRIPT=${SCRIPT:-test/mega65/build.uictl}
TIMEOUT=${TIMEOUT:-60}
ETH_BIN=${ETH_BIN:-../libnet_uci/build/ETHML.BIN}
XMEGA65=${XMEGA65:-xmega65}
XEMU_TAP=${XEMU_TAP:-tap0}
XEMU_DIR=${XEMU_DIR:-nk_m65}
BUILD=${BUILD:-build/mega65-xemu}
OUT=build/m65ss
LOG=$OUT/nkd.log
UICTL=$(p8lib srcdirs -target mega65 2>/dev/null | tr ':' '\n' | grep 'uilib.*/src$' | head -1)/../tools/uictl.py

[ -n "$XEMU_HOST" ] || { echo "set XEMU_HOST to the Linux host with Xemu"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
[ -f "$ETH_BIN" ] || { echo "no $ETH_BIN (set ETH_BIN)"; exit 1; }
[ -f "$UICTL" ] || { echo "no uictl.py in uilib's clone"; exit 1; }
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
scp -q "$BUILD/speedstudio.prg" "$OUT/ss.d81" "$UICTL" "$XEMU_HOST:$XEMU_DIR/" &&
    scp -q "$SCRIPT" "$XEMU_HOST:$XEMU_DIR/script.uictl" &&
    scp -q "$ETH_BIN" "$XEMU_HOST:$XEMU_DIR/sd/ETHML.BIN" || exit 1

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

# (the remote login shell may not be sh-like)
ssh "$XEMU_HOST" bash -s <<EOF
cd $XEMU_DIR && rm -f monitor
$XMEGA65 -headless -besure -model 5 -videostd 1 -prgmode 65 -ethertap $XEMU_TAP -uartmon monitor \
    -8 ss.d81 -prg speedstudio.prg -hdosvirt -hdosdir sd > xemu.log 2>&1 &
XEMU=\$!
python3 uictl.py xemu --socket monitor --timeout $TIMEOUT script.uictl
rc=\$?
sleep 2
kill \$XEMU 2>/dev/null
exit \$rc
EOF
rc=$?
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
