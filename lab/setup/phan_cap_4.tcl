################################################################################
# phan_cap_4.tcl  -  Luong phan cap tren bit_top, phan 4: hien thuc MOT khoi.
# KHOI=bit_slice_5 fc_shell -f setup/phan_cap_4.tcl ; cac khoi doc lap nhau nen
# chay song song duoc. Lam tren ban sao run_phan_cap/ht/, giu nguyen ket qua phan 3.
# Khong dung mang nguon: phep do nay nham vao dinh thoi va thoi gian chay.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set K $env(KHOI) ; set W $LAB_ROOT/run_phan_cap ; cd $W/ht
set EXP $LAB_ROOT/expected/ch20/khoi ; file mkdir $EXP
set T0 [clock milliseconds]
proc moc {t} {
  redirect -variable r {report_qor -summary} ; set o ""
  foreach ln [split $r "\n"] { if {[regexp {^Design\s+\((Setup|Hold)\)\s+(\S+)\s+(\S+)\s+(\S+)} $ln -> l w s n]} { append o " $l $w/$s/$n" } }
  puts "K4| $::K | $t | [format %.1f [expr {([clock milliseconds]-$::T0)/1000.0}]] s |$o"
}
set_host_options -max_cores 4
open_lib khoi/$K.nlib ; open_block $K
source $W/ngan_sach/$K/top.tcl
set_fixed_objects [get_cells -hier -filter is_hard_macro]
moc "nap ngan sach"
place_opt                                    ; moc place_opt
clock_opt -from build_clock -to route_clock  ; moc clock_opt_cts
clock_opt -from final_opto -to final_opto    ; moc clock_opt_opto
route_auto                                   ; moc route_auto
route_opt                                    ; moc route_opt
redirect -variable r {check_routes}
regexp {Total number of open nets = (\d+)} $r -> ho ; regexp {Total number of DRCs = (\d+)} $r -> drc
puts "K4| $K | DRC=$drc net_ho=$ho o=[sizeof_collection [get_cells -hier -filter !is_hierarchical]]"
redirect $EXP/qor_$K.rpt {report_qor -summary}
create_abstract -read_only
create_frame
save_block ; save_lib
moc "abstract va frame"
puts "K4| $K | XONG"
exit
