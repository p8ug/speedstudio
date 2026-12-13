#!/bin/sh
#
# nk on a C64 Ultimate started in a directory of its software IEC drive
# (device 11, whose root is a directory of the USB stick): it has to
# read that directory's nk.conf and overlays, list its files, and write
# there: make test-subdir-c64
#
#   tools/subdirtest64.sh
#
# The drive's root (IEC_ROOT, /USB0/C64OS) gets an nk.conf of another
# port and client, a file with the overlays' name that is not the
# overlays, and subt.p8 and subt.prg with other contents; its directory
# NKSUB gets the agent build of SpeedStudio as "speedstudio", its overlays and the nk.conf
# that names this machine.  The Ultimate is rebooted, so that the REU
# has no overlays of an earlier run and nk has to read the file; then
# BASIC is given the lines that change to NKSUB, load nk from the drive
# and run it.  nkctl runs test/subdir/subdir.nkctl.  At the end the
# root's files have to be as they were put there, and NKSUB's subt.prg
# the server's.
#
# The files go to the stick and come back with c64u (FTP).  The drive
# shows a file by its name without the last extension, which is the
# file's type: NK.CONF.seq there is "nk.conf", a SEQ file, on the C64.
# A name that ends in a type already, as subt.prg does, the drive
# keeps with braces before the type: SUBT.PRG{}.prg.
# The root's own nk.conf and overlays are kept and put back; NKSUB
# stays.  The drive is left in its root, the machine reset.
#
# Environment: IEC_ROOT, IEC_DEVICE (11), NKD_DIR (default ../prog8nkd),
# NK_HOST (this machine's address as the C64 sees it; default: that of
# en0), NK_PORT (8056; the agent uses the port after it), TIMEOUT
# (seconds for each step of the script, default 120: reading the
# overlays takes 40).
#
# Its files are in build/subdir64.  Exit status: 0 all held, 1 otherwise.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-120}
IEC_ROOT=${IEC_ROOT:-/USB0/C64OS}
IEC_DEVICE=${IEC_DEVICE:-11}
OUT=build/subdir64
PROGRAM=build/c64-agent/speedstudio
NON=SPEEDSTUDIO.NON.prg
CONF=NK.CONF.seq
SUB=$IEC_ROOT/NKSUB
WRITTEN='SUBT.PRG{}.prg'       # (the program that nk writes, as the drive names it)

