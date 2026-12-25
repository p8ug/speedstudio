#!/bin/sh
#
# make test-c64-asm: SpeedStudio for the C64 with the assembler
# (build/c64-asm-only, or BUILD=build/c64-asm for the one with the
# network) on the C64 Ultimate.  The build has no room for the control
# agent, so uilib's uictl types the keys through the Ultimate's memory
# writes (the c64u tool): a source is typed, saved and assembled
# (test/mega65/asm.uictl, the MEGA65's script), and hello.prg on the
# disk is compared with 64tass's of the same lines.
#
# It leaves /USB0/nkasmtest.d81 mounted on drive 8.
#
#   BUILD       build/c64-asm-only
#   EXTRA_FILES more arguments for c1541 (-write file name ...)
#   SCRIPT      test/mega65/asm.uictl; TIMEOUT uictl's seconds for a wait (120)
#
BUILD=${BUILD:-build/c64-asm-only}
SCRIPT=${SCRIPT:-test/mega65/asm.uictl}
TIMEOUT=${TIMEOUT:-120}
OUT=build/c64asm
DISK=$OUT/nkasmtest.d81
UICTL=$(p8lib srcdirs -target c64 2>/dev/null | tr ':' '\n' | grep 'uilib.*/src$' | head -1)/../tools/uictl.py
[ -f "$UICTL" ] || { echo "no uictl.py in uilib's clone"; exit 1; }
mkdir -p "$OUT"
rm -f "$OUT/hello.prg"

# nk.conf: the .asm sources are the assembler's (the build with the
# network asks the server otherwise), in the machine's character set
NKD_DIR=${NKD_DIR:-../prog8nkd}
python3 - "$NKD_DIR" "$OUT" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
open(sys.argv[2] + "/nk.conf", "wb").write(nkproto.to_client(b".asm=local\n", nkproto.CHARSET_OSCII))
PY
c1541 -format "nkasm,01" d81 "$DISK" -write "$BUILD/speedstudio.prg" speedstudio \
    -write "$BUILD/speedstudio.non" speedstudio.non -write "$OUT/nk.conf" "nk.conf,s" $EXTRA_FILES > /dev/null || exit 1
c64u drives unmount a > /dev/null 2>&1
c64u fs upload "$DISK" /USB0/nkasmtest.d81 > /dev/null || exit 1
c64u drives mount a /USB0/nkasmtest.d81 --type d81 --mode readwrite > /dev/null || exit 1
sleep 3                     # the drive needs a moment after the mount
c64u runners run-prg-upload "$BUILD/speedstudio.prg" > /dev/null || exit 1

python3 "$UICTL" c64u --timeout "$TIMEOUT" "$SCRIPT" || { echo "the script failed"; exit 1; }

sleep 2
c64u drives unmount a > /dev/null 2>&1
c64u fs download /USB0/nkasmtest.d81 "$OUT/back.d81" > /dev/null || exit 1
c64u drives mount a /USB0/nkasmtest.d81 --type d81 --mode readwrite > /dev/null
sed -n 's/^line //p' "$SCRIPT" > "$OUT/hello.asm"
64tass --cbm-prg --quiet -o "$OUT/want.prg" "$OUT/hello.asm" || exit 1
c1541 "$OUT/back.d81" -read hello.prg "$OUT/hello.prg" > /dev/null 2>&1
if cmp -s "$OUT/hello.prg" "$OUT/want.prg"; then
    echo "ok: hello.prg on the C64's disk is 64tass's ($(wc -c < "$OUT/hello.prg" | tr -d ' ') bytes)"
    exit 0
fi
echo "hello.prg on the C64's disk is not 64tass's"
exit 1
