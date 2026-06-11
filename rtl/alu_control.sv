module alu_control (
  input  logic [6:0]         opcode,
  input  logic [2:0]         funct3,
  input  logic [6:0]         funct7,
  output rv32i_pkg::alu_op_e alu_op
);
  localparam logic [6:0] OPCODE_OP     = 7'b0110011;
  localparam logic [6:0] OPCODE_OP_IMM = 7'b0010011;

  always_comb begin
    alu_op = rv32i_pkg::ALU_ADD;

    unique case (opcode)
      OPCODE_OP: begin
        unique case (funct3)
          3'b000: alu_op = funct7[5] ? rv32i_pkg::ALU_SUB : rv32i_pkg::ALU_ADD;
          3'b001: alu_op = rv32i_pkg::ALU_SLL;
          3'b010: alu_op = rv32i_pkg::ALU_SLT;
          3'b011: alu_op = rv32i_pkg::ALU_SLTU;
          3'b100: alu_op = rv32i_pkg::ALU_XOR;
          3'b101: alu_op = funct7[5] ? rv32i_pkg::ALU_SRA : rv32i_pkg::ALU_SRL;
          3'b110: alu_op = rv32i_pkg::ALU_OR;
          3'b111: alu_op = rv32i_pkg::ALU_AND;
          default: alu_op = rv32i_pkg::ALU_ADD;
        endcase
      end

      OPCODE_OP_IMM: begin
        unique case (funct3)
          3'b000: alu_op = rv32i_pkg::ALU_ADD;
          3'b001: alu_op = rv32i_pkg::ALU_SLL;
          3'b010: alu_op = rv32i_pkg::ALU_SLT;
          3'b011: alu_op = rv32i_pkg::ALU_SLTU;
          3'b100: alu_op = rv32i_pkg::ALU_XOR;
          3'b101: alu_op = funct7[5] ? rv32i_pkg::ALU_SRA : rv32i_pkg::ALU_SRL;
          3'b110: alu_op = rv32i_pkg::ALU_OR;
          3'b111: alu_op = rv32i_pkg::ALU_AND;
          default: alu_op = rv32i_pkg::ALU_ADD;
        endcase
      end

      default: alu_op = rv32i_pkg::ALU_ADD;
    endcase
  end
endmodule
