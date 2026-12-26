################################################################################
# thu_upf_top.tcl  -  Cau 15.9: UPF muc top cua bit_coin. VDDM co duoc lai khong?
# Chi load_upf, commit_upf, check_mv_design. Lam trong run_de_ngo/, chay tu lab/.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
cd $LAB_ROOT
set T0 [clock seconds]
lab_create_lib $LAB_ROOT/run_de_ngo/upf_top.nlib ; lab_read_rtl bit_coin
create_mode func ; create_corner slow ; create_scenario -name func_slow -mode func -corner slow
read_sdc $LAB_ROOT/sdc/bit_coin.sdc ; lab_doc_parasitic slow maxTLU
puts "UT| load_upf: catch=[catch {load_upf upf/snps_bit_coin.upf} e] <$e>, [expr {[clock seconds]-$T0}] giay"
puts "UT| mien nguon [sizeof_collection [get_power_domains -hierarchical -quiet]], net nguon [sizeof_collection [get_supply_nets -hierarchical -quiet]]"
puts "UT| commit_upf: catch=[catch {commit_upf} e] <$e>, [expr {[clock seconds]-$T0}] giay"
redirect $LAB_ROOT/expected/ch15/check_mv_bit_coin_top.rpt {check_mv_design}
puts "UT| check_mv_design xong, [expr {[clock seconds]-$T0}] giay"
exit
