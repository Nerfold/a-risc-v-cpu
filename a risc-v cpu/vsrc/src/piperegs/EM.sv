`ifndef __EM_SV
`define __EM_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif 


module EM
    import common::*;
    import pipes::*;(
        input logic clk, reset,
        input execute_data_t dataE_in,
        output execute_data_t dataE_out,
        input logic stall,
        input logic flush
    );
    always_ff @(posedge clk)
    begin
        if(reset) dataE_out <= '0;
        else if (stall) dataE_out <= dataE_out;
        else if(flush) dataE_out <= '0; 
        else dataE_out <= dataE_in;
    end
endmodule

`endif