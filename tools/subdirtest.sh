#!/bin/sh
#
# nk on a Commander X16 started in a directory of the SD card: it has to
# read that directory's nk.conf and overlays, list its files, and write
# there: make test-subdir-x16
#
#   X16_HOST=<the Calypso's address> tools/subdirtest.sh
#
# The card's root gets an nk.conf of another port and client, a file
# with the overlays' name that is not the overlays, and subt.p8 and
# subt.prg with other contents; the directory nksub gets the agent
# build of SpeedStudio as "speedstudio", its overlays and the nk.conf that names this
# machine.  build/subdirlauncher.prg (test/subdir/launcher.p8), run with
# caly, changes to nksub and starts nk there; nkctl then runs
# test/subdir/subdir.nkctl.  At the end the root's files have to be as
# they were put there, and nksub's subt.prg the server's.
#
# The files go to the card and come back through the Calypso's WebDAV
# service with curl: caly neither makes a directory nor fetches a file
# out of one.  The root's own nk.conf and overlays are kept and put
# back; nksub stays on the card.
#
# Environment: X16_HOST, NKD_DIR (default ../prog8nkd), NK_HOST (this
# machine's address as the X16 sees it; default: that of en0), NK_PORT
# (8056; the agent uses the port after it), X16_CHARSET (CHARSET_ASCII
# for the ISO build of nk, CHARSET_PETSCII for the other), TIMEOUT
# (seconds for each step of the script, default 60).
#
# Its files are in build/subdir.  Exit status: 0 all held, 1 otherwise.
#
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_HOST=${NK_HOST:-$(ipconfig getifaddr en0 2>/dev/null)}
NK_PORT=${NK_PORT:-8056}
TIMEOUT=${TIMEOUT:-60}
CHARSET=${X16_CHARSET:-CHARSET_ASCII}
OUT=build/subdir
PROGRAM=build/cx16-agent/speedstudio
NON=speedstudio.non

[ -n "$X16_HOST" ] || { echo "set X16_HOST to the Calypso's address"; exit 1; }
[ -n "$NK_HOST" ] || { echo "set NK_HOST to this machine's address"; exit 1; }
X=http://$X16_HOST
rm -rf "$OUT"
mkdir -p "$OUT/root" "$OUT/nksub" "$OUT/kept" "$OUT/back/root" "$OUT/back/nksub"

python3 - "$NKD_DIR" "$OUT" "$NK_HOST" "$NK_PORT" "$CHARSET" <<'PY' || exit 1
import sys
sys.path.insert(0, sys.argv[1])
import nkproto
out, host, port = sys.argv[2], sys.argv[3], int(sys.argv[4])
def put(name, text):
    open(out + "/" + name, "wb").write(nkproto.to_client(text.encode(), getattr(nkproto, sys.argv[5])))
conf = "host=%s\nport=%d\nclient=%s\ntarget=cx16p8c\nmain=\n"
put("nksub/nk.conf", conf % (host, port, "sub"))
put("root/nk.conf", conf % (host, port + 900, "root"))      # (nobody listens there)
put("root/subt.p8", "the root's subt.p8\n")
put("root/subt.prg", "the root's subt.prg\n")
put("root/onlyroot.txt", "root\n")
put("nksub/onlysub.txt", "sub\n")
open(out + "/root/speedstudio.non", "wb").write(b"not the overlays\n")
PY
cp $PROGRAM.prg "$OUT/nksub/speedstudio"
cp $PROGRAM.non "$OUT/nksub/$NON"

put() { curl -s -f -m 120 -o /dev/null -T "$1" "$X/$2" || { echo "could not put $2 on the card"; exit 1; }; }
get() { curl -s -f -m 120 -o "$2" "$X/$1"; }

# the root's own nk.conf and overlays, to put back
get nk.conf "$OUT/kept/nk.conf" || rm -f "$OUT/kept/nk.conf"
get $NON "$OUT/kept/$NON" || rm -f "$OUT/kept/$NON"
restore() {
    for f in nk.conf $NON; do
        if [ -f "$OUT/kept/$f" ]; then
            curl -s -m 120 -o /dev/null -T "$OUT/kept/$f" "$X/$f"
        else
            curl -s -m 20 -o /dev/null -X DELETE "$X/$f"
        fi
    done
    for f in subt.p8 subt.prg onlyroot.txt; do
        curl -s -m 20 -o /dev/null -X DELETE "$X/$f"
    done
}

trap restore EXIT INT TERM
curl -s -m 20 -o /dev/null -X MKCOL "$X/nksub"
for f in subt.p8 subt.prg; do curl -s -m 20 -o /dev/null -X DELETE "$X/nksub/$f"; done
for f in nk.conf $NON subt.p8 subt.prg onlyroot.txt; do put "$OUT/root/$f" $f; done
for f in speedstudio $NON nk.conf onlysub.txt; do put "$OUT/nksub/$f" nksub/$f; done

python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$OUT/nkd.log" 2>&1 &
SRV=$!
trap 'kill $SRV 2>/dev/null; restore' EXIT INT TERM
sleep 1
kill -0 $SRV 2>/dev/null || { echo "nkd did not start (is one running on port $NK_PORT?):"; cat "$OUT/nkd.log"; exit 1; }

# (in the background: nkctl has to listen before nk starts)
(sleep 2; caly run --hard build/subdirlauncher.prg > /dev/null) &
python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" test/subdir/subdir.nkctl
HELD=$?
sed 1d "$OUT/nkd.log"
[ $HELD -eq 0 ] || { echo "the script did not hold"; exit 1; }

BAD=0
for f in nk.conf $NON subt.p8 subt.prg; do
    get $f "$OUT/back/root/$f"
    cmp -s "$OUT/root/$f" "$OUT/back/root/$f" || { echo "the root's $f was changed"; BAD=1; }
done
for f in nk.conf subt.p8 subt.prg; do
    get nksub/$f "$OUT/back/nksub/$f" || { echo "nksub has no $f"; BAD=1; }
done
# (Settings wrote nk.conf again: with more lines than it was given)
cmp -s "$OUT/nksub/nk.conf" "$OUT/back/nksub/nk.conf" && { echo "nksub's nk.conf was not written"; BAD=1; }
BUILT=$(ls -t "$OUT"/work/*/subt.prg 2>/dev/null | head -1)
if [ -z "$BUILT" ] || ! cmp -s "$OUT/back/nksub/subt.prg" "$BUILT"; then
    echo "nksub's subt.prg is not the server's"
    BAD=1
fi
grep -q " sub: built" "$OUT/nkd.log" || { echo "the server's client was not nksub's (nk.conf)"; BAD=1; }
[ $BAD -eq 0 ] || exit 1
echo "ok: nk in nksub read and wrote there, and left the root alone (subt.prg: $(wc -c < "$OUT/back/nksub/subt.prg" | tr -d ' ') bytes)"
exit 0
