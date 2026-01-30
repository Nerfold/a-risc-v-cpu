`ifndef __PCSELECT_SV
`define __PCSELECT_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`else

`endif 

module pcselect 
    import common::*;
    import pipes::*;(

    input u64 pcplus4,
    output u64 pc_selected,
    input u64 pc_branch,
    input u64 pc_jal,
    input u64 pc_jalr,
    input u64 mepc,
    input u64 mtvec,
    input logic [2:0] pc_nxt_ctl
);


always_comb  begin
    case(pc_nxt_ctl)
     0: pc_selected = pcplus4;
     1: pc_selected = pc_branch;
     2: pc_selected = pc_jal;
     3: pc_selected = pc_jalr;
     4: pc_selected = mtvec;
     5: pc_selected = mepc;
     default: pc_selected = pcplus4;
    endcase
end




endmodule


`endif

