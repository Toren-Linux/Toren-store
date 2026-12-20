.PHONY: all build test clean run-ui

PREFIX ?= /usr
BINDIR ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share/toren/store
CARGO ?= cargo
CARGO_TARGET_DIR ?= $(CURDIR)/target

all: build

build:
	cd cmd/toren-store && CARGO_TARGET_DIR=$(CARGO_TARGET_DIR) $(CARGO) build --release --locked
	install -d bin
	install -m 755 $(CARGO_TARGET_DIR)/release/toren-store bin/toren-store

test:
	cd cmd/toren-store && CARGO_TARGET_DIR=$(CARGO_TARGET_DIR) $(CARGO) test --locked
	cd ui/lib && node --test store.test.mjs

run-ui:
	quickshell -p ui/store.qml

install: build
	install -d $(DESTDIR)$(BINDIR)
	install -m 755 bin/toren-store $(DESTDIR)$(BINDIR)/toren-store
	install -d $(DESTDIR)$(DATADIR)
	cp -r ui $(DESTDIR)$(DATADIR)/
	cp -r catalog $(DESTDIR)$(DATADIR)/

clean:
	rm -rf bin/ $(CARGO_TARGET_DIR)
