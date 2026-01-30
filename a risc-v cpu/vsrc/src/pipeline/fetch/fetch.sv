`ifndef __FETCH_SV
`define __FETHC_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`else

`endif 


module fetch
    import common::*;
    import pipes::*;(
        input u64 pc, pc_nxt,
        input logic clk,reset,
        input ibus_resp_t iresp,
        input logic pc_stall,
        output ibus_req_t ireq,
        output fetch_data_t dataF
    );

    // logic dataok;
    // logic prev_dataok;
    // always_ff @(posedge clk) begin
    //     if(reset) prev_dataok <= 0;
    //     else prev_dataok <= iresp.data_ok;
    // end
    // assign dataok = oresp.data_ok & ~prev_dataok;

    // logic req_valid;
    // logic instr_valid;
    // u64 saved_instr;
    // always_ff @(posedge clk) begin
    //     if(reset | ~pc_stall) begin 
    //         req_valid <= 1;
    //         instr_valid <= 0;
    //         saved_isntr <= '0;
    //     end else if(dataok == 1) begin
    //         req_valid <= 0;
    //         instr_valid <= 1;
    //         saved_instr <= iresp.data;
    //     end else begin
    //         req_valid <= req_valid;
    //         instr_valid <= instr_valid;
    //         saved_instr <= saved_instr;
    //     end
    // end


    // assign dataF.pc = pc;
    // assign dataF.exception_data.mret = '0;
    // assign dataF.exception_data.ecall = '0;


    // //使用dataF.valid标记该pc是否可进入后续流水线
    // //dataF.valid = 1有两种情况：1、当前pc异常，无需取指直接进入后续流水线 2、当前pc无异常且成功取到指令
    // //为了使得pc取到指令后仍然可以停留，需要对ireq.valid和dataF.valid都做持久化，即用寄存器保存。
    // always_comb begin
    //     if(pc[1:0] != 2'b00) begin
    //         ireq.valid = 0;
    //         ireq.addr = '0;
    //         dataF.valid = 1;
    //         dataF.raw_instr = '0;
    //         dataF.exception_data.exception = 1;
    //         dataF.exception_data.mcause_wd = INSTRUCTION_ADDRESS_MISALIGNED;
    //     end
    //     else begin
    //         ireq.valid = req_valid;
    //         ireq.addr = pc;
    //         dataF.exception_data.exception = 0;
    //         dataF.exception_data.mcause_wd = '0;
    //         dataF.valid <= instr_valid;
    //         dataF.
    //     end
    // end




    //state machine
    localparam INIT = 0, IDLE = 1, BUSY = 2;
    localparam pc_init = 64'h80000000;
    logic init;
    logic nextpc_valid;
    logic [1:0]state;
    logic start;
    logic okay;
    logic valid;
    u32 raw_instr;
    logic exception;

    assign init = pc == pc_init;
    assign start = ~pc_stall;   //what about the first cycle?
    assign okay = iresp.data_ok;
    assign nextpc_valid = pc_nxt[1:0] == 0;
    assign dataF.pc = pc;
    assign dataF.exception_data.mret = '0;
    assign dataF.exception_data.ecall = '0;

    //start修改后，exception需要重新设计
    assign dataF.exception_data.exception = exception;
    assign dataF.exception_data.mcause_wd = ~exception ? '0 : INSTRUCTION_ADDRESS_MISALIGNED;
    assign dataF.valid = valid;
    assign dataF.raw_instr = raw_instr;


    always_ff @(posedge clk) begin
        if(reset) begin 
            state <= INIT;
            ireq.valid <= 0;
            ireq.addr <= '0;
            valid <= 0;
            raw_instr <= '0;
        end else begin
        case (state)
        INIT: begin
            state <= BUSY;
            ireq.valid <= 1;
            ireq.addr <= pc_init;
            valid <= 0;
            raw_instr <= '0;
            exception <= 0;     //init pc should not be illegal
        end
        IDLE: begin
            if(start) begin
                if(nextpc_valid) begin
                    state <= BUSY;
                    ireq.valid <= 1;
                    ireq.addr <= pc_nxt;
                    valid <= 0;
                    raw_instr <= '0;
                    exception <= 0;
                end else begin
                    state <= IDLE;
                    ireq.valid <= 0;
                    ireq.addr <= '0;
                    valid <= 1;
                    raw_instr <= '0; 
                    exception <= 1;
                end
            end else begin
                    state <= state;
                    ireq.valid <= 0;
                    ireq.addr <= '0;
                    valid <= dataF.valid;
                    raw_instr <= dataF.raw_instr;  
                    exception <= exception;
            end
        end
        BUSY: begin
            if(okay) begin
                state <= IDLE;
                ireq.valid <= 0;
                ireq.addr <= '0;
                valid <= 1;
                raw_instr <= iresp.data;
                exception <= exception;
            end else begin
                state <= state;
                ireq.valid <= ireq.valid;
                ireq.addr <= ireq.addr;
                valid <= 0;
                raw_instr <= '0;
                exception <= exception;
            end
        end

        endcase
        end
    end

endmodule



`endif

