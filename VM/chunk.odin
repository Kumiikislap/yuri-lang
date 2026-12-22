package vm

import "core:fmt"
import "core:strings"
import "core:mem"


// OP_CONSTANT address of constant

Chunk :: struct {
	code: [dynamic]u8,
	line_numbers: map[int]int, // byte index and line number
	constants: ValueArray,
}

add_constants :: proc(chunk: ^Chunk, value: Value, line_number: int) -> int
{
	append(&chunk.constants, value)
	constant_idx := len(chunk.constants) - 1

	write_chunk(chunk, .OP_CONSTANT, line_number)
	append(&chunk.code, u8(constant_idx))

	return constant_idx
}

// formerly add_op
// TODO: also count comment lines
write_chunk :: proc(chunk: ^Chunk, byte: OpCode, line_number: int)
{
	append(&chunk.code, u8(byte))

	chunk.line_numbers[len(chunk.code) -1] = line_number 
}

make_chunk :: proc(code_cap := 0, constants_cap := 0) -> ^Chunk {
	chunk := new(Chunk)
	code := make([dynamic]u8, 0, code_cap)
	constants := make(ValueArray, 0, constants_cap)
	line_numbers := make(map[int]int)

	chunk.code = code
	chunk.constants = constants
	chunk.line_numbers = line_numbers

	return chunk
}

delete_chunk :: proc(chunk: ^Chunk) {
	delete(chunk.code)
	delete(chunk.constants)
	delete(chunk.line_numbers)
	free(chunk)
}

get_value_type_string :: proc(value: Value) -> string 
{
	switch val in value
	{
	case Nil:
		return "Nil"
	// bool isnt stored in OP_CONSTANT
	case bool:
		return "boolean"
	case f64:
		return "number"
	case Obj:
		return "Obj"
	}
	return "unknown"
}

disassemble :: proc(chunk: ^Chunk) -> string
{
	//context.allocator = mem.panic_allocator()
	// maybe use string builders, probably leaking these strings
	output : string = "Instructions:\n"
	temp : string = ""

	index := 0
	instruction_counter := 0
	for index < len(chunk.code)
	{
		// Write OpCode
		byte_instruction := chunk.code[index]
		op_code_str := OpCode(byte_instruction) 
		temp = strings.concatenate({temp, fmt.tprintf("	%04v %v", instruction_counter, op_code_str)})

		line_number, err := chunk.line_numbers[index]
		instruction_counter += 1


		// Handle Opcode that have operands
		if op_code_str == .OP_CONSTANT 
		{
			// Read the address  (currently single byte)
			// Print address next to OpCode
			// Advance pointer 2 bytes

			address := chunk.code[index + 1]
			temp = strings.concatenate({temp, fmt.tprintf(" %v", address)})
			index += 1
		}
		
		// Padding
		temp = strings.left_justify(temp, 25, " ")

		temp = strings.concatenate({temp, fmt.tprintf(" | Line: %04v", line_number)})
		temp = strings.concatenate({temp, "\n"})
		index += 1

		output = strings.concatenate({output, temp})
		temp = ""
	}

	output = strings.concatenate({output, "Constants:\n"})

	for constant, index in chunk.constants 
	{
		output = strings.concatenate({output, fmt.tprintf("	%04v %v  %v\n", index, constant, get_value_type_string(constant))})
	}

	output = strings.concatenate({output, "\n"})

	return output
}
