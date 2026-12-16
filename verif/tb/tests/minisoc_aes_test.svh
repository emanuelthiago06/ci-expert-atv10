// ----------------------------------------------------------------------------
// minisoc_aes_test (T-AES-MULTI)
//
// Functional test of the AES engine: encrypt and decrypt in every mode
// (ECB, CBC, PCBC, CFB, OFB, CTR) with 1..N blocks, following the
// programming model of the BlockGuide (sec. 9).
//
// For each (mode, N):
//   1) random key / IV / counter / N blocks of plaintext
//   2) load the plaintext through MEMORY DATA (MEM_SEL_AES = 0)
//   3) program KEY, IV, COUNTER, NUM_BLOCKS over SPI
//   4) ENCRYPT: MODE/DECRYPT, MEM_SEL_AES = 1, START, poll DONE, MEM_SEL_AES = 0
//   5) read the memory back and compare with the aes_refmod prediction
//   6) DECRYPT the result in place (same steps) and compare again
//   7) round trip: the memory must hold the original plaintext again
//
// The expected values come from env.refmod (aes_refmod), which builds them
// only from what the SPI and memory monitors saw. The comparison below is a
// simple in-test check for the demo; it is not the scoreboard.
//
// Knobs (plusargs):
//   +AES_MODE=<0..5>   run only this mode        (default: all 6)
//   +AES_NBLK=<1..256> run only this block count (default: 1, 2, 4, random, 256)
//   +PLL_DIV=<0..3>    PLL_DIV_SEL               (default: 3 = 250 MHz)
// ----------------------------------------------------------------------------
class minisoc_aes_test extends minisoc_base_test;

  `uvm_component_utils(minisoc_aes_test)

  int       modes[$];
  int       nblks[$];
  bit [1:0] pll_div = 2'b11;

  int unsigned n_ops;
  int unsigned n_blocks_ok;
  int unsigned n_blocks_bad;

  localparam int unsigned POLL_MAX = 2000;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    test_timeout = 200ms;   // 6 modes x 5 sizes x enc/dec over a 25 MHz SPI
    super.build_phase(phase);
  endfunction

  // --------------------------------------------------------------------------
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    get_knobs();

    `uvm_info("AES_TEST", "1) Reset", UVM_LOW)
    reset_dut(10_000);
    #50ns;

    `uvm_info("AES_TEST", $sformatf("2) PLL bring-up, PLL_DIV_SEL=%0d", pll_div), UVM_LOW)
    pll_bringup();

    `uvm_info("AES_TEST", "3) Encrypt / decrypt in every mode", UVM_LOW)
    foreach (modes[i])
      foreach (nblks[j])
        run_roundtrip(aes_mode_e'(modes[i]), nblks[j]);

    `uvm_info("AES_TEST", $sformatf("Summary: %0d AES operations, %0d blocks OK, %0d blocks with mismatch",
                                    n_ops, n_blocks_ok, n_blocks_bad), UVM_LOW)
    #100ns;
    phase.drop_objection(this);
  endtask

  function void get_knobs();
    int m, n, d;

    if ($value$plusargs("AES_MODE=%d", m)) modes = '{m};
    else                                    modes = '{0, 1, 2, 3, 4, 5};

    if ($value$plusargs("AES_NBLK=%d", n)) nblks = '{n};
    else                                    nblks = '{1, 2, 4, int'($urandom_range(255, 5)), 256};

    if ($value$plusargs("PLL_DIV=%d", d))  pll_div = d[1:0];
  endfunction

  // --------------------------------------------------------------------------
  // one (mode, N): encrypt, check, decrypt, check, round trip
  // --------------------------------------------------------------------------
  task run_roundtrip(aes_mode_e mode, int n);
    bit [127:0] key     = rand128();
    bit [127:0] iv      = rand128();
    bit [63:0]  counter = {$urandom, $urandom};
    bit [31:0]  pt[];
    bit [31:0]  dut[];

    `uvm_info("AES_TEST", $sformatf("---- %s, %0d block(s) ----", mode.name(), n), UVM_LOW)

    // plaintext -> memory (the external port owns it: MEM_SEL_AES = 0)
    pt = new[4*n];
    foreach (pt[a]) begin
      pt[a] = $urandom;
      mem_wr(a, pt[a]);
    end

    // key / IV / counter / size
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

    // encrypt, result checked against the refmod
    run_op(mode, 1'b0, n);
    check_result(mode, 1'b0, n, dut);

    // decrypt the ciphertext in place, checked against the refmod
    run_op(mode, 1'b1, n);
    check_result(mode, 1'b1, n, dut);

    // CHK-AES-02: round trip gives the original plaintext back
    if (dut == pt)
      `uvm_info("CHK-AES-02", $sformatf("%s %0d block(s): decrypt(encrypt(P)) == P - OK",
                                        mode.name(), n), UVM_LOW)
    else
      `uvm_error("CHK-AES-02", $sformatf("%s %0d block(s): decrypt(encrypt(P)) != P",
                                         mode.name(), n))
  endtask

  // --------------------------------------------------------------------------
  // one AES operation (BlockGuide sec. 9, steps 7, 10-13)
  // --------------------------------------------------------------------------
  task run_op(aes_mode_e mode, bit dec, int n);
    bit [31:0]   status;
    int unsigned ops_before = env.refmod.n_ops;
    int unsigned tries;

    // MODE / DECRYPT first, without START
    spi_wr(SPI_REG_AES_CONTROL, aes_ctrl(mode, dec, 1'b0));

    // memory -> AES, then START
    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b1));
    spi_wr(SPI_REG_AES_CONTROL, aes_ctrl(mode, dec, 1'b1));

    // poll DONE (BUSY = 0, DONE = 1)
    do begin
      spi_rd(SPI_REG_AES_STATUS, status);
      tries++;
    end while (!(status[1] && !status[0]) && tries < POLL_MAX);

    if (tries >= POLL_MAX)
      `uvm_fatal("AES_TEST", $sformatf("DONE not seen after %0d polls, AES_STATUS=0x%08h", tries, status))

    // memory -> external port
    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b0));

    n_ops++;

    // the refmod must have seen this START (otherwise there is nothing to compare)
    if (env.refmod.n_ops != ops_before + 1 || env.refmod.last_item == null)
      `uvm_fatal("CHK-AES-00", "aes_refmod did not predict this operation (START not seen)")

    // CHK-AES-00: status against the prediction
    if (status[2] !== env.refmod.last_item.error || status[11:3] !== env.refmod.last_item.blocks_done)
      `uvm_error("CHK-AES-00", $sformatf("AES_STATUS ERROR=%0b BLOCKS_DONE=%0d, expected ERROR=%0b BLOCKS_DONE=%0d",
                                         status[2], status[11:3],
                                         env.refmod.last_item.error, env.refmod.last_item.blocks_done))
    else
      `uvm_info("CHK-AES-00", $sformatf("%s %s: DONE after %0d poll(s), ERROR=0, BLOCKS_DONE=%0d - OK",
                                        mode.name(), dec ? "DECRYPT" : "ENCRYPT", tries, status[11:3]),
                UVM_LOW)
  endtask

  // --------------------------------------------------------------------------
  // CHK-AES-01: memory read back == aes_refmod prediction, block by block
  // --------------------------------------------------------------------------
  task check_result(aes_mode_e mode, bit dec, int n, output bit [31:0] dut[]);
    aes_ref_item exp = env.refmod.last_item;
    bit [127:0]  blk;
    int unsigned bad;

    dut = new[4*n];
    foreach (dut[a])
      mem_rd(a, dut[a]);

    for (int i = 0; i < n; i++) begin
      blk = {dut[4*i], dut[4*i+1], dut[4*i+2], dut[4*i+3]};
      if (blk == exp.dout[i]) begin
        n_blocks_ok++;
        `uvm_info("CHK-AES-01", $sformatf("  block %0d: DUT=%032h REF=%032h - OK", i, blk, exp.dout[i]),
                  UVM_MEDIUM)
      end
      else begin
        n_blocks_bad++;
        bad++;
        `uvm_error("CHK-AES-01", $sformatf("  block %0d: DUT=%032h REF=%032h (in=%032h)",
                                           i, blk, exp.dout[i], exp.din[i]))
      end
    end

    if (bad == 0)
      `uvm_info("CHK-AES-01", $sformatf("%s %s %0d block(s): DUT == refmod - OK",
                                        mode.name(), dec ? "DECRYPT" : "ENCRYPT", n), UVM_LOW)
  endtask

  // --------------------------------------------------------------------------
  // PLL on (BlockGuide sec. 9, steps 8-9); it stays on for the whole test
  // --------------------------------------------------------------------------
  task pll_bringup();
    bit [31:0]   status;
    int unsigned tries;

    spi_wr(SPI_REG_SYSTEM_CONTROL, sys_ctrl(1'b0));
    do begin
      spi_rd(SPI_REG_SYSTEM_STATUS, status);
      tries++;
    end while (!status[0] && tries < POLL_MAX);

    if (!status[0])
      `uvm_fatal("AES_TEST", "PLL_LOCKED not seen")
    `uvm_info("AES_TEST", $sformatf("PLL locked after %0d poll(s)", tries), UVM_LOW)
  endtask

  // --------------------------------------------------------------------------
  // register values
  // --------------------------------------------------------------------------
  // SYSTEM_CONTROL: [0] MEM_SEL_AES, [1] PLL_ENABLE, [3:2] PLL_DIV_SEL
  function bit [31:0] sys_ctrl(bit mem_sel_aes);
    return {28'b0, pll_div, 1'b1, mem_sel_aes};
  endfunction

  // AES_CONTROL: [0] START, [1] DECRYPT, [4:2] MODE
  function bit [31:0] aes_ctrl(aes_mode_e mode, bit dec, bit start);
    return {27'b0, 3'(mode), dec, start};
  endfunction

  function bit [127:0] rand128();
    return {$urandom, $urandom, $urandom, $urandom};
  endfunction

  // --------------------------------------------------------------------------
  // bus helpers (sequences from spi_seq_lib / mem_seq_lib)
  // --------------------------------------------------------------------------
  task spi_wr(bit [5:0] addr, bit [31:0] data);
    spi_write_seq s = spi_write_seq::type_id::create("spi_wr");
    s.addr = addr;
    s.data = data;
    s.start(env.spi_agt.sqr);
  endtask

  task spi_rd(input bit [5:0] addr, output bit [31:0] data);
    spi_read_seq s = spi_read_seq::type_id::create("spi_rd");
    s.addr = addr;
    s.start(env.spi_agt.sqr);
    data = s.rdata;
  endtask

  task mem_wr(bit [9:0] addr, bit [31:0] data);
    mem_write_seq s = mem_write_seq::type_id::create("mem_wr");
    s.addr = addr;
    s.data = data;
    s.start(env.mem_agt.sqr);
  endtask

  task mem_rd(input bit [9:0] addr, output bit [31:0] data);
    mem_read_seq s = mem_read_seq::type_id::create("mem_rd");
    s.addr = addr;
    s.start(env.mem_agt.sqr);
    data = s.rdata;
  endtask

endclass : minisoc_aes_test
