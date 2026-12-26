################################################################################
# phan_cap_5.tcl  -  Luong phan cap tren bit_top, phan 5: dong muc top.
# Vao: run_phan_cap/ht/ voi 32 khoi da hien thuc (phan_cap_4.tcl).
# Muc top chi thay abstract; cuoi cung doi sang design view de kiem ca chip.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set K top ; set W $LAB_ROOT/run_phan_cap ; cd $W/ht
set EXP $LAB_ROOT/expected/ch20
set T0 [clock milliseconds]
proc moc {t} {
  redirect -variable r {report_qor -summary} ; set o ""
  foreach ln [split $r "\n"] { if {[regexp {^Design\s+\((Setup|Hold)\)\s+(\S+)\s+(\S+)\s+(\S+)} $ln -> l w s n]} { append o " $l $w/$s/$n" } }
  puts "K4| $::K | $t | [format %.1f [expr {([clock milliseconds]-$::T0)/1000.0}]] s |$o"
}
set_host_options -max_cores 4
open_lib top.nlib
# top.nlib nho duong dan tuyet doi toi cac thu vien khoi luc quy hoach. Khong tro lai
# thi muc top van thay khoi cu chua hien thuc (TL-101, TL-108 cua check_hier_design).
set_ref_libs -library top.nlib -ref_libs [concat $REF_LIBS [glob $W/ht/khoi/*.nlib]]
open_block bit_top
link_block -rebind -force
set refs [lsort -unique [get_attribute [get_cells -filter {ref_name=~bit_slice*}] ref_name]]
change_abstract -view abstract -references $refs
redirect $EXP/pc_top_abstract.rpt {report_abstracts}
# estimate_timing (phan 3) de lai estimated_corner o muc top. Khoi khong co corner nay,
# nen khong xoa thi promote_clock_data hong o moi khoi (CSTR-408, CSTR-431).
current_corner slow ; remove_corners estimated_corner
set_fixed_objects [get_cells -filter {ref_name=~bit_slice*}]
promote_clock_data -auto_clock connected -balance_points
promote_clock_data -auto_clock connected -port_latency
redirect $EXP/pc_top_check_hier.rpt {check_hier_design -stage pre_placement}
puts "K4| top | o muc top: [sizeof_collection [get_cells -filter {ref_name!~bit_slice* && !is_hierarchical}]], o thay duoc: [sizeof_collection [get_cells -hier -filter !is_hierarchical]]"
moc "nap abstract"
place_opt                                    ; moc place_opt
clock_opt -from build_clock -to route_clock  ; moc clock_opt_cts
clock_opt -from final_opto -to final_opto    ; moc clock_opt_opto
route_auto                                   ; moc route_auto
route_opt                                    ; moc route_opt
redirect $EXP/pc_top_check_routes.rpt {check_routes}
redirect -variable r {check_routes}
regexp {Total number of open nets = (\d+)} $r -> ho ; regexp {Total number of DRCs = (\d+)} $r -> drc
puts "K4| $K | DRC=$drc net_ho=$ho"
redirect $EXP/pc_top_qor_abstract.rpt {report_qor -summary}
save_block ; save_lib

# Kiem ca chip: thay abstract bang design view
change_abstract -view design -references $refs
update_timing -full
moc "design view"
puts "K4| top | o thay duoc: [sizeof_collection [get_cells -hier -filter !is_hierarchical]]"
redirect $EXP/pc_top_qor_design.rpt {report_qor -summary}
redirect $EXP/pc_top_timing_design.rpt {report_timing -max_paths 10 -nosplit}
redirect $EXP/pc_top_clock.rpt {report_clock_qor}
puts "K4| $K | XONG"
exit
