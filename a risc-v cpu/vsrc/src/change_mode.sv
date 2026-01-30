`ifndef _CHANGE_MODE_SV
`define _CHANGE_MODE_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`include "include/csr.sv"
`endif

module change_mode
        import common::*;
        import pipes::*;
        import csr_pkg::*;(
            input logic reset, clk, all_stall,
            input logic to_Mmode,
            input logic recover_mode,
            input logic[1:0] mpp,
            output logic[1:0] mode,
            output logic [1:0] mode_test
        );



    always_comb begin
        if(reset) mode_test = '0;
        else if(to_Mmode) mode_test = 2'b11;    //interrupt and exception and ecall优先
        else if (recover_mode) mode_test = mpp;
        else mode_test = mode;
    end

    always_ff @(posedge clk) begin
        if(reset) mode <= 2'b11;
        else if(all_stall) mode <= mode;
        else mode <= mode_test;
    end


endmodule

`endif
