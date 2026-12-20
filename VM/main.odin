package vm

import "core:fmt"

main :: proc()
{
	//stack : ^Stack = make_stack(8)
	//defer delete_stack(stack)
	//push(stack, 0.1)

	//fmt.println(stack.top)
	//fmt.println(stack.values)
	//value := pop(stack)
	//fmt.printfln("Popped: %v", value)

	init_vm()
	defer free_vm()

	//push(virtual_machine.stack, 0.1)
	//push(virtual_machine.stack, 0.2)

	//// Test bytecode
	chunk := make_chunk()
	defer delete_chunk(chunk)

	// 3 * 2 + 1 - 15
	//add_constants(chunk, 3, 1)
	//add_constants(chunk, 2, 2)
	//add_op(chunk, .OP_MULTIPLY, 3)
	//add_constants(chunk, 1, 2)
	//add_op(chunk, .OP_ADD, 3)
	//add_constants(chunk, 15, 2)
	//add_op(chunk, .OP_SUB, 0)

	//add_op(chunk, .OP_MULTIPLY, 3) // First thing u put in the stack is the first argument
	//add_op(chunk, .OP_RETURN, 5)

	////chunk : Chunk = {code, values}
	////defer delete_chunk(&chunk)

	//fmt.println(chunk)

	// NOTE: Print Bytecode

	assembly := disassemble(chunk)
	fmt.println("Disassembled:")
	fmt.println(assembly)

	interpret_chunk(chunk)
}
