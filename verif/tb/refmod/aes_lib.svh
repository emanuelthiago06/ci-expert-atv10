// aes_lib.svh - bridge to the C++ AES model (aes_dpi_wrapper.cpp)
// Bit ordering: bit[127:120] = AES byte 0 (FIPS-197), same as the DUT
// (KEY0 = key[127:96], mem[base+0] = block[127:96]).
//
// Previous version (per-mode imports + little-endian conversions) kept in
// aes_lib_old.svh.bak for comparison; it is not part of the build.

typedef enum int {
  AES_ECB = 0, AES_CBC = 1, AES_PCBC = 2, AES_CFB = 3, AES_OFB = 4, AES_CTR = 5
} aes_mode_e;

import "DPI-C" function void c_aes_process(
  input  bit [127:0] key,
  input  bit [127:0] iv,
  input  bit [127:0] block_in,
  output bit [127:0] block_out,
  input  int         mode,
  input  int         is_decrypt
);

// single-block helper (chaining between blocks is done in aes_refmod)
function automatic bit [127:0] aes_block(bit [127:0] key, bit [127:0] iv,
                                         bit [127:0] din, aes_mode_e mode, bit dec);
  bit [127:0] dout;
  c_aes_process(key, iv, din, dout, int'(mode), int'(dec));
  return dout;
endfunction
