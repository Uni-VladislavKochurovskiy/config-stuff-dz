ODIN ?= odin
BISON ?= bison
FLEX ?= flex
BUILD := build
CONFIG := $(BUILD)/config
OBJECTS := $(BUILD)/parser.o $(BUILD)/lexer.o
VALID := tests/syntax examples/network examples/greenhouse
INVALID := bad-syntax bad-postfix unknown-constant duplicate-constant duplicate-key \
           invalid-number non-numeric missing-separator

.PHONY: all run test clean

all: $(CONFIG)

$(BUILD):
	mkdir -p $@

$(BUILD)/parser.c $(BUILD)/parser.h &: src/parser.y | $(BUILD)
	$(BISON) -Wall -Werror --defines=$(BUILD)/parser.h --output=$(BUILD)/parser.c $<

$(BUILD)/lexer.c: src/lexer.l $(BUILD)/parser.h | $(BUILD)
	$(FLEX) --outfile=$@ $<

$(BUILD)/%.o: $(BUILD)/%.c
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

$(CONFIG): $(wildcard src/*.odin) $(OBJECTS)
	$(ODIN) build src -extra-linker-flags:"$(OBJECTS)" -out:$@

run: $(CONFIG)
	@$(CONFIG)

test: $(CONFIG)
	for sample in $(VALID); do \
		$(CONFIG) < $$sample.cfg > $(BUILD)/result.xml && \
		diff -u $$sample.xml $(BUILD)/result.xml || exit 1; \
	done
	for sample in $(INVALID); do \
		if $(CONFIG) < tests/$$sample.cfg > $(BUILD)/bad.xml 2> $(BUILD)/bad.err; then \
			echo "expected failure: $$sample"; exit 1; \
		fi; \
		if test -s $(BUILD)/bad.xml || ! grep -Fq -f tests/$$sample.err $(BUILD)/bad.err; then \
			echo "unexpected result: $$sample"; cat $(BUILD)/bad.err; exit 1; \
		fi; \
	done

clean:
	rm -rf $(BUILD)
