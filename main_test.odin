package main

import "core:mem"
import "core:testing"
import "core:log"

@(test)
test_read_line :: proc(t: ^testing.T) {
	contents := "first\n \t\r\nlast"

	// print the contents of contents
	line := read_line(contents, 0)
	log.infof("===> line = %#v", line)
	if !testing.expect(t, line.next_start != -1, "expected to read the first line") {
		return
	}

	testing.expect_value(t, line.start, 0)
	testing.expect_value(t, line.end, 5)
	testing.expect_value(t, line.next_start, 6)
	testing.expect(t, !line.blank, "expected the first line to be nonblank")

	line = read_line(contents, line.next_start)
	if !testing.expect(t, line.next_start != -1, "expected to read the whitespace-only line") {
		return
	}

	read := source_line_text(line, contents)
	testing.expect_value(t, read, contents[line.start:line.end])
	// testing.expect_value(t, line.start, 6)
	// testing.expect_value(t, line.end, 8)
	// testing.expect_value(t, line.next, 10)
	// testing.expect(t, line.blank, "expected spaces and tabs to form a blank line")

	// line = read_line(contents, line.next)
	// if !testing.expect(t, line.next != -1, "expected to read the final line") {
	// 	return
	// }
	// testing.expect_value(t, line.start, 10)
	// testing.expect_value(t, line.end, 14)
	// testing.expect_value(t, line.next, 14)
	// testing.expect(t, !line.blank, "expected the final line to be nonblank")

	// _ = read_line(contents, line.next)
	// testing.expect(t, line.next == -1, "expected no line at end of input")
}

@(test)
test_parse_block :: proc(t: ^testing.T) {
	markdown := "# README"

	arena: mem.Arena
	buffer := make([]byte, 1024 * 1024)
	defer delete(buffer)
	mem.arena_init(&arena, buffer)

	allocator := mem.arena_allocator(&arena)
	parsed := parse(markdown, allocator)
	testing.expect(t, parsed.kind == .Document, "expected document node")
	testing.expect(t, len(parsed.blocks) == 1, "expected 1 block")
}

@(test)
test_parse_paragraph :: proc(t: ^testing.T) {
	markdown: string
	markdown = "lorem ipsum\nlorem ipsum"

	arena: mem.Arena
	buffer := make([]byte, 1024 * 1024)
	defer delete(buffer)
	mem.arena_init(&arena, buffer)
	doc: Document_Node

	allocator := mem.arena_allocator(&arena)
	doc = parse(markdown, allocator)
	testing.expect(t, len(doc.blocks) == 1, "expected 1 block")
	if len(doc.blocks) != 1 {
		return
	}
	paragraph, ok := doc.blocks[0].(Paragraph_Node)
	testing.expect(t, ok, "expected paragraph node")
	if !ok {
		return
	}
	testing.expect(t, len(paragraph.inlines) == 1, "expected 1 inline")
	if len(paragraph.inlines) != 1 {
		return
	}
	text, text_ok := paragraph.inlines[0].(Text_Node)
	testing.expect(t, text_ok, "expected text node")
	if !text_ok {
		return
	}
	testing.expect(t, text.kind == .Text, "expected text kind")
	testing.expect(t, text.text == "lorem ipsum\nlorem ipsum", "expected text content")

	markdown = "First.\n\nSecond." // two paragraph

	doc = parse(markdown, allocator)
	testing.expect_value(t, len(doc.blocks), 2)
	if len(doc.blocks) != 2 {
		return
	}

	one, ok_one := doc.blocks[0].(Paragraph_Node)
	two, ok_two := doc.blocks[1].(Paragraph_Node)
	if !ok_one || !ok_two {
		return
	}
	testing.expect(t, ok_one, "expected first paragraph node")
	testing.expect(t, ok_two, "expected second paragraph node")
	testing.expect(t, len(one.inlines) == 1, "expected first paragraph to have 1 inline")
	testing.expect(t, len(two.inlines) == 1, "expected second paragraph to have 1 inline")


	text_one, text_ok_one := one.inlines[0].(Text_Node)
	text_two, text_ok_two := two.inlines[0].(Text_Node)
	if !text_ok_one || !text_ok_two {
		return
	}

	testing.expect(t, text_ok_one, "expected first text node")
	testing.expect(t, text_ok_two, "expected text node")
	testing.expect(t, text_one.kind == .Text, "expected first text kind")
	testing.expect(t, text_one.text == `First.`, "expected first text content")
	testing.expect(t, text_two.kind == .Text, "expected second text kind")
	testing.expect(t, text_two.text == `Second.`, "expected second text content")
}

@(test)
test_parse_emphasis_inline :: proc(t: ^testing.T) {
	markdown := `lorem *ipsum* dolor`

	arena: mem.Arena
	buffer := make([]byte, 1024 * 1024)
	defer delete(buffer)
	mem.arena_init(&arena, buffer)

	allocator := mem.arena_allocator(&arena)
	parsed := parse(markdown, allocator)
	if !testing.expect_value(t, len(parsed.blocks), 1) {
		return
	}

	paragraph, ok := parsed.blocks[0].(Paragraph_Node)
	if !testing.expect(t, ok, "expected paragraph node") {
		return
	}

	// Intended output:
	// 1 Text("lorem "),
	// 1 Emphasis(Text("ipsum")),
	// 1 Text(" dolor").
	if !testing.expect_value(t, len(paragraph.inlines), 1) {
		return
	}

	text, ok_test := paragraph.inlines[0].(Text_Node)
	if !testing.expect(t, ok_test, "expected leading text node") {
		return
	}
	testing.expect(t, text.kind == .Text, "expected text kind")
	testing.expect(t, text.text == "lorem ", "expected leading text content")

	emphasis, ok_emphasis := paragraph.inlines[1].(Emphasis_Node)
	if !testing.expect(t, ok_emphasis, "expected emphasis node") {
		return
	}
	testing.expect(t, emphasis.kind == .Emphasis, "expected emphasis kind")
	if !testing.expect_value(t, len(emphasis.children), 1) {
		return
	}

	emphasized_text, ok_emphasized_text := emphasis.children[0].(Text_Node)
	if !testing.expect(t, ok_emphasized_text, "expected emphasized text node") {
		return
	}
	testing.expect(t, emphasized_text.kind == .Text, "expected emphasized text kind")
	testing.expect_value(t, emphasized_text.text, "ipsum")

	trailing_text, ok_trailing_text := paragraph.inlines[2].(Text_Node)
	if !testing.expect(t, ok_trailing_text, "expected trailing text node") {
		return
	}
	testing.expect(t, trailing_text.kind == .Text, "expected trailing text kind")
	testing.expect_value(t, trailing_text.text, " dolor")

	// // // An unmatched delimiter is plain text. This also guards against recursing
	// // // without consuming a complete emphasis span.
	// // markdown = `lorem *ipsum dolor`
	// // parsed = parse(markdown, allocator)
	// // if !testing.expect_value(t, len(parsed.blocks), 1) {
	// // 	return
	// // }

	// // paragraph, ok = parsed.blocks[0].(Paragraph_Node)
	// // if !testing.expect(t, ok, "expected unmatched delimiter paragraph node") {
	// // 	return
	// // }
	// // if !testing.expect_value(t, len(paragraph.inlines), 1) {
	// // 	return
	// // }

	// // unmatched_text, ok_unmatched_text := paragraph.inlines[0].(Text_Node)
	// // if !testing.expect(t, ok_unmatched_text, "expected unmatched delimiter text node") {
	// // 	return
	// // }
	// // testing.expect_value(t, unmatched_text.text, markdown)
}
