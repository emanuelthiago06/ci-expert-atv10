// ----------------------------------------------------------------------------
// clk2_item
// ----------------------------------------------------------------------------
class clk2_item extends uvm_sequence_item;

  `uvm_object_utils(clk2_item)

  // TODO: campos (rand) e constraints

  function new(string name = "clk2_item");
    super.new(name);
  endfunction

  // TODO: implementar
  function string convert2string();
    return "";
  endfunction

endclass : clk2_item
