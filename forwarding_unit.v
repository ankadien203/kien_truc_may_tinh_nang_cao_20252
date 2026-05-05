// ============================================================
// Forwarding Unit for 5-stage RISC-V Pipeline
// Resolve EX hazards by selecting data from:
//   00 -> ID/EX register value
//   10 -> EX/MEM result
//   01 -> MEM/WB writeback data
// ============================================================

module forwarding_unit (
    input  [4:0] idex_rs1,
    input  [4:0] idex_rs2,

    input  [4:0] exmem_rd,
    input        exmem_regwen,

    input  [4:0] memwb_rd,
    input        memwb_regwen,

    output reg [1:0] ForwardA,
    output reg [1:0] ForwardB
);

    always @(*) begin
        // default: no forwarding
        ForwardA = 2'b00;
        ForwardB = 2'b00;

        // EX hazard has priority
        if (exmem_regwen && (exmem_rd != 5'b00000) && (exmem_rd == idex_rs1))
            ForwardA = 2'b10;
        else if (memwb_regwen && (memwb_rd != 5'b00000) && (memwb_rd == idex_rs1))
            ForwardA = 2'b01;

        if (exmem_regwen && (exmem_rd != 5'b00000) && (exmem_rd == idex_rs2))
            ForwardB = 2'b10;
        else if (memwb_regwen && (memwb_rd != 5'b00000) && (memwb_rd == idex_rs2))
            ForwardB = 2'b01;
    end

endmodule