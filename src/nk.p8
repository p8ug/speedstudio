;
; nk: Network Kompile from the command line.  No editor: it reads
; nk.conf, sends the project's files of the disk to the server (nkd,
; protocol version 2), prints the toolchain's lines as they come, and
; writes the files that come back to the disk.
;
;   LOAD"NK",8
;   RUN                     nk.conf of the drive nk was loaded from
;   RUN:REM other.conf      another settings file
;
; nk.conf is SpeedStudio's: host=, port=, client=, target=, main= (the
; main file, which has to be named) and a line file=name for each other
; file.  charset=ascii says that the files are ASCII (or UTF-8) texts,
; not the machine's: they are sent as they are, and the server leaves
; them alone.
;
; On the X16 it is built for ISO as SpeedStudio is (the Makefile's
; X16_ENCODING), so that the two read the same nk.conf: it switches the
; screen to ISO and leaves it so.
;
; One program without overlays, uilib or extended memory, for the C64
; (C64 Ultimate) and the Commander X16.  The protocol's code is a copy
; of the block build of speedstudio.p8: the two share too little to be
; worth one module.  What comes back is written to the disk as it
; comes, with the connection open.
;
%zeropage basicsafe
%import textio
%import strings
%import conv
%import diskio
%import args
%import socket_platform

