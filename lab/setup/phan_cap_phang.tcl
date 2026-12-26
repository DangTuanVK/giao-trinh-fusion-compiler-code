################################################################################
# phan_cap_phang.tcl  -  Doi chung: bit_top chay phang, cung netlist, cung SDC,
# cung chuoi lenh voi phan_cap_4.tcl va phan_cap_5.tcl.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set K phang ; set W $LAB_ROOT/run_phan_cap ; cd $W ; file mkdir phang ; cd phang
set EXP $LAB_ROOT/expected/ch20
set T0 [clock milliseconds]
proc moc {t} {
  redirect -variable r {report_qor -summary} ; set o ""
  foreach ln [split $r "\n"] { if {[regexp {^Design\s+\((Setup|Hold)\)\s+(\S+)\s+(\S+)\s+(\S+)} $ln -> l w s n]} { append o " $l $w/$s/$n" } }
  puts "K4| $::K | $t | [format %.1f [expr {([clock milliseconds]-$::T0)/1000.0}]] s |$o"
}
set_host_options -max_cores 4
file delete -force phang.nlib
create_lib phang.nlib -technology $TECH_FILE -ref_libs $REF_LIBS
read_verilog -top bit_top $W/bit_top_map.v
create_mode func ; create_corner slow ; create_scenario -name func_slow -mode func -corner slow
read_sdc $LAB_ROOT/sdc/bit_top.sdc ; lab_doc_parasitic slow maxTLU
initialize_floorplan -core_utilization 0.6 -core_offset 5
create_placement -floorplan
set_fixed_objects [get_cells -hier -filter is_hard_macro]
set_block_pin_constraints -allowed_layers {M3 M4 M5 M6} -self
place_pins -self
moc "mat bang"
place_opt                                    ; moc place_opt
clock_opt -from build_clock -to route_clock  ; moc clock_opt_cts
clock_opt -from final_opto -to final_opto    ; moc clock_opt_opto
route_auto                                   ; moc route_auto
route_opt                                    ; moc route_opt
redirect -variable r {check_routes}
regexp {Total number of open nets = (\d+)} $r -> ho ; regexp {Total number of DRCs = (\d+)} $r -> drc
puts "K4| $K | DRC=$drc net_ho=$ho o=[sizeof_collection [get_cells -hier -filter !is_hierarchical]]"
puts "K4| $K | bien [get_attribute [current_block] boundary_bbox]"
redirect $EXP/pc_phang_qor.rpt {report_qor -summary}
save_block ; save_lib
puts "K4| $K | XONG"
exit
