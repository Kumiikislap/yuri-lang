package compiler

import "core:bytes"
import "core:sys/valgrind"
import vm "../VM"
import "core:fmt"
import "core:os"
import "core:strconv"

DEBUG_PRINT_CODE :: true
DEBUG_PRINT_TOKENS :: false

Parser :: struct 
{
	previous: Token,
	current: Token,
	had_error: bool,
	panic_mode: bool,
}

Precedence :: enum 
{
	PREC_NONE,
	PREC_ASSIGNMENT,
	PREC_OR,
	PREC_AND,
	PREC_EQUALITY,
	PREC_COMPARISON,
	PREC_TERM,
	PREC_FACTOR,
	PREC_UNARY,
	PREC_CALL,
	PREC_PRIMARY,
}

ParseFn :: proc()

ParseRule :: struct {
	prefix: ParseFn,
	infix: ParseFn,
	precedence: Precedence,
}

parser := Parser {}
compiling_chunk: ^vm.Chunk = nil

parser_advance :: proc()
{
	parser.previous = parser.current

	for {
		parser.current = scan_token()

		if parser.current.type != .ERROR do break

		parser_error_at_current(parser.current.lexeme)
	}
}

parser_error_at_current :: proc(msg: string) {
	parser_error_at(&parser.current, msg)
}

parser_error :: proc(msg: string) 
{
	parser_error_at(&parser.previous, msg)	
}

parser_error_at :: proc(token: ^Token, msg: string)
{
	if parser.panic_mode do return

	parser.panic_mode = true

	fmt.printfln("Line %v: Error\n", token.line)

	if token.type == .EOF {
		fmt.println(" at end of file")
	} else if token.type == .ERROR {

	} else {
		fmt.printfln(" at '%v'\n", token.lexeme)
	}

	fmt.printfln("Message: %v\n", msg)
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

emit_byte :: proc(byte: u8) {
	vm.write_chunk(current_chunk(), cast(vm.OpCode)byte, parser.previous.line)
}

emit_bytes :: proc(byte1: u8, byte2: u8)
{
	emit_byte(byte1)
	emit_byte(byte2)
}

// TODO: Proc Overload it

emit_bytes_ops :: proc(byte1: vm.OpCode, byte2: vm.OpCode)
{
	emit_byte(u8(byte1))
	emit_byte(u8(byte2))
}

emit_return :: proc() {
	emit_byte(u8(vm.OpCode.OP_RETURN))
}

current_chunk :: proc() -> ^vm.Chunk {
	return compiling_chunk
}

end_compiler :: proc() 
{
	emit_return()
	when DEBUG_PRINT_CODE {
		if !parser.had_error {
			fmt.println(vm.disassemble(current_chunk()))
		}
	}
}

binary :: proc() 
{
	operator_type := parser.previous.type
	rule := get_rule(operator_type)
	parse_precedence(cast(Precedence) (cast(u8)rule.precedence + 1))

	#partial switch (operator_type) 
	{
		case .PLUS:           emit_byte(cast(u8) vm.OpCode.OP_ADD)
		case .MINUS:          emit_byte(cast(u8) vm.OpCode.OP_SUB)
		case .STAR:           emit_byte(cast(u8) vm.OpCode.OP_MULTIPLY)
		case .SLASH:          emit_byte(cast(u8) vm.OpCode.OP_DIVIDE)
		case .EQUAL_EQUAL:    emit_byte(cast(u8) vm.OpCode.OP_EQUAL)
		case .BANG_EQUAL:     emit_bytes_ops(vm.OpCode.OP_EQUAL, vm.OpCode.OP_NOT)
		case .GREATER:        emit_byte(cast(u8) vm.OpCode.OP_GREATER)
		case .GREATER_EQUAL:  emit_bytes_ops(vm.OpCode.OP_LESS, vm.OpCode.OP_NOT) 
		case .LESS:           emit_byte(cast(u8) vm.OpCode.OP_LESS)
		case .LESS_EQUAL:     emit_bytes_ops(vm.OpCode.OP_GREATER, vm.OpCode.OP_NOT)
		case: return; // Unreachable
	}
}

get_rule :: proc(op_type: TokenType) -> ParseRule {
	return rules[op_type]
}

grouping :: proc() {
	expression()
	parser_consume(.RIGHT_PAREN, "Expected ')' after expression.")
}

number :: proc() {
	value, _ := strconv.parse_f64(parser.previous.lexeme)
	emit_constant(value)
}

unary :: proc() 
{
	operator_type := parser.previous.type

	// Compile the operand.
	parse_precedence(.PREC_UNARY)

	// Emit the operator instruction.
	#partial switch operator_type {
		case .MINUS: emit_byte(cast(u8) vm.OpCode.OP_NEGATE)
		case .BANG: emit_byte(cast(u8) vm.OpCode.OP_NOT)
	}
}

