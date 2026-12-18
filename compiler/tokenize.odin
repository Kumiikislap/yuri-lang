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
	tokenizer.line = 0

}

tokenizer: Tokenizer = Tokenizer {} 
tokenize :: proc(source: string) -> []Token
{
	init_tokenizer(source)
	current_line := -1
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
		} else {
			fmt.printf("'%v'", token.lexeme)
		}
		//if token.type == .EOF {
		//	break
		//}
	}
	fmt.println()
	tokens := make([]Token, 1)
	return tokens
}

TokenPair :: struct 
{
	target: u8,
	type: TokenType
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

}

// Consume a rune
advance :: proc() {
	tokenizer.pointer += 1
}

peek :: proc() -> u8 {
	return tokenizer.source[tokenizer.pointer]
}

scan_token :: proc() -> Token
{
	// "123"
	//  ^ ^
	//  123 -> Token

	if is_at_end() {
		return make_token(.EOF)
	}

	current_char := peek()

	for current_char == ' ' {
		advance()
		if is_at_end() {
			return make_token(.EOF)
		}
		current_char = peek()
	}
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

	for it in single_chars {
		target := it.target
		type := it.type
		if current_char == target {
			advance()
			return make_token(type)
		}
	}

	if is_numeric(current_char) 
	{
		number := char_to_int(current_char)

		advance()
		if is_at_end() {
			return make_token(.NUMBER)
		}

		current_char = peek() 
		
		for is_numeric(current_char)
		{
			number *= 10
			number += char_to_int(current_char)

			advance()
			if is_at_end() {
				return make_token(.NUMBER)
			}

			current_char = peek() 
		}
		if current_char == ' ' {
			return make_token(.NUMBER)
		} else {
			return make_token(.ERROR)
		}
	}


	// Handle all not .EOF tokens here
	return make_token(.ERROR)
}

is_numeric :: proc(chara: u8) -> bool {
	return chara >= u8('0') && chara <= u8('9')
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

is_at_end :: proc() -> bool
{
	return tokenizer.pointer == len(tokenizer.source)
}
