// ----------------------------------------------------------------------------
// clk2_agent_cfg
// ----------------------------------------------------------------------------
class clk2_agent_cfg extends uvm_object;

  `uvm_object_utils(clk2_agent_cfg)

  virtual clk2_if vif;

  uvm_active_passive_enum is_active = UVM_ACTIVE;

  // TODO: parametros de configuracao

  function new(string name = "clk2_agent_cfg");
    super.new(name);
  endfunction

endclass : clk2_agent_cfg
