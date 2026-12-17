
// Refatorar memória

`uvm_analysis_imp_decl(_mem)

class aes_refmod extends uvm_component;

  `uvm_component_utils(aes_refmod)

  uvm_tlm_analysis_fifo #(spi_item)             spi_fifo;
  uvm_analysis_imp_mem  #(mem_item, aes_refmod) mem_imp;
  uvm_analysis_port     #(aes_ref_item)         ap;

  bit [127:0] key;
  bit [127:0] iv;
  bit [63:0]  counter;
  bit [8:0]   num_blocks = 9'd1;
  bit [2:0]   mode;
  bit         decrypt;
  bit         mem_sel_aes;

  bit         aes_busy;

  bit [31:0]  mem_shadow[1024];

  bit         rd_pending;
  bit [5:0]   rd_addr;

  aes_ref_item last_item;
  int n_ops;
 event ok;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    spi_fifo = new("spi_fifo", this);
    mem_imp  = new("mem_imp",  this);
    ap       = new("ap",       this);
  endfunction


  function void write_mem(mem_item tr);
    -> ok;
    if (tr.wr == 1) begin
      if (mem_sel_aes != 1)
        mem_shadow[tr.addr] = tr.data;
    end


  endfunction

  task run_phase(uvm_phase phase);
    spi_item tr;
    forever begin
      @(ok);
      spi_fifo.get(tr);
      process_spi(tr);
    end
  endtask

  function void process_spi(spi_item tr);
    if (rd_pending == 1)
      process_read(rd_addr, tr.miso_frame[31:0]);

    rd_pending = tr.rwb;
    rd_addr    = tr.addr;

    if (tr.rwb == 0)
      process_write(tr.addr, tr.data);
  endfunction

  function void process_read(bit [5:0] addr, bit [31:0] data);
    if (addr == SPI_REG_AES_STATUS) begin
      if (data[0] == 0 && data[1] == 1)
        aes_busy = 0;
    end
  endfunction

  function void process_write(bit [5:0] addr, bit [31:0] data);
    if (aes_busy == 1) begin
      `uvm_info("REFMOD", $sformatf("escrita em 0x%02h ignorada (AES ocupado)", addr), UVM_MEDIUM)
    end
    else begin
      case (addr)
        SPI_REG_KEY0:       key[127:96]    = data;
        SPI_REG_KEY1:       key[95:64]     = data;
        SPI_REG_KEY2:       key[63:32]     = data;
        SPI_REG_KEY3:       key[31:0]      = data;
        SPI_REG_IV0:        iv[127:96]     = data;
        SPI_REG_IV1:        iv[95:64]      = data;
        SPI_REG_IV2:        iv[63:32]      = data;
        SPI_REG_IV3:        iv[31:0]       = data;
        SPI_REG_COUNTER_HI: counter[63:32] = data;
        SPI_REG_COUNTER_LO: counter[31:0]  = data;
        SPI_REG_NUM_BLOCKS: num_blocks     = data[8:0];

        SPI_REG_SYSTEM_CONTROL: begin
          mem_sel_aes = data[0];
        end

        SPI_REG_AES_CONTROL: begin
          decrypt = data[1];
          mode    = data[4:2];
          if (data[0] == 1)
            on_start();
        end
      endcase
    end
  endfunction

  function void on_start();
    aes_ref_item it;
    int i;
    it = aes_ref_item::type_id::create($sformatf("aes_op%0d", n_ops));
    it.key        = key;
    it.iv         = iv;
    it.counter    = counter;
    it.mode       = mode;
    it.decrypt    = decrypt;
    it.num_blocks = num_blocks;

    it.blocks_done = num_blocks;

    it.din = new[num_blocks];
    for (i = 0; i < num_blocks; i++)
      it.din[i] = get_block(i);

    compute_expected(it);

    for (i = 0; i < num_blocks; i++)
      put_block(i, it.dout[i]);

    aes_busy = 1;
    `uvm_info("REFMOD", {"previsao: ", it.convert2string()}, UVM_LOW)
    for (i = 0; i < num_blocks; i++)
      `uvm_info("REFMOD", $sformatf("  bloco %0d: entrada=%032h esperado=%032h", i, it.din[i], it.dout[i]), UVM_MEDIUM)

    last_item = it;
    n_ops++;
    ap.write(it);

  endfunction


  function void compute_expected(aes_ref_item it);
    aes_mode_e  mode_e;
    bit [127:0] chain;
    bit [63:0]  ctr;
    bit [127:0] ctr_block;
    int i;

    mode_e = aes_mode_e'(it.mode);
    chain  = it.iv;
    ctr    = it.counter;
    it.dout = new[it.num_blocks];

    for (i = 0; i < it.num_blocks; i++) begin
      case (mode_e)
        AES_ECB: begin
          it.dout[i] = aes_block(it.key, 128'd0, it.din[i], AES_ECB, it.decrypt);
        end

        AES_CBC: begin
          it.dout[i] = aes_block(it.key, chain, it.din[i], AES_CBC, it.decrypt);
          if (it.decrypt == 1)
            chain = it.din[i];
          else
            chain = it.dout[i];
        end

        AES_PCBC: begin
          it.dout[i] = aes_block(it.key, chain, it.din[i], AES_PCBC, it.decrypt);
          chain = it.din[i] ^ it.dout[i];
        end

        AES_CFB: begin
          it.dout[i] = aes_block(it.key, chain, it.din[i], AES_CFB, it.decrypt);
          if (it.decrypt == 1)
            chain = it.din[i];
          else
            chain = it.dout[i];
        end

        AES_OFB: begin
          it.dout[i] = aes_block(it.key, chain, it.din[i], AES_OFB, it.decrypt);
          chain = it.din[i] ^ it.dout[i];
        end

        AES_CTR: begin
          ctr_block  = {64'd0, ctr};
          it.dout[i] = aes_block(it.key, it.iv ^ ctr_block, it.din[i], AES_CTR, it.decrypt);
          ctr = ctr + 1;
        end
      endcase
    end
  endfunction


  function bit [127:0] get_block(int i);
    bit [127:0] b;
    b[127:96] = mem_shadow[4*i];
    b[95:64]  = mem_shadow[4*i+1];
    b[63:32]  = mem_shadow[4*i+2];
    b[31:0]   = mem_shadow[4*i+3];
    return b;
  endfunction

  function void put_block(int i, bit [127:0] b);
    mem_shadow[4*i]   = b[127:96];
    mem_shadow[4*i+1] = b[95:64];
    mem_shadow[4*i+2] = b[63:32];
    mem_shadow[4*i+3] = b[31:0];
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("REFMOD", $sformatf("%0d operacao(oes) AES prevista(s)", n_ops), UVM_LOW)
  endfunction

endclass : aes_refmod
