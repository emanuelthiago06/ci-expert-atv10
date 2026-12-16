`timescale 1ps/1ps

// ----------------------------------------------------------------------------
// clk_agent_2_pkg
// ----------------------------------------------------------------------------
package clk_agent_2_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // TODO: typedefs / enums

  `include "clk2_agent_cfg.svh"
  `include "clk2_item.svh"

  `include "clk2_sequencer.svh"

  `include "clk2_driver.svh"
  `include "clk2_monitor.svh"
  `include "clk2_agent.svh"
  `include "clk2_seq_lib.svh"

endpackage : clk_agent_2_pkg
