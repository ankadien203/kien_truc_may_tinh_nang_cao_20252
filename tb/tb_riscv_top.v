`timescale 1ns/1ps

module tb_riscv_top;

    reg clk;
    reg reset;

    riscv_top dut (
        .clk(clk),
        .reset(reset)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb_riscv_top.vcd");
        $dumpvars(0, tb_riscv_top);

        clk = 0;
        reset = 1;

        #10;
        reset = 0;

        #200;

        $display("=====================================");
        $display("Final Register Values:");
        $display("x1 = %d", dut.rf_inst.regs[1]);
        $display("x2 = %d", dut.rf_inst.regs[2]);
        $display("x3 = %d", dut.rf_inst.regs[3]);
        $display("x4 = %d", dut.rf_inst.regs[4]);
        $display("x5 = %d", dut.rf_inst.regs[5]);
        $display("x6 = %d", dut.rf_inst.regs[6]);
        $display("mem[0] = %d", dut.dmem_inst.mem[0]);
        $display("PC = %d", dut.PC);
        $display("=====================================");

        if (dut.rf_inst.regs[1] == 5 &&
            dut.rf_inst.regs[2] == 10 &&
            dut.rf_inst.regs[3] == 15 &&
            dut.rf_inst.regs[4] == 15 &&
            dut.dmem_inst.mem[0] == 15) begin
            $display("TEST PASSED");
        end else begin
            $display("TEST FAILED");
        end

        $finish;
    end

endmodule