`ifndef __MMU_SV
`define __MMU_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`include "include/csr.sv"
`else

`endif



module MMU
	import common::*;
    import pipes::*;
    import csr_pkg::*;(

    input logic clk, reset,
    input mmu_ctl_t mmu_control,

    //inner request
    input cbus_req_t inner_oreq,
    output cbus_resp_t inner_oresp,

    //communicate with memory
    input cbus_resp_t oresp,
    output cbus_req_t oreq
);


    //definitions
    localparam IDLE = 0, LV1 = 1, LV2 = 2, LV3 = 3, RD = 4, FINISHED = 5, FORBID = 6;
    logic Mmode;
    logic [3:0] mode;
    logic [15:0] asid;
    logic [43:0] ppn;

    //control signal
    assign Mmode = mmu_control.Mmode;
    assign mode = mmu_control.mode;
    assign asid = mmu_control.asid;
    assign ppn = mmu_control.ppn;


    //regs
    logic[2:0] state;
    cbus_req_t saved_req;
    cbus_resp_t saved_resp;

    logic forbid;
    assign forbid = Mmode | (mode == 0);

    logic start;
    assign start = ~forbid & (inner_oreq.valid == 1) & (state == IDLE); 

    logic prev_last;
    always_ff @(posedge clk) begin
        prev_last <= oresp.last;
    end


    logic okay;
    assign okay = oresp.last & ~prev_last;


    cbus_req_t LV1_req; //req for data in the page of the first level
    cbus_req_t LV2_req; //req for data in the page of the second level
    cbus_req_t LV3_req; // ... for the third level
    cbus_req_t RD_req;  // ... for real data

    assign LV1_req.valid = 1;
    assign LV1_req.is_write = 0;
    assign LV1_req.size = MSIZE8;
    assign LV1_req.addr = {8'b0, ppn, inner_oreq.addr[38:30], 3'b0};
    assign LV1_req.strobe = '0;
    assign LV1_req.data = '0;
    assign LV1_req.len = MLEN1;
    assign LV1_req.burst = AXI_BURST_FIXED;
 
    assign LV2_req.valid = 1;
    assign LV2_req.is_write = 0;
    assign LV2_req.size = MSIZE8;
    assign LV2_req.addr = {8'b0, oresp.data[53:10], inner_oreq.addr[29:21], 3'b0};
    assign LV2_req.strobe = '0;
    assign LV2_req.data = '0;
    assign LV2_req.len = MLEN1;
    assign LV2_req.burst = AXI_BURST_FIXED;

    assign LV3_req.valid = 1;
    assign LV3_req.is_write = 0;
    assign LV3_req.size = MSIZE8;
    assign LV3_req.addr = {8'b0, oresp.data[53:10], inner_oreq.addr[20:12], 3'b0};
    assign LV3_req.strobe = '0;
    assign LV3_req.data = '0;
    assign LV3_req.len = MLEN1;
    assign LV3_req.burst = AXI_BURST_FIXED;

    assign RD_req.valid = 1;
    assign RD_req.is_write = inner_oreq.is_write;
    assign RD_req.size = inner_oreq.size;
    assign RD_req.addr = {8'b0, oresp.data[53:10], inner_oreq.addr[11:0]};
    assign RD_req.strobe = inner_oreq.strobe;
    assign RD_req.data = inner_oreq.data;
    assign RD_req.len = inner_oreq.len;
    assign RD_req.burst = inner_oreq.burst;




    //outputs
    always_comb begin
        if(forbid && state == IDLE) begin
            oreq = inner_oreq;
            inner_oresp = oresp;
        end else begin
            oreq = saved_req;
            inner_oresp = saved_resp;
        end
    end


    //state machine
    always_ff @(posedge clk) begin
        if(reset) begin
            state <= IDLE;
            saved_req <= '0;
            saved_resp <= '0;
        end else begin
        case (state)
            IDLE: begin
                if(~start) begin
                    state <= state;
                    saved_req <= '0;
                end else begin
                    state <= LV1;
                    saved_req <= LV1_req;
                end
                saved_resp <= 0;
            end
            LV1: begin
                if(~okay) begin
                    state <= state;
                    saved_req <= saved_req;
                end else begin
                    state <= LV2;
                    saved_req <= LV2_req;
                end
                saved_resp <= '0;
            end
            LV2: begin
                if(~okay) begin
                    state <= state;
                    saved_req <= saved_req;
                end else begin
                    state <= LV3;
                    saved_req <= LV3_req;
                end
                saved_resp <= '0;
            end
            LV3: begin
                if(~okay) begin
                    state <= state;
                    saved_req <= saved_req;
                    saved_resp <= '0;
                end else begin
                    state <= RD;
                    saved_req <= RD_req;
                    saved_resp <= '0;
                end
            end
            RD: begin
                if(~okay) begin
                    state <= state;
                    saved_req <= saved_req;
                    saved_resp <= saved_resp;
                end else begin
                    state <= FINISHED;
                    saved_req <= '0;
                    saved_resp <= oresp;
                end
            end
            FINISHED: begin
                state <= IDLE;
                saved_req <= '0;
                saved_resp <= '0;
            end
            default: begin
                state <= IDLE;
                saved_req <= '0;
                saved_resp <= '0;
            end
            // FORBID: begin
            //     if(!okay) begin
            //         state <= state;
            //         saved_req <= inner_oreq;
            //         saved_resp <= '0;
            //     end else begin
            //         state <= FINISHED;
            //         saved_req <= '0;
            //         saved_resp <= oresp;
            //     end
            // end
        endcase
        end
    end












    //test
    // cbus_req_t oreq_test;
    // cbus_resp_t oresp_test;
    // assign oreq = oreq_test;
    // assign inner_oresp = oresp_test;
    // logic[2:0] state_test;
    // localparam AVAL = 0, BUSY1 = 1, BUSY2 = 2, BUFF = 3;

    // always_ff @(posedge clk) begin
    //     if(reset) begin
    //         state_test <= AVAL;
    //         oreq_test <= '0;
    //         oresp_test <= '0;
    //     end else begin
    //         case(state_test)
    //             AVAL:begin
    //                 if(forbid) begin
    //                     state_test <= FORBID;
    //                     oreq_test <= inner_oreq;
    //                     oresp_test <= '0;
    //                 end
    //                 else if(start) begin
    //                     state_test <= BUSY1;
    //                     oreq_test <= BUSY1_req;
    //                     oresp_test <= '0;
    //                 end else begin
    //                     state_test <= state_test;
    //                     oreq_test <= '0;
    //                     oresp_test <= '0;
    //                 end
    //             end
    //             BUSY1:begin
    //                 if(oresp.last) begin
    //                     state_test <= BUSY2;
    //                     oresp_test <= '0;
    //                     oreq_test <= FINAL_req;
    //                 end else begin
    //                     state_test <= state_test;
    //                     oresp_test <= '0;
    //                     oreq_test <= oreq_test;
    //                 end
    //             end
    //             BUSY2:begin
    //                 if(oresp.last) begin
    //                     state_test <= BUFF;
    //                     oresp_test <= oresp;
    //                     oreq_test <= '0;
    //                 end else begin
    //                     state_test <= state_test;
    //                     oresp_test <= '0;
    //                     oreq_test <= oreq_test;
    //                 end
    //             end
    //             BUFF:begin
    //                 state_test <= forbid ? FORBID : AVAL;
    //                 oreq_test <= '0;
    //                 oresp_test <= '0;
    //             end
    //             FORBID:begin
    //                 if(oresp.last) begin
    //                     state_test <= BUFF;
    //                     oresp_test <= oresp;
    //                     oreq_test <= '0;
    //                 end else begin
    //                     state <= state;
    //                     oreq_test <= inner_oreq;
    //                     oresp_test <= '0;
    //                 end
    //             end
    //         endcase
    //     end
    // end










// a wrong implementation




    // word_t pdata;
    // always_ff @(posedge clk) begin
    //     if(reset | forbid) pdata <= 0;
    //     else if(okay) pdata <= oresp.data;
    //     else pdata <= pdata;
    // end



    //*nxt
    // always_comb begin
    //     case(state) 
    //         IDLE: begin
    //             state_nxt = IDLE;
    //             oreq = '0;
    //             inner_oresp = '0;
    //         end
    //         LV1: begin
    //             $display("lv1");
    //             state_nxt = LV2;
    //             inner_oresp = '0;
    //             oreq.valid = 1;
    //             oreq.is_write = 0;
    //             oreq.size = MSIZE8;
    //             oreq.addr = {8'b0, ppn, inner_oreq.addr[38:30], 3'b0};
    //             oreq.strobe = '0;
    //             oreq.data = '0;
    //             oreq.len = MLEN1;
    //             oreq.burst = AXI_BURST_FIXED;
    //             if(oreq.valid == 0) $display("error");
    //         end
    //         LV2: begin
    //             state_nxt = LV3;
    //             inner_oresp = '0;
    //             oreq.valid = 1;
    //             oreq.is_write = 0;
    //             oreq.size = MSIZE8;
    //             oreq.addr = {8'b0, pdata[53:10], inner_oreq.addr[29:21], 3'b0};
    //             oreq.strobe = '0;
    //             oreq.data = '0;
    //             oreq.len = MLEN1;
    //             oreq.burst = AXI_BURST_FIXED;
    //         end
    //         LV3: begin
    //             state_nxt = RD;
    //             inner_oresp = '0;
    //             oreq.valid = 1;
    //             oreq.is_write = 0;
    //             oreq.size = MSIZE8;
    //             oreq.addr = {8'b0, pdata[53:10], inner_oreq.addr[20:12], 3'b0};
    //             oreq.strobe = '0;
    //             oreq.data = '0;
    //             oreq.len = MLEN1;
    //             oreq.burst = AXI_BURST_FIXED;
    //         end
    //         RD: begin
    //             state_nxt = FINISHED;
    //             inner_oresp = oresp;
    //             oreq.valid = inner_oreq.valid;
    //             oreq.is_write = inner_oreq.is_write;
    //             oreq.size = inner_oreq.size;
    //             oreq.addr = {8'b0, pdata[53:10], inner_oreq.addr[11:0]};
    //             oreq.strobe = inner_oreq.strobe;
    //             oreq.data = inner_oreq.data;
    //             oreq.len = inner_oreq.len;
    //             oreq.burst = inner_oreq.burst;
    //         end
    //         FINISHED: begin
    //             state_nxt = IDLE;
    //             inner_oresp = '0;
    //             oreq = '0;
    //         end
    //         FORBID: begin
    //             state_nxt = FORBID;
    //             inner_oresp = oresp;
    //             oreq = inner_oreq;
    //         end
    //         default: begin
    //             state_nxt = IDLE;
    //             inner_oresp = '0;
    //             oreq = '0;
    //         end
    //     endcase
    //     if(oreq.valid == 0) $display("valid if 0 in the end");
    // end




 





endmodule



`endif