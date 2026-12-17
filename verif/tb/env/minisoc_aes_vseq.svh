// minisoc_aes_vseq - AES test flow: 6 modes x 5 block counts x (encrypt + decrypt)
class minisoc_aes_vseq extends minisoc_base_vseq;

  `uvm_object_utils(minisoc_aes_vseq)

  int num_blocks_list[5];

  int total_ops;
  int blocks_ok;
  int blocks_bad;

  bit [31:0] mem_data[];

  function new(string name = "minisoc_aes_vseq");
    super.new(name);
  endfunction

  task body();
    int mode_number;
    int size_index;
    aes_mode_e mode;

    num_blocks_list[0] = 1;
    num_blocks_list[1] = 2;
    num_blocks_list[2] = 4;
    num_blocks_list[3] = $urandom_range(255, 5);
    num_blocks_list[4] = 256;

    `uvm_info("AES_VSEQ", "resetando DUT", UVM_LOW)
    reset_dut(10_000);
    #50ns;

    `uvm_info("AES_VSEQ", "liga o PLL", UVM_LOW)
    pll_bringup();

    for (mode_number = 0; mode_number < 6; mode_number++) begin
      mode = aes_mode_e'(mode_number);
      for (size_index = 0; size_index < 5; size_index++) begin
        run_one_test(mode, num_blocks_list[size_index]);
      end
    end
    #100ns;

    `uvm_info("AES_VSEQ", $sformatf("Resumo: %0d operacoes, %0d blocos certos, %0d blocos errados",
                                    total_ops, blocks_ok, blocks_bad), UVM_LOW)
  endtask

  task run_one_test(aes_mode_e mode, int n);
    bit [127:0] key;
    bit [127:0] iv;
    bit [63:0]  counter;
    bit [31:0]  plain[];
    int i;
    int same;

    `uvm_info("AES_VSEQ", $sformatf("---- modo %s com %0d bloco(s) ----", mode.name(), n), UVM_LOW)

    key     = {$urandom, $urandom, $urandom, $urandom};
    iv      = {$urandom, $urandom, $urandom, $urandom};
    counter = {$urandom, $urandom};

    plain = new[4*n];
    for (i = 0; i < 4*n; i++) begin
      plain[i] = $urandom;
      mem_wr(i, plain[i]);
    end

    spi_wr(SPI_REG_KEY0, key[127:96]);
    spi_wr(SPI_REG_KEY1, key[95:64]);
    spi_wr(SPI_REG_KEY2, key[63:32]);
    spi_wr(SPI_REG_KEY3, key[31:0]);
    spi_wr(SPI_REG_IV0,  iv[127:96]);
    spi_wr(SPI_REG_IV1,  iv[95:64]);
    spi_wr(SPI_REG_IV2,  iv[63:32]);
    spi_wr(SPI_REG_IV3,  iv[31:0]);
    spi_wr(SPI_REG_COUNTER_HI, counter[63:32]);
    spi_wr(SPI_REG_COUNTER_LO, counter[31:0]);
    spi_wr(SPI_REG_NUM_BLOCKS, n);

    run_aes(mode, 0, n);
    check_memory(n);

    run_aes(mode, 1, n);
    check_memory(n);

    same = 1;
    for (i = 0; i < 4*n; i++) begin
      if (mem_data[i] !== plain[i])
        same = 0;
    end

    if (same == 1)
      `uvm_info("AES_VSEQ", "Texto original recuperado - OK", UVM_LOW)
    else
      `uvm_error("AES_VSEQ", "Texto depois de cifrar e decifrar e diferente do original")
  endtask

  task run_aes(aes_mode_e mode, bit decrypt, int n);
    bit [31:0] status;
    int tries;
    int ops_before;

    tries = 0;
    ops_before = p_sequencer.refmod.n_ops;

    spi_wr(SPI_REG_AES_CONTROL, aes_ctrl(mode, decrypt, 1'b0));

    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b1));
    spi_wr(SPI_REG_AES_CONTROL, aes_ctrl(mode, decrypt, 1'b1));

    status = 0;
    while (!(status[1] == 1 && status[0] == 0) && tries < POLL_MAX) begin
      spi_rd(SPI_REG_AES_STATUS, status);
      tries++;
    end

    if (tries >= POLL_MAX)
      `uvm_fatal("AES_VSEQ", "O AES nao terminou (DONE nao apareceu)")

    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b0));

    total_ops++;

    if (p_sequencer.refmod.n_ops != ops_before + 1)
      `uvm_fatal("AES_VSEQ", "O refmod nao previu essa operacao")

    if (status[11:3] !== p_sequencer.refmod.last_item.blocks_done)
      `uvm_error("AES_VSEQ", "BLOCKS_DONE diferente do refmod")
  endtask

  task check_memory(int n);
    aes_ref_item expected;
    bit [127:0]  block;
    int i;
    int errors;

    expected = p_sequencer.refmod.last_item;
    errors = 0;
    mem_data = new[4*n];
    for (i = 0; i < 4*n; i++) begin
      mem_rd(i, mem_data[i]);
    end

    for (i = 0; i < n; i++) begin
      block = {mem_data[4*i], mem_data[4*i+1], mem_data[4*i+2], mem_data[4*i+3]};
      if (block == expected.dout[i]) begin
        blocks_ok++;
      end
      else begin
        blocks_bad++;
        errors++;
        `uvm_error("AES_VSEQ", $sformatf("bloco %0d: DUT=%032h REF=%032h", i, block, expected.dout[i]))
      end
    end

    if (errors == 0)
      `uvm_info("AES_VSEQ", $sformatf("%0d bloco(s) iguais ao refmod - OK", n), UVM_LOW)
  endtask

endclass : minisoc_aes_vseq
