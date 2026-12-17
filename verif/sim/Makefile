# -----------------------------------------------------------------------------
# MiniSoC AES - UVM verification environment (Synopsys VCS)
#
#   make compile                         compile/elaborate (simv)
#   make sim TEST=<test> SEED=<n>        run one test
#   make sim TEST=<test> WAVES=1         run with FSDB dump (Verdi)
#   make gui TEST=<test>                 run under Verdi/DVE interactive
#   make clean
#
# Run from verif/sim. The AES refmod (DPI-C) needs Crypto++ installed under
# $(CRYPTOPP) (default $HOME/cryptopp_local, see tb/refmod/README.md);
# override with: make compile CRYPTOPP=/path/to/cryptopp
# -----------------------------------------------------------------------------

TEST      ?= minisoc_smoke_test
SEED      ?= 1
VERB      ?= UVM_MEDIUM
WAVES     ?= 0
SIM_ARGS  ?=
VCS_ARGS  ?=

LOG_DIR   := logs
SIMV      := ./simv

# AES reference model: C++ sources (DPI-C) + Crypto++ static library.
# refmod.cpp is NOT listed: aes_dpi_wrapper.cpp already #includes it.
# C flags use absolute paths because VCS compiles the C++ from inside csrc/.
CRYPTOPP  ?= $(HOME)/cryptopp_local
DPI_DIR   := $(abspath ../tb/refmod/cpp)
DPI_SRC   := $(DPI_DIR)/aes_dpi_wrapper.cpp $(DPI_DIR)/aux_aes.cpp
DPI_FLAGS := $(DPI_SRC) \
             -CFLAGS "-std=c++11 -I$(CRYPTOPP)/include -I$(DPI_DIR)" \
             $(CRYPTOPP)/lib/libcryptopp.a

VCS_FLAGS := -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps \
             -kdb -debug_access+all +lint=TFIPC-L \
             -assert svaext \
             -f rtl.f -f tb.f -top tb_top -o $(SIMV) \
             $(DPI_FLAGS)

ifeq ($(WAVES),1)
  VCS_FLAGS += +define+WAVES_FSDB
endif

RUN_FLAGS = +UVM_TESTNAME=$(TEST) +ntb_random_seed=$(SEED) +UVM_VERBOSITY=$(VERB) $(SIM_ARGS)

.PHONY: compile sim gui clean help check_cryptopp

help:
	@sed -n '2,13p' Makefile

# fail early with a clear message instead of a long VCS link error
check_cryptopp:
	@test -f $(CRYPTOPP)/include/cryptopp/aes.h || \
	  { echo "ERROR: Crypto++ headers not found in $(CRYPTOPP)/include (see tb/refmod/README.md)"; exit 1; }
	@test -f $(CRYPTOPP)/lib/libcryptopp.a || \
	  { echo "ERROR: $(CRYPTOPP)/lib/libcryptopp.a not found (see tb/refmod/README.md)"; exit 1; }

compile: check_cryptopp
	@mkdir -p $(LOG_DIR)
	vcs $(VCS_FLAGS) $(VCS_ARGS) -l $(LOG_DIR)/compile.log

sim: $(SIMV)
	@mkdir -p $(LOG_DIR)
	$(SIMV) $(RUN_FLAGS) -l $(LOG_DIR)/$(TEST)_$(SEED).log
	@grep -q "TEST PASSED" $(LOG_DIR)/$(TEST)_$(SEED).log

gui: $(SIMV)
	$(SIMV) $(RUN_FLAGS) -gui -l $(LOG_DIR)/$(TEST)_$(SEED)_gui.log

$(SIMV): Makefile tb.f rtl.f $(wildcard ../tb/tests/*.sv* ../tb/env/*.sv* ../tb/refmod/*.svh ../tb/agents/*/*.sv* ../tb/*.sv)
	$(MAKE) compile

clean:
	rm -rf csrc simv simv.daidir ucli.key vc_hdrs.h *.fsdb *.vpd verdiLog novas.* \
	       $(LOG_DIR) AN.DB DVEfiles
