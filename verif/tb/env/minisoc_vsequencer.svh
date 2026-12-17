
class minisoc_vsequencer extends uvm_sequencer;

  `uvm_component_utils(minisoc_vsequencer)

  clk_sequencer ref_clk_sqr;
  clk_sequencer mem_clk_sqr;   // sys_clk is passive, so it has no sequencer
  rst_sequencer rst_sqr;
  spi_sequencer spi_sqr;
  mem_sequencer mem_sqr;

  aes_refmod refmod;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

endclass : minisoc_vsequencer
