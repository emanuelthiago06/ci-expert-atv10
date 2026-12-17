`timescale 1ps/1ps

// ----------------------------------------------------------------------------
// minisoc_env_pkg
//
// Top-level environment for the MiniSoC AES (Oct/2026 baseline):
//   ref clk (active), mem_clk (active), sys_clk (passive probe), reset (active)
// ----------------------------------------------------------------------------
package minisoc_env_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import clk_agent_pkg::*;
  import rst_agent_pkg::*;
  import spi_agent_pkg::*;
  import mem_agent_pkg::*;

  // AES_CONTROL.MODE is shared by all tests.
  typedef enum int {
    AES_ECB = 0, AES_CBC = 1, AES_PCBC = 2, AES_CFB = 3, AES_OFB = 4, AES_CTR = 5
  } aes_mode_e;

  // C++ AES model bridge (DPI-C), used by aes_refmod
  `include "aes_lib.svh"

  // AES reference model (fed by the SPI and memory monitors)
  `include "aes_ref_item.svh"
  `include "aes_refmod.svh"

  `include "minisoc_env_cfg.svh"
  `include "minisoc_vsequencer.svh"
  `include "minisoc_env.svh"

  `include "minisoc_base_vseq.svh"
  `include "minisoc_aes_vseq.svh"

endpackage : minisoc_env_pkg
