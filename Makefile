#
# Simple Makefile for a Prog8 program.
#

# Cross-platform removal command
ifeq ($(OS),Windows_NT)
    CLEAN_ALL = rmdir /S /Q build
    CP = copy
    RM = del /Q
    MD = mkdir
else
    CLEAN_ALL = $(RM) -r build
    CP = cp -p
    RM = rm -f
    MD = mkdir -p
endif

PCC=p8c
PCCARGS=-asmlist

# SpeedStudio (the editor with menus; src/speedstudio.p8) and nk (Network
# Kompile from the command line; src/nk.p8), for each machine in a
# folder of its own: c64, cx16 (the X16 with a Calypso) and cx16zi (the
# X16 with the serial / WiFi card).  The programs have the same names in
# each: speedstudio.prg asks for its overlays as speedstudio.non, which
# the 16 characters of a Commodore disk's names have room for.
MACHINES = c64 cx16 cx16zi
PROGS	= $(foreach m,$(MACHINES),build/$(m)/speedstudio.prg build/$(m)/nk.prg)

# A disk image for the C64 with SpeedStudio, its overlays (which the
# program reads from the disk it was loaded from) and nk.
DISK	= build/speedstudio.d81

# SpeedStudio on the X16 is in ISO (uilib.ISO, with p8c's -encoding iso):
# its texts, nk.conf and file names are ISO then.  For PETSCII:
#   make X16_ENCODING=
X16_ENCODING = -encoding iso

# REU size in KB for the emulator
EMU_REUSIZE = 16384

