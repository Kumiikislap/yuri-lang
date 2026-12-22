package compiler

import "core:fmt"


Token :: struct 
{
	lexeme: string,
	type: TokenType,
	line: int,
}

Tokenizer :: struct
{
	source: string,
	start: int,
	pointer: int, // points to current rune
	line: int,
}

init_tokenizer :: proc(source: string)
{
	tokenizer.source = source
	tokenizer.pointer = 0
	tokenizer.line = 1   // Code editor's line starts at one

}

tokenizer: Tokenizer
tokenize :: proc(source: string) -> []Token
{
	init_tokenizer(source)
	current_line := -1

	tokens := make([dynamic]Token)
	for { 
		token := scan_token()

		if token.line != current_line {
			fmt.printf("\nLINE: %4v ", token.line)
		} else {
			fmt.print(" | ")
		}
		tokenizer.line = token.line
		if token.type == .EOF {
			fmt.print("EOF")
			break
		} else if token.type == .ERROR {
			fmt.printf("ERROR: '%v'", token.lexeme)
		}
		else {
			fmt.printf("'%v' '%v'", token.lexeme, token.type)
		}
		//if token.type == .EOF {
		//	break
		//}
		append(&tokens, token)
	}
//	fmt.println()
	// maybe leaks memory??
	return tokens[:]
}

TokenPair :: struct 
{
	target: u8,
	type: TokenType
}
 
CompoundToken :: struct 
{
	initial: u8,
	next: u8,
	initial_type: TokenType,
	next_type: TokenType,
}

single_chars :: [?]TokenPair {
	TokenPair { '(', .LEFT_PAREN },
	TokenPair { ')', .RIGHT_PAREN},
	TokenPair { '{', .LEFT_BRACE},
	TokenPair { '}', .RIGHT_BRACE},
	TokenPair { ';', .SEMICOLON},
	TokenPair { ',', .COMMA},
	TokenPair { '.', .DOT},
	TokenPair { '-', .MINUS},
	TokenPair { '+', .PLUS},
	TokenPair { '/', .SLASH},
	TokenPair { '*', .STAR},
	TokenPair { '!', .BANG},
}

compound_tokens :: [?]CompoundToken {
	CompoundToken { '!', '=', .BANG, .BANG_EQUAL },
	CompoundToken { '=', '=', .EQUAL, .EQUAL_EQUAL},
	CompoundToken { '>', '=', .GREATER, .GREATER_EQUAL},
	CompoundToken { '<', '=', .LESS, .LESS_EQUAL},
}

// fragile bound asf
// Consume a rune
advance :: proc() {
	if is_at_end() do return 
	tokenizer.pointer += 1
}

peek :: proc() -> u8 {
	if is_at_end() do return 0
	return tokenizer.source[tokenizer.pointer]
}
peek_next :: proc() -> u8 {
	if tokenizer.pointer + 1 >= len(tokenizer.source) do return 0
	return tokenizer.source[tokenizer.pointer + 1]
}

compound_match :: proc(current_char: u8, initial: u8, next: u8, initial_type: TokenType, 
	next_type: TokenType) -> (Token, bool) {
	if current_char == initial {
		advance()
		if is_at_end() {
			return make_token(initial_type), true
		}

		next_char := peek()
		if next_char == next {
			advance()
			if is_at_end() || peek() == ' ' {
				return make_token(next_type), true
			} else {
				advance()
				return make_token(.IGNORE), true
			}
		} else if next_char == ' ' {
			return make_token(initial_type), true
		} else {
			advance()
			return make_token(.IGNORE), true
		}
	}

	return make_token(.IGNORE), false
}

