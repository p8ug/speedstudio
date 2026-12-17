; SpeedStudio on the Picocomputer 6502 keeps the editor's text in uilib's
; page store, its pages in XRAM (xmem's region "nk_text").  This file is
; used instead of uilib's own uilib_editstore.p8 (the gap buffer) because
; src/rp6502 comes before uilib in -srcdirs.
%import uilib_pagestore