main {
    const ubyte VERSION = 2
    ; record types (ASCII letters, whatever the program's encoding)
    const ubyte REC_HELLO = $48     ; H
    const ubyte REC_PROJECT = $50   ; P
    const ubyte REC_FILE = $46      ; F
    const ubyte REC_DATA = $44      ; D
    const ubyte REC_BUILD = $42     ; B
    const ubyte REC_LOG = $4c       ; L
    const ubyte REC_ERROR = $45     ; E
    const ubyte REC_OUTPUT = $4f    ; O
    const ubyte REC_END = $5a       ; Z
    const ubyte FILE_TEXT = 1
    const ubyte FILE_MAIN = 2
    const uword PIECE = 512         ; the most bytes of a record's payload
    const ubyte STATUS_OK = 0
    ; the program is ISO: built with -encoding iso, on the X16, as
    ; SpeedStudio is there, whose nk.conf is ISO then
    const bool ISO = sys.target == 16 and 'a' == $61
    ; the character set, for the server: ISO, or PETSCII (the machine's
    ; own font shows the lines that come back)
    const ubyte CHARSET = if ISO 0 else 1

    ; The C64 Ultimate's turbo: the speed's step at $d031, 0 (1 MHz) to
    ; 15, when its "Turbo Control" lets programs set it ($ff otherwise,
    ; and then the speed is not nk's to change).  With turbo a file
    ; written to the Ultimate's drive had a wrong first byte now and
    ; then (docs/SPEEDSTUDIO.md, "Turbo and the disk"), and nk has
    ; little to do but read and write the disk: it runs at 1 MHz and
    ; puts the speed back when it ends.
    const uword SPEED = $d031
    const ubyte FASTEST = 15
    ubyte speed_before

    ; where the KERNAL keeps the device the program was loaded from
    const uword LOAD_DEVICE = if sys.target == 16 $0292 else $ba

    const ubyte FILES_MAX = 8
    const ubyte NAME = 17           ; a file's name and its 0

    str host = "?" * 39
    str ascii_host = "?" * 39
    str port = "?" * 5
    str client = "?" * 15
    str target = "?" * 15
    str main_file = "?" * 16
    str project_name = "?" * 16
    str conf = "?" * 16
    ubyte text_flag                 ; FILE_TEXT: the server converts the files
    uword files = memory("nk_files", FILES_MAX * NAME, 1)
    ubyte files_count

    uword io = memory("nk_io", 3 + PIECE + 1, 1)
    uword payload                   ; in io, behind the record's three bytes
    ubyte fd
    bool writing                    ; a file that came back is open
    bool write_failed
    ubyte written                   ; how many were written
    ubyte errors                    ; error records
    ubyte status = 255              ; of the build; 255: no end record came

    sub start() {
        ; (first: the arguments are in BASIC's input buffer)
        void strings.copy("nk.conf", conf)
        args.argc = 0
        if args.parse() and args.argc != 0 and @(args.argv[0]) != 0
            void strings.ncopy(args.argv[0], conf, len(conf))
        if ISO
            txt.chrout($0f)     ; (the X16's code for the ISO character set)
        else
            txt.lowercase()
        if sys.target == 64 {
            speed_before = @(SPEED)
            if speed_before != 0 and speed_before <= FASTEST {
                @(SPEED) = 0
                defer @(SPEED) = speed_before
            }
        }
        ; the drive nk was loaded from
        if @(LOAD_DEVICE) >= 8
            diskio.drivenumber = @(LOAD_DEVICE)
        payload = io + 3
        ; (a second RUN finds the variables as the first left them)
        files_count = 0
        text_flag = FILE_TEXT
        writing = false
        write_failed = false
        written = 0
        errors = 0
        status = 255

        void strings.copy("8056", port)
        void strings.copy("nk", client)
        ; (the server's target for programs of this machine)
        void strings.copy(if sys.target == 16 "cx16p8c" else "c64p8c", target)
        host[0] = 0
        main_file[0] = 0
        if not load_conf() {
            say2("no ", conf)
            return
        }
        if host[0] == 0 or main_file[0] == 0 {
            say2(conf, " needs host= and main=")
            return
        }
        if session() and status == STATUS_OK and not write_failed {
            txt.print_ub(written)
            txt.print(" files written\n")
        }
        close_output()
        socket.close_all()
    }

    ; ---- nk.conf ----

    sub load_conf() -> bool {
        if not diskio.f_open(conf)
            return false
        uword count = diskio.f_read(payload, PIECE - 1)
        diskio.f_close()
        payload[count] = 0
        uword pos = 0
        while payload[pos] != 0 {
            uword line = payload + pos
            while payload[pos] != 0 and payload[pos] != $0d and payload[pos] != $0a
                pos++
            if payload[pos] != 0 {
                payload[pos] = 0
                pos++
            }
            set(line)
        }
        return true
    }

    ; one line of nk.conf: key=value.  Other lines are left out.
    sub set(uword line) {
        ubyte equals
        bool found
        equals, found = strings.find(line, '=')
        if not found
            return
        line[equals] = 0
        uword value = line + equals + 1
        if strings.compare(line, "host") == 0
            void strings.ncopy(value, host, len(host))
        else if strings.compare(line, "port") == 0
            void strings.ncopy(value, port, len(port))
        else if strings.compare(line, "client") == 0
            void strings.ncopy(value, client, len(client))
        else if strings.compare(line, "target") == 0
            void strings.ncopy(value, target, len(target))
        else if strings.compare(line, "main") == 0
            void strings.ncopy(value, main_file, len(main_file))
        else if strings.compare(line, "charset") == 0 {
            if strings.compare(value, "ascii") == 0
                text_flag = 0
        }
        else if (strings.compare(line, "file") == 0 or strings.compare(line, "extra") == 0) and files_count < FILES_MAX and value[0] != 0 {
            void strings.ncopy(value, files + files_count * NAME, NAME - 1)
            files_count++
        }
    }

    ; ---- the build ----

    ; the connection's whole course; true when the end record came
    sub session() -> bool {
        txt.print("connecting to ")
        txt.print(host)
        txt.chrout(':')
        say(port)
        if not socket.init() {
            say2("network: ", socket.strerror(socket.errno))
            return false
        }
        fd = socket.create(socket.SOCK_STREAM)
        if fd == socket.INVALID_SOCKET {
            say2("socket: ", socket.strerror(socket.errno))
            return false
        }
        if ISO
            void strings.copy(host, ascii_host)
        else
            socket.to_ascii(host, ascii_host)
        if not socket.connect(fd, ascii_host, conv.str2uword(port)) {
            say2("connect: ", socket.strerror(socket.errno))
            return false
        }

        ; hello: the version, the character set, the client's name
        payload[0] = VERSION
        payload[1] = CHARSET
        void strings.copy(client, payload + 2)
        if not send(REC_HELLO, 2 + strings.length(client))
            return false

        ; the project (the main file's name without its ending), a 0, the
        ; target
        void strings.copy(main_file, project_name)
        ubyte dot
        bool found
        dot, found = strings.rfind(project_name, '.')
        if found and dot != 0
            project_name[dot] = 0
        ubyte length = strings.copy(project_name, payload)
        length++
        length += strings.copy(target, payload + length)
        if not send(REC_PROJECT, length)
            return false

        if not send_disk(main_file, text_flag | FILE_MAIN)
            return false
        ubyte i
        for i in 0 to FILES_MAX - 1 {
            if i == files_count
                break
            uword other = files + i * NAME
            if strings.compare(other, main_file) != 0 {
                if not send_disk(other, text_flag)
                    return false
            }
        }
        if not send(REC_BUILD, 0)
            return false
        say("building...")
        return receive()
    }

    ; sends the record whose payload is at payload
    sub send(ubyte kind, uword length) -> bool {
        io[0] = kind
        io[1] = lsb(length)
        io[2] = msb(length)
        if socket.send_all(fd, io, length + 3) == length + 3
            return true
        say2("send: ", socket.strerror(socket.errno))
        return false
    }

    ; a file of the disk, a piece at a time
    sub send_disk(str name, ubyte flags) -> bool {
        if not diskio.f_open(name) {
            say2("could not read ", name)
            return false
        }
        payload[0] = flags
        if not send(REC_FILE, 1 + strings.copy(name, payload + 1)) {
            diskio.f_close()
            return false
        }
        uword sent = 0
        bool ok = true
        repeat {
            uword piece = diskio.f_read(payload, PIECE)
            if piece == 0
                break
            if not send(REC_DATA, piece) {
                ok = false
                break
            }
            sent += piece
        }
        diskio.f_close()
        if ok {
            txt.print("sent ")
            txt.print(name)
            txt.print(", ")
            txt.print_uw(sent)
            say(" bytes")
        }
        return ok
    }

    ; the server's records, up to the end record
    sub receive() -> bool {
        socket.timeout = 120 * 60       ; a toolchain may be silent for long
        repeat {
            if socket.recv_all(fd, io, 3) != 3
                break
            uword length = mkword(io[2], io[1])
            if length > PIECE {
                say("a record that is too long")
                return false
            }
            if length != 0 and socket.recv_all(fd, payload, length) != length
                break
            payload[length] = 0
            when io[0] {
                REC_LOG -> say(payload)
                REC_ERROR -> errors++
                REC_OUTPUT -> {
                    close_output()
                    if length > 4 {
                        txt.print("receiving ")
                        txt.print(payload + 4)
                        txt.print(", ")
                        txt.print_uw(mkword(payload[1], payload[0]))
                        say(" bytes")
                        if diskio.exists(payload + 4)
                            diskio.delete(payload + 4)
                        if diskio.f_open_w(payload + 4)
                            writing = true
                        else
                            failed()
                    }
                }
                REC_DATA -> {
                    if writing and not diskio.f_write(payload, length)
                        failed()
                }
                REC_END -> {
                    close_output()
                    if length >= 3 {
                        status = payload[0]
                        say(payload + 3)
                    }
                    return true
                }
            }
        }
        if socket.errno == socket.EOK
            say("the server closed the connection")
        else
            say2("receive: ", socket.strerror(socket.errno))
        return false
    }

    sub close_output() {
        if writing {
            diskio.f_close_w()
            writing = false
            written++
        }
    }

    sub failed() {
        say2("not written: ", diskio.status())
        if writing
            diskio.f_close_w()
        writing = false
        write_failed = true
    }

    sub say(str line) {
        txt.print(line)
        txt.nl()
    }

    sub say2(str first, str second) {
        txt.print(first)
        say(second)
    }
}
