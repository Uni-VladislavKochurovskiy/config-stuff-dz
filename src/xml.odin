package config

import "core:fmt"
import "core:strings"

serialize :: proc(roots: []^Value) -> strings.Builder {
	output := strings.builder_make()
	strings.write_string(&output, "<config>\n")
	for root in roots {
		write_value(&output, root, 1)
	}
	strings.write_string(&output, "</config>\n")
	return output
}

indent :: proc(output: ^strings.Builder, depth: int) {
	for _ in 0..<depth {
		strings.write_string(output, "  ")
	}
}

write_value :: proc(output: ^strings.Builder, item: ^Value, depth: int) {
	indent(output, depth)
	switch value in item^ {
	case f64:
		fmt.sbprintfln(output, "<number>%g</number>", value)
	case ^Array:
		strings.write_string(output, "<array>\n")
		for child in value.items {
			write_value(output, child, depth + 1)
		}
		indent(output, depth)
		strings.write_string(output, "</array>\n")
	case ^Dictionary:
		strings.write_string(output, "<dict>\n")
		for entry in value.entries {
			indent(output, depth + 1)
			fmt.sbprintfln(output, "<entry name=\"%s\">", entry.key)
			write_value(output, entry.value, depth + 2)
			indent(output, depth + 1)
			strings.write_string(output, "</entry>\n")
		}
		indent(output, depth)
		strings.write_string(output, "</dict>\n")
	}
}
