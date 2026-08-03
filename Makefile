PREFIX ?= /usr/local
BINDIR := $(PREFIX)/bin
TOOLS  := $(wildcard bin/gh-*)

.PHONY: install uninstall check

install:
	install -d $(BINDIR)
	install -m 0755 $(TOOLS) $(BINDIR)/

uninstall:
	rm -f $(addprefix $(BINDIR)/,$(notdir $(TOOLS)))

check:
	shellcheck bin/*
