
class aes_ref_item extends uvm_sequence_item;

  bit [127:0] key;
  bit [127:0] iv;
  bit [63:0]  counter;
  bit [2:0]   mode;         
  bit         decrypt;
  bit [8:0]   num_blocks;   

  bit [8:0]   blocks_done;  
  bit [127:0] din[];        
  bit [127:0] dout[];       
  `uvm_object_utils(aes_ref_item)

  function new(string name = "aes_ref_item");
    super.new(name);
  endfunction

  function string mode_name();
    case (mode)
      0: return "ECB";
      1: return "CBC";
      2: return "PCBC";
      3: return "CFB";
      4: return "OFB";
      5: return "CTR";
      default: return $sformatf("INVALID(%0d)", mode);
    endcase
  endfunction

  function string convert2string();
    return $sformatf("%s %s blocks=%0d key=%032h iv=%032h counter=%016h",
                     mode_name(), decrypt ? "DECRYPT" : "ENCRYPT", num_blocks,
                     key, iv, counter);
  endfunction

endclass : aes_ref_item
