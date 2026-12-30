#!/bin/sh
#
# make test-agent-f256: SpeedStudio with the control agent
# (build/f256-agent/speedstudio.pgz) on an F256K2.  The program is loaded
# over the debug port (foenixmgr run-pgz), and nkctl of ../prog8nkd types
# test/f256/agent.nkctl into it: a program typed, saved and built.
#
# The card's nk.conf must be there already, with host= this machine and
# port= NK_PORT: the agent calls the port after it.  (foenixmgr copy
# could write one; the test leaves the card's alone.)  It writes
# agent.p8 and agent.pgz to the card.  nkd is started here unless one
# listens on NK_PORT already.
#
#   FOENIXMGR    the directory of foenixmgr.ini (cpu=65c02; ~/.fnxmgr)
#   NKD_DIR      ../prog8nkd
#   NK_PORT      8056
#   SCRIPT       test/f256/agent.nkctl; TIMEOUT 120
#   PGZ          the program (make test-agent-f256flat: the build with
#                flat memory); OUT, where the logs go
#
PGZ=${PGZ:-build/f256-agent/speedstudio.pgz}
OUT=${OUT:-build/agent-f256}
NKD_DIR=${NKD_DIR:-../prog8nkd}
NK_PORT=${NK_PORT:-8056}
SCRIPT=${SCRIPT:-test/f256/agent.nkctl}
TIMEOUT=${TIMEOUT:-120}
FOENIXMGR=${FOENIXMGR:-$HOME/.fnxmgr}
export FOENIXMGR
mkdir -p "$OUT"
LOG=$OUT/nkd.log

if nc -z 127.0.0.1 "$NK_PORT" 2>/dev/null; then
    echo "using the nkd that listens on port $NK_PORT"
else
    python3 "$NKD_DIR/nkd.py" --host 0.0.0.0 --port "$NK_PORT" --work "$OUT/work" > "$LOG" 2>&1 &
    SRV=$!
    trap 'kill $SRV 2>/dev/null' EXIT INT TERM
    sleep 1
fi

(sleep 3; foenixmgr run-pgz "$PGZ" > "$OUT/foenixmgr.log" 2>&1) &
python3 "$NKD_DIR/nkctl.py" --port $((NK_PORT + 1)) --timeout "$TIMEOUT" "$SCRIPT" || { echo "the script failed"; exit 1; }
echo "ok: $SCRIPT"
