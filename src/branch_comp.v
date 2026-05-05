module branch_comp (
    input  [31:0] rs1_data,
    input  [31:0] rs2_data,
    input         BrUn,
    output        BrEq,
    output reg    BrLT
);

    assign BrEq = (rs1_data == rs2_data);

    always @(*) begin
        if (BrUn)
            BrLT = (rs1_data < rs2_data);
        else
            BrLT = ($signed(rs1_data) < $signed(rs2_data));
    end

endmodule