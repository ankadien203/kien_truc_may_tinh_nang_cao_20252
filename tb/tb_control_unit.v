// ============================================================
// Testbench for RISC-V Control Unit
// ============================================================
`timescale 1ns/1ps

module tb_control_unit;

    // Inputs
    reg [6:0] opcode;
    reg [2:0] funct3;
    reg [6:0] funct7;
    reg       BrEq, BrLT;

    // Outputs
    wire        PCSel;
    wire [2:0]  ImmSel;
    wire        BrUn;
    wire        ASel;
    wire        BSel;
    wire [3:0]  ALUSel;
    wire        MemRW;
    wire [1:0]  WBSel;
    wire        RegWEn;

    integer pass_count;
    integer fail_count;

    // Instantiate DUT
    control_unit dut (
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

    task check;
        input [127:0] test_name;
        input expected_PCSel;
        input [2:0] expected_ImmSel;
        input expected_BrUn;
        input expected_ASel;
        input expected_BSel;
        input [3:0] expected_ALUSel;
        input expected_MemRW;
        input [1:0] expected_WBSel;
        input expected_RegWEn;
        begin
            #1;

            if (PCSel  === expected_PCSel  &&
                ImmSel === expected_ImmSel &&
                BrUn   === expected_BrUn   &&
                ASel   === expected_ASel   &&
                BSel   === expected_BSel   &&
                ALUSel === expected_ALUSel &&
                MemRW  === expected_MemRW  &&
                WBSel  === expected_WBSel  &&
                RegWEn === expected_RegWEn) begin

                $display("[PASS] %s", test_name);
                pass_count = pass_count + 1;

            end else begin

                $display("[FAIL] %s", test_name);
                $display("  Got     : PCSel=%b ImmSel=%b BrUn=%b ASel=%b BSel=%b ALUSel=%b MemRW=%b WBSel=%b RegWEn=%b",
                          PCSel, ImmSel, BrUn, ASel, BSel, ALUSel, MemRW, WBSel, RegWEn);
                $display("  Expect  : PCSel=%b ImmSel=%b BrUn=%b ASel=%b BSel=%b ALUSel=%b MemRW=%b WBSel=%b RegWEn=%b",
                          expected_PCSel, expected_ImmSel, expected_BrUn,
                          expected_ASel, expected_BSel, expected_ALUSel,
                          expected_MemRW, expected_WBSel, expected_RegWEn);

                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_control_unit.vcd");
        $dumpvars(0, tb_control_unit);

        pass_count = 0;
        fail_count = 0;

        BrEq = 0;
        BrLT = 0;

        // Encoding theo control_unit.v
        // ImmSel: I=000, S=001, B=010, U=011, J=100
        // ALUSel: ADD=0000, SUB=0001, AND=0010, OR=0011, BSEL=1010
        // WBSel: MEM=00, ALU=01, PC+4=10

        // --------------------------------------------------
        // R-type: add
        // --------------------------------------------------
        opcode = 7'b011_0011;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        BrEq = 0;
        BrLT = 0;
        #10;
        check("R-type ADD",
              1'b0, 3'b000, 1'b0, 1'b0, 1'b0, 4'b0000, 1'b0, 2'b01, 1'b1);

        // --------------------------------------------------
        // R-type: sub
        // --------------------------------------------------
        opcode = 7'b011_0011;
        funct3 = 3'b000;
        funct7 = 7'b010_0000;
        #10;
        check("R-type SUB",
              1'b0, 3'b000, 1'b0, 1'b0, 1'b0, 4'b0001, 1'b0, 2'b01, 1'b1);

        // --------------------------------------------------
        // I-type: addi
        // --------------------------------------------------
        opcode = 7'b001_0011;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        #10;
        check("I-type ADDI",
              1'b0, 3'b000, 1'b0, 1'b0, 1'b1, 4'b0000, 1'b0, 2'b01, 1'b1);

        // --------------------------------------------------
        // Load: lw
        // --------------------------------------------------
        opcode = 7'b000_0011;
        funct3 = 3'b010;
        funct7 = 7'b000_0000;
        #10;
        check("LOAD LW",
              1'b0, 3'b000, 1'b0, 1'b0, 1'b1, 4'b0000, 1'b0, 2'b00, 1'b1);

        // --------------------------------------------------
        // Store: sw
        // --------------------------------------------------
        opcode = 7'b010_0011;
        funct3 = 3'b010;
        funct7 = 7'b000_0000;
        #10;
        check("STORE SW",
              1'b0, 3'b001, 1'b0, 1'b0, 1'b1, 4'b0000, 1'b1, 2'b01, 1'b0);

        // --------------------------------------------------
        // Branch: beq taken
        // --------------------------------------------------
        opcode = 7'b110_0011;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        BrEq = 1;
        BrLT = 0;
        #10;
        check("BRANCH BEQ TAKEN",
              1'b1, 3'b010, 1'b0, 1'b1, 1'b1, 4'b0000, 1'b0, 2'b01, 1'b0);

        // --------------------------------------------------
        // Branch: beq not taken
        // --------------------------------------------------
        opcode = 7'b110_0011;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        BrEq = 0;
        BrLT = 0;
        #10;
        check("BRANCH BEQ NOT TAKEN",
              1'b0, 3'b010, 1'b0, 1'b1, 1'b1, 4'b0000, 1'b0, 2'b01, 1'b0);

        // --------------------------------------------------
        // Branch: bltu taken
        // --------------------------------------------------
        opcode = 7'b110_0011;
        funct3 = 3'b110;
        funct7 = 7'b000_0000;
        BrEq = 0;
        BrLT = 1;
        #10;
        check("BRANCH BLTU TAKEN",
              1'b1, 3'b010, 1'b1, 1'b1, 1'b1, 4'b0000, 1'b0, 2'b01, 1'b0);

        // --------------------------------------------------
        // JAL
        // --------------------------------------------------
        opcode = 7'b110_1111;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        BrEq = 0;
        BrLT = 0;
        #10;
        check("JAL",
              1'b1, 3'b100, 1'b0, 1'b1, 1'b1, 4'b0000, 1'b0, 2'b10, 1'b1);

        // --------------------------------------------------
        // JALR
        // --------------------------------------------------
        opcode = 7'b110_0111;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        #10;
        check("JALR",
              1'b1, 3'b000, 1'b0, 1'b0, 1'b1, 4'b0000, 1'b0, 2'b10, 1'b1);

        // --------------------------------------------------
        // LUI
        // --------------------------------------------------
        opcode = 7'b011_0111;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        #10;
        check("LUI",
              1'b0, 3'b011, 1'b0, 1'b0, 1'b1, 4'b1010, 1'b0, 2'b01, 1'b1);

        // --------------------------------------------------
        // AUIPC
        // --------------------------------------------------
        opcode = 7'b001_0111;
        funct3 = 3'b000;
        funct7 = 7'b000_0000;
        #10;
        check("AUIPC",
              1'b0, 3'b011, 1'b0, 1'b1, 1'b1, 4'b0000, 1'b0, 2'b01, 1'b1);

        $display("==================================================");
        $display("Control Unit Test Complete");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("ALL CONTROL UNIT TESTS PASSED");
        else
            $display("SOME CONTROL UNIT TESTS FAILED");

        $display("==================================================");

        $finish;
    end

endmodule