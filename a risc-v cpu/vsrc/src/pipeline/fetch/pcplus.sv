`ifndef __PCPLUS_SV
`define __PCPLUS_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`else

`endif 

module pcplus
    import common::*;
    import pipes::*;(
        input logic [63:0] srca,
        input logic [63:0] srcb,
        output u64 newpc
);

    always_comb
    begin
        newpc = srca + srcb;
    end

endmodule


`endif