skip_whitespace_and_comments :: proc() {
	skip_comment :: proc() 
	{
		char := peek()
		for  char != '\n' && !is_at_end() {
			char = peek()
			advance()
		}
		tokenizer.line += 1
	}
	for !is_at_end() {
		current_char := peek()
		switch current_char 
		{
		case ' ', '\t', '\n':
			if current_char == '\n' {
				tokenizer.line += 1
			}
			advance()
		case '/':
			next_char := peek_next()
			if  next_char == '/' {
				skip_comment()
			} else {
				return
			}
		case 'y':
			is_yuri :: proc() {
				yuri := "yuri" 
				if yuri == tokenizer.source[tokenizer.start:tokenizer.pointer] {
					//fmt.println(tokenizer.source[tokenizer.start:tokenizer.pointer])
					skip_comment()
				}
			}
			tokenizer.start = tokenizer.pointer
			current_char := peek()
			for is_identifier_char(current_char){
				advance()
				if is_at_end() {
					is_yuri()
				}
				current_char = peek()
			}
			is_yuri()
			//skip_comment()
		//for is_identifier_char(current_char) {
		//	advance()
		//	if is_at_end() {
			//if current_char == 'u' {
			//	advance()
			//	current_char = peek_next()
			//	if current_char == 'r' {
			//		advance()
			//		current_char = peek_next()
			//		if current_char == 'i' {
			//			advance()
			//			advance()
			//			skip_comment()
			//		}
			//	}
			//} else do return
			//fmt.println(tokenizer.source[tokenizer.start:tokenizer.pointer])
		//	yuri:= "yuri" 
		//	skip_comment()
		//	//check if yuri
		//	//next_char := peek_next()
		case:
			return
		}
		//if current_char == ' ' || current_char == '\t' || current_char == '\n' {
		//	if current_char == '\n' {
		//		tokenizer.line += 1
		//	}
		//	advance()
		//	//if is_at_end() {
		//	//	return
		//} else {
		//	break
		//}
			//current_char = peek()
	}
}

scan_token :: proc() -> Token
{
	// "123"
	//  ^ ^
	//  123 -> Token

	// Handle whitespace and tab
	skip_whitespace_and_comments()
	if is_at_end() {
		return make_token(.EOF)
	}

	current_char := peek()

	//// Handle newlines
	//for current_char == '\n' {
	//	advance()
	//	if is_at_end() {
	//		return make_token(.EOF)
	//	}
	//	tokenizer.line += 1
	//	current_char == peek()
	//}

	// Handle comments
	//if current_char == '/' {
	//	if tokenizer.pointer < len(tokenizer.source) -1 {
	//		next_char := peek_next()
	//		if next_char == '/' {
	//			advance() // Consumes first and second slash
	//			advance()
	//			
	//			current_char = peek()
	//			for current_char != '\n' {
	//				advance()
	//				if is_at_end() {
	//					return make_token(.EOF)
	//				}
	//				current_char = peek()
	//			}
	//			//advance()
	//			if is_at_end() {
	//				return make_token(.EOF)
	//			}

	//			skip_whitespace()
	//			if is_at_end() {
	//				return make_token(.EOF)
	//			}
	//		}
	//	}
	//}

	tokenizer.start = tokenizer.pointer

	// Other token symbols
	//if current_char == '(' {
	//	advance()
	//	return make_token(.LEFT_PAREN)
	//}
	//if current_char == ')' {
	//	advance()
	//	return make_token(.RIGHT_PAREN)
	//}

	// Single Character
	for it in single_chars{
		target := it.target
		type := it.type
		if current_char == target {
			advance()
			return make_token(type)
		}
	}

	// One or two character
	for it in compound_tokens{
		//using it
		initial := it.initial
		next := it.next
		initial_type := it.initial_type
		next_type := it.next_type

		token, ok := compound_match(current_char, initial, next, initial_type, next_type)
		if ok {
			return token
		}
	}

	// Number literal
	if is_numeric(current_char) 
	{

		advance()
		if is_at_end() {
			return make_token(.NUMBER)
		}

		current_char = peek() 
		
		for is_numeric(current_char)
		{
			//number *= 10
			//number += char_to_int(current_char)
			advance()
			if is_at_end() {
				return make_token(.NUMBER)
			}

			current_char = peek() 
		}
		
		// floats
		if current_char == '.' {
			advance()
			if is_at_end() {
				return make_token(.NUMBER)
			}

			current_char = peek() 
			
			for is_numeric(current_char)
			{
				advance()
				if is_at_end() {
					return make_token(.NUMBER)
				}

				current_char = peek() 
			}
		}
		//return make_token(.NUMBER)
		//if current_char == ' ' || current_char == '\n' || current_char == ';' || is_at_end() {
		//	return make_token(.NUMBER)
		//} else {
		//	return make_token(.ERROR)
		//}
		return make_token(.NUMBER)
	}

	// String literal
	if current_char == '"' {
		advance()
		if is_at_end() {
			return make_token(.ERROR) // TODO: Make a good err msg
		}
		current_char = peek()
		for current_char != '"'
		{
			advance()
			if is_at_end() {
				return make_token(.ERROR) // TODO: Make a good err msg
			}
			current_char = peek()
		}
		// Eventually a quote and consume it
		advance()
		return make_token(.STRING)
	}

	// Identifier or Keyword
	if is_alphabetical(current_char) {
		advance()
		if is_at_end() {
			if is_keyword() {
				return make_keyword()
			} else {
				return make_token(.IDENTIFIER)
			}
		}
		current_char = peek()
		for is_identifier_char(current_char) {
			advance()
			if is_at_end() {
				if is_keyword() {
					return make_keyword()
				} else {
					return make_token(.IDENTIFIER)
				}
			}

			current_char = peek()
		}
		if is_keyword() {
			return make_keyword()
		} else {
			return make_token(.IDENTIFIER)
		}
	}

	// Handle all not .EOF tokens here
	return make_token(.ERROR)
}

