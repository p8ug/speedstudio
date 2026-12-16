#!/bin/sh
#
# make test-nk-xemu: nk for the MEGA65 (build/mega65-xemu/nk.prg, with a
# static address) builds a program in Xemu, against nkd on this machine,
# and the program it wrote on its disk is compared with the server's.
#
# Xemu's Ethernet needs Linux and a TAP device in a bridge with the
# network (the socket library's docs/mega65.md, "Testing in Xemu"), so it
# runs on another host, over ssh:
#
#   XEMU_HOST   that host (required)
#   XMEGA65     Xemu there (xmega65)
#   XEMU_TAP    its TAP device (tap0)
#   XEMU_DIR    the directory for the files there (nk_m65)
#   ETH_BIN     mega-ip for the socket library (../libnet_uci/build/ETHML.BIN)
#   NKD_DIR     ../prog8nkd
#   NK_HOST     this machine's address (en0's); NK_PORT (8056)
#   TIMEOUT     seconds for Xemu (150)
#
# nk asks for a C64 program (target=c64p8c), as nkd has no MEGA65 target
# yet.  The disk is a D81 on drive 8 with nk.conf and the source; nk
# ends at READY., where Xemu stops (-prgexit) and writes the screen.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
SOURCE=${SOURCE:-test/auto/hello.p8}
TIMEOUT=${TIMEOUT:-150}
ETH_BIN=${ETH_BIN:-../libnet_uci/build/ETHML.BIN}
XMEGA65=${XMEGA65:-xmega65}
XEMU_TAP=${XEMU_TAP:-tap0}
XEMU_DIR=${XEMU_DIR:-nk_m65}
PRG=build/mega65-xemu/nk.prg
OUT=build/m65nk
LOG=$OUT/nkd.log

[ -n "$XEMU_HOST" ] || { echo "set XEMU_HOST to the Linux host with Xemu"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
[ -f "$ETH_BIN" ] || { echo "no $ETH_BIN (set ETH_BIN)"; exit 1; }
mkdir -p "$OUT"
: > "$OUT/hello.prg"            # (no program of an earlier run to compare)

python3 - "$NKD_DIR" "$SOURCE" "$OUT" "$NK_HOST" "$NK_PORT" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
out = sys.argv[3]
conf = f"host={sys.argv[4]}\nport={sys.argv[5]}\nclient=m65\ntarget=c64p8c\nmain=hello.p8\n"
open(out + "/hello.seq", "wb").write(nkproto.to_client(open(sys.argv[2], "rb").read(), nkproto.CHARSET_PETSCII))
open(out + "/nk.seq", "wb").write(nkproto.to_client(conf.encode(), nkproto.CHARSET_PETSCII))
PY
c1541 -format "nkm65,01" d81 "$OUT/nk.d81" -write "$OUT/hello.seq" "hello.p8,s" \
    -write "$OUT/nk.seq" "nk.conf,s" > /dev/null || exit 1

ssh "$XEMU_HOST" "mkdir -p $XEMU_DIR/sd" || exit 1
scp -q "$PRG" "$OUT/nk.d81" "$XEMU_HOST:$XEMU_DIR/" && scp -q "$ETH_BIN" "$XEMU_HOST:$XEMU_DIR/sd/ETHML.BIN" || exit 1

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$LOG"; exit 1; }

# (the remote login shell may not be sh-like)
ssh "$XEMU_HOST" bash -s <<EOF
cd $XEMU_DIR && timeout $TIMEOUT $XMEGA65 -headless -besure -ethertap $XEMU_TAP -8 nk.d81 -prg nk.prg -prgexit \
    -hdosvirt -hdosdir sd -dumpscreen screen.txt > xemu.log 2>&1
EOF
scp -q "$XEMU_HOST:$XEMU_DIR/screen.txt" "$XEMU_HOST:$XEMU_DIR/nk.d81" "$XEMU_HOST:$XEMU_DIR/xemu.log" "$OUT/" || exit 1
mv "$OUT/nk.d81" "$OUT/back.d81"
# the screen from nk's first line on
sed -n '/^connecting/,/^ready/p' "$OUT/screen.txt"
sed 1d "$LOG" | grep -v "^nkd: target"
grep -q "built," "$LOG" || { echo "no build (Xemu's log: $OUT/xemu.log)"; exit 1; }

c1541 "$OUT/back.d81" -read hello.prg "$OUT/hello.prg" > /dev/null 2>&1
if cmp -s "$OUT/hello.prg" "$OUT"/work/*/hello.prg; then
    echo "ok: hello.prg on the MEGA65's disk is the server's ($(wc -c < "$OUT/hello.prg" | tr -d ' ') bytes)"
    exit 0
fi
echo "hello.prg on the MEGA65's disk is not the server's"
exit 1
