import "DPI-C" function void c_aes_process(
  input  bit [127:0] key,
  input  bit [127:0] iv,
  input  bit [127:0] block_in,
  output bit [127:0] block_out,
  input  int         mode,
  input  int         is_decrypt
);

function bit [127:0] aes_block(bit [127:0] key, bit [127:0] iv,
                               bit [127:0] din, aes_mode_e mode, bit dec);
  bit [127:0] dout;
  int mode_int;
  int dec_int;

  mode_int = mode;
  dec_int  = dec;
  c_aes_process(key, iv, din, dout, mode_int, dec_int);
  return dout;
endfunction
