#!/usr/bin/env python3
#
# Types lines into a Picocomputer 6502's monitor and prints what comes
# back: the SDK's rp6502.py has a terminal, which wants one, so it runs
# here on a pty.
#
#   rpterm.py <rp6502.py> <device or address> <passkey> <line>...
#
# A line "load nk.rp6502|15" is followed by 15 seconds of reading (4
# without a number).  A line "keys:\x1b[15~|10" is sent as it is, without
# a Return: the keys of a program that reads the console (here F5).
#
import os, pty, sys, time, select
tool, dev, key = sys.argv[1:4]
lines = sys.argv[4:]
pid, fd = pty.fork()
if pid == 0:
    os.execvp(sys.executable, [sys.executable, tool, "term", "-d", dev, "-k", key])
def pump(seconds):
    end = time.time() + seconds
    out = b""
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            try:
                data = os.read(fd, 4096)
            except OSError:
                break
            if not data:
                break
            out += data
    sys.stdout.write(out.decode("latin-1"))
    sys.stdout.flush()
pump(3)
for line in lines:
    wait = 4
    if "|" in line:
        line, w = line.rsplit("|", 1); wait = float(w)
    if line.startswith("keys:"):
        # a program's keys, as a terminal sends them: \e, \r, \xNN
        os.write(fd, line[5:].encode().decode("unicode_escape").replace("\\e", "\x1b").encode("latin-1"))
    else:
        os.write(fd, line.encode() + b"\r")
    pump(wait)
# the terminal's own way out, so that the machine's telnet is free again
try:
    os.write(fd, b"\x01x")
    pump(1)
    os.kill(pid, 15)
except OSError:
    pass
os.waitpid(pid, 0)
