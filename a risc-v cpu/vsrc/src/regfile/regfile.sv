`ifndef _REGFILE_SV
`define _REGFILE_SV

`ifdef VERILATOR
`include "include/common.sv"
`endif

module regfile
    import common::*;(
        input logic clk, reset,
        input creg_addr_t ra1, ra2, wa,
        output word_t rd1, rd2,
        input logic we,
        input word_t wd,
        input logic valid,  //whether this instr is valid
        input logic interrupt,
        input logic exception,
        input logic wstall,
        output logic [63:0] difftest_regs[31:0]
    );
    logic write_illegal;
    assign write_illegal = we & valid & ~interrupt & ~exception & ~wstall; //中断不写，异常不写，无效指令不写，阻塞状态不写
    word_t next_regs[31:0];
    word_t regs[31:0];
    assign next_regs[0] = '0;
    always_comb begin
        for (int i = 1; i < 32; i++) begin
            if (write_illegal && (i == int'(wa))) begin
                next_regs[i] = wd;
            end else begin
                next_regs[i] = regs[i];
            end
        end
    end

    assign rd1 = (ra1 == 0) ? 0 : regs[ra1];
    assign rd2 = (ra2 == 0) ? 0 : regs[ra2];

    always_ff @(posedge clk) begin
        if(reset) regs <= '{default:0};
        else regs <= next_regs;
    end

    assign difftest_regs = next_regs;

endmodule

`endif
