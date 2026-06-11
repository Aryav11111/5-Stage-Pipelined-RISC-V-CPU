module hazard_unit (
  input  logic       id_valid,
  input  logic [4:0] id_rs1,
  input  logic [4:0] id_rs2,
  input  logic       id_uses_rs1,
  input  logic       id_uses_rs2,
  input  logic       ex_valid,
  input  logic       ex_mem_read,
  input  logic [4:0] ex_rd,
  input  logic       redirect_taken_ex,
  output logic       stall_if,
  output logic       stall_id,
  output logic       flush_ifid,
  output logic       flush_idex
);
  logic load_use;

  always_comb begin
    load_use = id_valid && ex_valid && ex_mem_read && (ex_rd != 5'd0) &&
               ((id_uses_rs1 && (ex_rd == id_rs1)) ||
                (id_uses_rs2 && (ex_rd == id_rs2)));

    stall_if   = load_use;
    stall_id   = load_use;
    flush_ifid = redirect_taken_ex;
    flush_idex = load_use || redirect_taken_ex;
  end
endmodule

