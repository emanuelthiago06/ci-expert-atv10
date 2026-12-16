// minisoc_dpi_test (T-DPI-SANITY)
//   Checks the C++ AES model (Crypto++ via DPI-C, aes_lib.svh) on its own,
//   before it is used by aes_refmod. The DUT is not exercised.
//
//   Known-answer vectors from NIST FIPS-197:
//     KAT-B  : Appendix B   (cipher example)
//     KAT-C1 : Appendix C.1 (AES-128), same plaintext as BlockGuide 7.1 example
//
//   For each vector: ECB encrypt must give the expected ciphertext and
//   ECB decrypt of that ciphertext must give the plaintext back.
//   This proves the DPI link, the Crypto++ library and the bit order
//   (bit[127:120] = AES byte 0 = KEY0[31:24] / mem[base+0][31:24]).
class minisoc_dpi_test extends minisoc_base_test;

  `uvm_component_utils(minisoc_dpi_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    `uvm_info("DPI_TEST", "1) FIPS-197 Appendix B", UVM_LOW)
    check_ecb("KAT-B",
              128'h2B7E1516_28AED2A6_ABF71588_09CF4F3C,   // key
              128'h3243F6A8_885A308D_313198A2_E0370734,   // plaintext
              128'h3925841D_02DC09FB_DC118597_196A0B32);  // ciphertext

    `uvm_info("DPI_TEST", "2) FIPS-197 Appendix C.1", UVM_LOW)
    check_ecb("KAT-C1",
              128'h00010203_04050607_08090A0B_0C0D0E0F,   // key
              128'h00112233_44556677_8899AABB_CCDDEEFF,   // plaintext
              128'h69C4E0D8_6A7B0430_D8CDB780_70B4C55A);  // ciphertext

    phase.drop_objection(this);
  endtask

  // CHK-DPI-00: ECB encrypt == expected and ECB decrypt == plaintext
  function void check_ecb(string name, bit [127:0] key, bit [127:0] pt, bit [127:0] exp_ct);
    bit [127:0] ct, dec;

    ct  = aes_block(key, '0, pt, AES_ECB, 1'b0);
    dec = aes_block(key, '0, ct, AES_ECB, 1'b1);

    if (ct == exp_ct)
      `uvm_info("CHK-DPI-00", $sformatf("%s encrypt = %032h - OK", name, ct), UVM_LOW)
    else
      `uvm_error("CHK-DPI-00", $sformatf("%s encrypt = %032h, expected %032h", name, ct, exp_ct))

    if (dec == pt)
      `uvm_info("CHK-DPI-00", $sformatf("%s decrypt = %032h - OK", name, dec), UVM_LOW)
    else
      `uvm_error("CHK-DPI-00", $sformatf("%s decrypt = %032h, expected %032h", name, dec, pt))
  endfunction

endclass : minisoc_dpi_test
