module riscv_top (
    input clk,
    input reset
);

    reg [31:0] PC;

    wire [31:0] inst;
    wire [6:0]  opcode;
    wire [2:0]  funct3;
    wire [6:0]  funct7;
    wire [4:0]  rs1, rs2, rd;

    wire        PCSel;
    wire [2:0]  ImmSel;
    wire        BrUn;
    wire        ASel;
    wire        BSel;
    wire [3:0]  ALUSel;
    wire        MemRW;
    wire [1:0]  WBSel;
    wire        RegWEn;

    wire [31:0] rs1_data, rs2_data;
    wire [31:0] imm;
    wire        BrEq, BrLT;

    wire [31:0] alu_A;
    wire [31:0] alu_B;
    wire [31:0] alu_out;
    wire [31:0] mem_data;
    wire [31:0] wb_data;

    wire [31:0] pc_plus4;
    wire [31:0] pc_target;
    wire [31:0] next_PC;

    assign opcode = inst[6:0];
    assign rd     = inst[11:7];
    assign funct3 = inst[14:12];
    assign rs1    = inst[19:15];
    assign rs2    = inst[24:20];
    assign funct7 = inst[31:25];

    assign pc_plus4 = PC + 32'd4;
    assign pc_target = alu_out;
    assign next_PC = PCSel ? pc_target : pc_plus4;

    always @(posedge clk or posedge reset) begin
        if (reset)
            PC <= 32'd0;
        else
            PC <= next_PC;
    end

    imem imem_inst (
        .addr(PC),
        .inst(inst)
    );

    control_unit cu_inst (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .BrEq(BrEq),
        .BrLT(BrLT),
        .PCSel(PCSel),
        .ImmSel(ImmSel),
        .BrUn(BrUn),
        .ASel(ASel),
        .BSel(BSel),
        .ALUSel(ALUSel),
        .MemRW(MemRW),
        .WBSel(WBSel),
        .RegWEn(RegWEn)
    );

    regfile rf_inst (
        .clk(clk),
        .RegWEn(RegWEn),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .wd(wb_data),
        .rd1(rs1_data),
        .rd2(rs2_data)
    );

    imm_gen imm_inst (
        .inst(inst),
        .ImmSel(ImmSel),
        .imm(imm)
    );

    branch_comp bc_inst (
        .rs1_data(rs1_data),
        .rs2_data(rs2_data),
        .BrUn(BrUn),
        .BrEq(BrEq),
        .BrLT(BrLT)
    );

    assign alu_A = ASel ? PC : rs1_data;
    assign alu_B = BSel ? imm : rs2_data;

    alu alu_inst (
        .A(alu_A),
        .B(alu_B),
        .ALUSel(ALUSel),
        .Y(alu_out)
    );

    dmem dmem_inst (
        .clk(clk),
        .MemRW(MemRW),
        .addr(alu_out),
        .dataW(rs2_data),
        .dataR(mem_data)
    );

    assign wb_data =
        (WBSel == 2'b00) ? mem_data  :
        (WBSel == 2'b01) ? alu_out   :
        (WBSel == 2'b10) ? pc_plus4  :
                           alu_out;

endmodule