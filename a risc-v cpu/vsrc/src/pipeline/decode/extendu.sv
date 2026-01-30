`ifndef __EXTENDU_SV
`define __EXTENDU_SV


`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`endif 

module extendu
    import common::*;
    import pipes::*;(
        input logic[11:0] immnum,
        output u64 umm
    );
    assign umm = {{52{immnum[11]}},immnum};
endmodule

`endif 