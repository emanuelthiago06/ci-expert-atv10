class minisoc_aes_test extends minisoc_base_test;

  `uvm_component_utils(minisoc_aes_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    test_timeout = 200ms;
    super.build_phase(phase);
    cfg.enable_refmod = 1;
  endfunction

  task run_phase(uvm_phase phase);
    minisoc_aes_vseq vseq = minisoc_aes_vseq::type_id::create("vseq");

    phase.raise_objection(this);
    vseq.start(env.vsqr);
    phase.drop_objection(this);
  endtask

endclass : minisoc_aes_test
