module dmem (
    input         clk,
    input         MemRW,
    input  [31:0] addr,
    input  [31:0] dataW,
    output [31:0] dataR
);

    reg [31:0] mem [0:255];

    assign dataR = mem[addr[9:2]];

    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'd0;
    end

    always @(posedge clk) begin
        if (MemRW) begin
            mem[addr[9:2]] <= dataW;
        end
    end

endmodule