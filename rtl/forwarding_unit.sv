module forwarding_unit (
  input  logic [4:0]          ex_rs1,
  input  logic [4:0]          ex_rs2,
  input  logic                mem_valid,
  input  logic                mem_reg_write,
  input  logic                mem_mem_read,
  input  logic [4:0]          mem_rd,
  input  logic                wb_valid,
  input  logic                wb_reg_write,
  input  logic [4:0]          wb_rd,
  output rv32i_pkg::fwd_sel_e forward_a,
  output rv32i_pkg::fwd_sel_e forward_b
);
  always_comb begin
    forward_a = rv32i_pkg::FWD_REG;
    forward_b = rv32i_pkg::FWD_REG;

    if (mem_valid && mem_reg_write && !mem_mem_read && (mem_rd != 5'd0) && (mem_rd == ex_rs1)) begin
      forward_a = rv32i_pkg::FWD_EX;
    end else if (wb_valid && wb_reg_write && (wb_rd != 5'd0) && (wb_rd == ex_rs1)) begin
      forward_a = rv32i_pkg::FWD_WB;
    end

    if (mem_valid && mem_reg_write && !mem_mem_read && (mem_rd != 5'd0) && (mem_rd == ex_rs2)) begin
      forward_b = rv32i_pkg::FWD_EX;
    end else if (wb_valid && wb_reg_write && (wb_rd != 5'd0) && (wb_rd == ex_rs2)) begin
      forward_b = rv32i_pkg::FWD_WB;
    end
  end
endmodule
