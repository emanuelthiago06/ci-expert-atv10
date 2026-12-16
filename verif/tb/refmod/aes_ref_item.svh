// aes_ref_item - one AES operation as predicted by aes_refmod
//   Published on aes_refmod.ap every time an accepted START is seen.
//   din[i] / dout[i] are block i (words mem[4i..4i+3], mem[4i] = bits [127:96]).
class aes_ref_item extends uvm_sequence_item;

  // configuration captured at START
  bit [127:0] key;
  bit [127:0] iv;
  bit [63:0]  counter;
  bit [2:0]   mode;         // raw AES_CONTROL.MODE (6/7 are invalid)
  bit         decrypt;
  bit [8:0]   num_blocks;   // raw NUM_BLOCKS (0 or > 256 is invalid)

  // expected result
  bit         error;        // expected AES_STATUS.ERROR
  bit [8:0]   blocks_done;  // expected AES_STATUS.BLOCKS_DONE
  bit [127:0] din[];        // blocks read by the AES (memory before)
  bit [127:0] dout[];       // expected blocks written back (memory after)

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
    return $sformatf("%s %s blocks=%0d error=%0b key=%032h iv=%032h counter=%016h",
                     mode_name(), decrypt ? "DECRYPT" : "ENCRYPT", num_blocks, error,
                     key, iv, counter);
  endfunction

endclass : aes_ref_item
