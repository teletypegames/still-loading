# -----------------------------------------
# Makefile – C64 project builder (ACME + VICE)
# -----------------------------------------

PROJECT  = still-loading
DISKNAME = STILL LOADING
DISKID   = SL
PRGNAME  = still loading

ASM    = acme
EMU    = x64sc
SRC    = main.asm
SRCS   = $(wildcard *.asm) $(wildcard gfx/*.asm)
TARGET ?= $(PROJECT).prg

include lib/acmelib/acmelib.mk
include lib/still-loading-core/still-loading-core.mk
DISK   = $(PROJECT).d64
LANGUAGES = $(patsubst texts/%/main.asm,%.prg,$(sort $(wildcard texts/*/main.asm)))
PICTURES  = $(patsubst pictures/%/main.asm,%.prg,$(sort $(wildcard pictures/*/main.asm)))

METADATA = $(firstword $(wildcard we.metadata.json metadata.json) we.metadata.json)

UNAME_S := $(shell uname -s)

# CI/CD variables
VERSION_FILE = .version

all: build

deps:
ifdef WARPENGINE_DEVCONTAINER
	@echo "In the dev container: ACME and cc65 are installed already."
else ifeq ($(UNAME_S),Darwin)
	@command -v brew >/dev/null 2>&1 || { echo "Homebrew kell ehhez. Telepitsd: https://brew.sh"; exit 1; }
	brew install acme vice
else
	@echo "A 'deps' target csak macOS-en (Darwin) automatikus. Detektalt OS: $(UNAME_S)"
	@echo "Telepitsd kezzel: acme assembler + VICE emulator (x64sc)."
	@exit 1
endif

build: $(DISK)

$(TARGET): $(SRCS) $(ACMELIB_SRCS) $(STILL_LOADING_CORE_SRCS)
	$(ASM) $(STILL_LOADING_CORE_FLAGS) -f cbm -o $(TARGET) $(SRC)

# the texts of a language, a file of its own on the disk
$(LANGUAGES): %.prg: texts/%/main.asm defs.asm $(ACMELIB_SRCS) $(STILL_LOADING_CORE_SRCS)
	$(ASM) -f cbm -o $@ $<

# a picture that is loaded when its screen opens
$(PICTURES): %.prg: pictures/%/main.asm defs.asm $(wildcard gfx/*.asm) $(STILL_LOADING_CORE_SRCS)
	$(ASM) -f cbm -o $@ $<

# the release is the disk (cc1541 in CI, c1541 of VICE on a desktop)
$(DISK): $(TARGET) $(LANGUAGES) $(PICTURES)
	rm -f $@
	@if command -v cc1541 >/dev/null 2>&1; then \
	  cc1541 -q -n "$(DISKNAME)" -i "$(DISKID)" -f "$(PRGNAME)" -w $(TARGET) $(foreach file,$(LANGUAGES) $(PICTURES),-f "$(basename $(file))" -w $(file)) $@; \
	else \
	  c1541 -format "$(DISKNAME),$(DISKID)" d64 $@ -write $(TARGET) "$(PRGNAME)" $(foreach file,$(LANGUAGES) $(PICTURES),-write $(file) "$(basename $(file))") >/dev/null; \
	fi

run: build
	$(EMU) -autostart $(DISK)

# the careful bot plays the self-test year on the C64; the result screen is selftest.png
selftest:
	$(ASM) $(STILL_LOADING_CORE_FLAGS) -f cbm -DAUTOPLAY=1 -o $(PROJECT)-selftest.prg $(SRC)
	$(EMU) -default -console -warp -autostartprgmode 1 -limitcycles 600000000 -exitscreenshot selftest.png $(PROJECT)-selftest.prg >/dev/null 2>&1 || true

clean:
	rm -f $(TARGET) $(LANGUAGES) $(PICTURES) $(DISK) selftest.png $(PROJECT)-*.prg $(PROJECT)-*.metadata.json $(VERSION_FILE)

rebuild: clean build

rebuildrun: clean build run

.PHONY: all deps build run selftest clean rebuild rebuildrun
