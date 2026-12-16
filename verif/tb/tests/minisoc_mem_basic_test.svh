class minisoc_mem_basic_test extends minisoc_base_test;

  `uvm_component_utils(minisoc_mem_basic_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    reset_dut(10_000);
    #50ns;

    for (int i = 0; i < 8; i++)
      mem_write(i, 32'hA5A5_0000 + i);
    mem_write(10'h3FF, 32'hDEAD_BEEF);

    for (int i = 0; i < 8; i++)
      check_mem(i, 32'hA5A5_0000 + i);
    check_mem(10'h3FF, 32'hDEAD_BEEF);

    #100ns;
    phase.drop_objection(this);
  endtask

  task mem_write(bit [9:0] addr, bit [31:0] data);
    mem_write_seq wr_seq;
    wr_seq = mem_write_seq::type_id::create("wr_seq");
    wr_seq.addr = addr;
    wr_seq.data = data;
    wr_seq.start(env.mem_agt.sqr);
  endtask

  task check_mem(bit [9:0] addr, bit [31:0] expected);
    mem_read_seq rd_seq;
    rd_seq = mem_read_seq::type_id::create("rd_seq");
    rd_seq.addr = addr;
    rd_seq.start(env.mem_agt.sqr);

  endtask

endclass : minisoc_mem_basic_test
