// minisoc_base_vseq - helpers shared by the virtual sequences
// Each helper starts an agent sequence on the right sequencer.
class minisoc_base_vseq extends uvm_sequence;

  `uvm_object_utils(minisoc_base_vseq)
  `uvm_declare_p_sequencer(minisoc_vsequencer)

  bit [1:0] pll_div = 2'b11;
  localparam int unsigned POLL_MAX = 2000;

  function new(string name = "minisoc_base_vseq");
    super.new(name);
  endfunction

  // reset pulse on rst_n
  task reset_dut(int unsigned width_ps);
    rst_pulse_seq rst_seq = rst_pulse_seq::type_id::create("rst_seq");
    rst_seq.pre_delay_ps = 1_000;
    rst_seq.width_ps     = width_ps;
    rst_seq.start(p_sequencer.rst_sqr);
  endtask

  task spi_wr(bit [5:0] addr, bit [31:0] data);
    spi_write_seq s = spi_write_seq::type_id::create("spi_wr");
    s.addr = addr;
    s.data = data;
    s.start(p_sequencer.spi_sqr);
  endtask

  task spi_rd(input bit [5:0] addr, output bit [31:0] data);
    spi_read_seq s = spi_read_seq::type_id::create("spi_rd");
    s.addr = addr;
    s.start(p_sequencer.spi_sqr);
    data = s.rdata;
  endtask

  task mem_wr(bit [9:0] addr, bit [31:0] data);
    mem_write_seq s = mem_write_seq::type_id::create("mem_wr");
    s.addr = addr;
    s.data = data;
    s.start(p_sequencer.mem_sqr);
  endtask

  task mem_rd(input bit [9:0] addr, output bit [31:0] data);
    mem_read_seq s = mem_read_seq::type_id::create("mem_rd");
    s.addr = addr;
    s.start(p_sequencer.mem_sqr);
    data = s.rdata;
  endtask

  // SYSTEM_CONTROL: [0] MEM_SEL_AES, [1] PLL_ENABLE, [3:2] PLL_DIV_SEL
  function bit [31:0] sys_ctrl(bit mem_sel_aes);
    return {28'b0, pll_div, 1'b1, mem_sel_aes};
  endfunction

  // AES_CONTROL: [0] START, [1] DECRYPT, [4:2] MODE
  function bit [31:0] aes_ctrl(aes_mode_e mode, bit dec, bit start);
    return {27'b0, 3'(mode), dec, start};
  endfunction

  // PLL on, waits for PLL_LOCKED
  task pll_bringup();
    bit [31:0]   status;
    int unsigned tries;

    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b0));
    do begin
      spi_rd(SPI_REG_SYSTEM_STATUS, status);
      tries++;
    end while (!status[0] && tries < POLL_MAX);

    if (!status[0])
      `uvm_fatal("AES_VSEQ", "PLL_LOCKED not seen")
    `uvm_info("AES_VSEQ", $sformatf("PLL locked after %0d poll(s)", tries), UVM_LOW)
  endtask

endclass : minisoc_base_vseq
