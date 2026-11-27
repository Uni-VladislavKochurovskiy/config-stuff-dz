ODIN ?= odin
BISON ?= bison
FLEX ?= flex
BUILD := build
CONFIG := $(BUILD)/config
OBJECTS := $(BUILD)/parser.o $(BUILD)/lexer.o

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
	$(CONFIG) < tests/syntax.cfg > $(BUILD)/syntax.xml
	diff -u tests/syntax.xml $(BUILD)/syntax.xml
	! $(CONFIG) < tests/bad-syntax.cfg > $(BUILD)/bad.xml 2> $(BUILD)/bad.err
	test ! -s $(BUILD)/bad.xml
	grep -q '^2:6: syntax error' $(BUILD)/bad.err

	! $(CONFIG) < tests/unknown-constant.cfg > $(BUILD)/bad.xml 2> $(BUILD)/bad.err
	test ! -s $(BUILD)/bad.xml
	grep -qx '2:3: unknown constant: missing' $(BUILD)/bad.err

clean:
	rm -rf $(BUILD)
