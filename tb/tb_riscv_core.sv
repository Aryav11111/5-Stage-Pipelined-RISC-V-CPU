module tb_riscv_core;
  localparam int MEM_WORDS = 4096;
  localparam logic [31:0] NOP = 32'h0000_0013;
  localparam logic [31:0] TOHOST_ADDR = 32'h1000_0000;

  logic clk;
  logic rst_n;

  logic [31:0] imem_addr;
  logic [31:0] imem_rdata;
  logic [31:0] dmem_addr;
  logic [31:0] dmem_wdata;
  logic [3:0]  dmem_wstrb;
  logic        dmem_we;
  logic [31:0] dmem_rdata;
  logic        debug_valid_wb;
  logic [31:0] debug_pc_wb;
  logic [31:0] debug_instr_wb;

  logic [31:0] imem [0:MEM_WORDS-1];
  logic [31:0] dmem [0:MEM_WORDS-1];

  string program;
  int max_cycles;
  int cycle_count;
  integer i;

  riscv_core dut (
    .clk(clk),
    .rst_n(rst_n),
    .imem_addr(imem_addr),
    .imem_rdata(imem_rdata),
    .dmem_addr(dmem_addr),
    .dmem_wdata(dmem_wdata),
    .dmem_wstrb(dmem_wstrb),
    .dmem_we(dmem_we),
    .dmem_rdata(dmem_rdata),
    .debug_valid_wb(debug_valid_wb),
    .debug_pc_wb(debug_pc_wb),
    .debug_instr_wb(debug_instr_wb)
  );

  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  initial begin
    rst_n = 1'b0;
    cycle_count = 0;

    for (i = 0; i < MEM_WORDS; i = i + 1) begin
      imem[i] = NOP;
      dmem[i] = 32'h0000_0000;
    end

    program = "tests/hex/arithmetic.hex";
    if (!$value$plusargs("PROGRAM=%s", program)) begin
      $display("No +PROGRAM supplied, defaulting to %s", program);
    end
    if (!$value$plusargs("MAX_CYCLES=%d", max_cycles)) begin
      max_cycles = 1000;
    end

    $display("Loading program: %s", program);
    $readmemh(program, imem);

    repeat (4) @(posedge clk);
    rst_n = 1'b1;
  end

  assign imem_rdata = (imem_addr[31:2] < MEM_WORDS) ? imem[imem_addr[31:2]] : NOP;
  assign dmem_rdata = (dmem_addr[31:2] < MEM_WORDS) ? dmem[dmem_addr[31:2]] : 32'h0000_0000;

  always_ff @(posedge clk) begin
    if (dmem_we && (dmem_addr[31:2] < MEM_WORDS)) begin
      for (int byte_idx = 0; byte_idx < 4; byte_idx++) begin
        if (dmem_wstrb[byte_idx]) begin
          dmem[dmem_addr[31:2]][8 * byte_idx +: 8] <= dmem_wdata[8 * byte_idx +: 8];
        end
      end
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      cycle_count <= 0;
    end else begin
      cycle_count <= cycle_count + 1;

      if (dmem_we && (dmem_addr == TOHOST_ADDR)) begin
        if (dmem_wdata == 32'd1) begin
          $display("PASS: %s after %0d cycles", program, cycle_count);
          $finish;
        end else begin
          $fatal(1, "FAIL: %s wrote 0x%08x to tohost after %0d cycles", program, dmem_wdata, cycle_count);
        end
      end

      if (cycle_count >= max_cycles) begin
        $fatal(1, "TIMEOUT: %s exceeded %0d cycles", program, max_cycles);
      end
    end
  end
endmodule
