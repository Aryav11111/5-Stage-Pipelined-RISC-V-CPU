module riscv_core #(
  parameter logic [31:0] RESET_PC = 32'h0000_0000
) (
  input  logic        clk,
  input  logic        rst_n,

  output logic [31:0] imem_addr,
  input  logic [31:0] imem_rdata,

  output logic [31:0] dmem_addr,
  output logic [31:0] dmem_wdata,
  output logic [3:0]  dmem_wstrb,
  output logic        dmem_we,
  input  logic [31:0] dmem_rdata,

  output logic        debug_valid_wb,
  output logic [31:0] debug_pc_wb,
  output logic [31:0] debug_instr_wb
);
  import rv32i_pkg::*;

  typedef struct packed {
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc4;
    logic [31:0] instr;
  } ifid_t;

  typedef struct packed {
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc4;
    logic [31:0] instr;
    logic [31:0] rs1_data;
    logic [31:0] rs2_data;
    logic [31:0] imm;
    logic [4:0]  rs1_addr;
    logic [4:0]  rs2_addr;
    logic [4:0]  rd_addr;
    logic [2:0]  funct3;
    logic [6:0]  opcode;
    logic        reg_write;
    logic        mem_read;
    logic        mem_write;
    logic        branch;
    logic        jump;
    logic        jalr;
    logic        alu_src_a_pc;
    logic        alu_src_b_imm;
    wb_sel_e     wb_sel;
    load_type_e  load_type;
    store_type_e store_type;
    alu_op_e     alu_op;
  } idex_t;

  typedef struct packed {
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc4;
    logic [31:0] instr;
    logic [31:0] alu_result;
    logic [31:0] store_data;
    logic [31:0] imm;
    logic [4:0]  rd_addr;
    logic [2:0]  funct3;
    logic        reg_write;
    logic        mem_read;
    logic        mem_write;
    wb_sel_e     wb_sel;
    load_type_e  load_type;
    store_type_e store_type;
  } exmem_t;

  typedef struct packed {
    logic        valid;
    logic [31:0] pc;
    logic [31:0] pc4;
    logic [31:0] instr;
    logic [31:0] alu_result;
    logic [31:0] mem_data;
    logic [31:0] imm;
    logic [4:0]  rd_addr;
    logic        reg_write;
    wb_sel_e     wb_sel;
  } memwb_t;

  logic [31:0] pc_q;
  ifid_t ifid_q;
  idex_t idex_q;
  exmem_t exmem_q;
  memwb_t memwb_q;

  logic [4:0] id_rs1;
  logic [4:0] id_rs2;
  logic [4:0] id_rd;
  logic [6:0] id_opcode;
  logic [2:0] id_funct3;
  logic [6:0] id_funct7;

  logic id_reg_write;
  logic id_mem_read;
  logic id_mem_write;
  logic id_branch;
  logic id_jump;
  logic id_jalr;
  logic id_alu_src_a_pc;
  logic id_alu_src_b_imm;
  logic id_uses_rs1;
  logic id_uses_rs2;
  logic id_illegal;
  imm_sel_e id_imm_sel;
  wb_sel_e id_wb_sel;
  load_type_e id_load_type;
  store_type_e id_store_type;
  alu_op_e id_alu_op;
  logic [31:0] id_imm;
  logic [31:0] rf_rdata1;
  logic [31:0] rf_rdata2;

  logic stall_if;
  logic stall_id;
  logic flush_ifid;
  logic flush_idex;

  fwd_sel_e forward_a_sel;
  fwd_sel_e forward_b_sel;
  logic [31:0] ex_forward_data;
  logic [31:0] wb_data;
  logic [31:0] ex_rs1_value;
  logic [31:0] ex_rs2_value;
  logic [31:0] alu_operand_a;
  logic [31:0] alu_operand_b;
  logic [31:0] alu_result;
  logic branch_condition;
  logic redirect_taken_ex;
  logic [31:0] redirect_pc_ex;

  logic [31:0] mem_load_data;
  logic [31:0] shifted_load_word;
  logic [7:0]  load_byte;
  logic [15:0] load_half;

  assign imem_addr = pc_q;

  assign id_rs1    = ifid_q.instr[19:15];
  assign id_rs2    = ifid_q.instr[24:20];
  assign id_rd     = ifid_q.instr[11:7];
  assign id_opcode = ifid_q.instr[6:0];
  assign id_funct3 = ifid_q.instr[14:12];
  assign id_funct7 = ifid_q.instr[31:25];

  control_unit control_i (
    .opcode(id_opcode),
    .funct3(id_funct3),
    .reg_write(id_reg_write),
    .mem_read(id_mem_read),
    .mem_write(id_mem_write),
    .branch(id_branch),
    .jump(id_jump),
    .jalr(id_jalr),
    .alu_src_a_pc(id_alu_src_a_pc),
    .alu_src_b_imm(id_alu_src_b_imm),
    .uses_rs1(id_uses_rs1),
    .uses_rs2(id_uses_rs2),
    .imm_sel(id_imm_sel),
    .wb_sel(id_wb_sel),
    .load_type(id_load_type),
    .store_type(id_store_type),
    .illegal(id_illegal)
  );

  alu_control alu_control_i (
    .opcode(id_opcode),
    .funct3(id_funct3),
    .funct7(id_funct7),
    .alu_op(id_alu_op)
  );

  imm_gen imm_gen_i (
    .instr(ifid_q.instr),
    .imm_sel(id_imm_sel),
    .imm(id_imm)
  );

  reg_file reg_file_i (
    .clk(clk),
    .rst_n(rst_n),
    .we(memwb_q.valid && memwb_q.reg_write),
    .waddr(memwb_q.rd_addr),
    .wdata(wb_data),
    .raddr1(id_rs1),
    .raddr2(id_rs2),
    .rdata1(rf_rdata1),
    .rdata2(rf_rdata2)
  );

  hazard_unit hazard_unit_i (
    .id_valid(ifid_q.valid),
    .id_rs1(id_rs1),
    .id_rs2(id_rs2),
    .id_uses_rs1(id_uses_rs1),
    .id_uses_rs2(id_uses_rs2),
    .ex_valid(idex_q.valid),
    .ex_mem_read(idex_q.mem_read),
    .ex_rd(idex_q.rd_addr),
    .redirect_taken_ex(redirect_taken_ex),
    .stall_if(stall_if),
    .stall_id(stall_id),
    .flush_ifid(flush_ifid),
    .flush_idex(flush_idex)
  );

  forwarding_unit forwarding_unit_i (
    .ex_rs1(idex_q.rs1_addr),
    .ex_rs2(idex_q.rs2_addr),
    .mem_valid(exmem_q.valid),
    .mem_reg_write(exmem_q.reg_write),
    .mem_mem_read(exmem_q.mem_read),
    .mem_rd(exmem_q.rd_addr),
    .wb_valid(memwb_q.valid),
    .wb_reg_write(memwb_q.reg_write),
    .wb_rd(memwb_q.rd_addr),
    .forward_a(forward_a_sel),
    .forward_b(forward_b_sel)
  );

  always_comb begin
    unique case (exmem_q.wb_sel)
      WB_PC4: ex_forward_data = exmem_q.pc4;
      WB_IMM: ex_forward_data = exmem_q.imm;
      default: ex_forward_data = exmem_q.alu_result;
    endcase
  end

  always_comb begin
    unique case (forward_a_sel)
      FWD_EX:  ex_rs1_value = ex_forward_data;
      FWD_WB:  ex_rs1_value = wb_data;
      default: ex_rs1_value = idex_q.rs1_data;
    endcase

    unique case (forward_b_sel)
      FWD_EX:  ex_rs2_value = ex_forward_data;
      FWD_WB:  ex_rs2_value = wb_data;
      default: ex_rs2_value = idex_q.rs2_data;
    endcase
  end

  assign alu_operand_a = idex_q.alu_src_a_pc ? idex_q.pc : ex_rs1_value;
  assign alu_operand_b = idex_q.alu_src_b_imm ? idex_q.imm : ex_rs2_value;

  alu alu_i (
    .a(alu_operand_a),
    .b(alu_operand_b),
    .op(idex_q.alu_op),
    .result(alu_result)
  );

  branch_unit branch_unit_i (
    .rs1(ex_rs1_value),
    .rs2(ex_rs2_value),
    .funct3(idex_q.funct3),
    .taken(branch_condition)
  );

  always_comb begin
    redirect_taken_ex = idex_q.valid && (idex_q.jump || (idex_q.branch && branch_condition));
    if (idex_q.jalr) begin
      redirect_pc_ex = (ex_rs1_value + idex_q.imm) & 32'hffff_fffe;
    end else begin
      redirect_pc_ex = idex_q.pc + idex_q.imm;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pc_q <= RESET_PC;
    end else if (!stall_if) begin
      pc_q <= redirect_taken_ex ? redirect_pc_ex : (pc_q + 32'd4);
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      ifid_q <= '0;
    end else if (flush_ifid) begin
      ifid_q <= '0;
    end else if (!stall_id) begin
      ifid_q.valid <= 1'b1;
      ifid_q.pc    <= pc_q;
      ifid_q.pc4   <= pc_q + 32'd4;
      ifid_q.instr <= imem_rdata;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      idex_q <= '0;
    end else if (flush_idex) begin
      idex_q <= '0;
    end else begin
      idex_q.valid         <= ifid_q.valid && !id_illegal;
      idex_q.pc            <= ifid_q.pc;
      idex_q.pc4           <= ifid_q.pc4;
      idex_q.instr         <= ifid_q.instr;
      idex_q.rs1_data      <= rf_rdata1;
      idex_q.rs2_data      <= rf_rdata2;
      idex_q.imm           <= id_imm;
      idex_q.rs1_addr      <= id_rs1;
      idex_q.rs2_addr      <= id_rs2;
      idex_q.rd_addr       <= id_rd;
      idex_q.funct3        <= id_funct3;
      idex_q.opcode        <= id_opcode;
      idex_q.reg_write     <= id_reg_write;
      idex_q.mem_read      <= id_mem_read;
      idex_q.mem_write     <= id_mem_write;
      idex_q.branch        <= id_branch;
      idex_q.jump          <= id_jump;
      idex_q.jalr          <= id_jalr;
      idex_q.alu_src_a_pc  <= id_alu_src_a_pc;
      idex_q.alu_src_b_imm <= id_alu_src_b_imm;
      idex_q.wb_sel        <= id_wb_sel;
      idex_q.load_type     <= id_load_type;
      idex_q.store_type    <= id_store_type;
      idex_q.alu_op        <= id_alu_op;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      exmem_q <= '0;
    end else begin
      exmem_q.valid       <= idex_q.valid;
      exmem_q.pc          <= idex_q.pc;
      exmem_q.pc4         <= idex_q.pc4;
      exmem_q.instr       <= idex_q.instr;
      exmem_q.alu_result  <= alu_result;
      exmem_q.store_data  <= ex_rs2_value;
      exmem_q.imm         <= idex_q.imm;
      exmem_q.rd_addr     <= idex_q.rd_addr;
      exmem_q.funct3      <= idex_q.funct3;
      exmem_q.reg_write   <= idex_q.reg_write;
      exmem_q.mem_read    <= idex_q.mem_read;
      exmem_q.mem_write   <= idex_q.mem_write;
      exmem_q.wb_sel      <= idex_q.wb_sel;
      exmem_q.load_type   <= idex_q.load_type;
      exmem_q.store_type  <= idex_q.store_type;
    end
  end

  assign dmem_addr = exmem_q.alu_result;
  assign dmem_we   = exmem_q.valid && exmem_q.mem_write;

  always_comb begin
    dmem_wstrb = 4'b0000;
    dmem_wdata = 32'h0000_0000;

    unique case (exmem_q.store_type)
      STORE_B: begin
        dmem_wstrb = 4'b0001 << exmem_q.alu_result[1:0];
        dmem_wdata = {24'h000000, exmem_q.store_data[7:0]} << (8 * exmem_q.alu_result[1:0]);
      end

      STORE_H: begin
        dmem_wstrb = exmem_q.alu_result[1] ? 4'b1100 : 4'b0011;
        dmem_wdata = exmem_q.alu_result[1] ? {exmem_q.store_data[15:0], 16'h0000}
                                            : {16'h0000, exmem_q.store_data[15:0]};
      end

      STORE_W: begin
        dmem_wstrb = 4'b1111;
        dmem_wdata = exmem_q.store_data;
      end

      default: begin
        dmem_wstrb = 4'b0000;
        dmem_wdata = 32'h0000_0000;
      end
    endcase
  end

  always_comb begin
    shifted_load_word = dmem_rdata >> (8 * exmem_q.alu_result[1:0]);
    load_byte = shifted_load_word[7:0];
    load_half = exmem_q.alu_result[1] ? dmem_rdata[31:16] : dmem_rdata[15:0];

    unique case (exmem_q.load_type)
      LOAD_B:  mem_load_data = {{24{load_byte[7]}}, load_byte};
      LOAD_H:  mem_load_data = {{16{load_half[15]}}, load_half};
      LOAD_W:  mem_load_data = dmem_rdata;
      LOAD_BU: mem_load_data = {24'h000000, load_byte};
      LOAD_HU: mem_load_data = {16'h0000, load_half};
      default: mem_load_data = 32'h0000_0000;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      memwb_q <= '0;
    end else begin
      memwb_q.valid      <= exmem_q.valid;
      memwb_q.pc         <= exmem_q.pc;
      memwb_q.pc4        <= exmem_q.pc4;
      memwb_q.instr      <= exmem_q.instr;
      memwb_q.alu_result <= exmem_q.alu_result;
      memwb_q.mem_data   <= mem_load_data;
      memwb_q.imm        <= exmem_q.imm;
      memwb_q.rd_addr    <= exmem_q.rd_addr;
      memwb_q.reg_write  <= exmem_q.reg_write;
      memwb_q.wb_sel     <= exmem_q.wb_sel;
    end
  end

  always_comb begin
    unique case (memwb_q.wb_sel)
      WB_ALU:  wb_data = memwb_q.alu_result;
      WB_MEM:  wb_data = memwb_q.mem_data;
      WB_PC4:  wb_data = memwb_q.pc4;
      WB_IMM:  wb_data = memwb_q.imm;
      default: wb_data = 32'h0000_0000;
    endcase
  end

  assign debug_valid_wb = memwb_q.valid;
  assign debug_pc_wb    = memwb_q.pc;
  assign debug_instr_wb = memwb_q.instr;
endmodule
