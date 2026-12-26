################################################################################
# eco_hold.tcl  -  ECO dinh thoi: sua duong hold o corner cham ma PrimeTime bao.
#
# Vao : bit_slice_mcmm.nlib, nhan chip_finish (da co o dem lap khe)
# Ra  : nhan eco_hold, va netlist, SDC, SPEF ten bit_slice_eco trong output/mcmm/
# Kiem: TEN=bit_slice_eco roi chay lai ky_duyet_pt.tcl va ky_duyet_fm.tcl
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/output/mcmm
set EXP $LAB_ROOT/expected/ch21
file mkdir $EXP
open_lib $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib
copy_block -from bit_slice/chip_finish -to bit_slice/eco_hold
open_block bit_slice/eco_hold

proc do {nhan} {
  global EXP
  redirect -file $EXP/qor_eco_$nhan.rpt {report_qor -summary}
  redirect -file $EXP/drc_eco_$nhan.rpt {check_routes}
  puts "ECO| $nhan : o=[sizeof_collection [get_cells -hier -filter {!is_hierarchical}]] dem=[sizeof_collection [get_cells -hier -filter {ref_name=~*FILL*}]] hop_le=[dem_legality]"
  foreach r [list qor drc] {
    set f [open $EXP/${r}_eco_$nhan.rpt] ; set s [read $f] ; close $f
    foreach ln [split $s "\n"] {
      if {[regexp {^func_|^Total number of (open nets|DRCs)} $ln]} { puts "ECO| $nhan : $ln" }
    }
  }
}

# 0. Bat kiem hold ca o corner cham, neu khong thi FC khong thay duong can sua.
set_scenario_status -hold true [get_scenarios func_slow]
update_timing -full
do truoc

# 1. Cap nhat netlist: mot o tre truoc chan EN cua chot gate clock.
set o_moi [add_buffer [get_pins clock_gate_sipo_bit/tmp_reg/EN] \
             -lib_cell [get_lib_cells */DELLN1X2_RVT] -new_cell_names eco_hold_dly]
puts "ECO| o moi: [get_object_name $o_moi]"

# 2. Dat cho. Hang site da kin o dem nen phai cho phep go o dem.
set lap [lsort -unique [get_attribute [get_cells -hier -filter {ref_name=~*FILL*}] ref_name]]
place_eco_cells -eco_changed_cells -remove_filler_references $lap
connect_pg_net
puts "ECO| vi tri: [get_attribute [get_cells -hier *eco_hold_dly*] boundary_bbox]"

# 3. Di day truoc, chi cac net da doi.
route_eco -reroute modified_nets_only

# 4. Lap lai cac khe vua mo.
create_stdcell_fillers -lib_cells [get_lib_cells */SHFILL*] -post_eco
connect_pg_net
remove_stdcell_fillers_with_violation -post_eco true
do sau
save_block ; save_lib

write_verilog -exclude {pg_objects filler_cells} $OUT/bit_slice_eco.v
write_parasitics -format spef -output $OUT/bit_slice_eco
foreach c {slow fast} { current_scenario func_$c ; write_sdc -output $OUT/bit_slice_eco_$c.sdc }
exit
