`ifndef __EXTENDI_SV
`define __EXTENDI_SV


`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`endif 

module extendi
    import common::*;
    import pipes::*;(
        input logic[11:0] immnum,
        output i64 imm
    );
    assign imm = {{52{immnum[11]}},immnum};
endmodule

`endif 