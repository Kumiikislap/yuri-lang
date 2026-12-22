package vm

import "core:fmt"

Nil :: struct {}

String :: struct 
{
	lenght: int,
	rune_data: []u8,
}

string_equal :: proc(str1: String, str2: String) -> bool 
{
	if str1.lenght != str2.lenght do return false
	
	for i in 0..<str1.lenght {
		if str1.rune_data[i] != str2.rune_data[i] do return false
	}
	return true
}

ObjType :: union 
{
	String,
}

Obj :: struct 
{
	type: ObjType,
}

//Value :: f64

Value :: union #no_nil 
{
	Nil,
	bool,
	f64,
	Obj,
}

ValueArray :: [dynamic]Value

value_print :: proc(value: Value)
{
	switch val in value 
	{
	case Nil :
		fmt.println("nil")
	case bool:
		fmt.printf("%v\n", val)
	case f64:
		fmt.printf("%v\n", val)
	case Obj: 
		str_val, _ := val.type.(String)
		str := cast(string)str_val.rune_data

		fmt.printfln("\"%v\"", str)
	}
}

value_make_nil :: #force_inline proc() -> Value {
	return Nil {}
}

value_make_bool :: #force_inline proc(p_bool: bool) -> Value {
	return p_bool
}

value_make_f64 :: #force_inline proc(value: f64) -> Value {
	return value
}

