#!/bin/sh
#
# Times uilib's text store on the Picocomputer 6502
# (test/rp6502/bench/storebench.p8): the gap buffer in main memory and
# the page store with its pages in XRAM, in frames of 1/60 s.
#
#   tools/rpbench.sh          in rp6502-emu
#   tools/rpbench.sh hw       on the machine (RP6502_HOST, RP6502_KEY,
#                             RP6502_PY as for tools/rpnktest.sh)
#
OUT=build/rpbench
mkdir -p "$OUT"
dirs=$(p8lib srcdirs -target rp6502) || exit 1
for v in gap paged; do
    p8c -target rp6502 -srcdirs "$PWD/test/rp6502/bench/$v:$dirs" -o "$OUT/bench-$v.rp6502" test/rp6502/bench/storebench.p8 > "$OUT/build-$v.log" 2>&1 ||
        { cat "$OUT/build-$v.log"; exit 1; }
done
if [ "$1" != hw ]; then
    cd "$OUT" || exit 1
    for v in gap paged; do rp6502-emu --headless bench-$v.rp6502 < /dev/null; done
    exit 0
fi
RP6502_PY=${RP6502_PY:-$(command -v rp6502.py)}
RP6502_DIR=${RP6502_DIR:-nk}
[ -n "$RP6502_HOST" ] || { echo "set RP6502_HOST to the machine's address"; exit 1; }
term() {
    python3 tools/rpterm.py "$RP6502_PY" "$RP6502_HOST" "$RP6502_KEY" "$@" | tr -d '\r' |
        sed -e 's/'"$(printf '\033')"'[^a-zA-Z]*[a-zA-Z]//g'
}
term "cd /|2" "mkdir $RP6502_DIR|2" > /dev/null
( cd "$OUT" && python3 "$RP6502_PY" upload -d "$RP6502_HOST" -k "$RP6502_KEY" -w "$RP6502_DIR" bench-gap.rp6502 bench-paged.rp6502 ) || exit 1
term "cd /$RP6502_DIR|2" "load bench-gap.rp6502|8" "load bench-paged.rp6502|12" \
    "unlink bench-gap.rp6502|2" "unlink bench-paged.rp6502|2" "cd /|2"
