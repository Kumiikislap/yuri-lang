package vm


OpCode :: enum u8 { 
	OP_CONSTANT,
	OP_ADD,
	OP_SUB,
	OP_MULTIPLY,
	OP_DIVIDE,
	OP_NEGATE,
	OP_RETURN,
}
