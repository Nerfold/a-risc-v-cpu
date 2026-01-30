`ifndef _INTERRUPTEVALUATION_SV
`define _INTERRUPTEVALUATION_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`include "include/csr.sv"
`endif

module InterruptEvaluation 
    import common::*;
    import pipes::*;
    import csr_pkg::*;(
        input logic reevaluate,
		input u64 mip, mie,
        input mstatus_t mstatus,
		output logic interrupt,
		input logic[1:0] mode,
		output logic[63:0] mcause_from_interrupt
    );

    logic interrupt_valid;
    assign interrupt_valid = (mode == 0) || (mstatus.mie == 1);
    always_comb begin
        if(interrupt_valid) begin
            if(mip[3] == 1 && mie[3] == 1) begin
                interrupt = 1;
                mcause_from_interrupt = SOFTWARE_INTERRUPT;
            end else if(mip[7] == 1 && mie[7] == 1) begin
                interrupt = 1;
                //$display(interrupt);
                mcause_from_interrupt = TIMER_INTERRUPT;
            end else if(mip[11] == 1 && mie[11] == 1) begin
                interrupt = 1;
                mcause_from_interrupt = EXTERNAL_INTERRUPT;
            end else begin
                interrupt = 0;
                mcause_from_interrupt = '0;
            end
        end else begin
            interrupt = 0;
            mcause_from_interrupt = '0;
        end
    end
    
endmodule

`endif
