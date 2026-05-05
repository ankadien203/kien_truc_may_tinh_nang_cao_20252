module alu (
    input  [31:0] A,
    input  [31:0] B,
    input  [3:0]  ALUSel,
    output reg [31:0] Y
);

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
    localparam ALU_BSEL = 4'b1010;

    always @(*) begin
        case (ALUSel)
            ALU_ADD : Y = A + B;
            ALU_SUB : Y = A - B;
            ALU_AND : Y = A & B;
            ALU_OR  : Y = A | B;
            ALU_XOR : Y = A ^ B;
            ALU_SLL : Y = A << B[4:0];
            ALU_SRL : Y = A >> B[4:0];
            ALU_SRA : Y = $signed(A) >>> B[4:0];
            ALU_SLT : Y = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
            ALU_SLTU: Y = (A < B) ? 32'd1 : 32'd0;
            ALU_BSEL: Y = B;
            default : Y = 32'd0;
        endcase
    end

endmodule