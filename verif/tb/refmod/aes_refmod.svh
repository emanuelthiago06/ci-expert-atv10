// ----------------------------------------------------------------------------
// aes_refmod - AES reference model of the MiniSoC
//
// Inputs (TLM):
//   spi_fifo : uvm_tlm_analysis_fifo   <- spi_agt.mon.ap  (register writes/reads)
//   mem_imp  : uvm_analysis_imp (_mem) <- mem_agt.mon.ap  (external memory writes)
//
// Output (TLM):
//   ap       : uvm_analysis_port #(aes_ref_item), one item per accepted START
//              (expected blocks), ready for a future scoreboard.
//
// How it works:
//   - keeps a mirror of the SPI registers (KEY, IV, COUNTER, NUM_BLOCKS,
//     AES_CONTROL, SYSTEM_CONTROL) from the SPI write frames;
//   - keeps a shadow of the 1024 x 32 memory from the external memory writes;
//   - on a write to AES_CONTROL with START = 1 it computes the N expected
//     blocks with the chaining of each mode (same as minisoc_aes_top.sv),
//     calling the C++ model (Crypto++) one block at a time via aes_block();
//   - the result is written back to the shadow memory (the DUT works in place),
//     so an encrypt followed by a decrypt is also predicted.
//
// Why two different TLM styles:
//   - memory: analysis_imp -> write() runs at once, so the shadow memory is
//     always up to date before the START frame is processed;
//   - SPI   : analysis FIFO -> decouples the monitor from the (heavier)
//     prediction, done in run_phase.
//
// DUT rules mirrored (BlockGuide sec. 6, 7, 8 and minisoc_spi.sv / minisoc_top.sv):
//   - configuration writes are ignored while the AES is busy;
//   - START is only accepted with MEM_SEL_AES = 1 and the PLL locked;
//   - NUM_BLOCKS = 0 or > 256, or MODE > 5 -> ERROR, memory not changed;
//   - external memory writes only reach the RAM with MEM_SEL_AES = 0.
// ----------------------------------------------------------------------------

