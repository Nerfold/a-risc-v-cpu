`ifndef _INSTRVALID_SV
`define _INSTRVALID_SV

`ifdef VERILATOR
`include "include/common.sv"
`endif

module instr_valid
    import common::*;(
       input logic instr_data_ok,
       input logic [31:0] instr_data,
       output logic [31:0] raw_instr,
       output logic instr_valid
    );

    always_comb begin
		if(instr_data_ok == 1) begin 
			raw_instr = instr_data;
			instr_valid = 1;
		end
		else begin
			raw_instr = 'b0;
			instr_valid = 0;
		end
	end

endmodule

`endif
