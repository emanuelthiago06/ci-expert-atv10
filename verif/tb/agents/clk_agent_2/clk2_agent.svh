// ----------------------------------------------------------------------------
// clk2_agent
// ----------------------------------------------------------------------------
class clk2_agent extends uvm_agent;

  `uvm_component_utils(clk2_agent)

  clk2_agent_cfg cfg;

  clk2_sequencer sqr;
  clk2_driver    drv;
  clk2_monitor   mon;

  uvm_analysis_port #(clk2_item) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // TODO: pegar cfg, repassar para os filhos, criar mon / sqr / drv
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // TODO: conectar ap e drv <-> sqr
  endfunction

endclass : clk2_agent
