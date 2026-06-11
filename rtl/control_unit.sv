module control_unit (
  input  logic [6:0]              opcode,
  input  logic [2:0]              funct3,
  output logic                    reg_write,
  output logic                    mem_read,
  output logic                    mem_write,
  output logic                    branch,
  output logic                    jump,
  output logic                    jalr,
  output logic                    alu_src_a_pc,
  output logic                    alu_src_b_imm,
  output logic                    uses_rs1,
  output logic                    uses_rs2,
  output rv32i_pkg::imm_sel_e     imm_sel,
  output rv32i_pkg::wb_sel_e      wb_sel,
  output rv32i_pkg::load_type_e   load_type,
  output rv32i_pkg::store_type_e  store_type,
  output logic                    illegal
);
  localparam logic [6:0] OPCODE_LOAD   = 7'b0000011;
  localparam logic [6:0] OPCODE_STORE  = 7'b0100011;
  localparam logic [6:0] OPCODE_BRANCH = 7'b1100011;
  localparam logic [6:0] OPCODE_JALR   = 7'b1100111;
  localparam logic [6:0] OPCODE_JAL    = 7'b1101111;
  localparam logic [6:0] OPCODE_LUI    = 7'b0110111;
  localparam logic [6:0] OPCODE_AUIPC  = 7'b0010111;
  localparam logic [6:0] OPCODE_OP_IMM = 7'b0010011;
  localparam logic [6:0] OPCODE_OP     = 7'b0110011;
  localparam logic [6:0] OPCODE_FENCE  = 7'b0001111;

  always_comb begin
    reg_write    = 1'b0;
    mem_read     = 1'b0;
    mem_write    = 1'b0;
    branch       = 1'b0;
    jump         = 1'b0;
    jalr         = 1'b0;
    alu_src_a_pc = 1'b0;
    alu_src_b_imm = 1'b0;
    uses_rs1     = 1'b0;
    uses_rs2     = 1'b0;
    imm_sel      = rv32i_pkg::IMM_Z;
    wb_sel       = rv32i_pkg::WB_ALU;
    load_type    = rv32i_pkg::LOAD_NONE;
    store_type   = rv32i_pkg::STORE_NONE;
    illegal      = 1'b0;

    unique case (opcode)
      OPCODE_OP: begin
        reg_write = 1'b1;
        uses_rs1  = 1'b1;
        uses_rs2  = 1'b1;
        wb_sel    = rv32i_pkg::WB_ALU;
      end

      OPCODE_OP_IMM: begin
        reg_write     = 1'b1;
        alu_src_b_imm = 1'b1;
        uses_rs1      = 1'b1;
        imm_sel       = rv32i_pkg::IMM_I;
        wb_sel        = rv32i_pkg::WB_ALU;
      end

      OPCODE_LOAD: begin
        reg_write     = 1'b1;
        mem_read      = 1'b1;
        alu_src_b_imm = 1'b1;
        uses_rs1      = 1'b1;
        imm_sel       = rv32i_pkg::IMM_I;
        wb_sel        = rv32i_pkg::WB_MEM;

        unique case (funct3)
          3'b000: load_type = rv32i_pkg::LOAD_B;
          3'b001: load_type = rv32i_pkg::LOAD_H;
          3'b010: load_type = rv32i_pkg::LOAD_W;
          3'b100: load_type = rv32i_pkg::LOAD_BU;
          3'b101: load_type = rv32i_pkg::LOAD_HU;
          default: begin
            load_type = rv32i_pkg::LOAD_NONE;
            illegal = 1'b1;
          end
        endcase
      end

      OPCODE_STORE: begin
        mem_write     = 1'b1;
        alu_src_b_imm = 1'b1;
        uses_rs1      = 1'b1;
        uses_rs2      = 1'b1;
        imm_sel       = rv32i_pkg::IMM_S;

        unique case (funct3)
          3'b000: store_type = rv32i_pkg::STORE_B;
          3'b001: store_type = rv32i_pkg::STORE_H;
          3'b010: store_type = rv32i_pkg::STORE_W;
          default: begin
            store_type = rv32i_pkg::STORE_NONE;
            illegal = 1'b1;
          end
        endcase
      end

      OPCODE_BRANCH: begin
        branch   = 1'b1;
        uses_rs1 = 1'b1;
        uses_rs2 = 1'b1;
        imm_sel  = rv32i_pkg::IMM_B;
      end

      OPCODE_JAL: begin
        reg_write = 1'b1;
        jump      = 1'b1;
        imm_sel   = rv32i_pkg::IMM_J;
        wb_sel    = rv32i_pkg::WB_PC4;
      end

      OPCODE_JALR: begin
        reg_write     = 1'b1;
        jump          = 1'b1;
        jalr          = 1'b1;
        alu_src_b_imm = 1'b1;
        uses_rs1      = 1'b1;
        imm_sel       = rv32i_pkg::IMM_I;
        wb_sel        = rv32i_pkg::WB_PC4;
      end

      OPCODE_LUI: begin
        reg_write = 1'b1;
        imm_sel   = rv32i_pkg::IMM_U;
        wb_sel    = rv32i_pkg::WB_IMM;
      end

      OPCODE_AUIPC: begin
        reg_write    = 1'b1;
        alu_src_a_pc = 1'b1;
        alu_src_b_imm = 1'b1;
        imm_sel      = rv32i_pkg::IMM_U;
        wb_sel       = rv32i_pkg::WB_ALU;
      end

      OPCODE_FENCE: begin
        illegal = 1'b0;
      end

      default: begin
        illegal = 1'b1;
      end
    endcase
  end
endmodule
