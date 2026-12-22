package interpreter

import "core:os"
import "core:fmt"
import vm "VM"
import compiler "compiler"

interpret :: proc(source: string) -> vm.InterpretResult
{
	// Init vm
	chunk := vm.make_chunk()
	defer vm.delete_chunk(chunk)
	// Compile
	if (!compiler.compile(source, chunk)) {
		return .COMPILE_ERROR
	}

	// Execute
	result := vm.interpret_chunk(chunk)

	return .OK
}

// dummy function
repl :: proc() 
{
	vm.init_vm()
	defer vm.free_vm()
	buffer := make([]u8, 1024)

	for {
		fmt.print("> ")
		// Read
		n_bytes_read, err := os.read(os.stdin, buffer)

		if n_bytes_read == 0 do break

		// EVAL
		input := cast(string) buffer[:n_bytes_read - 1] // to not print the new line
		result := interpret(input)
		if result != .OK {
			fmt.println("Failed to interpret")
			break
		}
		//fmt.println("Got:", input)

		// Print

		// Loop
	}
	fmt.println("")
}

read_file :: proc(file_contents: string) 
{
	vm.init_vm()
	defer vm.free_vm()

	result := interpret(file_contents)
	if result != .OK {
		fmt.println("Failed to interpret")
	}
}

main :: proc()
{
	args := os.args

	switch len(args) 
	{
		case 1:
			// No input file given, start repl
			//fmt.println("Got one args", args)
			repl()
		case 2:
			// Assume given a file, read, compile, execute
			bytes, err := os.read_entire_file_from_path(args[1], context.allocator)
			file_contents := string(bytes)
			read_file(file_contents)
			//fmt.println(file_contents)
		case:
			fmt.println("Got something else", args)
			fmt.println("Usage:")
			fmt.println("            <--- Start REPL")
			fmt.println(" [filename] <--- Compile and run file")
	}
}

