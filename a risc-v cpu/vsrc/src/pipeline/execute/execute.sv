`ifndef __EXECUTE_SV
`define __EXECUTE_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`include "src/pipeline/execute/alu.sv"
`endif

module execute
    import common::*;
    import pipes::*;(
        input decode_data_t dataD,
        output execute_data_t dataE
    );
    
   
    word_t alu_result;
    alu alu(dataD.ctl.alufunc,dataD.srca,dataD.srcb,alu_result,dataE.zero);

    word_t lui_result;
    assign lui_result = {{32{dataD.limm[19]}}, dataD.limm, 12'b0};
    
    
    assign dataE.valid = dataD.valid;
    assign dataE.pc = dataD.pc; 
    assign dataE.instr = dataD.instr;
    assign dataE.load = dataD.load; 
    assign dataE.store = dataD.store;
    assign dataE.bimm = dataD.bimm;
    assign dataE.jimm = dataD.jimm;
    assign dataE.jrimm = dataD.jrimm;
    assign dataE.jalr_xdata = dataD.jalr_xdata;
    assign dataE.bvalid = dataD.isb && (alu_result == 1);
    assign dataE.jvalid = dataD.isj;
    assign dataE.jrvalid = dataD.isjr;


    //csr_data 5 entries in total
    
    //use alu_result as csr_write_data
    assign dataE.csr_data.write_csr_data = alu_result;
    //other data in csr pkg
    assign dataE.csr_data.is_csr = dataD.csr_data.is_csr;
    assign dataE.csr_data.write_csr = dataD.csr_data.write_csr;
	assign dataE.csr_data.csr_addr = dataD.csr_data.csr_addr;
    assign dataE.csr_data.read_csr_data = dataD.csr_data.read_csr_data;




    //calculation result
    assign dataE.lui_result = lui_result;
    assign dataE.alu_result = alu_result;
    assign dataE.result = (dataD.ctl.regwrite_src == 0) ? alu_result : lui_result;

    assign dataE.dst = dataD.dst;
    assign dataE.op = dataD.ctl.op;
    assign dataE.regwrite = dataD.ctl.regwrite;
    assign dataE.regwrite_src = dataD.ctl.regwrite_src;

    assign dataE.dreq.valid = dataD.dreq.valid;
    assign dataE.dreq.addr = alu.result;
    assign dataE.dreq.size = dataD.dreq.size;



    //strobe
    logic [2:0] offset;
    assign offset =  alu.result[2:0];

    assign dataE.dreq.data = dataD.dreq.data << (8*offset); 

    //exception
    assign dataE.exception_data.mret = dataD.exception_data.mret;
    assign dataE.exception_data.ecall = dataD.exception_data.ecall;

    logic store_exception;

    always_comb begin
        store_exception = 0;
        dataE.dreq.strobe = '0; //default
        if(dataD.store == 0) begin end
        else begin
            case(dataD.ctl.op)
                SB /*sb*/:begin
                    dataE.dreq.strobe = (8'b00000001) << offset;
                    if(offset > 7) store_exception = 1; else ;
                end
                SH /*sh*/:begin
                    dataE.dreq.strobe = (8'b00000011) << offset;
                    if(offset > 6) store_exception = 1; else ;
                end
                SW /*sw*/:begin
                    dataE.dreq.strobe = (8'b00001111) << offset;
                    if(offset > 4) store_exception = 1; else ;
                end
                SD /*sd*/:begin
                    dataE.dreq.strobe = 8'b11111111;
                    if(offset != 0) store_exception = 1; else ;
                end
                default: begin end
            endcase
        end
        if(~dataD.exception_data.exception & dataD.valid & store_exception) begin
            dataE.exception_data.exception = 1;
            dataE.exception_data.mcause_wd = STORE_ADDRESS_MISALIGNED;
        end else begin
            dataE.exception_data.exception = dataD.exception_data.exception;
            dataE.exception_data.mcause_wd = dataD.exception_data.mcause_wd;
        end
    end


    // assign dataE.exception_data.exception = dataD.exception_data.exception;
    // assign dataE.exception_data.mcause_wd = dataD.exception_data.mcause_wd;

endmodule


`endif 