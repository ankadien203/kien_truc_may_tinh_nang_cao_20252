// ============================================================
// RISC-V 32I Top-Level Pipeline Processor (PP)
// 5-stage pipeline: IF - ID - EX - MEM - WB
// Included: Forwarding Unit
// Not included: Hazard Detection / Stall / Flush detail
//
// NOTE:
// - Port names of submodules may need adjustment to match your files.
// - This design is based on the single-cycle datapath split into pipeline stages.
// ============================================================

module top_level_pp (
    input clk,
    input rst
);

    // ========================================================
    // IF stage
    // ========================================================
    reg  [31:0] PC;
    wire [31:0] instr_if;
    wire [31:0] pc_plus4_if;
    wire [31:0] pc_next;
    wire [31:0] pc_target_ex;
    wire        pcsel_ex;

    assign pc_plus4_if = PC + 32'd4;
    assign pc_next     = (pcsel_ex) ? pc_target_ex : pc_plus4_if;

    always @(posedge clk or posedge rst) begin
        if (rst)
            PC <= 32'b0;
        else
            PC <= pc_next;
    end

    // Instruction Memory
    // chỉnh lại tên module/cổng nếu file của bạn khác
    imem IMEM (
        .addr (PC),
        .instr(instr_if)
    );

    // ========================================================
    // IF/ID pipeline register
    // ========================================================
    reg [31:0] ifid_pc;
    reg [31:0] ifid_instr;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ifid_pc    <= 32'b0;
            ifid_instr <= 32'b0;
        end else begin
            ifid_pc    <= PC;
            ifid_instr <= instr_if;
        end
    end

    // ========================================================
    // ID stage
    // ========================================================
    wire [6:0] opcode_id = ifid_instr[6:0];
    wire [4:0] rd_id     = ifid_instr[11:7];
    wire [2:0] funct3_id = ifid_instr[14:12];
    wire [4:0] rs1_id    = ifid_instr[19:15];
    wire [4:0] rs2_id    = ifid_instr[24:20];
    wire [6:0] funct7_id = ifid_instr[31:25];

    wire [31:0] rd1_id, rd2_id;
    wire [31:0] imm_id;

    wire        pcsel_id_unused;
    wire [2:0]  immsel_id;
    wire        brun_id;
    wire        asel_id;
    wire        bsel_id;
    wire [3:0]  alusel_id;
    wire        memrw_id;
    wire [1:0]  wbsel_id;
    wire        regwen_id;

    wire        breq_id;
    wire        brlt_id;

    // Register File
    regfile RF (
        .clk   (clk),
        .we    (memwb_regwen),
        .ra1   (rs1_id),
        .ra2   (rs2_id),
        .wa    (memwb_rd),
        .wd    (wb_data),
        .rd1   (rd1_id),
        .rd2   (rd2_id)
    );

    // Immediate Generator
    imm_gen IMM_GEN (
        .instr  (ifid_instr),
        .ImmSel (immsel_id),
        .imm    (imm_id)
    );

    // Branch Comparator
    branch_comp BR_COMP (
        .a    (rd1_id),
        .b    (rd2_id),
        .BrUn (brun_id),
        .BrEq (breq_id),
        .BrLT (brlt_id)
    );

    // Control Unit
    control_unit CU (
        .opcode (opcode_id),
        .funct3 (funct3_id),
        .funct7 (funct7_id),
        .BrEq   (breq_id),
        .BrLT   (brlt_id),
        .PCSel  (pcsel_id_unused), // nhánh thực tế dùng ở EX sau khi pipeline
        .ImmSel (immsel_id),
        .BrUn   (brun_id),
        .ASel   (asel_id),
        .BSel   (bsel_id),
        .ALUSel (alusel_id),
        .MemRW  (memrw_id),
        .WBSel  (wbsel_id),
        .RegWEn (regwen_id)
    );

    // ========================================================
    // ID/EX pipeline register
    // ========================================================
    reg [31:0] idex_pc;
    reg [31:0] idex_rs1_data;
    reg [31:0] idex_rs2_data;
    reg [31:0] idex_imm;

    reg [4:0]  idex_rs1;
    reg [4:0]  idex_rs2;
    reg [4:0]  idex_rd;
    reg [2:0]  idex_funct3;
    reg [6:0]  idex_funct7;
    reg [6:0]  idex_opcode;

    reg        idex_brun;
    reg        idex_asel;
    reg        idex_bsel;
    reg [3:0]  idex_alusel;
    reg        idex_memrw;
    reg [1:0]  idex_wbsel;
    reg        idex_regwen;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            idex_pc       <= 32'b0;
            idex_rs1_data <= 32'b0;
            idex_rs2_data <= 32'b0;
            idex_imm      <= 32'b0;
            idex_rs1      <= 5'b0;
            idex_rs2      <= 5'b0;
            idex_rd       <= 5'b0;
            idex_funct3   <= 3'b0;
            idex_funct7   <= 7'b0;
            idex_opcode   <= 7'b0;
            idex_brun     <= 1'b0;
            idex_asel     <= 1'b0;
            idex_bsel     <= 1'b0;
            idex_alusel   <= 4'b0;
            idex_memrw    <= 1'b0;
            idex_wbsel    <= 2'b0;
            idex_regwen   <= 1'b0;
        end else begin
            idex_pc       <= ifid_pc;
            idex_rs1_data <= rd1_id;
            idex_rs2_data <= rd2_id;
            idex_imm      <= imm_id;
            idex_rs1      <= rs1_id;
            idex_rs2      <= rs2_id;
            idex_rd       <= rd_id;
            idex_funct3   <= funct3_id;
            idex_funct7   <= funct7_id;
            idex_opcode   <= opcode_id;
            idex_brun     <= brun_id;
            idex_asel     <= asel_id;
            idex_bsel     <= bsel_id;
            idex_alusel   <= alusel_id;
            idex_memrw    <= memrw_id;
            idex_wbsel    <= wbsel_id;
            idex_regwen   <= regwen_id;
        end
    end

    // ========================================================
    // EX stage
    // ========================================================
    wire [1:0] ForwardA, ForwardB;

    forwarding_unit FU (
        .idex_rs1     (idex_rs1),
        .idex_rs2     (idex_rs2),
        .exmem_rd     (exmem_rd),
        .exmem_regwen (exmem_regwen),
        .memwb_rd     (memwb_rd),
        .memwb_regwen (memwb_regwen),
        .ForwardA     (ForwardA),
        .ForwardB     (ForwardB)
    );

    reg [31:0] forward_a_data;
    reg [31:0] forward_b_data;

    always @(*) begin
        case (ForwardA)
            2'b00: forward_a_data = idex_rs1_data;
            2'b10: forward_a_data = exmem_alu_result;
            2'b01: forward_a_data = wb_data;
            default: forward_a_data = idex_rs1_data;
        endcase
    end

    always @(*) begin
        case (ForwardB)
            2'b00: forward_b_data = idex_rs2_data;
            2'b10: forward_b_data = exmem_alu_result;
            2'b01: forward_b_data = wb_data;
            default: forward_b_data = idex_rs2_data;
        endcase
    end

    wire [31:0] alu_in_a_ex;
    wire [31:0] alu_in_b_ex;
    wire [31:0] alu_result_ex;
    wire        breq_ex;
    wire        brlt_ex;

    assign alu_in_a_ex = (idex_asel) ? idex_pc   : forward_a_data;
    assign alu_in_b_ex = (idex_bsel) ? idex_imm  : forward_b_data;

    // target branch/jump
    assign pc_target_ex = alu_result_ex;

    // so sánh branch tại EX
    branch_comp BR_COMP_EX (
        .a    (forward_a_data),
        .b    (forward_b_data),
        .BrUn (idex_brun),
        .BrEq (breq_ex),
        .BrLT (brlt_ex)
    );

    // logic branch/jump
    reg branch_taken_ex;
    always @(*) begin
        case (idex_funct3)
            3'b000: branch_taken_ex = breq_ex;          // beq
            3'b001: branch_taken_ex = ~breq_ex;         // bne
            3'b100: branch_taken_ex = brlt_ex;          // blt
            3'b101: branch_taken_ex = ~brlt_ex | breq_ex; // bge
            3'b110: branch_taken_ex = brlt_ex;          // bltu
            3'b111: branch_taken_ex = ~brlt_ex | breq_ex; // bgeu
            default: branch_taken_ex = 1'b0;
        endcase
    end

    assign pcsel_ex =
        (idex_opcode == 7'b1101111) ? 1'b1 :   // JAL
        (idex_opcode == 7'b1100111) ? 1'b1 :   // JALR
        (idex_opcode == 7'b1100011) ? branch_taken_ex :
        1'b0;

    // ALU
    alu ALU (
        .a      (alu_in_a_ex),
        .b      (alu_in_b_ex),
        .alusel (idex_alusel),
        .y      (alu_result_ex)
    );

    // ========================================================
    // EX/MEM pipeline register
    // ========================================================
    reg [31:0] exmem_pc4;
    reg [31:0] exmem_alu_result;
    reg [31:0] exmem_rs2_data;
    reg [4:0]  exmem_rd;
    reg        exmem_memrw;
    reg [1:0]  exmem_wbsel;
    reg        exmem_regwen;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            exmem_pc4        <= 32'b0;
            exmem_alu_result <= 32'b0;
            exmem_rs2_data   <= 32'b0;
            exmem_rd         <= 5'b0;
            exmem_memrw      <= 1'b0;
            exmem_wbsel      <= 2'b0;
            exmem_regwen     <= 1'b0;
        end else begin
            exmem_pc4        <= idex_pc + 32'd4;
            exmem_alu_result <= alu_result_ex;
            exmem_rs2_data   <= forward_b_data;
            exmem_rd         <= idex_rd;
            exmem_memrw      <= idex_memrw;
            exmem_wbsel      <= idex_wbsel;
            exmem_regwen     <= idex_regwen;
        end
    end

    // ========================================================
    // MEM stage
    // ========================================================
    wire [31:0] dmem_rdata;

    dmem DMEM (
        .clk   (clk),
        .addr  (exmem_alu_result),
        .wdata (exmem_rs2_data),
        .we    (exmem_memrw),
        .rdata (dmem_rdata)
    );

    // ========================================================
    // MEM/WB pipeline register
    // ========================================================
    reg [31:0] memwb_pc4;
    reg [31:0] memwb_alu_result;
    reg [31:0] memwb_mem_data;
    reg [4:0]  memwb_rd;
    reg [1:0]  memwb_wbsel;
    reg        memwb_regwen;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memwb_pc4        <= 32'b0;
            memwb_alu_result <= 32'b0;
            memwb_mem_data   <= 32'b0;
            memwb_rd         <= 5'b0;
            memwb_wbsel      <= 2'b0;
            memwb_regwen     <= 1'b0;
        end else begin
            memwb_pc4        <= exmem_pc4;
            memwb_alu_result <= exmem_alu_result;
            memwb_mem_data   <= dmem_rdata;
            memwb_rd         <= exmem_rd;
            memwb_wbsel      <= exmem_wbsel;
            memwb_regwen     <= exmem_regwen;
        end
    end

    // ========================================================
    // WB stage
    // ========================================================
    reg [31:0] wb_data;

    always @(*) begin
        case (memwb_wbsel)
            2'b00: wb_data = memwb_mem_data;    // load
            2'b01: wb_data = memwb_alu_result;  // ALU result
            2'b10: wb_data = memwb_pc4;         // JAL/JALR
            default: wb_data = memwb_alu_result;
        endcase
    end

endmodule