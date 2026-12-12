;
; nk's network on the Commander X16 with the serial / WiFi card: the
; ZiModem driver keeps what it needs in main memory and finds the card
; itself (socket.init()), so there is nothing to set up.
;
; The driver's receive rings and buffers (2.4 KB) are in main memory,
; which the Calypso build does not have to spare.  So the card's UART
; goes beside the driver that calls it, in an overlay of their own (the
; driver is larger than the Calypso's, which is beside the protocol),
; and diskio into an overlay too: with no net.bin it loads nothing to
; $a000, where the overlays are, and nk hands it only buffers of main
; memory.
%overlay 7, socket, socket_uart
%overlay 2, diskio

nk_net {
    %option ignore_unused

    sub setup() {
    }
}
