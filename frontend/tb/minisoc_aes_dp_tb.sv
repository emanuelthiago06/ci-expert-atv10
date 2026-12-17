`timescale 1ns/1ps

module minisoc_aes_dp_tb;
  logic [127:0] KEY = 128'h00010203_04050607_08090a0b_0c0d0e0f;
  logic [127:0] PT  = 128'h00112233_44556677_8899aabb_ccddeeff;
  logic [127:0] CT  = 128'h69c4e0d8_6a7b0430_d8cdb780_70b4c55a;

  bit clk, rst_n, start_AES;
  logic valid_AES;
  logic [127:0] busAES;
  always #5 clk = ~clk;

  minisoc_aes_dp dut (
    .clk(clk), .rst_n(rst_n), .start_AES(start_AES), .decrypt(1'b0),
    .key(KEY), .busB(PT), .valid_AES(valid_AES), .busAES(busAES), .expanding()
  );

  initial begin
    repeat (2) @(negedge clk);
    rst_n = 1;
    @(negedge clk);
    start_AES = 1;
    $display("Chave    %032h\nEntrada  %032h", KEY, PT);
    repeat (100) begin
      @(negedge clk);
      if (valid_AES) begin
        $display("Saida    %032h\nEsperado %032h", busAES, CT);
        if (busAES !== CT) $fatal(1, "Cifra incorreta");
        start_AES = 0;
        $finish;
      end
    end
    $fatal(1, "valid_AES nao chegou em 100 ciclos");
  end
endmodule
