simSetSimulator "-vcssv" -exec \
           "/home/xmen-aluno/Documents/ciexpertatv10/ci-expert-atv10/verif/sim/simv" \
           -args \
           "+UVM_TESTNAME=minisoc_spi_basic_test +ntb_random_seed=1 +UVM_VERBOSITY=UVM_MEDIUM"
debImport "-dbdir" \
          "/home/xmen-aluno/Documents/ciexpertatv10/ci-expert-atv10/verif/sim/simv.daidir"
debLoadSimResult \
           /home/xmen-aluno/Documents/ciexpertatv10/ci-expert-atv10/verif/sim/spi_basic.fsdb
wvCreateWindow
verdiWindowResize -win $_Verdi_1 "0" "0" "2560" "1362"
verdiSetActWin -win $_nWave2
verdiWindowResize -win $_Verdi_1 "0" "0" "2560" "1362"
verdiSetActWin -dock widgetDock_MTB_SOURCE_TAB_1
srcHBSelect "tb_top.spi_vif" -win $_nTrace1
verdiSetActWin -dock widgetDock_<Inst._Tree>
srcHBDrag -win $_nTrace1
wvSetPosition -win $_nWave2 {("spi_vif(spi_if)" 0)}
wvRenameGroup -win $_nWave2 {G1} {spi_vif(spi_if)}
wvAddSignal -win $_nWave2 "/tb_top/spi_vif/sclk" "/tb_top/spi_vif/cs_n" \
           "/tb_top/spi_vif/mosi" "/tb_top/spi_vif/miso"
wvSetPosition -win $_nWave2 {("spi_vif(spi_if)" 0)}
wvSetPosition -win $_nWave2 {("spi_vif(spi_if)" 4)}
wvSetPosition -win $_nWave2 {("spi_vif(spi_if)" 4)}
wvSetPosition -win $_nWave2 {("G2" 0)}
verdiDockWidgetMaximize -dock windowDock_nWave_2
verdiSetActWin -win $_nWave2
wvZoomAll -win $_nWave2
wvSetCursor -win $_nWave2 1894578.696377 -snap {("spi_vif(spi_if)" 3)}
wvSetCursor -win $_nWave2 3525193.619325 -snap {("G2" 0)}
wvZoomAll -win $_nWave2
