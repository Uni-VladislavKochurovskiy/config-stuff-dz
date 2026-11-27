package config

import "core:c"
import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:strings"

foreign import libc "system:c"

foreign libc {
	config_parse :: proc(text: [^]byte, length: c.int) -> c.int ---
}

fail :: proc(text: string) -> ! {
	fmt.eprintln(text)
	os.exit(1)
}

main :: proc() {
	if len(os.args) != 1 {
		fail("usage: config < input.cfg")
	}
	arena: virtual.Arena
	if virtual.arena_init_growing(&arena) != nil {
		fail("could not allocate translation memory")
	}
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)

	source, err := os.read_entire_file(os.stdin, context.allocator)
	if err != nil {
		fail("could not read input")
	}
	if len(source) > int(max(c.int)) - 2 {
		fail("input too large")
	}

	state := Translation{ctx = context}
	translation = &state
	if config_parse(raw_data(source), c.int(len(source))) != 0 {
		os.exit(1)
	}

	output := serialize(state.roots[:])
	if _, write_err := os.write_string(os.stdout, strings.to_string(output)); write_err != nil {
		fail("could not write xml")
	}
}
