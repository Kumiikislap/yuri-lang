package compiler

import vm "../VM"



compile_to_bytecode :: proc(tokens: []Token) -> vm.Chunk
{
	chunk := vm.Chunk {}

	chunk.code = make([dynamic]u8, 0)
	chunk.line_numbers = make(map[int]int)
	chunk.constants = make(vm.ValueArray)

	//vm.add_constants(&chunk, 3, 1)
	//vm.add_op(&chunk, .OP_CONSTANT, 2)

	return chunk
}

compile :: proc(source: string) -> vm.Chunk 
{
	// Tokenize
	tokens := tokenize(source)

	// Output bytecode operations
	chunk := compile_to_bytecode(tokens)

	return chunk
}
