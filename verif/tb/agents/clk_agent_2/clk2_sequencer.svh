// ----------------------------------------------------------------------------
// clk2_sequencer
// ----------------------------------------------------------------------------
class clk2_sequencer extends uvm_sequencer #(clk2_item);

  `uvm_component_utils(clk2_sequencer)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

endclass : clk2_sequencer
