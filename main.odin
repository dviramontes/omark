package main

import "vendor:curl"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:strings"

// Markdown in -> AST -> HTML out
main :: proc() {
	fmt.println("Hello from Omark!\n================\n\n")
	path := "README.md"

	arena: mem.Arena
	backing_buffer := make([]u8, 1024 * 1024)
	mem.arena_init(&arena, backing_buffer)
	allocator := mem.arena_allocator(&arena)

	contents_as_string := read_markdown_file_contents(path, allocator)
	doc := parse(contents_as_string, allocator)
	defer delete(doc.blocks)

	fmt.printf("doc: %#v\n", doc)
}

read_markdown_file_contents :: proc(
	path: string,
	allocator: mem.Allocator = context.allocator,
) -> string {
	data, err := os.read_entire_file(path, allocator)
	if err != os.ERROR_NONE {
		fmt.eprintln("failed to read file: %v\n", err)
		return ""
	}

	return string(data)
}

parse :: proc(contents: string, allocator: mem.Allocator = context.allocator) -> Document_Node {
	doc: Document_Node
	doc.kind = .Document
	doc.span = Source_Span {
		start = 0,
		end   = len(contents),
	}
	doc.blocks = make([dynamic]Block_Node, 0, allocator)

	pos := 0
	// for pos < len(contents) {
	// 	// skip newline characters
	// 	if contents[pos] == '\n' {
	// 		pos += 1
	// 		continue
	// 	}
	// 	// run until we hit 2 newline characters or EOF
	// 	start := pos
	// 	for pos < len(contents) {
	// 		if contents[pos] == '\n' && (pos + 1 >= len(contents) || contents[pos + 1] == '\n') {
	// 			break
	// 		}
	// 		pos += 1
	// 	}
	// 	block := parse_block(contents[start:pos], allocator)
	// 	_, _ = append(&doc.blocks, block)
	// 	pos += 1
	// }
	//
	for pos < len(contents) {
		line := read_line(contents, pos)
		if line.next_start == -1 {
			break
		}
		pos = line.next_start

		if line.blank {
			// finish current block
			continue
		}

		// consume nonblank line
	}

	return doc
}

read_line :: proc(contents: string, pos: int) -> (Source_Line) {
	assert(0 <= pos && pos < len(contents))

	line := Source_Line {
		start = pos,
		end = pos,
		next_start = pos,
		blank = false,
	}

	end := pos

	if contents[end] == '\n' || contents[end] == '\r' {
		line.next_start = end
		end += 1
	}

	for end < len(contents) && contents[end] != '\n' && contents[end] != '\r' {
		end += 1
	}

	// update line.end and line.blank
	line.end = end
	line.blank = end == pos

	return line
}

parse_block :: proc(contents: string, allocator: mem.Allocator = context.allocator) -> Block_Node {
	paragraph := Paragraph_Node {
		kind = .Paragraph,
		span = Source_Span{start = 0, end = len(contents)},
	}

	paragraph.inlines = parse_inline(contents, allocator)
	return Block_Node(paragraph)
}

// parse_inline parses the contents of an inline node,
// it acts as a dispatcher
parse_inline :: proc(
	contents: string,
	allocator: mem.Allocator = context.allocator,
) -> [dynamic]Inline_Node {
	nodes := make([dynamic]Inline_Node, 0, 1, allocator)

	if len(contents) == 0 {
		return nodes
	}

	fmt.printfln(contents)

	// check for emphasis or strong nodes
	if strings.contains(contents, "*") {
		_, _ = append(&nodes, Inline_Node(parse_emphasis(contents, allocator)))
	} else {
		text := Text_Node {
			kind = .Text,
			span = Source_Span{start = 0, end = len(contents)},
			text = contents,
		}
		_, _ = append(&nodes, Inline_Node(text))
	}

	return nodes
}

parse_emphasis :: proc(contents: string, allocator: mem.Allocator = context.allocator) -> Inline_Node {
	open := strings.index(contents, "*")
	close := strings.last_index(contents, "*")
	children := parse_inline(contents[open + 1:close], allocator)

	emphasis := Emphasis_Node {
		kind = .Emphasis,
		span = Source_Span{start = open + 1, end = close},
		children = children,
	}
	return Inline_Node(emphasis)
}

// DEBUG

// TODO: add a function to print the number of nodes and which types are found
// for debugging purposes, print it as a table
print_nodes :: proc(nodes: [dynamic]Inline_Node) {
	for node in nodes {
		fmt.printf("%v\n", node)
	}
}

// Parsing

Source_Line :: struct {
	start: int, // first content byte
	end: int,  // should exclude line break
	next_start: int, // position after \n or \r\n
	blank: bool,
}

// read contents of a source line based on line.start and line.end
source_line_text :: proc(line: Source_Line, source: string) -> string {
	return source[line.start:line.end]
}