# (p8lib.lock too: a new version of a library is a reason to build again)
SRCS	= $(wildcard src/*.p8) p8lib.lock
SRCS_C64 = $(SRCS) $(wildcard src/c64/*)
SRCS_CX16 = $(SRCS) $(wildcard src/cx16/*) build/x16.encoding
SRCS_CX16ZI = $(SRCS_CX16) $(wildcard src/cx16zi/*)

# The -srcdirs of a target: "p8lib srcdirs -own" puts this project's src
# and src/<target> before the libraries', so src/c64/uilib_editstore.p8 is
# used in place of uilib's (which uilib's p8lib.toml allows).  For the
# serial card's builds src/cx16zi comes before them all: it has the
# socket_platform.p8 that chooses the ZiModem driver, and its nk_net.p8.
# $(call build,target,p8c's other arguments,directories before the others)
define build
	$(MD) $(dir $@)
	dirs=$$(p8lib srcdirs -target $(1) -own) || exit 1; \
	$(PCC) $(PCCARGS) -meminfo -target $(1) $(2) -srcdirs "$(3)$$dirs" -o $@ $<
endef

all: build $(PROGS) mega65 rp6502 f256

build:
	$(MD) build

# (rewritten when X16_ENCODING is another than at the last build, so that
# the X16's programs are built again then)
build/x16.encoding: FORCE | build
	@echo "$(X16_ENCODING)" | cmp -s - $@ || echo "$(X16_ENCODING)" > $@

FORCE:

build/c64/speedstudio.prg: src/speedstudio.p8 $(SRCS_C64)
	$(call build,c64,,)

build/cx16/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16)
	$(call build,cx16,$(X16_ENCODING),)

build/cx16zi/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16ZI)
	$(call build,cx16,$(X16_ENCODING),src/cx16zi:)

# nk: one program, no overlays; on the X16 in the encoding SpeedStudio
# has, so that the two read the same nk.conf
build/c64/nk.prg: src/nk.p8 $(SRCS_C64)
	$(call build,c64,,)

build/cx16/nk.prg: src/nk.p8 $(SRCS_CX16)
	$(call build,cx16,$(X16_ENCODING),)

build/cx16zi/nk.prg: src/nk.p8 $(SRCS_CX16ZI)
	$(call build,cx16,$(X16_ENCODING),src/cx16zi:)

# The MEGA65 (its Ethernet, with mega-ip: the socket library's ETHML.BIN
# has to be on the SD card): "make mega65", and part of "make".  It asks
# the server for C64 programs (GO64) unless nk.conf has target=.
SRCS_MEGA65 = $(SRCS) $(wildcard src/mega65/*)

.PHONY: mega65 test test-nk-xemu test-xemu test-agent-xemu
mega65: build/mega65/nk.prg build/mega65/speedstudio.prg

build/mega65/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65)
	$(call build,mega65,,)

build/mega65/nk.prg: src/nk.p8 $(SRCS_MEGA65)
	$(call build,mega65,,)

# nk for Xemu, whose Ethernet gets no address from DHCP: the same with a
# static address (M65_ADDRESS, M65_GATEWAY; as hexadecimal longs) in a
# copy of the socket library's switches
M65_ADDRESS = c0a84641
M65_GATEWAY = c0a84601
build/mega65-xemu/socket_features.p8: src/socket_features.p8 FORCE
	@$(MD) $(dir $@)
	@sed -e 's/MEGAIP_ADDRESS = 0/MEGAIP_ADDRESS = $$$(M65_ADDRESS)/' -e 's/MEGAIP_GATEWAY = 0/MEGAIP_GATEWAY = $$$(M65_GATEWAY)/' $< | cmp -s - $@ || \
	    sed -e 's/MEGAIP_ADDRESS = 0/MEGAIP_ADDRESS = $$$(M65_ADDRESS)/' -e 's/MEGAIP_GATEWAY = 0/MEGAIP_GATEWAY = $$$(M65_GATEWAY)/' $< > $@

build/mega65-xemu/nk.prg: src/nk.p8 $(SRCS_MEGA65) build/mega65-xemu/socket_features.p8
	$(call build,mega65,,build/mega65-xemu:)

build/mega65-xemu/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) build/mega65-xemu/socket_features.p8
	$(call build,mega65,,build/mega65-xemu:)

# with the control agent (test/agent/nk_features.p8), which has a
# connection of its own beside the build's: mega-ip has three
build/mega65-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) test/agent/nk_features.p8
	$(call build,mega65,,$(CURDIR)/test/agent:)

build/mega65-xemu-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) test/agent/nk_features.p8 build/mega65-xemu/socket_features.p8
	$(call build,mega65,,$(CURDIR)/test/agent:build/mega65-xemu:)

# The C64 with the assembler (test/asm/c64): "make c64-asm", and without
# the network "make c64-asm-only" (test/asmonly).  With p8c's -ovsmall,
# which makes the room in main memory; the one with the network ends at
# $abff, the most there is, and has no room for the control agent.
# "make test-c64-asm" (tools/c64asmtest.sh; BUILD=build/c64-asm for the
# other) types a source on the C64 Ultimate, assembles it and compares
# the program with 64tass's.
SRCS_C64_ASM = $(wildcard test/asm/*.p8 test/asm/c64/*.p8)
.PHONY: c64-asm c64-asm-only test-c64-asm
c64-asm: build/c64-asm/speedstudio.prg
c64-asm-only: build/c64-asm-only/speedstudio.prg
build/c64-asm/speedstudio.prg: src/speedstudio.p8 $(SRCS_C64) $(SRCS_C64_ASM)
	$(call build,c64,-ovsmall -map,$(CURDIR)/test/asm/c64:$(CURDIR)/test/asm:)
build/c64-asm-only/speedstudio.prg: src/speedstudio.p8 $(SRCS_C64) $(SRCS_C64_ASM) $(wildcard test/asmonly/*.p8)
	$(call build,c64,-ovsmall -map,$(CURDIR)/test/asmonly:$(CURDIR)/test/asm/c64:$(CURDIR)/test/asm:)
test-c64-asm: build/c64-asm-only/speedstudio.prg
	tools/c64asmtest.sh

# The MEGA65 with the assembler (test/asm/mega65): "make mega65-asm",
# and without the network "make mega65-asm-only" (test/asmonly).  Both
# with p8c's -ovsmall: a way into an overlay is 9 bytes of main memory
# there, not 47, and without it the main program is 4 KB too long.
# The MEGA65's build has the 45GS02's instructions.
SRCS_M65_ASM = $(wildcard test/asm/*.p8 test/asm/mega65/*.p8)
.PHONY: mega65-asm mega65-asm-only
mega65-asm: build/mega65-asm/speedstudio.prg
mega65-asm-only: build/mega65-asm-only/speedstudio.prg
build/mega65-asm/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) $(SRCS_M65_ASM)
	$(call build,mega65,-ovsmall -map,$(CURDIR)/test/asm/mega65:$(CURDIR)/test/asm:)
build/mega65-asm-only/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) $(SRCS_M65_ASM) $(wildcard test/asmonly/*.p8)
	$(call build,mega65,-ovsmall -map,$(CURDIR)/test/asmonly:$(CURDIR)/test/asm/mega65:$(CURDIR)/test/asm:)
# (for Xemu: the assembler's build with the static address)
build/mega65-xemu-asm/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) $(SRCS_M65_ASM) build/mega65-xemu/socket_features.p8
	$(call build,mega65,-ovsmall -map,$(CURDIR)/test/asm/mega65:$(CURDIR)/test/asm:build/mega65-xemu:)

# in Xemu (XEMU_HOST, XMEGA65): "make test-asm-xemu" types a source into
# the build without the network, assembles it and compares the program
# with 64tass's (tools/m65asmtest.sh); "make test-xemu-asm" is make
# test-xemu, a build through the server, with the assembler's build
.PHONY: test-asm-xemu test-xemu-asm
test-asm-xemu: build/mega65-asm-only/speedstudio.prg
	tools/m65asmtest.sh
test-xemu-asm: build/mega65-xemu-asm/speedstudio.prg
	BUILD=build/mega65-xemu-asm tools/m65sstest.sh

# on a real MEGA65 (tools/m65hwtest.sh: ETHERLOAD, mega65_ftp; both
# reset the machine): "make test-mega65-hw" builds through nkd with the
# agent's build, and assembles a source in the assembler's build with
# the agent (build/mega65-asm-agent)
.PHONY: test-mega65-hw
build/mega65-asm-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_MEGA65) $(SRCS_M65_ASM) $(wildcard test/agent/*.p8)
	$(call build,mega65,-ovsmall -map,$(CURDIR)/test/asm/mega65:$(CURDIR)/test/asm:$(CURDIR)/test/agent:)
test-mega65-hw: build/mega65-agent/speedstudio.prg build/mega65-asm-agent/speedstudio.prg
	tools/m65hwtest.sh

# Every build with the assembler: "make asm" (the build on GitHub makes
# them too, to see that they fit; they need p8p8 0.14.0, for -ovsmall).
.PHONY: asm
asm: c64-asm c64-asm-only cx16-asm cx16-asm-only mega65-asm mega65-asm-only f256-asm rp6502-asm

# The Picocomputer 6502 (a RIA W: Wi-Fi, the socket library's modems):
# nk and SpeedStudio: "make rp6502", and part of "make".  They ask the
# server for rp6502p8c.  SpeedStudio's overlays
# are files inside its ROM file.
SRCS_RP6502 = $(SRCS) $(wildcard src/rp6502/*)

.PHONY: rp6502 test-nk-rp6502-emu test-nk-rp6502 test-rp6502-emu test-rp6502
rp6502: build/rp6502/nk.rp6502 build/rp6502/speedstudio.rp6502

build/rp6502/speedstudio.rp6502: src/speedstudio.p8 $(SRCS_RP6502)
	$(call build,rp6502,,)

# a test build with an assembler of its own (the p8asm library;
# test/asm/nk_asm.p8): "make rp6502-asm".  Build assembles a source whose
# name ends in .asm or .s on the machine, without the server.
# "make test-rp6502-asm" (tools/rpasmtest.sh) builds sources with it in
# rp6502-emu and compares the programs with 64tass's.
.PHONY: rp6502-asm test-rp6502-asm
rp6502-asm: build/rp6502-asm/speedstudio.rp6502
test-rp6502-asm: build/rp6502-asm/speedstudio.rp6502
	@tools/rpasmtest.sh
build/rp6502-asm/speedstudio.rp6502: src/speedstudio.p8 $(SRCS_RP6502) $(wildcard test/asm/*.p8 test/asm/rp6502/*.p8)
	$(call build,rp6502,-map,$(CURDIR)/test/asm/rp6502:$(CURDIR)/test/asm:)
# without the network (test/asmonly): "make rp6502-asm-only"
.PHONY: rp6502-asm-only
rp6502-asm-only: build/rp6502-asm-only/speedstudio.rp6502
build/rp6502-asm-only/speedstudio.rp6502: src/speedstudio.p8 $(SRCS_RP6502) $(wildcard test/asm/*.p8 test/asm/rp6502/*.p8 test/asmonly/*.p8)
	$(call build,rp6502,-map,$(CURDIR)/test/asmonly:$(CURDIR)/test/asm/rp6502:$(CURDIR)/test/asm:)

# The same for the Commander X16 (a Calypso): "make cx16-asm"
# (build/cx16-asm, and build/cx16-asm-agent with the control agent for
# "make test-cx16-asm", tools/x16asmtest.sh).  Its pages of extended
# memory are copied, not used in place, so that the text's store can be
# in overlays (test/asm/cx16/nk_asm_platform.p8): the compiler's
# xmem_device.p8 with MAPPED false, made here from the installed one.
# (beside the p8c in the path: <prefix>/bin/p8c, <prefix>/lib/p8p8)
P8P8_LIB ?= $(abspath $(dir $(shell command -v $(PCC)))../lib/p8p8)
SRCS_X16_ASM = $(wildcard test/asm/*.p8 test/asm/cx16/*.p8) build/cx16-asm-src/xmem_device.p8
.PHONY: cx16-asm test-cx16-asm
cx16-asm: build/cx16-asm/speedstudio.prg build/cx16-asm-agent/speedstudio.prg
test-cx16-asm: build/cx16-asm-agent/speedstudio.prg
	@tools/x16asmtest.sh
build/cx16-asm-src/xmem_device.p8: $(P8P8_LIB)/targets/cx16/xmem_device.p8
	$(MD) $(dir $@)
	sed 's/const bool MAPPED = true /const bool MAPPED = false/' $< > $@
	grep -q 'const bool MAPPED = false' $@
build/cx16-asm/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16) $(SRCS_X16_ASM)
	$(call build,cx16,$(X16_ENCODING) -map,$(CURDIR)/test/asm/cx16:$(CURDIR)/build/cx16-asm-src:$(CURDIR)/test/asm:)
build/cx16-asm-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16) $(SRCS_X16_ASM) $(wildcard test/agent/*.p8)
	$(call build,cx16,$(X16_ENCODING) -map,$(CURDIR)/test/asm/cx16:$(CURDIR)/build/cx16-asm-src:$(CURDIR)/test/asm:$(CURDIR)/test/agent:)

# The X16 without the network: the editor and the assembler, nothing of
# the socket library ("make cx16-asm-only"; test/asmonly/nk_features.p8
# has NETWORK false).  Every build is the assembler's.
.PHONY: cx16-asm-only
cx16-asm-only: build/cx16-asm-only/speedstudio.prg
build/cx16-asm-only/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16) $(SRCS_X16_ASM) $(wildcard test/asmonly/*.p8)
	$(call build,cx16,$(X16_ENCODING) -map,$(CURDIR)/test/asmonly:$(CURDIR)/test/asm/cx16:$(CURDIR)/build/cx16-asm-src:$(CURDIR)/test/asm:)

# The X16 with the serial / WiFi card and the assembler: "make
# cx16zi-asm" (build/cx16zi-asm; src/cx16zi before the others, as in
# its ordinary build).  Without the network that card's build is "make
# cx16-asm-only": nothing of a network driver is in it.
.PHONY: cx16zi-asm
cx16zi-asm: build/cx16zi-asm/speedstudio.prg
build/cx16zi-asm/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16ZI) $(SRCS_X16_ASM)
	$(call build,cx16,$(X16_ENCODING) -map,src/cx16zi:$(CURDIR)/test/asm/cx16:$(CURDIR)/build/cx16-asm-src:$(CURDIR)/test/asm:)

# The Foenix F256K2 (its W6100, the wired Ethernet: the socket library's
# driver): nk and SpeedStudio, "make f256", and part of "make" since
# p8p8 0.14.0.  They ask the server for f256p8c.
# SpeedStudio's overlays are segments of its own .pgz.
# "make test-f256-emu" (tools/f256sstest.sh) runs SpeedStudio in MAME's
# F256K, which has no W6100, its keys pressed by uilib's uictl
# (test/f256/edit.uictl); F256_DIR has that MAME, its ROM set and an SD
# card image (or F256_MAME, F256_ROMS, F256_SDCARD each).
SRCS_F256 = $(SRCS) $(wildcard src/f256/*)

.PHONY: f256 test-f256-emu
f256: build/f256/nk.pgz build/f256/speedstudio.pgz

build/f256/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256)
	$(call build,f256,,)

build/f256/nk.pgz: src/nk.p8 $(SRCS_F256)
	$(call build,f256,,)

test-f256-emu: build/f256/speedstudio.pgz
	tools/f256sstest.sh

# with the control agent (test/agent/nk_features.p8): "make
# test-agent-f256" (tools/f256agenttest.sh) runs it on an F256K2 over
# the debug port and drives it with nkctl, against nkd here
.PHONY: test-agent-f256
build/f256-agent/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256) $(wildcard test/agent/*.p8)
	$(call build,f256,,$(CURDIR)/test/agent:)

test-agent-f256: build/f256-agent/speedstudio.pgz
	tools/f256agenttest.sh

# The F256 with the assembler of its own: "make f256-asm"
# (build/f256-asm), the X16's arrangement (test/asm/f256): the compiler's
# xmem_device.p8 with MAPPED false, made here; the file written is a
# .pgz.  "make test-f256-asm" (tools/f256sstest.sh, test/f256/asm.uictl)
# types a source in MAME's F256K, assembles it and runs the program.
SRCS_F256_ASM = $(wildcard test/asm/*.p8 test/asm/f256/*.p8) build/f256-asm-src/xmem_device.p8
.PHONY: f256-asm test-f256-asm
f256-asm: build/f256-asm/speedstudio.pgz
test-f256-asm: build/f256-asm/speedstudio.pgz
	@PGZ=$< SCRIPT=test/f256/asm.uictl TIMEOUT=60 tools/f256sstest.sh
build/f256-asm-src/xmem_device.p8: $(P8P8_LIB)/targets/f256/xmem_device.p8
	$(MD) $(dir $@)
	sed 's/const bool MAPPED = true /const bool MAPPED = false/' $< > $@
	grep -q 'const bool MAPPED = false' $@
build/f256-asm/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256) $(SRCS_F256_ASM)
	$(call build,f256,-map,$(CURDIR)/test/asm/f256:$(CURDIR)/build/f256-asm-src:$(CURDIR)/test/asm:)
# without the network (test/asmonly): "make f256-asm-only"; nothing of
# the W6100's driver, so for an F256K or Jr. too
.PHONY: f256-asm-only
f256-asm-only: build/f256-asm-only/speedstudio.pgz
build/f256-asm-only/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256) $(SRCS_F256_ASM) $(wildcard test/asmonly/*.p8)
	$(call build,f256,-map,$(CURDIR)/test/asmonly:$(CURDIR)/test/asm/f256:$(CURDIR)/build/f256-asm-src:$(CURDIR)/test/asm:)

# The F256K2 with flat memory (p8c's f256flat: the 65816 in native mode,
# an overlay a bank of 64 KB): "make f256flat", the F256's sources and
# overlay lists as they are (p8lib has no directory for the target and
# takes src/f256).  No emulator has this machine.
# "make f256flat-asm" is its build with the assembler: the F256's glue
# with its overlays 8 to 15 all in bank 6 (made here; a program has
# banks 1 to 7), and no copy of xmem_device (MAPPED is false there).
.PHONY: f256flat f256flat-asm
f256flat: build/f256flat/nk.pgz build/f256flat/speedstudio.pgz
f256flat-asm: build/f256flat-asm/speedstudio.pgz
define flatbuild
	$(MD) $(dir $@)
	dirs=$$(p8lib srcdirs -target f256flat -own 2>/dev/null) || exit 1; \
	$(PCC) $(PCCARGS) -meminfo -target f256flat $(1) -srcdirs "$(2)$$dirs" -o $@ $<
endef
build/f256flat/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256)
	$(call flatbuild,,)
build/f256flat/nk.pgz: src/nk.p8 $(SRCS_F256)
	$(call flatbuild,,)
# with the control agent, on an F256K2: "make test-agent-f256flat"
.PHONY: test-agent-f256flat
build/f256flat-agent/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256) $(wildcard test/agent/*.p8)
	$(call flatbuild,,$(CURDIR)/test/agent:)
test-agent-f256flat: build/f256flat-agent/speedstudio.pgz
	PGZ=$< OUT=build/agent-f256flat tools/f256agenttest.sh
build/f256flat-asm-src/nk_asm_platform.p8: test/asm/f256/nk_asm_platform.p8
	$(MD) $(dir $@)
	sed -E 's/^%overlay (8|9|1[0-5]),/%overlay 6,/' $< > $@
	cp test/asm/f256/p8asm_features.p8 $(dir $@)
build/f256flat-asm/speedstudio.pgz: src/speedstudio.p8 $(SRCS_F256) $(wildcard test/asm/*.p8 test/asm/f256/*.p8) build/f256flat-asm-src/nk_asm_platform.p8
	$(call flatbuild,-map,$(CURDIR)/build/f256flat-asm-src:$(CURDIR)/test/asm:)

# SpeedStudio in the emulator, typed into by uilib's uictl
# (tools/rpsstest.sh; SCRIPT=test/rp6502/edit.uictl), and on a machine,
# a build against nkd here (tools/rpsstest.sh hw; RP6502_HOST ...)
test-rp6502-emu: build/rp6502/speedstudio.rp6502
	tools/rpsstest.sh

test-rp6502: build/rp6502/speedstudio.rp6502
	tools/rpsstest.sh hw

build/rp6502/nk.rp6502: src/nk.p8 $(SRCS_RP6502)
	$(call build,rp6502,,)

# nk in the emulator, which has no network: its settings file, by name
# too, up to "no network device"; and on a machine (RP6502_HOST its
# address, RP6502_KEY its passkey), against nkd here (tools/rpnktest.sh)
test-nk-rp6502-emu: build/rp6502/nk.rp6502
	tools/rpnktest.sh emu

test-nk-rp6502: build/rp6502/nk.rp6502
	tools/rpnktest.sh

# nk in Xemu's MEGA65 on the host XEMU_HOST (Linux: the Mac's Xemu has no
# Ethernet), against nkd on this machine: tools/m65nktest.sh
test-nk-xemu: build/mega65-xemu/nk.prg
	tools/m65nktest.sh

# SpeedStudio there, its keys typed through Xemu's UART monitor by uilib's
# uictl (tools/m65sstest.sh; SCRIPT=test/mega65/build.uictl)
test-xemu: build/mega65-xemu/speedstudio.prg
	tools/m65sstest.sh

# and with the control agent and nkctl (tools/m65agenttest.sh; SCRIPTS)
test-agent-xemu: build/mega65-xemu-agent/speedstudio.prg
	tools/m65agenttest.sh

# the C64's disk
disk: $(DISK)

$(DISK): build/c64/speedstudio.prg build/c64/nk.prg
	c1541 -format "speedstudio,01" d81 $@ -write build/c64/speedstudio.prg speedstudio \
		-write build/c64/speedstudio.non speedstudio.non -write build/c64/nk.prg nk

# The disk on a C64 Ultimate: $(TEST_DISK) on its USB stick, mounted on
# drive A (device 8), writable.  "make test" keeps what is on that disk (an
# nk.conf, sources, what a test saved): it unmounts the disk, fetches it
# (build/nktest.d81), puts the new programs and overlays in it in place of
# the old ones (and of those under their names before the renaming),
# sends it back and mounts it.  Without a disk there yet it starts from
# $(DISK).  "make test-fresh" starts from $(DISK) in any case.  Then on
# the C64: LOAD"SPEEDSTUDIO",8 and RUN.
# c64u finds the machine by its config file or C64U_HOST; C64U_DEVICE
# names one of several.
TEST_DISK = /USB0/nktest.d81
TEST_LOCAL = build/nktest.d81
C64U	= c64u $(if $(C64U_DEVICE),--device $(C64U_DEVICE))

test: $(DISK)
	-$(C64U) drives unmount a
	$(RM) $(TEST_LOCAL)
	$(C64U) fs download $(TEST_DISK) $(TEST_LOCAL) || $(CP) $(DISK) $(TEST_LOCAL)
	-c1541 $(TEST_LOCAL) -delete nk -delete nkc64.non -delete speedstudio -delete speedstudio.non
	c1541 $(TEST_LOCAL) -write build/c64/speedstudio.prg speedstudio \
		-write build/c64/speedstudio.non speedstudio.non -write build/c64/nk.prg nk -list
	$(C64U) fs upload $(TEST_LOCAL) $(TEST_DISK)
	$(C64U) drives mount a $(TEST_DISK) --type d81 --mode readwrite

# The builds for tests have a folder each too, and the program's name:
# a test build's nk_features.p8 (test/auto, test/agent) is used in place
# of src's.

# A build on the C64 Ultimate with no key pressed: the autostart build of
# SpeedStudio, a disk with it and a source, and nkd on this machine.  See
# tools/autotest.sh.  It leaves /USB0/nkauto.d81 on drive A: "make test"
# puts the test disk back.
build/c64-auto/speedstudio.prg: src/speedstudio.p8 $(SRCS_C64) test/auto/nk_features.p8
	$(call build,c64,,$(CURDIR)/test/auto:)

test-auto: build build/c64-auto/speedstudio.prg
	tools/autotest.sh

# SpeedStudio with the control agent (src/nk_agent.p8): it connects to
# nkctl.py of ../prog8nkd, which types keys into it and reads its screen.
# "make test-agent" (tools/agenttest.sh) runs a script of such keys on
# the C64 Ultimate: a text typed, saved, built with nkd on this machine,
# and the program compared with the server's.  It leaves
# /USB0/nkagent.d81 on drive A.
build/c64-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_C64) test/agent/nk_features.p8
	$(call build,c64,,$(CURDIR)/test/agent:)

build/cx16-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16) test/agent/nk_features.p8
	$(call build,cx16,$(X16_ENCODING),$(CURDIR)/test/agent:)

build/cx16zi-agent/speedstudio.prg: src/speedstudio.p8 $(SRCS_CX16ZI) test/agent/nk_features.p8
	$(call build,cx16,$(X16_ENCODING),$(CURDIR)/test/agent:src/cx16zi:)

test-agent: build build/c64-agent/speedstudio.prg
	tools/agenttest.sh c64

# the same on a Commander X16 with a Calypso (caly, which takes the
# Calypso's address from CALY): the files go to its SD card
test-agent-x16: build build/cx16-agent/speedstudio.prg
	X16_CHARSET=$(if $(X16_ENCODING),CHARSET_ASCII,CHARSET_PETSCII) tools/agenttest.sh x16

# and with the build for the serial / WiFi card (ZiModem), on an X16 that
# has one beside its Calypso: CALY=<the Calypso's address> make test-agent-x16zi
test-agent-x16zi: build build/cx16zi-agent/speedstudio.prg
	X16_CHARSET=$(if $(X16_ENCODING),CHARSET_ASCII,CHARSET_PETSCII) tools/agenttest.sh x16zi

# SpeedStudio on the X16 started in a directory of the SD card
# (tools/subdirtest.sh): it reads and writes there, and leaves the root
# alone.  X16_HOST is the Calypso's address.
build/subdirlauncher.prg: test/subdir/launcher.p8
	$(PCC) -target cx16 -o $@ $<

test-subdir-x16: build build/cx16-agent/speedstudio.prg build/subdirlauncher.prg
	X16_CHARSET=$(if $(X16_ENCODING),CHARSET_ASCII,CHARSET_PETSCII) tools/subdirtest.sh

# The same on the C64 Ultimate's software IEC drive, device 11
# (tools/subdirtest64.sh): a directory NKSUB of the drive's root, which
# is /USB0/C64OS.  It reboots the Ultimate.
test-subdir-c64: build build/c64-agent/speedstudio.prg
	tools/subdirtest64.sh

# C and assembler sources through SpeedStudio and nkd (tools/langtest.sh)
test-lang-c64: build build/c64-agent/speedstudio.prg
	tools/langtest.sh

# the colours of C and assembler sources (tools/hltest.sh)
test-hl-c64: build build/c64-agent/speedstudio.prg
	tools/hltest.sh

# Run, and the way back by the restart record (tools/restarttest.sh)
test-restart-c64: build build/c64-agent/speedstudio.prg
	tools/restarttest.sh

test-fresh: $(DISK)
	-$(C64U) drives unmount a
	$(C64U) fs upload $(DISK) $(TEST_DISK)
	$(C64U) drives mount a $(TEST_DISK) --type d81 --mode readwrite

# SpeedStudio in VICE, with an REU (no network there: Build says so in
# the log)
emu-c64: $(DISK)
	x64sc -default -keymap 1 -model ntsc -reu -reusize $(EMU_REUSIZE) -autostart $(DISK)

# (the folders of build, and the files in it)
clean:
	$(CLEAN_ALL)

run-c64: build/c64/speedstudio.prg
	c64u runners run-prg-upload build/c64/speedstudio.prg

run-cx16: build/cx16/speedstudio.prg
	caly upload build/cx16/speedstudio.non
	caly run --hard build/cx16/speedstudio.prg

#
# end-of-file
#
