`ifndef _CSRREGFILE_SV
`define _CSRREGFILE_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/csr.sv"
`include "include/pipes.sv"
`endif

module CSRregfile
    import common::*;
    import csr_pkg::*;
    import pipes::*;(
        input  logic        clk,         
        input  logic        reset,        

        // CSR read and write
        input  logic [11:0] ra,    //read address
        input  logic [11:0] wa,    //write address
        input  logic        we,    //write enable
        input  logic [63:0] wd,    //write data
        output logic [63:0] rd,    //read data


        //exception and interrupt
        input logic all_stall,
        input logic exception,
        input logic interrupt,
        input logic ecall,
        input logic mret,
        input logic[63:0] mcause_from_exception,  //data for writing into mcause when about to deal with exception, which is from the pipeline
        input logic[63:0] mcause_from_interrupt,   //mcause from InterruptEvaluation
        input logic[63:0] pc_exception,   //pc for writing into mepc when about to deal with excetption
        input logic[63:0] pc_interrupt,   //pc for writing into mepc when about to deal with interruption
        input logic[1:0] mode, //mode for writing into mstatus.mpp
        input logic trint, exint, swint,
        output logic ree,     //reevaluate signal for interrupt

        //sequential regs
        output mstatus_t mstatus,    
        output logic [63:0] mie,
        output logic [63:0] mip,       
        output logic [63:0] mscratch,
        output logic [63:0] mtvec, 
        output logic [63:0] mepc, 
        output logic [63:0] mcause,
        output logic [63:0] mtval, 
        output logic [63:0] mcycle,    
        output satp_t satp,
        output logic [63:0] mhartid,  
        
        
        // reg clones
        output mstatus_t mstatus_test,   
        output logic [63:0] mie_test,    
        output logic [63:0] mip_test,      
        output logic [63:0] mscratch_test,
        output logic [63:0] mtvec_test, 
        output logic [63:0] mepc_test,  
        output logic [63:0] mcause_test, 
        output logic [63:0] mtval_test, 
        output satp_t satp_test,
        output logic [63:0] mhartid_test,
        output logic [63:0] mcycle_test
);

    logic write_illegal;
    assign write_illegal = we & (~exception) & (~interrupt) & (~ecall) & (~mret);   //normal write and read

    logic ree1, ree2, ree3;   //there are many cases that the interrupt need to be reevaluated
    //ree1 is mstatus, ree2 is mip, ree3 is mie
    assign ree = ree1 | ree2 | ree3;


    //update sequential regs 
    always_ff@(posedge clk) begin
        if(reset) begin
            mstatus <= '0;
            mie <= '0;
            //mip <= '0;
            mscratch <= '0;
            mtvec <= '0;
            mepc <= '0;
            mcause <= '0;
            mtval <= '0;
            satp <= '0;
        end else if(all_stall) begin
            mstatus <= mstatus;
            mie <= mie;
            //mip <= mip;
            mscratch <= mscratch;
            mtvec <= mtvec;
            mepc <= mepc;
            mcause <= mcause;
            mtval <= mtval;
            satp <= satp;
        end else begin
            mstatus <= mstatus_test;
            mie <= mie_test;
            //mip <= mip_test;
            mscratch <= mscratch_test;
            mtvec <= mtvec_test;
            mepc <= mepc_test;
            mcause <= mcause_test;
            mtval <= mtval_test;
            satp <= satp_test;            
        end
    end

    //mip
    //assign mip = {3'b0, swint, 3'b0, trint, 3'b0, exint, 52'b0};
    assign mip = {52'b0, exint, 3'b0, trint, 3'b0, swint, 3'b0};

    //mcycle 
    always_ff@(posedge clk) begin
        if(reset) mcycle <= '0;
        else mcycle <= mcycle_test;
    end

    always_comb begin
        if(write_illegal && wa == 12'hb00) mcycle_test = wd;
        else mcycle_test = mcycle + 1;
    end

    //mhartid
    assign mhartid = '0;
    assign mhartid_test = '0;

    //read csr regfile
    always_comb begin
    rd = '0;
    case (ra)
        CSR_MSTATUS: rd = mstatus;    // mstatus
        CSR_MIE: rd = mie;    // mie
        CSR_MTVEC: rd = mtvec;  // mtvec
        CSR_MEPC: rd = mepc;   // mepc
        CSR_MCAUSE: rd = mcause; // mcause
        CSR_MTVAL: rd = mtval;  // mtval
        CSR_MCYCLE: rd = mcycle; // mcycle
        CSR_MIP: rd = mip;    // mip
        CSR_SATP: rd = satp;   // satp
        CSR_MSCRATCH: rd = mscratch; //mscratch
        default: ; //0
    endcase
    end


    //write csr regfile

    always_comb begin
        ree1 = 0;
        mstatus_test = mstatus;     //default
        if(write_illegal && wa == CSR_MSTATUS) begin 
            mstatus_test = wd & MSTATUS_MASK;
            ree1 = 1;
        end
        else if (exception | ecall | interrupt) begin
            mstatus_test.mpie = mstatus.mie;
            mstatus_test.mie = 0;
            mstatus_test.mpp = mode;
        end else if (mret) begin
            mstatus_test.mie = mstatus.mpie;
            mstatus_test.mpie = 1;
            mstatus_test.xs = 0;
            // if(mstatus.mpp < mode) mstatus_test.mprv = 0;
            // else ;
            mstatus_test.mpp = 2'b0;
        end
        else ;
    end
    
    always_comb begin
        if(write_illegal && wa == CSR_MIE) begin
            mie_test = wd;
            ree2 = 1;
        end
        else begin 
            mie_test = mie;
            ree2 = 0;
        end
    end

    always_comb begin
        if(write_illegal && wa == CSR_MTVEC) mtvec_test = wd & MTVEC_MASK;
        else mtvec_test = mtvec;
    end

    always_comb begin
        if(write_illegal && wa == CSR_MEPC) mepc_test = wd; 
        else if(interrupt) mepc_test = pc_interrupt;
        else if(exception | ecall) mepc_test = pc_exception;
        else mepc_test = mepc;
    end

    always_comb begin
        if(write_illegal && wa == CSR_MCAUSE) mcause_test = wd;
        else if(interrupt) mcause_test = mcause_from_interrupt; 
        else if (exception | ecall) mcause_test = mcause_from_exception;
        else mcause_test =mcause;
    end

    always_comb begin
        if(write_illegal && wa == CSR_MTVAL) mtval_test = wd;
        else mtval_test = mtval;
    end

    always_comb begin
        if(write_illegal && wa == CSR_MIP) begin
             mip_test = wd & MIP_MASK;
             ree3 = 1;
        end
        else begin 
            mip_test = mip;
            ree3 = 0;
        end
    end

    always_comb begin
        if(write_illegal && wa == CSR_SATP) satp_test = wd;
        else satp_test = satp;
    end

    always_comb begin
        if(write_illegal && wa == CSR_MSCRATCH) mscratch_test = wd;
        else mscratch_test = mscratch;
    end

endmodule

`endif
