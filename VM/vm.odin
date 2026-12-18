package vm

import "core:mem"
import "core:fmt"

// Macros???  ifndef
_DEBUG :: false
DEBUG       ::  _DEBUG
DEBUG_TRACE ::  _DEBUG

VirtualMachine :: struct 
{
	chunk: ^Chunk,
	instruction_pointer: ^u8,
	stack: ^Stack,
}

virtual_machine : VirtualMachine

init_vm :: proc()
{
	virtual_machine = VirtualMachine {
		chunk = nil,
		stack = make_stack(STACK_CAPACITY)
	}
}

free_vm :: proc()
{
	//free(virtual_machine.chunk)
}

InterpretResult :: enum {
	OK,
	COMPILE_ERROR,
	RUNTIME_ERROR,
}

//interpret_string :: proc(str: string) -> InterpretResult
//{
//	return 
//}

interpret_chunk :: proc(chunk: ^Chunk) -> InterpretResult
{
	virtual_machine.chunk = chunk
	virtual_machine.instruction_pointer = &chunk.code[0]

	return run()
}

//interpret :: proc(interpret_string, interpret_chunk) 
//{
//}

// read instruction/byte
read_byte :: #force_inline proc() -> u8
{
	value := virtual_machine.instruction_pointer^ 
	virtual_machine.instruction_pointer = mem.ptr_offset(virtual_machine.instruction_pointer, 1)

	return value
}

read_constant :: #force_inline proc() -> Value
{
	address := read_byte()
	value := virtual_machine.chunk.constants[address] // out of bounds here

	return value
}

// make private
apply :: proc(op: proc(a: Value, b: Value) -> Value)
{
	b := pop(virtual_machine.stack)
	a := pop(virtual_machine.stack)

	result := op(a, b)

	push(virtual_machine.stack, result)
}


// Execute bytecode and push to stack
run :: proc() -> InterpretResult
{
	for {
		when DEBUG_TRACE
		{
			// Print the contents of the stack
			fmt.println("---STACK---")
			fmt.print("[")
			for &value, i in &virtual_machine.stack.values
			{
				if &value == virtual_machine.stack.top do break
				if i > 0 {
					fmt.print(", ")
				}
				fmt.print(value)
			}
			fmt.println("]")
			fmt.println("---STACK---")
		}
		instruction := OpCode(read_byte())
		switch instruction {
			case .OP_CONSTANT:
				value := read_constant()
				push(virtual_machine.stack, value)
				when DEBUG {
					fmt.printfln("Value: %v", value)
				}
			case .OP_ADD:      apply(proc(a: Value, b: Value) -> Value { return a + b })
			case .OP_SUB:      apply(proc(a: Value, b: Value) -> Value { return a - b })
			case .OP_MULTIPLY: apply(proc(a: Value, b: Value) -> Value { return a * b })
			case .OP_DIVIDE:   apply(proc(a: Value, b: Value) -> Value { return a / b })
			case .OP_NEGATE:
				value := pop(virtual_machine.stack)
				push(virtual_machine.stack, - value)
			case .OP_RETURN:
				value := pop(virtual_machine.stack)
				fmt.println(value)
				return .OK
		}
	}

	// No return op
	return .RUNTIME_ERROR
}
