// T-SPI-BASIC: check register access after reset.
class minisoc_spi_basic_test extends minisoc_base_test;

  `uvm_component_utils(minisoc_spi_basic_test)

  bit [31:0] KEY_TEST_VALUE_2 = 32'h0001_0100;
  bit [31:0] KEY_TEST_VALUE = 32'hDEAD_BEEF;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    reset_dut(10_000);
    #50ns;

    write_reg(SPI_REG_KEY0, KEY_TEST_VALUE);
    check_reg(SPI_REG_KEY0, KEY_TEST_VALUE);

    write_reg(SPI_REG_VERSION, 32'hFFFF_FFFF);
    check_reg(SPI_REG_VERSION, KEY_TEST_VALUE_2);

    #100ns;
    phase.drop_objection(this);
  endtask

  task write_reg(bit [5:0] addr, bit [31:0] data);
    spi_write_seq write_seq;
    write_seq = spi_write_seq::type_id::create("wr_seq");
    write_seq.addr = addr;
    write_seq.data = data;
    write_seq.start(env.spi_agt.sqr);
  endtask

  task check_reg(bit [5:0] addr, bit [31:0] expected);
    spi_read_seq read_seq;
    read_seq = spi_read_seq::type_id::create("rd_seq");
    read_seq.addr = addr;
    read_seq.start(env.spi_agt.sqr);

  endtask

endclass : minisoc_spi_basic_test
