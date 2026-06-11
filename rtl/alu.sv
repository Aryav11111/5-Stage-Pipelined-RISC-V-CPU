module alu (
  input  logic [31:0]        a,
  input  logic [31:0]        b,
  input  rv32i_pkg::alu_op_e op,
  output logic [31:0]        result
);
  always_comb begin
    unique case (op)
      rv32i_pkg::ALU_ADD:  result = a + b;
      rv32i_pkg::ALU_SUB:  result = a - b;
      rv32i_pkg::ALU_SLL:  result = a << b[4:0];
      rv32i_pkg::ALU_SLT:  result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
      rv32i_pkg::ALU_SLTU: result = (a < b) ? 32'd1 : 32'd0;
      rv32i_pkg::ALU_XOR:  result = a ^ b;
      rv32i_pkg::ALU_SRL:  result = a >> b[4:0];
      rv32i_pkg::ALU_SRA:  result = $signed(a) >>> b[4:0];
      rv32i_pkg::ALU_OR:   result = a | b;
      rv32i_pkg::ALU_AND:  result = a & b;
      default:             result = 32'h0000_0000;
    endcase
  end
endmodule
