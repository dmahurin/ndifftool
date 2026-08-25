NEU ?= neu
BUILD_FLAGS ?= --release

PREFIX ?= /usr/local
DESTDIR ?=
BINDIR ?= $(PREFIX)/bin
LIBEXECDIR ?= $(PREFIX)/libexec/ndifftool

INSTALL ?= install
INSTALL_PROGRAM ?= $(INSTALL) -m 755
INSTALL_DATA ?= $(INSTALL) -m 644

UNAME_S := $(shell uname -s)
UNAME_M := $(shell uname -m)

ifeq ($(UNAME_S),Darwin)
  TARGET_BIN ?= dist/ndifftool/ndifftool-mac_universal
  ifeq ($(wildcard $(TARGET_BIN)),)
    ifeq ($(UNAME_M),arm64)
      TARGET_BIN := dist/ndifftool/ndifftool-mac_arm64
    else
      TARGET_BIN := dist/ndifftool/ndifftool-mac_x64
    endif
  endif
else ifeq ($(UNAME_S),Linux)
  ifeq ($(UNAME_M),x86_64)
    TARGET_BIN ?= dist/ndifftool/ndifftool-linux_x64
  else ifeq ($(UNAME_M),aarch64)
    TARGET_BIN ?= dist/ndifftool/ndifftool-linux_arm64
  else ifeq ($(UNAME_M),arm64)
    TARGET_BIN ?= dist/ndifftool/ndifftool-linux_arm64
  else ifeq ($(UNAME_M),armv7l)
    TARGET_BIN ?= dist/ndifftool/ndifftool-linux_armhf
  else
    TARGET_BIN ?= dist/ndifftool/ndifftool-linux_x64
  endif
else
  TARGET_BIN ?= dist/ndifftool/ndifftool-linux_x64
endif

.PHONY: all check bootstrap update ensure-assets build app run serve clean distclean install uninstall help

all: build

check:
	@command -v $(NEU) >/dev/null 2>&1 || { \
		echo "Neutralino CLI not found: $(NEU)"; \
		echo "Install it with: npm install -g @neutralinojs/neu"; \
		exit 1; \
	}

bootstrap: check update

update: check
	$(NEU) update

ensure-assets: check
	@if [ ! -d bin ] || [ ! -f resources/neutralino.js ]; then \
		echo "Neutralino runtime assets missing; running '$(NEU) update'..."; \
		$(NEU) update; \
	fi

build: ensure-assets
	$(NEU) build $(BUILD_FLAGS)

app: ensure-assets
	$(NEU) build $(BUILD_FLAGS) --macos-bundle

install: build
	@if [ ! -f "$(TARGET_BIN)" ]; then \
		echo "Target binary $(TARGET_BIN) not found. Run 'make build' first."; \
		exit 1; \
	fi
	@if [ ! -f dist/ndifftool/resources.neu ]; then \
		echo "Resources bundle dist/ndifftool/resources.neu not found. Run 'make build' first."; \
		exit 1; \
	fi
	$(INSTALL) -d "$(DESTDIR)$(BINDIR)"
	$(INSTALL) -d "$(DESTDIR)$(LIBEXECDIR)"
	$(INSTALL_PROGRAM) scripts/ndifftool-wrapper "$(DESTDIR)$(BINDIR)/ndifftool"
	$(INSTALL_PROGRAM) "$(TARGET_BIN)" "$(DESTDIR)$(LIBEXECDIR)/ndifftool"
	$(INSTALL_DATA) dist/ndifftool/resources.neu "$(DESTDIR)$(LIBEXECDIR)/resources.neu"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/ndifftool"
	rm -rf "$(DESTDIR)$(LIBEXECDIR)"

run: ensure-assets
	$(NEU) run

serve: ensure-assets
	$(NEU) run -- --window-enable-inspector

clean:
	rm -rf dist

distclean: clean
	rm -rf bin extensions resources/neutralino.js resources/neutralino.d.ts

help:
	@echo "Targets:"
	@echo "  make bootstrap  Download Neutralino runtime and client assets"
	@echo "  make build      Build standalone release binaries in dist/"
	@echo "  make app        Build a standalone macOS .app bundle in dist/"
	@echo "  make install    Install wrapper to BINDIR and binary + resources to LIBEXECDIR"
	@echo "  make uninstall  Remove installed binary, wrapper, and resources"
	@echo "  make run        Run the app in development mode"
	@echo "  make serve      Run with the inspector enabled"
	@echo "  make clean      Remove release artifacts"
	@echo "  make distclean  Remove generated Neutralino assets too"
