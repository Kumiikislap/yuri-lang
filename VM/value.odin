package vm

Nil :: struct {}

//Value :: f64

Value :: union #no_nil 
{
	Nil,
	bool,
	f64,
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
