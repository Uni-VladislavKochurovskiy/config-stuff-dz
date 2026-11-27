package config

import "core:c"
import "core:fmt"
import "core:os"

foreign import libc "system:c"

foreign libc {
	config_parse :: proc(text: [^]byte, length: c.int) -> c.int ---
}

@(export)
config_error :: proc "c" (line, column: c.int, message: cstring) {
	context = {}
	fmt.eprintfln("%d:%d: %s", line, column, message)
}

fail :: proc(text: string) -> ! {
	fmt.eprintln(text)
	os.exit(1)
}

main :: proc() {
	if len(os.args) != 1 {
		fail("usage: config < input.cfg")
	}
	source, err := os.read_entire_file(os.stdin, context.allocator)
	if err != nil {
		fail("could not read input")
	}
	defer delete(source)
	if len(source) > int(max(c.int)) - 2 {
		fail("input too large")
	}

	if config_parse(raw_data(source), c.int(len(source))) != 0 {
		os.exit(1)
	}
}
