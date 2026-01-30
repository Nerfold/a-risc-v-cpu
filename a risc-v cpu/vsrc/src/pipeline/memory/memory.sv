
`ifndef __MEMORY_SV
`define __MEMORY_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/config.sv"
`include "include/pipes.sv"
`endif


module memory
    import  common::*;
    import  pipes::*;(
        input logic clk,reset,
        input execute_data_t dataE,
        output memory_data_t dataM, 
        output dbus_req_t dreq,
        input dbus_resp_t dresp,
        output logic block,
        input all_exception_signal_from_wb  //include exception and ecall and mret from wb 
    );


    assign block = (~dresp.data_ok) && dreq.valid; //when using dreq yet not finished
    
    assign dataM.pc = dataE.pc;
    assign dataM.instr = dataE.instr;
    assign dataM.valid = dataE.valid;
    assign dataM.op = dataE.op;
    assign dataM.regwrite = dataE.regwrite;
    assign dataM.dst = dataE.dst;
    assign dataM.bvalid = dataE.bvalid; 
	assign dataM.jvalid = dataE.jvalid; 
	assign dataM.jrvalid = dataE.jrvalid;  
	assign dataM.bimm = dataE.bimm;
	assign dataM.jimm = dataE.jimm;
	assign dataM.jrimm = dataE.jrimm;		//the imm used in jalr
	assign dataM.jalr_xdata = dataE.jalr_xdata;	
    assign dataM.load = dataE.load;
    assign dataM.store = dataE.store;
    assign dataM.memaddr = dataE.dreq.addr;
    assign dataM.csr_data = dataE.csr_data;
    //exception
    assign dataM.exception_data.mret = dataE.exception_data.mret;
    assign dataM.exception_data.ecall = dataE.exception_data.ecall;     


    word_t load_data;

    logic[2:0] offset;
    assign offset = dataE.dreq.addr[2:0];

    word_t corrected_data;
    assign corrected_data = dresp.data >> (8*offset);

    logic load_exception;

    always_comb begin
        load_exception = 0;
        if(dataE.load)begin
            case(dataE.op)
                LD: begin 
                    load_data = dresp.data;
                    if(offset != 0) load_exception = 1;
                    else ;
                    end
                LW: begin 
                    load_data = {{32{corrected_data[31]}},corrected_data[31:0]};
                    if(offset > 4) load_exception = 1;
                    else ;
                    end
                LH: begin 
                    load_data = {{48{corrected_data[15]}},corrected_data[15:0]};
                    if(offset > 6) load_exception = 1;
                    else ;
                    end
                LB: begin 
                    load_data = {{56{corrected_data[7]}},corrected_data[7:0]};
                    if(offset > 7) load_exception = 1;
                    else ;
                    end
                LWU: begin 
                     load_data = {32'b0,corrected_data[31:0]};
                     if(offset > 4) load_exception = 1;
                     else ;
                     end
                LHU: begin 
                     load_data = {48'b0,corrected_data[15:0]};
                     if(offset > 6) load_exception = 1;
                     else ;
                     end
                LBU: begin 
                     load_data = {56'b0,corrected_data[7:0]};
                     if(offset > 7) load_exception = 1;
                     else ;
                     end
                default: load_data = '0;
            endcase
        end else begin
            load_data = '0;
        end
        if(~dataE.exception_data.exception & dataE.valid & load_exception) begin
            dataM.exception_data.exception = 1;
            dataM.exception_data.mcause_wd = LOAD_ADDRESS_MISALIGNED;
            load_data = '0;
        end else begin
            dataM.exception_data.exception = dataE.exception_data.exception;
            dataM.exception_data.mcause_wd = dataE.exception_data.mcause_wd;
        end
    end
    
        // assign dataM.exception_data.exception = dataE.exception_data.exception;
        // assign dataM.exception_data.mcause_wd = dataE.exception_data.mcause_wd;

    always_comb begin
        case(dataE.regwrite_src)
            0: dataM.wd = dataE.alu_result;
            1: dataM.wd = dataE.lui_result;
            2: dataM.wd = load_data;
            3: dataM.wd = dataE.csr_data.read_csr_data;
        endcase
    end


    always_comb begin
        dreq = dataE.dreq;
        if(all_exception_signal_from_wb | ~dataE.valid | dataE.exception_data.exception | load_exception) dreq.valid = 0;
        else ;
    end



endmodule


`endif