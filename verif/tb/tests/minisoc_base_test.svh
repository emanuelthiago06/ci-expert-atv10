// minisoc_base_test - creates the env, the other tests extend this class
class minisoc_base_test extends uvm_test;

  `uvm_component_utils(minisoc_base_test)

  minisoc_env     env;
  minisoc_env_cfg cfg;

  bit [1:0] pll_div = 2'b11;
  localparam int unsigned POLL_MAX = 2000;
  // global watchdog; long tests change it before calling super.build_phase()
  time test_timeout = 1ms;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    cfg = minisoc_env_cfg::type_id::create("cfg");

    // interfaces come from tb_top
    if (!uvm_config_db#(virtual clk_if)::get(this, "", "ref_clk_vif", cfg.ref_clk_cfg.vif))
      `uvm_fatal("NOVIF", "ref_clk_vif not found")
    if (!uvm_config_db#(virtual clk_if)::get(this, "", "mem_clk_vif", cfg.mem_clk_cfg.vif))
      `uvm_fatal("NOVIF", "mem_clk_vif not found")
    if (!uvm_config_db#(virtual clk_if)::get(this, "", "sys_clk_vif", cfg.sys_clk_cfg.vif))
      `uvm_fatal("NOVIF", "sys_clk_vif not found")
    if (!uvm_config_db#(virtual rst_if)::get(this, "", "rst_vif", cfg.rst_cfg.vif))
      `uvm_fatal("NOVIF", "rst_vif not found")
    if (!uvm_config_db#(virtual spi_if)::get(this, "", "spi_vif", cfg.spi_cfg.vif))
      `uvm_fatal("NOVIF", "spi_vif not found")
    if (!uvm_config_db#(virtual mem_if)::get(this, "", "mem_vif", cfg.mem_cfg.vif))
      `uvm_fatal("NOVIF", "mem_vif not found")

    uvm_config_db#(minisoc_env_cfg)::set(this, "env", "cfg", cfg);
    env = minisoc_env::type_id::create("env", this);

    // stop the simulation if something hangs
    uvm_top.set_timeout(test_timeout, 0);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    uvm_top.print_topology();
  endfunction

  // reset pulse on rst_n, used by all tests
  task reset_dut(int unsigned width_ps);
    rst_pulse_seq rst_seq;
    rst_seq = rst_pulse_seq::type_id::create("rst_seq");
    rst_seq.pre_delay_ps = 1_000;
    rst_seq.width_ps     = width_ps;
    rst_seq.start(env.rst_agt.sqr);
  endtask

  // --------------------------------------------------------------------------
  // PLL on (BlockGuide sec. 9, steps 8-9); it stays on for the whole test
  // --------------------------------------------------------------------------
  task pll_bringup();
    bit [31:0]   status;
    int unsigned tries;

    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b0));
    do begin
      spi_rd(SPI_REG_SYSTEM_STATUS, status);
      tries++;
    end while (!status[0] && tries < POLL_MAX);

    if (!status[0])
      `uvm_fatal("AES_TEST", "PLL_LOCKED not seen")
    `uvm_info("AES_TEST", $sformatf("PLL locked after %0d poll(s)", tries), UVM_LOW)
  endtask

  // --------------------------------------------------------------------------
  // register values
  // --------------------------------------------------------------------------
  // SYSTEM_CONTROL: [0] MEM_SEL_AES, [1] PLL_ENABLE, [3:2] PLL_DIV_SEL
  function bit [31:0] sys_ctrl(bit mem_sel_aes);
    return {28'b0, pll_div, 1'b1, mem_sel_aes};
  endfunction

  // AES_CONTROL: [0] START, [1] DECRYPT, [4:2] MODE
  function bit [31:0] aes_ctrl(aes_mode_e mode, bit dec, bit start);
    return {27'b0, 3'(mode), dec, start};
  endfunction

  // --------------------------------------------------------------------------
  // bus helpers (sequences from spi_seq_lib / mem_seq_lib)
  // --------------------------------------------------------------------------
  task spi_wr(bit [5:0] addr, bit [31:0] data);
    spi_write_seq s = spi_write_seq::type_id::create("spi_wr");
    s.addr = addr;
    s.data = data;
    s.start(env.spi_agt.sqr);
  endtask

  task spi_rd(input bit [5:0] addr, output bit [31:0] data);
    spi_read_seq s = spi_read_seq::type_id::create("spi_rd");
    s.addr = addr;
    s.start(env.spi_agt.sqr);
    data = s.rdata;
  endtask

  task mem_wr(bit [9:0] addr, bit [31:0] data);
    mem_write_seq s = mem_write_seq::type_id::create("mem_wr");
    s.addr = addr;
    s.data = data;
    s.start(env.mem_agt.sqr);
  endtask

  task mem_rd(input bit [9:0] addr, output bit [31:0] data);
    mem_read_seq s = mem_read_seq::type_id::create("mem_rd");
    s.addr = addr;
    s.start(env.mem_agt.sqr);
    data = s.rdata;
  endtask

  function void report_phase(uvm_phase phase);
    uvm_report_server srv = uvm_report_server::get_server();

    if (srv.get_severity_count(UVM_ERROR) == 0 && srv.get_severity_count(UVM_FATAL) == 0)
      `uvm_info("RESULT", "*** TEST PASSED ***", UVM_NONE)
    else
      `uvm_info("RESULT", "*** TEST FAILED ***", UVM_NONE)
  endfunction

endclass : minisoc_base_test
