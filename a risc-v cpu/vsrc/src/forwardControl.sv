`ifndef __FORWARDCONTROL_SV
`define __FORWARDCONTROL_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif 

module forwardControl
    import common::*;
    import pipes::*;(
        input creg_addr_t rt, rs,
        input decode_data_t newdataD, //data just enter the ex stage
        input execute_data_t newdataE, //data just enter the mem stage
        input memory_data_t newdataM, //data just enter the mem stage
        output fctl_type fctl_rt,
        output fctl_type fctl_rs,
        output logic specf 
    );
    

	always_comb begin
        if(newdataD.valid && newdataD.ctl.regwrite && (!newdataD.load)  && newdataD.dst == rt && (rt != 0)) fctl_rt = FEX;
        else if(newdataE.valid && newdataE.regwrite  && newdataE.dst == rt && (rt != 0)) fctl_rt = FMEM;
		else if(newdataM.valid && newdataM.regwrite  && newdataM.dst == rt && (rt != 0)) fctl_rt = FWB;
		else fctl_rt = FNOP;
	end

    always_comb begin
        if(newdataD.valid && newdataD.ctl.regwrite && (!newdataD.load)  && newdataD.dst == rs && (rs != 0)) fctl_rs = FEX;
        else if(newdataE.valid && newdataE.regwrite &&  newdataE.dst == rs && (rs != 0)) fctl_rs = FMEM;
		else if(newdataM.valid && newdataM.regwrite &&  newdataM.dst == rs && (rs != 0)) fctl_rs = FWB;
        else fctl_rs = FNOP;
	end

    always_comb begin
        if(newdataD.valid && newdataD.ctl.regwrite && newdataD.load  && newdataD.dst == rt) specf = 1;
        else if(newdataD.valid && newdataD.ctl.regwrite && newdataD.load  && newdataD.dst == rs) specf = 1;
        else specf = 0;
    end

endmodule



`endif