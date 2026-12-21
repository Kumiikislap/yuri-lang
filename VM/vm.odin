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

run_add :: proc() -> bool
{
	b := pop(virtual_machine.stack)
	a := pop(virtual_machine.stack)

	#partial  switch val_a in a 
	{
	case f64:
		val_b, ok := b.(f64)
		if ok {
			result := val_a + val_b
			push(virtual_machine.stack, result)
			return true
		} else {
			// b is not f64
			return false
		}
	case:
		return false
	}
}

run_sub :: proc() -> bool
{
	b := pop(virtual_machine.stack)
	a := pop(virtual_machine.stack)

	#partial  switch val_a in a 
	{
	case f64:
		val_b, ok := b.(f64)
		if ok {
			result := val_a - val_b
			push(virtual_machine.stack, result)
			return true
		} else {
			// b is not f64
			return false
		}
	case:
		return false
	}
}

run_multiplication :: proc() -> bool
{
	b := pop(virtual_machine.stack)
	a := pop(virtual_machine.stack)

	#partial  switch val_a in a 
	{
	case f64:
		val_b, ok := b.(f64)
		if ok {
			result := val_a * val_b
			push(virtual_machine.stack, result)
			return true
		} else {
			// b is not f64
			return false
		}
	case:
		return false
	}
}
run_division :: proc() -> bool
{
	b := pop(virtual_machine.stack)
	a := pop(virtual_machine.stack)

	#partial  switch val_a in a 
	{
		case f64:
			val_b, ok := b.(f64)
			if ok {
				result := val_a / val_b
				push(virtual_machine.stack, result)
				return true
			} else {
				// b is not f64
				return false
			}
		case:
			return false
	}
}

run_greater :: proc() -> bool 
{
	b:= pop(virtual_machine.stack) 
	a:= pop(virtual_machine.stack) 

	#partial switch val_a in a {
		case f64:
		val_b, ok := b.(f64)
		if ok {
			result := val_a > val_b
			push(virtual_machine.stack, result)
			return true
		} else {
			// b is not f64
			return false
		}
	case:
		return false
	}
}

run_less :: proc() -> bool 
{
	// ... 2 3 <
	b:= pop(virtual_machine.stack) // 3
	a:= pop(virtual_machine.stack) // 2

	#partial switch val_a in a {
		case f64:
		val_b, ok := b.(f64)
		if ok {
			result := val_a < val_b
			push(virtual_machine.stack, result)
			return true
		} else {
			// b is not f64
			return false
		}
	case:
		return false
	}
}

run_equal :: proc() -> bool 
{
	b:= pop(virtual_machine.stack) 
	a:= pop(virtual_machine.stack) 

	#partial switch val_a in a {
		case Obj:
			obj_b, ok := b.(Obj)
			if ok {
				str_a, ok_a := val_a.(String)
				str_b, ok_b := obj_b.(String)
				if ok_a && ok_b {
					push(virtual_machine.stack, string_equal(str_a, str_b))
					return true
				} else {
					push(virtual_machine.stack, false)
					return true
				}
			}
			else {
				push(virtual_machine.stack, false)
				return true
			}
		case Nil:
			_, ok := b.(Nil)
			push(virtual_machine.stack, ok)
			return true
		case bool:
			val_b, ok := b.(bool)
			if ok {
				push(virtual_machine.stack, val_a == val_b)
				return true
			} else {
				push(virtual_machine.stack, false)
				return true
			}
		case f64:
			val_b, ok:= b.(f64)
			if ok {
				push(virtual_machine.stack, val_a == val_b)
				return true
			} else {
				push(virtual_machine.stack, false)
				return true
			}
	}
	return false
}


is_falsy :: proc(value: Value) -> Value 
{
	#partial switch v in value {
		case f64: 
			return v == 0.0
		case bool:
			return !v
		case Nil:
			return true
		case:
			return false
	}
}

// Execute bytecode and push to stack
run :: proc() -> InterpretResult    // TODO Also return an error message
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
			case .OP_NIL:
				push(virtual_machine.stack, value_make_nil())
			case .OP_FALSE:
				push(virtual_machine.stack, value_make_bool(false))
			case .OP_TRUE:
				push(virtual_machine.stack, value_make_bool(true))
			case .OP_EQUAL:
				run_equal()
			case .OP_GREATER:
				ok := run_greater()
				if !ok do return .RUNTIME_ERROR
			case .OP_LESS:
				ok := run_less()
				if !ok do return .RUNTIME_ERROR
			case .OP_ADD:
				ok := run_add()
				if !ok do return .RUNTIME_ERROR
			case .OP_SUB:
				ok := run_sub()
				if !ok do return .RUNTIME_ERROR
			case .OP_DIVIDE:     
				ok := run_division()
				if !ok do return .RUNTIME_ERROR
			case .OP_MULTIPLY:     
				ok := run_multiplication()
				if !ok do return .RUNTIME_ERROR
			case .OP_NEGATE:
				value := pop(virtual_machine.stack)
				f_val, ok := value.(f64)
				if ok {
					push(virtual_machine.stack, -f_val)
				} else {
					return .RUNTIME_ERROR
				}
			case .OP_NOT:
				value := pop(virtual_machine.stack)
				new_value := is_falsy(value)
				push(virtual_machine.stack, new_value)
			case .OP_RETURN:
				value := pop(virtual_machine.stack)
				obj_val, ok := value.(Obj)
				if ok {
					str_val, ok := obj_val.(String)
					if ok {
						str_val.rune_data[0] = 'h'
						fmt.printf("\"%v\"\n", str_val)
						return .OK
					}
				}
				fmt.println(value)
				return .OK
		}
	}

	// No return op
	return .RUNTIME_ERROR
}
