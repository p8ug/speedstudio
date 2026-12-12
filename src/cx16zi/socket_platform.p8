;
; nk on the Commander X16 with the serial / WiFi card (an ESP32 with
; ZiModem behind a UART) in place of the Calypso: the socket library's
; ZiModem driver.  The Makefile puts this directory before the
; library's src/cx16 for build/nkcx16zi.prg.
;
%import socket_zimodem
