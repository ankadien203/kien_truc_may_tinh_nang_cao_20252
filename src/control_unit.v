// ============================================================
// RISC-V 32I Control Unit (Single-Cycle)
// Based on CS61C Reference Card + Datapath diagram
// Signals: PCSel, ImmSel, BrUn, ASel, BSel, ALUSel, MemRW, WBSel, RegWEn
// ============================================================

module control_unit (
    // Instruction fields
    input  [6:0] opcode,
    input  [2:0] funct3,
    input  [6:0] funct7,

    // Branch comparison inputs (from Branch Comparator)
    input        BrEq,      // rs1 == rs2
    input        BrLT,      // rs1 <  rs2

    // Control outputs
    output reg        PCSel,   // 0: PC+4, 1: PC+imm (branch/jump)
    output reg [2:0]  ImmSel,  // Immediate type select
    output reg        BrUn,    // 0: signed compare, 1: unsigned compare
    output reg        ASel,    // 0: rs1, 1: PC
    output reg        BSel,    // 0: rs2, 1: imm
    output reg [3:0]  ALUSel,  // ALU operation select
    output reg        MemRW,   // 0: Read, 1: Write
    output reg [1:0]  WBSel,   // 00: Mem, 01: ALU, 10: PC+4
    output reg        RegWEn   // Register Write Enable
);

    // ---- Opcode Definitions ----
    localparam OP_R      = 7'b011_0011; // R-type
    localparam OP_I_ALU  = 7'b001_0011; // I-type ALU (addi, ori, ...)
    localparam OP_I_LOAD = 7'b000_0011; // I-type Load (lw, lb, ...)
    localparam OP_S      = 7'b010_0011; // S-type Store
    localparam OP_B      = 7'b110_0011; // B-type Branch
    localparam OP_JAL    = 7'b110_1111; // J-type JAL
    localparam OP_JALR   = 7'b110_0111; // I-type JALR
    localparam OP_LUI    = 7'b011_0111; // U-type LUI
    localparam OP_AUIPC  = 7'b001_0111; // U-type AUIPC
    localparam OP_ENV    = 7'b111_0011; // ECALL/EBREAK

    // ---- ImmSel Encoding ----
    localparam IMM_I = 3'b000;
    localparam IMM_S = 3'b001;
    localparam IMM_B = 3'b010;
    localparam IMM_U = 3'b011;
    localparam IMM_J = 3'b100;

    // ---- ALUSel Encoding ----
    localparam ALU_ADD  = 4'b0000;
    localparam ALU_SUB  = 4'b0001;
    localparam ALU_AND  = 4'b0010;
    localparam ALU_OR   = 4'b0011;
    localparam ALU_XOR  = 4'b0100;
    localparam ALU_SLL  = 4'b0101;
    localparam ALU_SRL  = 4'b0110;
    localparam ALU_SRA  = 4'b0111;
    localparam ALU_SLT  = 4'b1000;
    localparam ALU_SLTU = 4'b1001;
    localparam ALU_BSEL = 4'b1010; // Pass B (for LUI)

    // ---- WBSel Encoding ----
    localparam WB_MEM  = 2'b00;
    localparam WB_ALU  = 2'b01;
    localparam WB_PC4  = 2'b10;

    // ================================================================
    // Branch taken logic
    // ================================================================
    reg branch_taken;
    always @(*) begin
        case (funct3)
            3'b000: branch_taken = BrEq;           // beq
            3'b001: branch_taken = ~BrEq;          // bne
            3'b100: branch_taken = BrLT;           // blt  (signed)
            3'b101: branch_taken = ~BrLT | BrEq;  // bge  (signed)
            3'b110: branch_taken = BrLT;           // bltu (unsigned)
            3'b111: branch_taken = ~BrLT | BrEq;  // bgeu (unsigned)
            default: branch_taken = 1'b0;
        endcase
    end

    // ================================================================
    // Main Control Logic
    // ================================================================
    always @(*) begin
        // Default values (safe state)
        PCSel  = 1'b0;
        ImmSel = IMM_I;
        BrUn   = 1'b0;
        ASel   = 1'b0;
        BSel   = 1'b0;
        ALUSel = ALU_ADD;
        MemRW  = 1'b0;
        WBSel  = WB_ALU;
        RegWEn = 1'b0;

        case (opcode)

            // --------------------------------------------------
            // R-type: add, sub, and, or, xor, sll, srl, sra, slt, sltu
            // --------------------------------------------------
            OP_R: begin
                RegWEn = 1'b1;
                ASel   = 1'b0; // rs1
                BSel   = 1'b0; // rs2
                WBSel  = WB_ALU;
                case ({funct7, funct3})
                    10'b000_0000_000: ALUSel = ALU_ADD;
                    10'b010_0000_000: ALUSel = ALU_SUB;
                    10'b000_0000_111: ALUSel = ALU_AND;
                    10'b000_0000_110: ALUSel = ALU_OR;
                    10'b000_0000_100: ALUSel = ALU_XOR;
                    10'b000_0000_001: ALUSel = ALU_SLL;
                    10'b000_0000_101: ALUSel = ALU_SRL;
                    10'b010_0000_101: ALUSel = ALU_SRA;
                    10'b000_0000_010: ALUSel = ALU_SLT;
                    10'b000_0000_011: ALUSel = ALU_SLTU;
                    default:          ALUSel = ALU_ADD;
                endcase
            end

            // --------------------------------------------------
            // I-type ALU: addi, andi, ori, xori, slli, srli, srai, slti, sltiu
            // --------------------------------------------------
            OP_I_ALU: begin
                RegWEn = 1'b1;
                ASel   = 1'b0; // rs1
                BSel   = 1'b1; // imm
                ImmSel = IMM_I;
                WBSel  = WB_ALU;
                case (funct3)
                    3'b000: ALUSel = ALU_ADD;  // addi
                    3'b111: ALUSel = ALU_AND;  // andi
                    3'b110: ALUSel = ALU_OR;   // ori
                    3'b100: ALUSel = ALU_XOR;  // xori
                    3'b001: ALUSel = ALU_SLL;  // slli
                    3'b101: ALUSel = (funct7[5]) ? ALU_SRA : ALU_SRL; // srai/srli
                    3'b010: ALUSel = ALU_SLT;  // slti
                    3'b011: ALUSel = ALU_SLTU; // sltiu
                    default: ALUSel = ALU_ADD;
                endcase
            end

            // --------------------------------------------------
            // I-type Load: lb, lbu, lh, lhu, lw
            // --------------------------------------------------
            OP_I_LOAD: begin
                RegWEn = 1'b1;
                ASel   = 1'b0; // rs1
                BSel   = 1'b1; // imm
                ImmSel = IMM_I;
                ALUSel = ALU_ADD; // address = rs1 + imm
                MemRW  = 1'b0;   // read
                WBSel  = WB_MEM;
            end

            // --------------------------------------------------
            // S-type Store: sb, sh, sw
            // --------------------------------------------------
            OP_S: begin
                RegWEn = 1'b0;
                ASel   = 1'b0; // rs1
                BSel   = 1'b1; // imm
                ImmSel = IMM_S;
                ALUSel = ALU_ADD; // address = rs1 + imm
                MemRW  = 1'b1;   // write
            end

            // --------------------------------------------------
            // B-type Branch: beq, bne, blt, bge, bltu, bgeu
            // --------------------------------------------------
            OP_B: begin
                RegWEn = 1'b0;
                ASel   = 1'b1; // PC
                BSel   = 1'b1; // imm
                ImmSel = IMM_B;
                ALUSel = ALU_ADD; // branch target = PC + imm
                // Unsigned compare for bltu, bgeu
                BrUn   = (funct3 == 3'b110 || funct3 == 3'b111);
                PCSel  = branch_taken;
            end

            // --------------------------------------------------
            // JAL
            // --------------------------------------------------
            OP_JAL: begin
                RegWEn = 1'b1;
                ASel   = 1'b1; // PC
                BSel   = 1'b1; // imm
                ImmSel = IMM_J;
                ALUSel = ALU_ADD; // jump target = PC + imm
                WBSel  = WB_PC4; // rd = PC+4
                PCSel  = 1'b1;
            end

            // --------------------------------------------------
            // JALR
            // --------------------------------------------------
            OP_JALR: begin
                RegWEn = 1'b1;
                ASel   = 1'b0; // rs1
                BSel   = 1'b1; // imm
                ImmSel = IMM_I;
                ALUSel = ALU_ADD; // jump target = rs1 + imm
                WBSel  = WB_PC4; // rd = PC+4
                PCSel  = 1'b1;
            end

            // --------------------------------------------------
            // LUI
            // --------------------------------------------------
            OP_LUI: begin
                RegWEn = 1'b1;
                BSel   = 1'b1; // imm
                ImmSel = IMM_U;
                ALUSel = ALU_BSEL; // rd = imm << 12 (done in imm gen)
                WBSel  = WB_ALU;
            end

            // --------------------------------------------------
            // AUIPC
            // --------------------------------------------------
            OP_AUIPC: begin
                RegWEn = 1'b1;
                ASel   = 1'b1; // PC
                BSel   = 1'b1; // imm
                ImmSel = IMM_U;
                ALUSel = ALU_ADD; // rd = PC + (imm << 12)
                WBSel  = WB_ALU;
            end

            // --------------------------------------------------
            // ECALL / EBREAK (no-op for now)
            // --------------------------------------------------
            OP_ENV: begin
                RegWEn = 1'b0;
            end

            default: begin
                // Safe defaults already set above
            end
        endcase
    end

endmodule
