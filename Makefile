PREFIX ?= /usr/local
BIN = .build/release/wipelock

.PHONY: build test install uninstall clean

build:
	swift build -c release

test:
	swift test

install: build
	install -d $(PREFIX)/bin
	install -m 755 $(BIN) $(PREFIX)/bin/wipelock

uninstall:
	rm -f $(PREFIX)/bin/wipelock

clean:
	rm -rf .build
