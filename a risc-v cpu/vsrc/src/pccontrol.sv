`ifndef _PCCONTROL_SV
`define _PCCONTROL_SV

`ifdef VERILATOR
`include "include/common.sv"
`endif

module pccontrol
    import common::*;(
       input logic bvalid,
       input logic jvalid,
       input logic jrvalid,
       input logic exception,
       input logic interrupt,
       input logic ecall,
       input logic mret,
       output logic [2:0]pc_nxt_ctl
    );
    always_comb
	begin
        if(exception | interrupt | ecall) pc_nxt_ctl = 4;      //when a exception occur, pc must jump to mepc, which is of most priority
        else if (mret) pc_nxt_ctl = 5;
		else if(bvalid) pc_nxt_ctl = 1;
		else if(jvalid) pc_nxt_ctl = 2;
		else if(jrvalid) pc_nxt_ctl = 3;
		else pc_nxt_ctl = 0;
	end
    

endmodule

`endif
