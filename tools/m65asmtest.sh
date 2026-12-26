#!/bin/sh
#
# make test-asm-xemu: SpeedStudio for the MEGA65 with the assembler and
# without the network (build/mega65-asm-only) in Xemu on another host.
# uilib's uictl types a source through Xemu's UART monitor
# (test/mega65/asm.uictl), saves it and assembles it; hello.prg on the
# disk is compared with 64tass's of the same lines.  No server and no
# Ethernet are needed.
#
#   XEMU_HOST   the Linux host with Xemu (required)
#   XMEGA65     xmega65 there
#   XEMU_DIR    the directory for the files there (nk_m65asm)
#   SCRIPT      test/mega65/asm.uictl; TIMEOUT uictl's seconds for a wait (90)
#
SCRIPT=${SCRIPT:-test/mega65/asm.uictl}
TIMEOUT=${TIMEOUT:-90}
XMEGA65=${XMEGA65:-xmega65}
XEMU_DIR=${XEMU_DIR:-nk_m65asm}
BUILD=${BUILD:-build/mega65-asm-only}
OUT=build/m65asm
UICTL=${UICTL:-$(p8lib srcdirs -target mega65 2>/dev/null | tr ':' '\n' | grep 'uilib.*/src$' | head -1)/../tools/uictl.py}

[ -n "$XEMU_HOST" ] || { echo "set XEMU_HOST to the Linux host with Xemu"; exit 1; }
[ -f "$UICTL" ] || { echo "no uictl.py in uilib's clone"; exit 1; }
mkdir -p "$OUT"
rm -f "$OUT/hello.prg"

c1541 -format "ssm65,01" d81 "$OUT/ss.d81" -write "$BUILD/speedstudio.non" speedstudio.non > /dev/null || exit 1
ssh "$XEMU_HOST" "mkdir -p $XEMU_DIR/sd" || exit 1
scp -q "$BUILD/speedstudio.prg" "$OUT/ss.d81" "$UICTL" "$XEMU_HOST:$XEMU_DIR/" &&
    scp -q "$SCRIPT" "$XEMU_HOST:$XEMU_DIR/script.uictl" || exit 1

# (the remote login shell may not be sh-like)
ssh "$XEMU_HOST" bash -s <<REMOTE
cd $XEMU_DIR && rm -f monitor
$XMEGA65 -headless -besure -model 5 -videostd 1 -prgmode 65 -uartmon monitor \
    -8 ss.d81 -prg speedstudio.prg -hdosvirt -hdosdir sd > xemu.log 2>&1 &
XEMU=\$!
python3 uictl.py xemu --socket monitor --timeout $TIMEOUT script.uictl
rc=\$?
sleep 2
kill \$XEMU 2>/dev/null
exit \$rc
REMOTE
rc=$?
scp -q "$XEMU_HOST:$XEMU_DIR/ss.d81" "$OUT/back.d81"
scp -q "$XEMU_HOST:$XEMU_DIR/xemu.log" "$OUT/xemu.log"
[ $rc -eq 0 ] || { echo "the script failed ($rc; Xemu's log: $OUT/xemu.log)"; exit 1; }

# the same lines through 64tass
sed -n 's/^line //p' "$SCRIPT" > "$OUT/hello.asm"
64tass --m45gs02 --cbm-prg --quiet -o "$OUT/want.prg" "$OUT/hello.asm" || exit 1
c1541 "$OUT/back.d81" -read hello.prg "$OUT/hello.prg" > /dev/null 2>&1
if cmp -s "$OUT/hello.prg" "$OUT/want.prg"; then
    echo "ok: hello.prg on the MEGA65's disk is 64tass's ($(wc -c < "$OUT/hello.prg" | tr -d ' ') bytes)"
    exit 0
fi
echo "hello.prg on the MEGA65's disk is not 64tass's"
exit 1
