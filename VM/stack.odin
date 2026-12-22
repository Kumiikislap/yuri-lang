package vm

import "core:mem"
import "core:fmt"
import "core:os"


STACK_CAPACITY :: 256
Stack :: struct
{
	top: ^Value,   // Points to the top of the stack
	values: []Value // Values of the stack, is this a slice lol
}

make_stack :: proc(N: int) -> ^Stack
{
	//values : [N]Value
	values := make([]Value, N)
	stack := new(Stack)
	stack.top = &values[0]
	stack.values = values

	return stack
}

delete_stack :: proc(stack: ^Stack)
{
	delete(stack.values)
	free(stack)
}

push :: #force_inline proc(stack: ^Stack, value: Value)
{
	when DEBUG
	{
		number_of_elements := mem.ptr_sub(stack.top, &stack.values[0])
		if number_of_elements > len(stack.values)
		{
			fmt.printfln("STACK OVERFLOW!")
			os.exit(1)
		}
	}

	stack.top^ = value
	stack.top = mem.ptr_offset(stack.top, 1)
}

pop :: #force_inline proc(stack: ^Stack) -> Value
{
	when DEBUG 
	{
		number_of_elements := mem.ptr_sub(stack.top, &stack.values[0])
		if number_of_elements == 0 
		{
			fmt.printfln("STACK UNDERLOW!")
			os.exit(1)
		}
	}

	stack.top = mem.ptr_offset(stack.top, -1)
	value := stack.top^ 

	return value
}

