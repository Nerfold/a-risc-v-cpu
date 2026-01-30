`ifndef __FD_SV
`define __FD_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif 

module IFID
    import common::*;
    import pipes::*;(
        input logic clk, reset,
        input fetch_data_t dataF_in,
        output fetch_data_t dataF_out,
        input logic stall,
        input logic flush
    );
    always_ff @(posedge clk)
    begin
        if(reset) dataF_out <= '0;
        else if (stall) dataF_out <= dataF_out;
        else if(flush | ~dataF_in.valid) dataF_out <= '0;
        else dataF_out <= dataF_in;
    end


endmodule

`endif