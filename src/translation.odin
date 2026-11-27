package config

import "base:runtime"
import "core:c"
import "core:fmt"
import "core:math"
import "core:strconv"
import "core:strings"

Lexeme :: struct {
	text:   [^]byte,
	length: c.int,
}

Span :: struct {
	first_line, first_column, last_line, last_column: c.int,
}

Value :: union {
	f64,
	^Array,
	^Dictionary,
}

Array :: struct {
	items: [dynamic]^Value,
}

Entry :: struct {
	key:   string,
	value: ^Value,
}

Dictionary :: struct {
	entries: [dynamic]Entry,
	keys:    map[string]bool,
}

Translation :: struct {
	ctx:       runtime.Context,
	constants: map[string]^Value,
	roots:     [dynamic]^Value,
}

translation: ^Translation

lexeme_text :: proc "contextless" (token: Lexeme) -> string {
	return string(token.text[:token.length])
}

report :: proc(span: Span, message: string) {
	fmt.eprintfln("%d:%d: %s", span.first_line, span.first_column, message)
}

@(export)
config_error :: proc "c" (span: Span, message: cstring) {
	context = translation.ctx
	report(span, string(message))
}

@(export)
config_emit :: proc "c" (item: ^Value) {
	context = translation.ctx
	append(&translation.roots, item)
}

@(export)
config_declare :: proc "c" (token: Lexeme, item: ^Value, span: Span) -> c.int {
	context = translation.ctx
	name := lexeme_text(token)
	if name in translation.constants {
		report(span, fmt.tprintf("duplicate constant: %s", name))
		return 0
	}
	translation.constants[strings.clone(name)] = item
	return 1
}

@(export)
config_has_constant :: proc "c" (token: Lexeme) -> c.int {
	context = translation.ctx
	return c.int(lexeme_text(token) in translation.constants)
}

@(export)
config_reference :: proc "c" (token: Lexeme, span: Span) -> ^Value {
	context = translation.ctx
	name := lexeme_text(token)
	item, ok := translation.constants[name]
	if !ok {
		report(span, fmt.tprintf("unknown constant: %s", name))
	}
	return item
}

@(export)
config_number :: proc "c" (token: Lexeme, span: Span) -> ^Value {
	context = translation.ctx
	n, ok := strconv.parse_f64(lexeme_text(token))
	if !ok || math.is_inf(n) {
		report(span, "number out of range")
		return nil
	}
	return new_clone(Value(n))
}

@(export)
config_array :: proc "c" () -> ^Value {
	context = translation.ctx
	return new_clone(Value(new(Array)))
}

@(export)
config_array_append :: proc "c" (list, item: ^Value) -> ^Value {
	context = translation.ctx
	array := list^.(^Array)
	append(&array.items, item)
	return list
}

@(export)
config_dict :: proc "c" () -> ^Value {
	context = translation.ctx
	return new_clone(Value(new(Dictionary)))
}

@(export)
config_dict_insert :: proc "c" (list: ^Value, token: Lexeme, item: ^Value, span: Span) -> ^Value {
	context = translation.ctx
	dict := list^.(^Dictionary)
	key := lexeme_text(token)
	if key in dict.keys {
		report(span, fmt.tprintf("duplicate key: %s", key))
		return nil
	}
	key = strings.clone(key)
	dict.keys[key] = true
	append(&dict.entries, Entry{key, item})
	return list
}

number_operand :: proc(item: ^Value, span: Span) -> (f64, bool) {
	n, ok := item^.(f64)
	if !ok {
		report(span, "expected numeric operand")
	}
	return n, ok
}

@(export)
config_add :: proc "c" (left, right: ^Value, span: Span) -> ^Value {
	context = translation.ctx
	a, a_ok := number_operand(left, span)
	if !a_ok {
		return nil
	}
	b, b_ok := number_operand(right, span)
	if !b_ok {
		return nil
	}
	sum := a + b
	if math.is_inf(sum) {
		report(span, "number out of range")
		return nil
	}
	return new_clone(Value(sum))
}

@(export)
config_sqrt :: proc "c" (item: ^Value, span: Span) -> ^Value {
	context = translation.ctx
	n, ok := number_operand(item, span)
	if !ok {
		return nil
	}
	return new_clone(Value(math.sqrt(n)))
}

@(export)
config_abs :: proc "c" (item: ^Value, span: Span) -> ^Value {
	context = translation.ctx
	n, ok := number_operand(item, span)
	if !ok {
		return nil
	}
	return new_clone(Value(math.abs(n)))
}
