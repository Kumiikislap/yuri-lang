package compiler

import vm "../VM"
import "core:fmt"
import "core:os"

Parser :: struct 
{
	previous: Token,
	current: Token,
	had_error: bool,
	panic_mode: bool,
}

parser:: Paser {}

parser_advance :: proc()
{
	parser.previous = parser.current

	for {
		parser.current = parser_scan_token()

		if parser.current.type != .ERROR do break

		parser_error_at_current(parser.current.lexeme)
	}
}

parser_error_at_current :: proc(msg: string) {
	parser_error_at(parser.current, msg)
}

parser_error :: proc(msg: string) 
{
	parser_error_at(parser.previous, msg)	
}

parser_error_at :: proc(token: ^Token, msg: string)
{
	if parser.panic_mode do return

	parser.panic_mode = true

	fmt.printfln("Line %v: Error", token.line)

	if token.type == .EOF {
		fmt.println(" at end of file")
	} else if token.type == .ERROR {

	} else {
		fmt.printfln(" at %v", token.lexeme)
	}

	fmt.printfln(": %v", msg)
	parser.had_error = true
}

parser_consume :: proc(token_type: TokenType, msg: string)
{
	if parser.current.type != token_type {
		parser_error_at_current(msg)
	} else {
		parser_advance()
	}
}

compile_to_bytecode :: proc(tokens: []Token, chunk: ^vm.Chunk)
{

	// NOTE: DUMMY CODE
	vm.add_constants(chunk, 3, 1)
	vm.add_op(chunk, .OP_RETURN, 2)
}

compile :: proc(source: string, chunk: ^vm.Chunk) -> bool
{
	init_tokenizer(source)
	parser.had_error = false
	parser.panic_mode = false

	parser_advance()

	//expression()

	parser_consume(.EOF, "Expected end of expression")

	// Tokenize
	//tokens := tokenize(source)

	//// Output bytecode operations
	//compile_to_bytecode(tokens, chunk)

	return true
}
