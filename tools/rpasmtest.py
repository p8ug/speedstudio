#!/usr/bin/env python3
"""
SpeedStudio's test build with the assembler (make rp6502-asm) in
rp6502-emu, driven by uilib's uictl: the files named are put into the
machine's directory, the script is run, and the files asked for are
copied out afterwards.

    rpasmtest.py UICTL ROM SCRIPT [--out DIR] [file ...]

Besides uictl's commands a script has

    time some text      runs frames until the screen has the text and
                        prints how many (of 1/60 s)
"""
import argparse
import importlib.util
import os
import shutil
import sys


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("uictl")
    parser.add_argument("rom")
    parser.add_argument("script")
    parser.add_argument("--out", help="the machine's files are copied here at the end")
    parser.add_argument("--timeout", type=float, default=60)
    parser.add_argument("files", nargs="*")
    args = parser.parse_args()

    spec = importlib.util.spec_from_file_location("uictl", args.uictl)
    uictl = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(uictl)

    # the files are there before the program starts (it reads nk.conf
    # then): uictl makes the machine's directory, this one fills it
    make = uictl.tempfile.mkdtemp

    def filled(**kwargs):
        made = make(**kwargs)
        for name in args.files:
            shutil.copy(name, made)
        return made

    uictl.tempfile.mkdtemp = filled
    machine = uictl.Rp6502(args.rom, args.timeout)
    number = 0
    status = 0
    try:
        for number, line in enumerate(open(args.script, encoding="ascii"), 1):
            if line.startswith("time "):
                text = line[5:].strip()
                frames = 0
                while not machine.has(text):
                    machine._command("run 1")
                    frames += 1
                    if frames > args.timeout * 60:
                        raise uictl.TestError(f"the screen did not show {text!r}")
                print(f"time: {frames} frames ({frames / 60:.2f} s) to {text!r}")
                machine.settle()
                continue
            if not uictl.run_line(machine, line):
                break
    except (uictl.TestError, OSError) as error:
        print(f"rpasmtest: line {number}: {error}", file=sys.stderr)
        status = 1
    if args.out:
        os.makedirs(args.out, exist_ok=True)
        for name in os.listdir(machine.dir):
            if name != os.path.basename(args.rom):
                shutil.copy(os.path.join(machine.dir, name), args.out)
    return status


if __name__ == "__main__":
    sys.exit(main())
