`ifndef _RECORDLATESTPC_SV
`define _RECORDLATESTPC_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`endif

module RecordLatestPc 
    import common::*;
    import pipes::*;(
        input u64 pc,
        input fetch_data_t dataF,
        input decode_data_t dataD,
        input execute_data_t dataE,
        input memory_data_t dataM,
        input writeback_data_t dataW,
        output u64 latest_pc
);

    always_comb begin
        if(dataW.valid) latest_pc = dataW.pc;
        else if(dataM.valid) latest_pc = dataM.pc;
        else if(dataE.valid) latest_pc = dataE.pc;
        else if(dataD.valid) latest_pc = dataD.pc;
        else if(dataF.valid) latest_pc = dataF.pc;
        else latest_pc = pc;
    end


endmodule

`endif
