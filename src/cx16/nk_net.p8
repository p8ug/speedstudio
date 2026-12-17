;
; nk's network on the Commander X16 with a Calypso (the build for the
; serial card has src/cx16zi/nk_net.p8 in its place).
;
; the driver beside the protocol
%overlay 4, socket
; (reading NET.CFG switches no bank and loads nothing to $a000: it can be
; in an overlay, where the rest of socket_calypso_hw cannot)
%overlay 4, socket_calypso_hw.chosen_file, socket_calypso_hw.hex_word

nk_net {
    %option ignore_unused

    ; before socket.init(), and after xmem.init(): a bank of xmem's for
    ; net.bin.  A region starts anywhere in a bank, so it is two banks
    ; long, and the bank is the first whole one in it.  (Without one the
    ; socket library takes the top bank.)
    sub setup() {
        if socket_calypso_hw.netbank == 0 {
            long region = xmem.reserve("nk_net", 2 * xdev.BANK_SIZE)
            if region != 0
                socket_calypso_hw.netbank = xdev.bank_of(region + (xdev.BANK_SIZE - 1))
        }
    }
}
