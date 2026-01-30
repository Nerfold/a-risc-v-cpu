`ifndef __PIPES_SV
`define __PIPES_SV

`ifdef VERILATOR
`include "include/common.sv"
`endif

package pipes;
	import common::*;


typedef struct packed {
	u32 raw_instr;
	u64 pc;
	logic valid;
	exception_t exception_data;
} fetch_data_t;

typedef enum logic [4:0] {
	ALU_UNKNOWN,
	ALU_ADD,
	ALU_SUB,
	ALU_OR,
	ALU_XOR,
	ALU_AND,
	ALU_SUBW,
	ALU_ADDW,
	ALU_SLT,
	ALU_SLTU,
	ALU_SLL,
	ALU_SRL,
	ALU_SRA,
	ALU_SLLW,
	ALU_SRLW,
	ALU_SRAW,
	ALU_EQUAL,
	ALU_NEQUAL,
	ALU_LT,
	ALU_GE,
	ALU_LTU,
	ALU_GEU,
	ALU_NOP
} alufunc_t;

typedef enum logic [5:0] {
	UNKNOWN,
	ADD,
	ADDI,
	SUB,
	OR_OP,
	ORI,
	XOR_OP,
	XORI,
	ANDI,
	AND_OP,
	ADDW,
	ADDIW,
	SUBW,
	LD,
	LB,
	LH,
	LW,
	LBU,
	LHU,
	LWU,
	SD,
	SB,
	SH,
	SW,
	LUI,
	SLT,
	SLTU,
	SLL,
	SRL,
	SRA,
	SLTI,
	SLTIU,
	SLLI,
	SRLI,
	SRAI,
	SLLIW,
	SRLIW,
	SRAIW,
	SLLW,
	SRLW,
	SRAW,
	BEQ,
	BNE,
	BLT,
	BGE,
	BLTU,
	BGEU,
	AUIPC,
	JAL,
	JALR,
	CSRRW,
	CSRRS,
	CSRRC,
	CSRRWI,
	CSRRSI,
	CSRRCI,
	MRET,
	ECALL,
	SFENCE_MVA
} decode_op_t;

typedef struct packed {
	decode_op_t op;		//指令类型
	alufunc_t alufunc;	//alu操作类型
	logic regwrite;		//是否写寄存器
	logic [1:0] regwrite_src; //写寄存器的数据来源 0：alu结果 1：lui结果 2：load结果 3：csr寄存器
} control_t;

typedef struct packed {
	word_t srca, srcb;  //源数据
	control_t ctl;		//控制信号
	creg_addr_t dst;	//目标寄存器
	u64 pc;
	logic valid;
	u32 instr;
	dbus_req_t dreq;
	logic store; //标记是否写内存
	logic load; //标记是否读内存
	logic[19:0] limm; //高20位，用于lui
	logic [63:0] bimm;  //b型立即数
	logic [63:0] jimm; //jal中的立即数
	logic [63:0] jrimm; //jalr中的立即数
	logic [63:0] jalr_xdata; //jalr中的立即数数据
	logic isb; //标记是否为b型指令
	logic isj; //标记是否为jal指令
	logic isjr;//标记是否为jalr指令

	//特权指令相关
	csr_type csr_data;

	//异常指令相关
	exception_t exception_data;
}decode_data_t;

typedef struct packed{
	logic is_csr;
	logic write_csr;
	logic [11:0] csr_addr;
	logic [63:0] write_csr_data;
	logic [63:0] read_csr_data;
}csr_type;


typedef struct packed {
	creg_addr_t rt;
	creg_addr_t rs;
	logic use_rs;
	logic use_rt;
}reg_info;


typedef struct packed {
	word_t alu_result;
	word_t lui_result; //lui指令的计算结果
	word_t result; //写寄存器的运算结果，用于转发
	logic zero;
	creg_addr_t dst;
	logic regwrite;
	logic [1:0] regwrite_src;
	decode_op_t op;
	dbus_req_t dreq;
	logic load;
	logic store;
	logic bvalid; //标记是否需要b型跳转
	logic jvalid; //标记是否需要jal跳转
	logic jrvalid; //标记是否需要jalr跳转
	logic [63:0] bimm;
	logic [63:0] jimm;
	logic [63:0] jrimm;		//jalr指令中的立即数
	logic [63:0] jalr_xdata;	//jalr指令中的寄存器数据

	logic valid;
	u64 pc;
	u32 instr;

	csr_type csr_data;

	exception_t exception_data;
}execute_data_t;


typedef struct packed {
	logic regwrite;
	creg_addr_t dst;
	word_t wd;			//向寄存器内写入的值
	
	logic valid;
	u64 pc;
	u32 instr;
	decode_op_t op;

	logic bvalid; //标记是否需要b型跳转
	logic jvalid; //标记是否需要jal跳转
	logic jrvalid; //标记是否需要jalr跳转
	logic [63:0] bimm;
	logic [63:0] jimm;
	logic [63:0] jrimm;		//jalr指令中的立即数
	logic [63:0] jalr_xdata;	//jalr指令中的寄存器数据
	logic load;
	logic store;
	logic [63:0] memaddr;

	csr_type csr_data;

	exception_t exception_data;
}memory_data_t;

typedef struct packed {
	logic regwrite;
	creg_addr_t dst;
	word_t wd;
	
	logic valid;
	u64 pc;
	u32 instr;
	logic load;
	logic store;
	logic[63:0] memaddr;
	decode_op_t op;

	csr_type csr_data;

	exception_t exception_data;
}writeback_data_t;

typedef enum logic[1:0]{
	FNOP,
	FEX,
	FMEM,
	FWB
}fctl_type;




typedef struct packed {
    logic Mmode;
    logic [3:0] mode;
    logic [15:0] asid;
    logic [43:0] ppn;
} mmu_ctl_t;



typedef struct packed {
	logic exception;
    logic ecall;
    logic mret;
	logic[63:0] mcause_wd;  //data for writing into mcause when about to deal with exception
}exception_t;



//exception code
parameter U_MODE_ECALL = 64'h8;
parameter M_MODD_ECALL = 64'h9;
parameter INSTRUCTION_ADDRESS_MISALIGNED = 64'h0;
parameter ILLEGAL_INSTRUCTION = 64'h2;
parameter LOAD_ADDRESS_MISALIGNED = 64'h4;
parameter STORE_ADDRESS_MISALIGNED = 64'h6;

parameter SOFTWARE_INTERRUPT = {1'b1, 63'h3};
parameter TIMER_INTERRUPT = {1'b1, 63'h7};
parameter EXTERNAL_INTERRUPT = {1'b1, 63'h11};

endpackage

`endif