literal :: proc() {
	#partial switch parser.previous.type 
	{
		case .FALSE: emit_byte(cast(u8) vm.OpCode.OP_FALSE)
		case .NIL: emit_byte(cast(u8) vm.OpCode.OP_NIL)
		case .TRUE: emit_byte(cast(u8) vm.OpCode.OP_TRUE)
		case: return
	}
}

compile_string :: proc()
{
	string_token := parser.previous
	lex := string_token.lexeme
	contents := lex[1:len(lex) -1] // ignores the quotes

	string_bytes := make([]u8, len(contents))
	for idx in 0..<len(contents) {
		string_bytes[idx] = contents[idx]
	}
	string_obj_type := vm.String {
		lenght = len(contents),
		rune_data = string_bytes,
	}

	string_obj := vm.Obj {
		type = cast(vm.ObjType)string_obj_type
	}

	vm.track_obj(string_obj)
	value := cast(vm.Value)string_obj

	emit_constant(value)
}

rules := [TokenType]ParseRule {
	.YURI = ParseRule { nil, nil, .PREC_NONE },

	.LEFT_PAREN = ParseRule { grouping, nil, .PREC_NONE },
	.RIGHT_PAREN = ParseRule { nil, nil, .PREC_NONE },
	.LEFT_BRACE = ParseRule { nil, nil, .PREC_NONE },
	.RIGHT_BRACE= ParseRule { nil, nil, .PREC_NONE },
	.COMMA = ParseRule { nil, nil, .PREC_NONE },
	.DOT = ParseRule { nil, nil, .PREC_NONE },
	.MINUS = ParseRule { unary, binary, .PREC_TERM},
	.PLUS = ParseRule { nil, binary, .PREC_TERM},
	.SEMICOLON = ParseRule { nil, nil, .PREC_NONE },
	.SLASH = ParseRule { nil, binary, .PREC_FACTOR},
	.STAR = ParseRule { nil, binary, .PREC_FACTOR},
	.BANG = ParseRule { unary, nil, .PREC_NONE },
	.BANG_EQUAL = ParseRule { nil, nil, .PREC_NONE },
	.EQUAL = ParseRule { nil, nil, .PREC_NONE },
	.EQUAL_EQUAL = ParseRule { nil, binary, .PREC_EQUALITY},
	.GREATER = ParseRule { nil, binary, .PREC_COMPARISON},
	.GREATER_EQUAL = ParseRule { nil, binary, .PREC_COMPARISON},
	.LESS = ParseRule { nil, binary, .PREC_COMPARISON},
	.LESS_EQUAL = ParseRule { nil, binary, .PREC_COMPARISON},
	.IDENTIFIER = ParseRule { nil, nil, .PREC_NONE },
	.STRING = ParseRule { compile_string, nil, .PREC_NONE },
	.NUMBER = ParseRule { number, nil, .PREC_NONE },
	.AND = ParseRule { nil, nil, .PREC_NONE },
	.CLASS = ParseRule { nil, nil, .PREC_NONE },
	.ELSE = ParseRule { nil, nil, .PREC_NONE },
	.FALSE = ParseRule { literal, nil, .PREC_NONE },
	.FOR = ParseRule { nil, nil, .PREC_NONE },
	.PROC = ParseRule { nil, nil, .PREC_NONE },
	.IF = ParseRule { nil, nil, .PREC_NONE },
	.NIL = ParseRule { literal, nil, .PREC_NONE },
	.OR = ParseRule { nil, nil, .PREC_NONE },
	.PRINT = ParseRule { statement, nil, .PREC_NONE },
	.RETURN = ParseRule { nil, nil, .PREC_NONE },
	.SUPER = ParseRule { nil, nil, .PREC_NONE },
	.THIS = ParseRule { nil, nil, .PREC_NONE },
	.TRUE = ParseRule { literal, nil, .PREC_NONE },
	.VAR = ParseRule { nil, nil, .PREC_NONE },
	.WHILE = ParseRule { nil, nil, .PREC_NONE },
	.IGNORE = ParseRule { nil, nil, .PREC_NONE },
	.ERROR = ParseRule { nil, nil, .PREC_NONE },
	.EOF = ParseRule { nil, nil, .PREC_NONE },

	.STRUCT = ParseRule { nil, nil, .PREC_NONE },
	.NAME = ParseRule { nil, nil, .PREC_NONE },
	.DIALOGUE_TEXT = ParseRule { nil, nil, .PREC_NONE },
	.RESPONSE = ParseRule { nil, nil, .PREC_NONE },
	.CUE = ParseRule { nil, nil, .PREC_NONE },
}