is_numeric :: proc(chara: u8) -> bool {
	return chara >= u8('0') && chara <= u8('9')
}

is_alphabetical :: proc(char: u8) -> bool 
{
	is_lower_case := char >= cast(u8) 'a' && char <= cast(u8) 'z'
	is_upper_case := char >= cast(u8) 'A' && char <= cast(u8) 'Z' 

	return is_lower_case || is_upper_case
}

is_identifier_char :: proc(char: u8) -> bool 
{
	is_alpha_p := is_alphabetical(char)
	is_numeric_p := is_numeric(char)
	is_underscore := char == cast(u8) '_'

	return is_alpha_p || is_numeric_p || is_underscore
}

char_to_int :: proc(chara: u8) -> int {
	return cast(int) (chara - cast(u8) '0')
}

make_token :: proc(type: TokenType) -> Token 
{
	lexeme := tokenizer.source[tokenizer.start:tokenizer.pointer]
	type := type
	line := tokenizer.line

	return Token { lexeme, type, line }
}

KeywordPair :: struct {
	lexeme: string,
	tokentype: TokenType,
}

keywords :: [?]KeywordPair { 
	KeywordPair { "yuri", .YURI },
	KeywordPair { "struct", .STRUCT},
	KeywordPair { "and", .AND},
	KeywordPair { "else", .ELSE},
	KeywordPair { "false", .FALSE},
	KeywordPair { "for", .FOR},
	KeywordPair { "proc", .PROC},
	KeywordPair { "if", .IF },
	KeywordPair { "nil", .NIL },
	KeywordPair { "or", .OR},
	KeywordPair { "print", .PRINT},
	KeywordPair { "return", .RETURN},
	KeywordPair { "super", .SUPER},
	KeywordPair { "this", .THIS},
	KeywordPair { "true", .TRUE},
	KeywordPair { "var", .VAR},
	KeywordPair { "while", .WHILE},
}


// TODO: a hashmap maybe faster than array loops
is_keyword :: proc() -> bool {
	lexeme := tokenizer.source[tokenizer.start:tokenizer.pointer]

	for kwp in keywords {
		if kwp.lexeme == lexeme {
			return true
		}
	}

	return false
}

make_keyword :: proc() -> Token {
	lexeme := tokenizer.source[tokenizer.start:tokenizer.pointer]
	for kwp in keywords {
		if kwp.lexeme == lexeme {
			return Token { lexeme, kwp.tokentype, tokenizer.line }
		}
	}
	return Token { lexeme, .ERROR, tokenizer.line }
}

is_at_end :: proc() -> bool
{
	return tokenizer.pointer >= len(tokenizer.source)
}
