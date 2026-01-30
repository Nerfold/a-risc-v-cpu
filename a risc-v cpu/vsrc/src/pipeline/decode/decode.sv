`ifndef __DECODE_SV
`define __DECODE_SV

`ifdef VERILATOR
`include "include/common.sv"
`include "include/pipes.sv"
`include "include/csr.sv"
`include "src/pipeline/decode/extendi.sv"
`include "src/pipeline/decode/extendu.sv"
`else

`endif

module decode
    import common::*;
    import pipes::*;
    import csr_pkg::*;(
    input fetch_data_t dataF,
    output decode_data_t dataD,
    output creg_addr_t ra1, ra2,    
    input word_t rd1, rd2,           
    output logic[11:0] ra_csr,    
    input word_t rd_csr,    
    input fctl_type fctl_rt, fctl_rs,
    input word_t data_ex, data_mem, data_wb,
    input logic[1:0] mode
);

    //variables
    word_t data_rt; 
    word_t data_rs; 
    control_t ctl;  
    dbus_req_t dreq;    
    csr_type csr_data;  
    logic store;    
    logic load;     
    logic isb;      
    logic isj;      
    logic isjr;     

    //exception
    logic [63:0] local_exception_code;
    logic local_ecall;
    logic local_mret;
    logic local_exception;



    //forward 
    always_comb begin
        unique case(fctl_rt)
            FNOP:data_rt = rd1;
            FEX: data_rt = data_ex;
            FMEM:data_rt = data_mem;
            FWB: data_rt = data_wb;
        endcase
    end

    always_comb begin
        unique case(fctl_rs)
            FNOP:data_rs = rd2;
            FEX: data_rs = data_ex;
            FMEM:data_rs = data_mem;
            FWB: data_rs = data_wb;
        endcase
    end



  
    //function field
    logic [2:0] funct3;
    assign funct3 = dataF.raw_instr[14:12];
    logic [6:0] funct7;
    assign funct7 = dataF.raw_instr[31:25];
    logic [5:0] funct6; 
    assign funct6 = dataF.raw_instr[31:26];
    logic [6:0] opcode;       
    assign opcode = dataF.raw_instr[6:0];
    logic [9:0] r_type_funct; 
    assign r_type_funct = {funct7, funct3};
    logic [2:0] i_type_funct; 
    assign i_type_funct =  funct3;
    logic [2:0] ld_funct;
    assign ld_funct = funct3;
    logic [2:0] sd_funct;
    assign sd_funct = funct3;
    


    //immediate number
    i64 imm;
    i64 imm_s;
    u64 umm;
    logic [11:0] immnum; 
    assign immnum = dataF.raw_instr[31:20];
    logic [11:0] simmnum; //for s type
    assign simmnum = {dataF.raw_instr[31:25], dataF.raw_instr[11:7]};
    extendi extendimm(immnum, imm);
    extendi extendsimm(simmnum, imm_s);
    extendu extendumm(immnum, umm);
    
    logic [63:0] bimm; //for b type
    assign bimm = {{52{dataF.raw_instr[31]}}, dataF.raw_instr[7], dataF.raw_instr[30:25], dataF.raw_instr[11:8], {1'b0}};
    logic [63:0] auipc_imm;
    assign auipc_imm = {{32{dataF.raw_instr[31]}}, dataF.raw_instr[31:12], {12'b0}};
    logic [63:0] jimm; //for jal
    assign jimm = {{44{dataF.raw_instr[31]}}, dataF.raw_instr[19:12], dataF.raw_instr[20], dataF.raw_instr[30:21], 1'b0};
    logic [63:0] jrimm;
    assign jrimm = imm;
    logic [63:0] jalr_xdata; //for jalr
    assign jalr_xdata = data_rt;
    logic [63:0] zimm; //for csr
    assign zimm = {{59{1'b0}}, dataF.raw_instr[19:15]};




    //calculations on api


    //regfile and csr regfile
    assign ra1 = dataF.raw_instr[19:15];  //鍗硆t
    assign ra2 = dataF.raw_instr[24:20];  //鍗硆s
    assign ra_csr = dataF.raw_instr[31:20]; //鐢ㄤ簬璇籧sr鐨勫湴鍧?


    //dataD assignments

    //use data from dataF
    assign dataD.valid = dataF.valid;
    assign dataD.pc = dataF.pc;
    assign dataD.instr = dataF.raw_instr;
    assign dataD.dst = dataF.raw_instr[11:7];  //鏈夌殑鎸囦护涓嶇敤鍐欏瘎瀛樺櫒锛岃浆鍙戞椂闇?瑕佸垽鏂璻egwrite锛屽啀姣旇緝dst
    assign dataD.limm = dataF.raw_instr[31:12];
    //use data from internal parameters
    assign dataD.dreq = dreq;
    assign dataD.ctl = ctl;
    assign dataD.store = store;
    assign dataD.load = load;
    assign dataD.bimm = bimm;
    assign dataD.jimm = jimm;
    assign dataD.jrimm = jrimm;
    assign dataD.jalr_xdata = jalr_xdata;
    assign dataD.isb = isb;
    assign dataD.isj = isj;
    assign dataD.isjr = isjr;
    assign dataD.csr_data = csr_data;   


    

    

    //calculations of variables

    always_comb begin
    //default result
        ctl = '0;
        dreq = '0;
        ctl.op = UNKNOWN;
        ctl.alufunc = ALU_UNKNOWN;
        store = '0;
        load = '0;
        dataD.srca = data_rt;
        dataD.srcb = '0; 
        isb = '0;
        isj = '0;
        isjr = '0;
        csr_data = '0;
        csr_data.read_csr_data = rd_csr;
        csr_data.csr_addr = dataF.raw_instr[31:20];

        //exception
        local_exception = 0;
        local_mret = 0;
        local_ecall = 0;
        local_exception_code = '0;


        if(dataF.valid & ~dataF.exception_data.exception) begin //有效指令且无异常,ecall处理不包含在exception中
        unique case (opcode)
            7'b0110011 /* R-type */:
            begin          
                dataD.srcb = data_rs;
                ctl.regwrite = 1'b1;
                ctl.regwrite_src = 0;
                unique case (r_type_funct)
                    10'b0000000000 /*add*/:
                    begin
                        ctl.op = ADD;
                        ctl.alufunc = ALU_ADD;
                    end
                    10'b0100000000 /*sub*/:
                    begin
                        ctl.op = SUB;
                        ctl.alufunc = ALU_SUB;
                    end
                    10'b0000000111 /*and*/:
                    begin
                        ctl.op = AND_OP;
                        ctl.alufunc = ALU_AND;
                    end
                    10'b0000000110 /*or*/:
                    begin
                        ctl.op = OR_OP;
                        ctl.alufunc = ALU_OR;
                    end
                    10'b0000000100 /*xor*/:
                    begin
                        ctl.op = XOR_OP;
                        ctl.alufunc = ALU_XOR;
                    end
                    10'b0000000010 /*slt*/:
                    begin
                        ctl.op = SLT;
                        ctl.alufunc = ALU_SLT;
                    end
                    10'b0000000011 /*sltu*/:
                    begin
                        ctl.op = SLTU;
                        ctl.alufunc = ALU_SLTU;
                    end
                    10'b0000000001 /*sll*/:
                    begin
                        ctl.op = SLL;
                        ctl.alufunc = ALU_SLL;
                    end
                    10'b0000000101 /*srl*/:
                    begin
                        ctl.op = SRL;
                        ctl.alufunc = ALU_SRL;
                    end
                    10'b0100000101 /*sra*/:
                    begin
                        ctl.op = SRA;
                        ctl.alufunc = ALU_SRA;
                    end
                    default /*unknown*/:begin end
                endcase
            end
            7'b0010011 /* I-type */:
            begin
                dataD.srcb = imm;
                ctl.regwrite =1'b1;
                ctl.regwrite_src = 0;
                unique case (i_type_funct)
                    3'b000 : //addi 
                    begin
                        ctl.op = ADDI;
                        ctl.alufunc = ALU_ADD;
                    end
                    3'b100 : //xori 
                    begin
                        ctl.op = XORI;
                        ctl.alufunc = ALU_XOR;
                    end
                    3'b110 : //ori
                    begin
                        ctl.op = ORI;
                        ctl.alufunc = ALU_OR;
                    end
                    3'b111 : //andi
                    begin
                        ctl.op = ANDI;
                        ctl.alufunc = ALU_AND;
                    end
                    3'b010: //slti
                    begin
                        ctl.op = SLTI;
                        ctl.alufunc = ALU_SLT;
                    end
                    3'b011: //sltiu
                    begin
                        ctl.op = SLTIU;
                        ctl.alufunc = ALU_SLTU;
                    end
                    3'b001: 
                    begin
                        if(funct6 == 6'b000000) /*slli*/
                        begin
                            ctl.op = SLLI;
                            ctl.alufunc = ALU_SLL;
                        end else begin end
                    end
                    3'b101: 
                    begin
                        if(funct6 == 6'b000000) /*srli*/
                        begin
                            ctl.op = SRLI;
                            ctl.alufunc = ALU_SRL;
                        end else if (funct6 == 6'b010000) /*srai*/
                        begin
                            ctl.op = SRAI;
                            ctl.alufunc = ALU_SRA;
                        end else begin end
                    end
                    default:begin end
                endcase
            end
            7'b0111011 /* RW-type */:
            begin
                dataD.srcb = data_rs;
                ctl.regwrite = 1'b1;
                ctl.regwrite_src = 0;
                unique case(r_type_funct)
                    10'b0000000000: begin
                        ctl.op = ADDW;
                        ctl.alufunc = ALU_ADDW;
                    end
                    10'b0100000000: begin
                        ctl.op = SUBW;
                        ctl.alufunc = ALU_SUBW;
                    end 
                    10'b0000000001: begin
                        ctl.op = SLLW;
                        ctl.alufunc = ALU_SLLW;
                    end
                    10'b0100000101: begin
                        ctl.op = SRAW;
                        ctl.alufunc = ALU_SRAW;
                    end
                    10'b0000000101: begin
                        ctl.op = SRLW;
                        ctl.alufunc = ALU_SRLW;
                    end
                    default: begin end
                endcase
            end
            7'b0011011 /* IW-type */:
            begin
                dataD.srcb = imm;
                ctl.regwrite = 1'b1;
                ctl.regwrite_src = 0;
                unique case(funct3)
                    3'b000 /*addiw*/:
                    begin 
                        ctl.op = ADDIW;
                        ctl.alufunc = ALU_ADDW;
                    end
                    3'b001:
                    begin
                        if(funct6 == 6'b000000) /*slliw*/
                        begin
                            ctl.op = SLLIW;
                            ctl.alufunc = ALU_SLLW;
                        end
                        else ;
                    end
                    3'b101:
                    begin
                        if(funct6 == 6'b010000) /*sraiw*/
                        begin
                            ctl.op = SRAIW;
                            ctl.alufunc = ALU_SRAW;
                        end
                        else if(funct6 == 6'b000000) /*srliw*/
                        begin
                            ctl.op = SRLIW;
                            ctl.alufunc = ALU_SRLW;
                        end
                        else ;
                    end
                default: ;
                endcase
            end
            7'b0000011/* L-type */:
            begin
                ctl.regwrite_src = 2;
                load = 1'b1;
                dataD.srcb = imm;
                ctl.regwrite = 1'b1;
                ctl.alufunc = ALU_ADD;
                dreq.valid = 1'b1;
                unique case(ld_funct)
                    3'b011 /* ld */: begin
                        ctl.op = LD;
                        dreq.size = MSIZE8;
                    end
                    3'b000 /*lb*/:begin
                        ctl.op = LB;
                        dreq.size = MSIZE1;
                    end
                    3'b001 /*lh*/: begin
                        ctl.op = LH;
                        dreq.size = MSIZE2;
                    end
                    3'b010 /*lw*/: begin
                        ctl.op = LW;
                        dreq.size = MSIZE4;
                    end
                    3'b100 /*lbu*/: begin
                        ctl.op = LBU;
                        dreq.size = MSIZE1;
                    end
                    3'b101 /*lhu*/: begin
                        ctl.op = LHU;
                        dreq.size = MSIZE2;
                    end
                    3'b110 /*lwu*/: begin
                        ctl.op = LWU;
                        dreq.size = MSIZE4;
                    end
                    default: begin end
                endcase
            end
            7'b0100011 /*S-type*/:
            begin
                dataD.srcb = imm_s;
                ctl.alufunc = ALU_ADD;
                dreq.valid = 1'b1;
                dreq.data = data_rs; 
                store = 1'b1;
                unique case(sd_funct)
                    3'b000 /*sb*/: begin
                        ctl.op = SB;
                        dreq.size = MSIZE1;
                    end
                    3'b001 /*sh*/: begin
                        ctl.op = SH;
                        dreq.size = MSIZE2;
                    end
                    3'b010 /*sw*/: begin
                        ctl.op = SW;
                        dreq.size = MSIZE4;
                    end
                    3'b011 /*sd*/: begin
                        ctl.op = SD;
                        dreq.size = MSIZE8;
                    end
                    default: begin end
                endcase
            end
            7'b0110111 /*lui*/: 
            begin
                ctl.regwrite_src = 1;
                ctl.regwrite = 1;
                ctl.op = LUI;
                ctl.alufunc = ALU_NOP;
            end
            7'b1100011 /*b-type*/: 
            begin
                dataD.srcb = data_rs;
                isb = 1'b1;
                unique case(funct3) 
                    3'b000 /*beq*/: begin
                        ctl.op = BEQ;
                        ctl.alufunc = ALU_EQUAL; 
                    end
                    3'b001 /*bne*/ : begin
                        ctl.op = BNE;
                        ctl.alufunc = ALU_NEQUAL;
                    end
                    3'b100 /*blt*/ : begin
                        ctl.op = BLT;
                        ctl.alufunc = ALU_LT;
                    end
                    3'b101 /*bge*/ : begin
                        ctl.op = BGE;
                        ctl.alufunc = ALU_GE;
                    end
                    3'b110 /*bltu*/ : begin
                        ctl.op = BLTU;
                        ctl.alufunc = ALU_LTU;
                    end
                    3'b111 /*bgeu*/ : begin
                        ctl.op = BGEU;
                        ctl.alufunc = ALU_GEU;
                    end
                    default: ;
                endcase
            end
            7'b0010111 /*auipc*/:
            begin
                dataD.srca = dataF.pc;
                dataD.srcb = auipc_imm;
                ctl.op = AUIPC;
                ctl.alufunc = ALU_ADD;
                ctl.regwrite = 1'b1;
            end
            7'b1101111 /*jal*/: 
            begin
                isj = 1'b1;
                dataD.srca = dataF.pc;
                dataD.srcb = 4;
                ctl.op = JAL;
                ctl.alufunc = ALU_ADD;
                ctl.regwrite = 1'b1;
            end
            7'b1100111 /*jalr*/:
            begin
                isjr = 1'b1;
                dataD.srca = dataF.pc;
                dataD.srcb = 64'h4;
                ctl.op = JALR;
                ctl.alufunc = ALU_ADD;
                ctl.regwrite = 1'b1;
            end
            7'b1110011 /*csr*/:
            begin
                csr_data.is_csr = 1;
                unique case(funct3)
                    3'b001 /*csrrw*/: begin
                        ctl.op = CSRRW;
                        ctl.regwrite = 1;
                        ctl.regwrite_src = 3;
                        csr_data.write_csr = 1;
                        dataD.srca = data_rt;
                        dataD.srcb = '0;
                        ctl.alufunc = ALU_ADD;
                        
                    end
                    3'b010 /*csrrs*/: begin
                        ctl.op = CSRRS;
                        ctl.regwrite = 1;
                        ctl.regwrite_src = 3;
                        csr_data.write_csr = 1;
                        dataD.srca = data_rt;
                        dataD.srcb = rd_csr;
                        ctl.alufunc = ALU_OR;
                    end
                    3'b011 /*csrrc*/: begin
                        ctl.op = CSRRC;
                        ctl.regwrite = 1;
                        ctl.regwrite_src = 3;
                        csr_data.write_csr = 1;
                        dataD.srca = (~data_rt);
                        dataD.srcb = rd_csr;
                        ctl.alufunc = ALU_AND;

                    end
                    3'b101 /*csrrwi*/: begin
                        ctl.op = CSRRWI;
                        ctl.regwrite = 1;
                        ctl.regwrite_src = 3;
                        csr_data.write_csr = 1;
                        dataD.srca = zimm;
                        dataD.srcb = 0;
                        ctl.alufunc = ALU_ADD;
                    end
                    3'b110 /*csrrsi*/: begin
                        ctl.op = CSRRSI;
                        ctl.regwrite = 1;
                        ctl.regwrite_src = 3;
                        csr_data.write_csr = 1;
                        dataD.srca = zimm;
                        dataD.srcb = rd_csr;
                        ctl.alufunc = ALU_OR;
                    end
                    3'b111 /*csrrci*/: begin
                        ctl.op = CSRRCI;
                        ctl.regwrite = 1;
                        ctl.regwrite_src = 3;
                        csr_data.write_csr = 1;
                        dataD.srca = (~zimm);
                        dataD.srcb = rd_csr;
                        ctl.alufunc = ALU_AND;
                    end
                    3'b000: begin
                        if(funct7 == 7'b0011000) begin
                            ctl.op = MRET;
                            ctl.alufunc = ALU_NOP;
                            local_mret = 1;
                            //$display("mret: %h", dataF.pc);
                        end else if(funct7 == 7'b0000000) begin
                            ctl.op = ECALL;
                            ctl.alufunc = ALU_NOP;
                            local_ecall = 1;
                            local_exception_code = (mode == 2'b00) ? U_MODE_ECALL : M_MODD_ECALL; 
                            //$display("ecall: %h", dataF.pc);
                        end else if(funct7 == 7'b0001001) begin
                            ctl.op = SFENCE_MVA;
                            ctl.alufunc = ALU_NOP;
                        end else ;
                    end
                    default: ;
                endcase
            end


            default /* UNKNOWN */: begin  end
        endcase

        if(local_exception == 0 && (ctl.op == UNKNOWN || ctl.alufunc == ALU_UNKNOWN)) begin
            local_exception = 1;
            local_exception_code = ILLEGAL_INSTRUCTION;
        end
        dataD.exception_data.ecall = local_ecall;
        dataD.exception_data.mret = local_mret;
        dataD.exception_data.exception = local_exception;
        dataD.exception_data.mcause_wd = local_exception_code;

        end else if(dataF.valid) begin 
            //an exception occured in Fetch or this instr is invalid
            dataD.exception_data = dataF.exception_data;
        end else dataD.exception_data = '0;
    end     //this end correspond to 'always_comb'



endmodule


`endif
