`ifndef __MW_SV
`define __MW_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif 

module MW
    import common::*;
    import pipes::*;(
        input logic clk, reset,
        input  memory_data_t dataM_in,
        output memory_data_t dataM_out,
        input logic stall,
        input flush
    );
    always_ff @(posedge clk)
    begin
        if(reset) dataM_out <= '0;
        else if(stall) dataM_out <= dataM_out;
        else if(flush) dataM_out <= '0;
        else dataM_out <= dataM_in;
    end
endmodule


`endif
