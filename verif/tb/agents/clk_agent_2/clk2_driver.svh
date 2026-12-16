// ----------------------------------------------------------------------------
// clk2_driver
// ----------------------------------------------------------------------------
class clk2_driver extends uvm_driver #(clk2_item);

  `uvm_component_utils(clk2_driver)

  clk2_agent_cfg  cfg;
  virtual clk2_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // TODO: pegar cfg do config_db e vif
  endfunction

  task run_phase(uvm_phase phase);
    // TODO: loop get_next_item / item_done
  endtask

endclass : clk2_driver
