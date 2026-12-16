; nk on the MEGA65 keeps the editor's text in uilib's page store, its pages
; in the attic RAM.  This file is used instead of uilib's own
; uilib_editstore.p8 (the gap buffer) because src/mega65 comes before uilib
; in -srcdirs.
%import uilib_pagestore
