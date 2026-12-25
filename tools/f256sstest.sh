#!/bin/sh
#
# make test-f256-emu: SpeedStudio for the Foenix F256
# (build/f256/speedstudio.pgz) in MAME's F256K, its keys pressed and its
# screen read by uilib's uictl (test/f256/edit.uictl).  That machine has
# no W6100, so nothing is built.
#
#   PGZ          the program (make test-f256-asm: build/f256-asm/speedstudio.pgz
#                with SCRIPT=test/f256/asm.uictl)
#   SCRIPT       test/f256/edit.uictl
#   TIMEOUT      uictl's seconds for a wait (30)
#   F256_DIR     where the MAME that has the f256k machine (f256), its
#                ROM set (roms) and an SD card image (sdcard.img) are
#                (../f256); or each of them:
#   F256_MAME, F256_ROMS, F256_SDCARD
#                (the ROM set with the newer MicroKernel is taken where
#                it is: ~/Emulation/F256/roms-kernel-2026-12)
#
PGZ=${PGZ:-build/f256/speedstudio.pgz}
SCRIPT=${SCRIPT:-test/f256/edit.uictl}
TIMEOUT=${TIMEOUT:-30}
F256_DIR=${F256_DIR:-../f256}
F256_MAME=${F256_MAME:-$F256_DIR/f256}
NEW_ROMS=$HOME/Emulation/F256/roms-kernel-2026-12
if [ -z "$F256_ROMS" ]; then
    F256_ROMS=$F256_DIR/roms
    [ -f "$NEW_ROMS/f256k.zip" ] && F256_ROMS=$NEW_ROMS
fi
F256_SDCARD=${F256_SDCARD:-$F256_DIR/sdcard.img}
[ -x "$F256_MAME" ] || { echo "no MAME with the f256k machine at $F256_MAME (F256_DIR, F256_MAME)"; exit 1; }
[ -f "$F256_SDCARD" ] || { echo "no SD card image at $F256_SDCARD (F256_SDCARD)"; exit 1; }

UICTL=$(p8lib srcdirs -target f256 2>/dev/null | tr ':' '\n' | grep 'uilib.*/src$' | head -1)/../tools/uictl.py
[ -f "$UICTL" ] || { echo "no uictl.py in uilib's clone"; exit 1; }
python3 "$UICTL" f256 --mame "$F256_MAME" --roms "$F256_ROMS" --sdcard "$F256_SDCARD" \
    --rom "$PGZ" --timeout "$TIMEOUT" "$SCRIPT" || { echo "the script failed"; exit 1; }
echo "ok: $SCRIPT"
