`ifndef __DE_SV
`define __DE_SV


`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif 

module DE 
    import common::*;
    import pipes::*;(
        input logic clk,reset,
        input decode_data_t dataD_in,
        output decode_data_t dataD_out,
        input logic stall,
        input logic flush
    );
    always_ff @(posedge clk)
    begin
        if(reset) dataD_out <= '0;
        else if(stall) dataD_out <= dataD_out;
        else if(flush) dataD_out <= '0;
        else dataD_out <= dataD_in;
    end
    
endmodule


`endif