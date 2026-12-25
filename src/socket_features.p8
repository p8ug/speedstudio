; nk's copy of the socket library's switches (at b94ea27; it has to have
; every constant of that file), for every machine: without UDP, which nk
; does not use.  The others are the library's.
socket_features {
    %option ignore_unused

    ; UCI (C64/C128): remember the firmware handles of open sockets in the
    ; cassette buffer (socket_platform.TRACK_ADDR), and in init() close the ones
    ; a previous program left open.  The firmware keeps a socket until it is
    ; closed or the machine is reset, and has only about ten: a program that
    ; exits without closing its sockets, run a few times, leaves none (also
    ; not for the Ultimate's own web server and telnet).  Off: programs must
    ; call socket.close() / close_all() on every way out, also RUN/STOP.
    ; Do not use tape I/O with it on.
    const bool TRACK_SOCKETS = true

    ; UCI (C64/C128): let one recv() move up to 1472 bytes (MAX_RECV), the most
    ; the firmware sends for one READ_SOCKET (in two reply blocks).  A UDP
    ; datagram of up to 1472 bytes then arrives whole.  Off: MAX_RECV is 892
    ; (one reply block), a longer datagram is cut off (EMSGSIZE), and the
    ; driver's reply buffer is about 580 bytes smaller.  Buffers that are
    ; passed to recv() with size MAX_RECV must hold MAX_RECV bytes.
    const bool BIG_READS = true

    ; UDP (SOCK_DGRAM sockets).  Off: connect() and bind() of a SOCK_DGRAM
    ; socket fail with EOPNOTSUPP, and the UDP code is left out; on the X16
    ; (Calypso) so is the driver's 1491 byte datagram buffer.  For programs
    ; that use only TCP.
    const bool UDP = false

    ; ZiModem (the X16 serial / WiFi card): the serial speed init() asks
    ; the modem for once it has found it (at any speed from 300 baud up):
    ; 0 115200, 1 230400, 2 460800, 3 921600.  230400 has passed a 30
    ; minute soak; 460800 and up lose a command reply now and then.  If the
    ; modem does not answer at that speed the driver looks for it again
    ; (driver_info() names the speed in use).  Not written to the modem.
    const ubyte ZIMODEM_SPEED = 1

    ; ZiModem: connections open at once, 1 to 4.  Each has a 512 byte
    ; receive ring in main memory, so each one less saves 512 bytes.
    ; nk has one, and a second in the build with the control agent.
    const ubyte ZIMODEM_SOCKETS = 2

    ; ZiModem: the UART's address; 0: the card's own (the library's)
    const uword ZIMODEM_BASE = 0

    ; mega-ip (MEGA65): the address from DHCP (0), names looked up by
    ; DNS, and no listen(), which nk has no use for
    const long MEGAIP_ADDRESS = 0
    const long MEGAIP_GATEWAY = 0
    const long MEGAIP_NETMASK = $ffffff00
    const bool MEGAIP_DNS = true
    const long MEGAIP_DNS_SERVER = 0
    const bool MEGAIP_LISTEN = false

    ; the F256K's MicroKernel driver and the F256K2's WizFi360 driver:
    ; not used here (the library's values)
    const ubyte F256_SOCKETS = 4
    const bool F256_DNS = true
    const long F256_DNS_SERVER = 0
    const ubyte WIZFI_SOCKETS = 4
    const uword WIZFI_RING = 2048

    ; W6100 (the F256K2's wired Ethernet): connections open at once.
    ; nk has one, and a second in the build with the control agent.
    const ubyte W6100_SOCKETS = 2
}
