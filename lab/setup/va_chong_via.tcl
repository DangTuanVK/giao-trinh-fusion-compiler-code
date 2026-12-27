################################################################################
# va_chong_via.tcl  -  Thu hep chong via M6-M1 cua bit_coin tu be rong dai M8
# (4,55 um) ve be rong dai M6 (1,104 um), roi di day lai phan hong.
# Vao: checkpoints/bit_coin_pg.nlib, nhan route_opt (chi chep). Lam tren ban sao
# checkpoints/bit_coin_via.nlib, nhan via_hep va via_hep_di_day.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set B $LAB_ROOT/checkpoints/bit_coin_via.nlib ; set EXP $LAB_ROOT/expected/bit_coin_via ; file mkdir $EXP
if {[file exists $B]} { puts "VH| DUNG: $B da co" ; exit 1 }
file copy $LAB_ROOT/checkpoints/bit_coin_pg.nlib $B
set T0 [clock seconds]
proc moc {t} { puts "VH| [expr {[clock seconds]-$::T0}] s | $t" }
proc dem {ten} {
  global EXP
  redirect $EXP/drc_$ten.rpt {check_routes} ; redirect $EXP/pg_$ten.rpt {check_pg_connectivity}
  set f [open $EXP/drc_$ten.rpt] ; set r [read $f] ; close $f
  set c 0 ; set d ? ; set h ?
  regexp {Short : (\d+)} $r -> c ; regexp {TOTAL VIOLATIONS =\s+(\d+)} $r -> d ; regexp {open nets = (\d+)} $r -> h
  set f [open $EXP/pg_$ten.rpt] ; set r [read $f] ; close $f
  moc "$ten : DRC $d, chap $c, net ho $h ; PG [regexp -all -inline {floating (?:wires|vias|std cells|hard macros): \d+} $r]"
}
set_host_options -max_cores 16
open_lib $B ; copy_block -from bit_coin/route_opt -to bit_coin/via_hep ; open_block bit_coin/via_hep
set cu [get_vias -of_objects [get_nets {VDD VSS}] -filter {shape_use==lib_cell_pin_connect}]
set rong {} ; set i 0
foreach b [get_attribute $cu bbox] { if {[lindex $b 1 0]-[lindex $b 0 0] > 1.2} { lappend rong $i } ; incr i }
set xoa {} ; foreach k $rong { append_to_collection xoa [index_collection $cu $k] }
moc "chong via: [sizeof_collection $cu], rong hon 1,2 um: [sizeof_collection $xoa]"
remove_objects $xoa
create_pg_vias -nets {VDD VSS} -from_layers M6 -to_layers M1 -from_types stripe -to_types lib_cell_pin_connect -drc no_check
set moi [get_vias -of_objects [get_nets {VDD VSS}] -filter {shape_use==lib_cell_pin_connect}]
array unset h ; foreach b [get_attribute $moi bbox] { incr h([format %.2f [expr {[lindex $b 1 0]-[lindex $b 0 0]}]]) }
moc "sau khi thay: [sizeof_collection $moi] via, be rong: [array get h]"
save_block ; save_lib ; dem via_hep
copy_block -from bit_coin/via_hep -to bit_coin/via_hep_di_day ; open_block bit_coin/via_hep_di_day
route_detail -incremental true -max_number_iterations 20
moc "route_detail xong"
save_block ; save_lib ; dem via_hep_di_day
redirect $EXP/qor_via_hep_di_day.rpt {report_qor -summary}
puts "VH| HOAN TAT" ; exit