`uvm_analysis_imp_decl(_mem)

class aes_refmod extends uvm_component;

  `uvm_component_utils(aes_refmod)

  // TLM
  uvm_tlm_analysis_fifo #(spi_item)            spi_fifo;
  uvm_analysis_imp_mem  #(mem_item, aes_refmod) mem_imp;
  uvm_analysis_port     #(aes_ref_item)        ap;

  // register mirror (reset values from minisoc_spi.sv)
  bit [127:0] key;
  bit [127:0] iv;
  bit [63:0]  counter;
  bit [8:0]   num_blocks  = 9'd1;
  bit [2:0]   mode;
  bit         decrypt;
  bit         mem_sel_aes;
  bit         pll_enable;
  bit [1:0]   pll_div_sel = 2'b11;

  // state seen through SPI reads (SYSTEM_STATUS / AES_STATUS)
  bit         pll_locked;
  bit         aes_busy;

  // memory shadow: what the DUT memory should hold
  bit [31:0]  mem_shadow[1024];

  // read tracking: a read frame asks for a register, the NEXT frame shifts
  // its value out on MISO
  bit         rd_pending;
  bit [5:0]   rd_addr;

  // last prediction (handy for tests)
  aes_ref_item last_item;
  int unsigned n_ops;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    spi_fifo = new("spi_fifo", this);
    mem_imp  = new("mem_imp",  this);
    ap       = new("ap",       this);
  endfunction

  // --------------------------------------------------------------------------
  // memory side (analysis_imp): called directly by mem_monitor
  // --------------------------------------------------------------------------
  function void write_mem(mem_item tr);
    if (!tr.wr)
      return;                      // reads do not change the memory

    if (mem_sel_aes) begin
      `uvm_warning("REFMOD", $sformatf("external memory write with MEM_SEL_AES=1 ignored: %s",
                                       tr.convert2string()))
      return;
    end

    mem_shadow[tr.addr] = tr.data;
  endfunction

  // --------------------------------------------------------------------------
  // SPI side (analysis FIFO): frames processed in order
  // --------------------------------------------------------------------------
  task run_phase(uvm_phase phase);
    spi_item tr;
    forever begin
      spi_fifo.get(tr);
      process_spi(tr);
    end
  endtask

  function void process_spi(spi_item tr);
    // 1) the MISO of this frame answers the previous read request
    if (rd_pending)
      process_read(rd_addr, tr.miso_frame[31:0]);
    rd_pending = tr.rwb;
    rd_addr    = tr.addr;

    // 2) register writes
    if (!tr.rwb)
      process_write(tr.addr, tr.data);
  endfunction

  function void process_read(bit [5:0] addr, bit [31:0] data);
    case (addr)
      SPI_REG_SYSTEM_STATUS: pll_locked = data[0];
      SPI_REG_AES_STATUS: begin
        // BUSY = 0 and DONE = 1 -> the operation is over
        if (!data[0] && data[1])
          aes_busy = 0;
      end
      default: ;
    endcase
  endfunction

  function void process_write(bit [5:0] addr, bit [31:0] data);
    if (aes_busy) begin
      `uvm_info("REFMOD", $sformatf("write to 0x%02h ignored (AES busy)", addr), UVM_MEDIUM)
      return;
    end

    case (addr)
      SPI_REG_KEY0:       key[127:96]   = data;
      SPI_REG_KEY1:       key[95:64]    = data;
      SPI_REG_KEY2:       key[63:32]    = data;
      SPI_REG_KEY3:       key[31:0]     = data;
      SPI_REG_IV0:        iv[127:96]    = data;
      SPI_REG_IV1:        iv[95:64]     = data;
      SPI_REG_IV2:        iv[63:32]     = data;
      SPI_REG_IV3:        iv[31:0]      = data;
      SPI_REG_COUNTER_HI: counter[63:32] = data;
      SPI_REG_COUNTER_LO: counter[31:0]  = data;
      SPI_REG_NUM_BLOCKS: num_blocks    = data[8:0];

      SPI_REG_SYSTEM_CONTROL: begin
        // PLL off or new divider -> lock has to be seen again
        if (!data[1] || data[3:2] != pll_div_sel)
          pll_locked = 0;
        mem_sel_aes = data[0];
        pll_enable  = data[1];
        pll_div_sel = data[3:2];
      end

      SPI_REG_AES_CONTROL: begin
        decrypt = data[1];
        mode    = data[4:2];
        if (data[0])
          on_start();
      end

      default: ;  // read-only / undefined addresses ignore writes
    endcase
  endfunction

  // --------------------------------------------------------------------------
  // START: predict the whole operation
  // --------------------------------------------------------------------------
  function void on_start();
    aes_ref_item it;

    if (!mem_sel_aes || !pll_enable) begin
      `uvm_warning("REFMOD", $sformatf("START ignored by the DUT: MEM_SEL_AES=%0b PLL_ENABLE=%0b",
                                       mem_sel_aes, pll_enable))
      return;
    end
    if (!pll_locked)
      `uvm_warning("REFMOD", "START with PLL lock not observed (SYSTEM_STATUS not read): assuming locked")

    it = aes_ref_item::type_id::create($sformatf("aes_op%0d", n_ops));
    it.key        = key;
    it.iv         = iv;
    it.counter    = counter;
    it.mode       = mode;
    it.decrypt    = decrypt;
    it.num_blocks = num_blocks;

    if (num_blocks == 0 || num_blocks > 256 || mode > 5) begin
      it.error       = 1;
      it.blocks_done = 0;
      `uvm_info("REFMOD", {"expected ERROR, memory unchanged: ", it.convert2string()}, UVM_LOW)
    end
    else begin
      it.error       = 0;
      it.blocks_done = num_blocks;
      it.din  = new[num_blocks];
      for (int i = 0; i < num_blocks; i++)
        it.din[i] = get_block(i);

      compute_expected(key, iv, counter, aes_mode_e'(mode), decrypt, it.din, it.dout);

      // in place, like the DUT
      for (int i = 0; i < num_blocks; i++)
        put_block(i, it.dout[i]);

      aes_busy = 1;
      `uvm_info("REFMOD", {"prediction: ", it.convert2string()}, UVM_LOW)
      for (int i = 0; i < num_blocks; i++)
        `uvm_info("REFMOD", $sformatf("  block %0d: in=%032h  expected=%032h",
                                      i, it.din[i], it.dout[i]), UVM_MEDIUM)
    end

    last_item = it;
    n_ops++;
    ap.write(it);
  endfunction

  // --------------------------------------------------------------------------
  // N-block AES with the chaining of minisoc_aes_top.sv
  // aes_block() (aes_lib.svh) does one block:
  //   ECB      : E(din) / D(din)
  //   CBC/PCBC : E(din ^ iv) / D(din) ^ iv
  //   CFB/OFB/CTR : din ^ E(iv)   (encrypt and decrypt)
  // --------------------------------------------------------------------------
  static function void compute_expected(bit [127:0] key, bit [127:0] iv, bit [63:0] counter,
                                        aes_mode_e mode, bit dec,
                                        bit [127:0] din[], ref bit [127:0] dout[]);
    bit [127:0] chain = iv;
    bit [63:0]  ctr   = counter;

    dout = new[din.size()];

    foreach (din[i]) begin
      case (mode)
        AES_ECB: dout[i] = aes_block(key, '0, din[i], AES_ECB, dec);

        AES_CBC: begin
          dout[i] = aes_block(key, chain, din[i], AES_CBC, dec);
          chain   = dec ? din[i] : dout[i];          // previous ciphertext
        end

        AES_PCBC: begin
          dout[i] = aes_block(key, chain, din[i], AES_PCBC, dec);
          chain   = din[i] ^ dout[i];                // plaintext ^ ciphertext
        end

        AES_CFB: begin
          dout[i] = aes_block(key, chain, din[i], AES_CFB, dec);
          chain   = dec ? din[i] : dout[i];          // previous ciphertext
        end

        AES_OFB: begin
          dout[i] = aes_block(key, chain, din[i], AES_OFB, dec);
          chain   = din[i] ^ dout[i];                // keystream E(chain)
        end

        AES_CTR: begin
          dout[i] = aes_block(key, iv ^ {64'b0, ctr}, din[i], AES_CTR, dec);
          ctr++;
        end
      endcase
    end
  endfunction

  // --------------------------------------------------------------------------
  // helpers: block i <-> mem[4i .. 4i+3], mem[4i] = bits [127:96]
  // --------------------------------------------------------------------------
  function bit [127:0] get_block(int i);
    return {mem_shadow[4*i], mem_shadow[4*i+1], mem_shadow[4*i+2], mem_shadow[4*i+3]};
  endfunction

  function void put_block(int i, bit [127:0] b);
    {mem_shadow[4*i], mem_shadow[4*i+1], mem_shadow[4*i+2], mem_shadow[4*i+3]} = b;
  endfunction

  // expected memory word (for tests that read the memory back)
  function bit [31:0] expected_word(bit [9:0] addr);
    return mem_shadow[addr];
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("REFMOD", $sformatf("%0d AES operation(s) predicted", n_ops), UVM_LOW)
  endfunction

endclass : aes_refmod
