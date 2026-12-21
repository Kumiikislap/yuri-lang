package vm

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

Obj :: union 
{
	String,
}

//Value :: f64

Value :: union #no_nil 
{
	Nil,
	bool,
	f64,
	Obj,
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

ValueArray :: [dynamic]Value
