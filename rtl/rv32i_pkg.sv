package rv32i_pkg;
  typedef enum logic [3:0] {
    ALU_ADD  = 4'd0,
    ALU_SUB  = 4'd1,
    ALU_SLL  = 4'd2,
    ALU_SLT  = 4'd3,
    ALU_SLTU = 4'd4,
    ALU_XOR  = 4'd5,
    ALU_SRL  = 4'd6,
    ALU_SRA  = 4'd7,
    ALU_OR   = 4'd8,
    ALU_AND  = 4'd9
  } alu_op_e;

  typedef enum logic [2:0] {
    IMM_I = 3'd0,
    IMM_S = 3'd1,
    IMM_B = 3'd2,
    IMM_U = 3'd3,
    IMM_J = 3'd4,
    IMM_Z = 3'd5
  } imm_sel_e;

  typedef enum logic [1:0] {
    WB_ALU = 2'd0,
    WB_MEM = 2'd1,
    WB_PC4 = 2'd2,
    WB_IMM = 2'd3
  } wb_sel_e;

  typedef enum logic [2:0] {
    LOAD_NONE = 3'd0,
    LOAD_B    = 3'd1,
    LOAD_H    = 3'd2,
    LOAD_W    = 3'd3,
    LOAD_BU   = 3'd4,
    LOAD_HU   = 3'd5
  } load_type_e;

  typedef enum logic [1:0] {
    STORE_NONE = 2'd0,
    STORE_B    = 2'd1,
    STORE_H    = 2'd2,
    STORE_W    = 2'd3
  } store_type_e;

  typedef enum logic [1:0] {
    FWD_REG = 2'd0,
    FWD_EX  = 2'd1,
    FWD_WB  = 2'd2
  } fwd_sel_e;
endpackage

