#!/usr/bin/env python3
#
# Writes sample sources for trying SpeedStudio with larger texts and a
# project of several files (made for the Picocomputer 6502, whose text is
# in XRAM; they are plain Prog8 and build for any target):
#
#   rpsamples.py <directory> [host [port]]
#
#   big.p8      one program of about 30 KB
#   demo.p8     a project's main file (about 6 KB), which imports
#   shapes.p8   about 14 KB, and
#   words.p8    about 10 KB
#   nk.conf     main=demo.p8 with the two as the project's files
#
import os, sys

out = sys.argv[1]
host = sys.argv[2] if len(sys.argv) > 2 else "192.168.1.2"
port = sys.argv[3] if len(sys.argv) > 3 else "8056"
os.makedirs(out, exist_ok=True)

WORDS = ["amber", "birch", "cedar", "delta", "ember", "fjord", "grove", "haven",
         "inlet", "junco", "knoll", "larch", "marsh", "north", "ocean", "prism"]


def subs(block, prefix, size, call):
    """A block of subroutines, about size bytes; returns the text and names."""
    text = [f"{block} {{", ""]
    names = []
    n = 0
    while sum(len(l) + 1 for l in text) < size:
        name = f"{prefix}{n:03d}"
        word = WORDS[n % len(WORDS)]
        text += [
            f"    ; {name}: the {word} one, number {n}",
            f"    sub {name}(ubyte count) -> uword {{",
            f"        uword total = {n * 7 + 1}",
            f"        ubyte i",
            f"        for i in 0 to count {{",
            f"            total += i * {n % 9 + 1}",
            f"            if total > {5000 + n * 13}",
            f"                total -= {1000 + n}",
            f"        }}",
            f"        {call}(\"{word} {n}: \")",
            f"        return total",
            f"    }}",
            "",
        ]
        names.append(name)
        n += 1
    text += ["}", ""]
    return "\n".join(text), names


def write(name, text):
    with open(os.path.join(out, name), "w", newline="\n") as f:
        f.write(text)
    print(f"{name}: {len(text)} bytes")


# one large program
body, names = subs("work", "step", 28000, "txt.print")
calls = "\n".join(f"        txt.print_uw(work.{n}({i % 20}))\n        txt.nl()" for i, n in enumerate(names[:12]))
write("big.p8", f"""; big.p8: a large text for the editor ({len(names)} subroutines)
%import textio

main {{
    sub start() {{
        txt.print("big: the first twelve of {len(names)}\\n")
{calls}
    }}
}}

{body}""")

# a project of three files
shapes, shape_names = subs("shapes", "shape", 13500, "txt.print")
words, word_names = subs("words", "word", 9500, "txt.print")
write("shapes.p8", "; shapes.p8: a file of the project demo\n%import textio\n\n" + shapes)
write("words.p8", "; words.p8: a file of the project demo\n%import textio\n\n" + words)
main_subs, main_names = subs("local", "task", 4500, "txt.print")
calls = "\n".join(
    f"        txt.print_uw({b}.{n}({i + 3}))\n        txt.nl()"
    for i, (b, n) in enumerate(
        [("shapes", n) for n in shape_names[:4]] + [("words", n) for n in word_names[:4]] + [("local", n) for n in main_names[:4]]
    )
)
write("demo.p8", f"""; demo.p8: the main file of a project with shapes.p8 and words.p8
%import textio
%import shapes
%import words

main {{
    sub start() {{
        txt.print("demo: three files\\n")
{calls}
    }}
}}

{main_subs}""")
write("nk.conf", f"host={host}\nport={port}\nclient=rp6502\nmain=demo.p8\nfile=shapes.p8\nfile=words.p8\n")
