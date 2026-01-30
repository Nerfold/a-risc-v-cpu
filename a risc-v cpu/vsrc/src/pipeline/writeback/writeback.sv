`ifndef __WRITEBACK_SV
`define __WRITEBACK_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif 


module writeback 
    import common::*;
    import pipes::*;(
        input memory_data_t dataM,
        output writeback_data_t dataW
    );
    assign dataW.pc = dataM.pc;
    assign dataW.valid = dataM.valid;  
    assign dataW.instr = dataM.instr;

    assign dataW.regwrite = dataM.regwrite;
    assign dataW.dst = dataM.dst;
    assign dataW.wd = dataM.wd;
    assign dataW.load = dataM.load;
    assign dataW.store = dataM.store;
    assign dataW.memaddr = dataM.memaddr;
    assign dataW.csr_data = dataM.csr_data;
    assign dataW.exception_data = dataM.exception_data;
    assign dataW.op = dataM.op;

endmodule



`endif