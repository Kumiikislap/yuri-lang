package vm


// TODO: Operators for dialogues

OpCode :: enum u8 { 
	OP_CONSTANT,
	OP_NIL,
	OP_TRUE,
	OP_FALSE,
	OP_EQUAL,
	OP_GREATER,
	OP_LESS,
	OP_NOT,
	OP_ADD,
	OP_SUB,
	OP_MULTIPLY,
	OP_DIVIDE,
	OP_NEGATE,
	OP_RETURN,

	OP_PRINT,
}