// DEBUG !!
//compile_to_bytecode :: proc(tokens: []Token, chunk: ^vm.Chunk)
//{
//
//	// NOTE: DUMMY CODE
//	vm.add_constants(chunk, 3, 1)
//	vm.write_chunk(chunk, .OP_RETURN, 2)
//}

parse_precedence :: proc(precendence: Precedence)
{
	parser_advance()
	// Consider two tokens at a time (previous and current)
	// Tokens    : t1 t2 t3 t4
	//             ^  ^

	prefix_rule := get_rule(parser.previous.type).prefix
	if prefix_rule == nil {
		parser_error("Exprected expression.")
		return
	}

	// where tf is this defined
	prefix_rule()
	// May consume many tokens
	// when done, current token should point to next unprocessed token
	// doesnt affect numbers ( still two )

	for precendence <= get_rule(parser.current.type).precedence {
		parser_advance()
		
		infix_rule := get_rule(parser.previous.type).infix
		infix_rule()
	}
}

emit_constant :: proc(value: vm.Value) {
	make_constant(value)
}

make_constant :: proc(value: vm.Value) -> u8 
{
	// NOTE: MAX CONSTANTS
	constant := vm.add_constants(current_chunk(), value, parser.previous.line)
	if constant > 255 {
		parser_error("Too Many constants in one chunk.")
		return 0
	}
	return u8(constant)
}

expression :: proc() {
	parse_precedence(.PREC_ASSIGNMENT)
}

check :: proc(expected: TokenType) -> bool {
	return parser.current.type == expected
}

match :: proc(expected: TokenType) -> bool 
{
	//if parser.current.type != expected do return false
	if !check(expected) do return false
	
	advance()
	return true
}

print_statement :: proc() 
{
	expression()
	emit_byte(cast(u8)vm.OpCode.OP_PRINT)
}

statement :: proc() {
	if match(.PRINT) do print_statement()
}

compile :: proc(source: string, chunk: ^vm.Chunk) -> bool
{
	init_tokenizer(source)
	compiling_chunk = chunk
	parser.had_error = false
	parser.panic_mode = false

	when !DEBUG_PRINT_TOKENS {
	parser_advance()

	for !match(.EOF) 
	{
		expression()
		//parser_consume(.SEMICOLON, "Exprected ';' after expression.")
	}

	parser_consume(.EOF, "Exprected end of file.")
	}

	end_compiler()


	// Tokenize  NOTE: FOR DEBUG!!
	when DEBUG_PRINT_TOKENS {
		tokens := tokenize(source)
	}

	// Output bytecode operations
	//compile_to_bytecode(tokens, chunk)
	//parser_consume(.EOF, "Expected end of expression")

	return !parser.had_error
}
