`ifndef __ALU_SV
`define __ALU_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`endif

module alu
    import common::*;
    import pipes::*;(
        input  alufunc_t alufunc,
        input  word_t    srca, 
        input  word_t    srcb,
        output word_t    result,
        output logic     zero
    );

    logic [31:0] result32;
    logic [31:0] tmp;
    always_comb begin
    result32 = '0;
    tmp = '0;
    unique case (alufunc)
        ALU_ADDW: begin
            result32 = srca[31:0] + srcb[31:0];
        end
        ALU_SUBW: begin
            result32 = srca[31:0] - srcb[31:0];
        end
        ALU_SLLW: begin
            tmp = srca[31:0] << (srcb[4:0]); /*5*/
            result32 = tmp[31:0];
        end
        ALU_SRLW: begin
            tmp = srca[31:0] >> (srcb[4:0]); /*5*/
            result32 = tmp[31:0];
        end
        ALU_SRAW: begin
            tmp = $signed(srca[31:0]) >>> (srcb[4:0]); /*5*/
            result32 = tmp[31:0];
        end
        default: ;  
    endcase
    // 统一处理结果
    unique case (alufunc)
        ALU_ADD:  result = srca + srcb;
        ALU_SUB:  result = srca - srcb;
        ALU_OR:   result = srca | srcb;
        ALU_XOR:  result = srca ^ srcb;
        ALU_AND:  result = srca & srcb;
        ALU_ADDW: result = { {32{result32[31]}}, result32 };
        ALU_SUBW: result = { {32{result32[31]}}, result32 };
        ALU_SLT:  result = ($signed(srca) < $signed(srcb)) ? 1 : 0;
        ALU_SLTU: result = (srca < srcb) ? 1 : 0;
        ALU_SLL : result = srca << (srcb[5:0]); /*6*/
        ALU_SRL : result = srca >> (srcb[5:0]);
        ALU_SRA : result = $signed(srca) >>> (srcb[5:0]);
        ALU_SLLW: result = { {32{result32[31]}}, result32 };
        ALU_SRLW: result = { {32{result32[31]}}, result32 };
        ALU_SRAW: result = { {32{result32[31]}}, result32 };
        ALU_EQUAL: result = (srca == srcb) ? 1 : 0;
        ALU_NEQUAL: result = {srca == srcb} ? 0 : 1;
        ALU_LT: result = {$signed(srca) < $signed(srcb)} ? 1 : 0;
        ALU_GE: result = {$signed(srca) >= $signed(srcb)} ? 1 : 0;
        ALU_LTU: result = {srca < srcb} ? 1 : 0;
        ALU_GEU: result = {srca >= srcb} ? 1 : 0;
        ALU_NOP: result = srca;
        default:  result = '0;
    endcase
end
    assign zero = (result == '0);
endmodule

`endif