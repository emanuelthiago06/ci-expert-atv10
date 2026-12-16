// ----------------------------------------------------------------------------
// clk2 sequences
// ----------------------------------------------------------------------------

class clk2_base_seq extends uvm_sequence #(clk2_item);

  `uvm_object_utils(clk2_base_seq)

  function new(string name = "clk2_base_seq");
    super.new(name);
  endfunction

  task body();
    // TODO
  endtask

endclass : clk2_base_seq