[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
rm -rf "$OUT"
mkdir -p "$OUT/root" "$OUT/nksub" "$OUT/kept" "$OUT/back/root" "$OUT/back/nksub"

python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
out, host, port = sys.argv[2], sys.argv[3], int(sys.argv[4])
def put(name, text):
    open(out + "/" + name, "wb").write(nkproto.to_client(text.encode(), nkproto.CHARSET_OSCII))
conf = "host=%s\nport=%d\nclient=%s\ntarget=c64p8c\nmain=\n"
put("nksub/NK.CONF.seq", conf % (host, port, "sub"))
put("root/NK.CONF.seq", conf % (host, port + 900, "root"))      # (nobody listens there)
put("root/SUBT.P8.seq", "the root's subt.p8\n")
put("root/SUBT.PRG.prg", "the root's subt.prg\n")
put("root/ONLYROOT.TXT.seq", "root\n")
put("nksub/ONLYSUB.TXT.seq", "sub\n")
open(out + "/root/SPEEDSTUDIO.NON.prg", "wb").write(b"not the overlays\n")
PY
cp $PROGRAM.prg "$OUT/nksub/SPEEDSTUDIO.prg"
cp $PROGRAM.non "$OUT/nksub/$NON"

put() { c64u fs upload "$1" "$2" > /dev/null 2>&1 || { echo "could not put $2 on the stick"; exit 1; }; }
get() { c64u fs download "$1" "$2" > /dev/null 2>&1; }
drop() { c64u fs rm "$1" > /dev/null 2>&1; }
keys() { c64u machine sendkey "$1" > /dev/null; }

# the root's own nk.conf and overlays, to put back
get "$IEC_ROOT/$CONF" "$OUT/kept/$CONF" || rm -f "$OUT/kept/$CONF"
get "$IEC_ROOT/$NON" "$OUT/kept/$NON" || rm -f "$OUT/kept/$NON"
restore() {
    for f in $CONF $NON; do
        drop "$IEC_ROOT/$f"
        [ -f "$OUT/kept/$f" ] && c64u fs upload "$OUT/kept/$f" "$IEC_ROOT/$f" > /dev/null 2>&1
    done
    for f in SUBT.P8.seq SUBT.PRG.prg ONLYROOT.TXT.seq; do drop "$IEC_ROOT/$f"; done
    # the drive back in its root (a reset leaves it where it is)
    c64u machine reset > /dev/null 2>&1
    sleep 4
    keys "OPEN15,$IEC_DEVICE,15,\"CD//\":CLOSE15\\n"
}

trap restore EXIT INT TERM
c64u fs mkdir "$SUB" > /dev/null 2>&1
for f in $(c64u fs ls "$SUB" --json 2>/dev/null | python3 -c '
import sys, json
try:
    for e in json.load(sys.stdin): print(e["Name"])
except Exception: pass' | grep -i '^subt\.'); do drop "$SUB/$f"; done
for f in $CONF $NON SUBT.P8.seq SUBT.PRG.prg ONLYROOT.TXT.seq; do drop "$IEC_ROOT/$f"; put "$OUT/root/$f" "$IEC_ROOT/$f"; done
for f in SPEEDSTUDIO.prg $NON $CONF ONLYSUB.TXT.seq; do drop "$SUB/$f"; put "$OUT/nksub/$f" "$SUB/$f"; done

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$OUT/nkd.log" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null; restore' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$OUT/nkd.log"; exit 1; }

# (in the background: nkctl has to listen before nk starts)
(
    c64u machine reboot > /dev/null
    sleep 12
    keys "OPEN15,$IEC_DEVICE,15,\"CD//\":CLOSE15\\n"
    sleep 2
    keys "OPEN15,$IEC_DEVICE,15,\"CD:NKSUB\":CLOSE15\\n"
    sleep 2
    keys "LOAD\"SPEEDSTUDIO\",$IEC_DEVICE\\n"
    sleep 12
    keys "RUN\\n"
) &
python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" test/subdir/subdir.nkctl
HELD=$?
sed 1d "$OUT/nkd.log"
[ $HELD -eq 0 ] || { echo "the script did not hold"; exit 1; }

sleep 2
BAD=0
for f in $CONF $NON SUBT.P8.seq SUBT.PRG.prg; do
    get "$IEC_ROOT/$f" "$OUT/back/root/$f"
    cmp -s "$OUT/root/$f" "$OUT/back/root/$f" || { echo "the root's $f was changed"; BAD=1; }
done
for f in $CONF SUBT.P8.seq "$WRITTEN"; do
    get "$SUB/$f" "$OUT/back/nksub/$f" || { echo "NKSUB has no $f"; BAD=1; }
done
# (Settings wrote nk.conf again: with more lines than it was given)
cmp -s "$OUT/nksub/$CONF" "$OUT/back/nksub/$CONF" && { echo "NKSUB's nk.conf was not written"; BAD=1; }
BUILT=$(ls -t "$OUT"/work/*/subt.prg 2>/dev/null | head -1)
if [ -z "$BUILT" ] || ! cmp -s "$OUT/back/nksub/$WRITTEN" "$BUILT"; then
    echo "NKSUB's subt.prg is not the server's"
    BAD=1
fi
grep -q " sub: built" "$OUT/nkd.log" || { echo "the server's client was not NKSUB's (nk.conf)"; BAD=1; }
if [ $BAD -ne 0 ]; then
    c64u fs ls "$SUB"
    c64u fs ls "$IEC_ROOT"
    exit 1
fi
echo "ok: nk in NKSUB read and wrote there, and left the root alone (subt.prg: $(wc -c < "$OUT/back/nksub/$WRITTEN" | tr -d ' ') bytes)"
exit 0
