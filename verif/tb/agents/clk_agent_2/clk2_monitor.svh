// ----------------------------------------------------------------------------
// clk2_monitor
// ----------------------------------------------------------------------------
class clk2_monitor extends uvm_monitor;

  `uvm_component_utils(clk2_monitor)

  clk2_agent_cfg  cfg;
  virtual clk2_if vif;

  uvm_analysis_port #(clk2_item) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    // TODO: pegar cfg do config_db e vif
  endfunction

  task run_phase(uvm_phase phase);
    // TODO: observar o vif e publicar itens no ap
  endtask

endclass : clk2_monitor
