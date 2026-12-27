################################################################################
# chuoi_bit_slice_mcmm.tcl  -  Luong bit_slice voi HAI corner ngay tu dau.
#
#   func_slow : ss, 0.75 V, 125 C, maxTLU, kiem setup
#   func_fast : ff, 0.95 V, -40 C, minTLU, kiem hold
#
# Cung RTL, cung SDC voi chuoi_bit_slice.tcl. Mang nguon sua ba cho so voi script do:
#   1. via rule cua ray M1 la {intersection: all}, de ray noi len luoi;
#   2. M5 dat vao giua hai ray, de chong via khong vuong;
#   3. mot dai M6 di qua chan VDD cua SRAM.
# Thu vien rieng (bit_slice_mcmm.nlib) nen khong dung toi checkpoint khac.
# Xuat netlist, SDC, SPEF va SVF cho Formality va PrimeTime kiem lai.
#
# Bien the: BAN=cam_lvt cam NBUFFX4_LVT va NBUFFX8_LVT truoc khi toi uu (hai o co loi
# M1.W.1 trong hinh hoc); BAN=cam_lvt_lon cam moi NBUFF LVT tu X4 tro len; BAN=cam_lvt_het
# cam ca ho NBUFF LVT; BAN=doi_chung chay lai y nguyen de so. Tat ca ghi vao
# lab/run_ky_duyet/$BAN, khong dung toi checkpoint goc.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_slice
set LIB $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib
set OUT $LAB_ROOT/output/mcmm
set EXP $LAB_ROOT/expected/mcmm
set BAN [expr {[info exists env(BAN)] ? $env(BAN) : ""}]
if {$BAN ne ""} {
  set RUN $LAB_ROOT/run_ky_duyet/$BAN
  set LIB $RUN/bit_slice_mcmm.nlib ; set OUT $RUN/output ; set EXP $RUN/expected
}
file mkdir $OUT $EXP
proc cam_o {} {
  switch $::BAN {
    cam_lvt     { set o {*/NBUFFX4_LVT */NBUFFX8_LVT} }
    cam_lvt_lon { set o {*/NBUFFX4_LVT */NBUFFX8_LVT */NBUFFX16_LVT */NBUFFX32_LVT} }
    cam_lvt_het { set o {*/NBUFF*_LVT} }
    default     { return }
  }
  set_lib_cell_purpose -include none [get_lib_cells $o]
}
set T0 [clock seconds]
lab_check_paths
set_svf $OUT/bit_slice.svf

proc buoc {ten tu den lenh} {
  global D EXP
  set T [clock seconds]
  if {[catch {
    if {$tu ne ""} { copy_block -from $D/$tu -to $D/$den ; open_block $D/$den ; cam_o }
    uplevel #0 $lenh
  } e]} { puts "MC| $ten THAT BAI: $e" ; return 0 }
  redirect -file $EXP/qor_$den.rpt {report_qor}
  redirect -variable r {report_qor -summary}
  puts "MC| ===== $den, [expr {[clock seconds]-$T}] giay ====="
  puts $r
  puts "MC| $den : o dem LVT = [get_attribute -quiet [get_cells -hier -quiet -filter {ref_name=~NBUFF*_LVT}] ref_name]"
  save_block ; save_lib
  return 1
}

# Khai du PVT va ky sinh cho mot corner, nhu Chuong 6.
proc khai_corner {ten nhan so vdd nhiet tlu} {
  create_corner $ten
  lab_doc_parasitic $ten $tlu
  set_process_label $nhan
  set_process_number $so
  set_voltage $vdd -object_list VDD
  set_voltage 0.00 -object_list VSS
  set_temperature $nhiet
}

lab_create_lib $LIB
lab_read_rtl $D
create_net -power VDD ; create_net -ground VSS
create_mode func
khai_corner slow slow 0.99 0.75 125 maxTLU
khai_corner fast fast 1.01 0.95 -40 minTLU
foreach c {slow fast} {
  create_scenario -name func_$c -mode func -corner $c
  current_scenario func_$c
  source $LAB_ROOT/sdc/$D.sdc
}
set_scenario_status -active true -setup true  -hold false [get_scenarios func_slow]
set_scenario_status -active true -setup false -hold true  [get_scenarios func_fast]
redirect -tee $EXP/pvt.rpt {report_pvt}
redirect -tee $EXP/scenarios.rpt {report_scenarios}
save_block ; save_block -as $D/init_design ; save_lib

if {![buoc floorplan init_design floorplan {initialize_floorplan -core_utilization 0.5 -core_offset 5}]} { exit }
if {![buoc compile   floorplan   compile   {compile_fusion -to initial_map}]} { exit }
if {![buoc place     compile     macro_place {create_placement -floorplan ; legalize_placement}]} { exit }
if {![buoc pg         macro_place pg          {
  connect_pg_net
  set am [get_cells -hier -filter "is_hard_macro && !is_physical_only"]
  if {[sizeof_collection $am]} { create_keepout_margin -outer {3 3 3 3} $am }
  set_pg_via_master_rule pgvia_8x10 -via_array_dimension {8 10}
  create_pg_mesh_pattern P_top -layers {
    {{horizontal_layer: M7} {width: 1.104} {spacing: interleaving} {pitch: 13.376} {offset: 0.856} {trim: true}}
    {{vertical_layer:   M8} {width: 4.64 } {spacing: interleaving} {pitch: 19.456} {offset: 6.08 } {trim: true}}
  } -via_rule { {intersection: adjacent} {via_master: pgvia_8x10} }
  set_pg_strategy S_top -core -pattern {{name: P_top} {nets: {VSS VDD}} {offset_start: {20 20}}} \
      -extension {{stop: design_boundary_and_generate_pin}}
  compile_pg -strategies {S_top}
  create_pg_mesh_pattern P_mid -layers {
    {{horizontal_layer: M5} {width: 1.104} {spacing: interleaving} {pitch: 20.064} {offset: 2.508} {trim: true}}
    {{vertical_layer:   M6} {width: 1.104} {spacing: interleaving} {pitch: 19.456} {offset: 3.04} {trim: true}}
  } -via_rule { {intersection: adjacent} {via_master: default} }
  set_pg_strategy S_mid -core -pattern {{name: P_mid} {nets: {VSS VDD}}} \
      -extension {{stop: design_boundary_and_generate_pin}}
  compile_pg -strategies {S_mid}
  if {[sizeof_collection $am]} {
    suppress_message PGR-599
    create_pg_macro_conn_pattern P_macro -pin_conn_type scattered_pin -layers {M5 M6}
    set_pg_strategy S_macro -macros $am -pattern {{pattern: P_macro} {nets: {VSS VDD}}}
    compile_pg -strategies {S_macro} -ignore_drc
    unsuppress_message PGR-599
  }
  # Chan VDD va VDDL cua SRAM nam o mep trai khoi, lop M5. Dat mot dai M6 di qua chung.
  create_pg_mesh_pattern P_vdd_mem -layers {
    {{vertical_layer: M6} {width: 0.3} {spacing: interleaving} {pitch: 200} {offset: 1.822} {trim: false}}
  }
  set_pg_strategy S_vdd_mem -core -pattern {{name: P_vdd_mem} {nets: {VDD}}} \
      -extension {{stop: design_boundary}}
  set_pg_strategy_via_rule S_vdd_mem_via -via_rule {
    {{{strategies: {S_vdd_mem}} {layers: {M6}}} {{macro_pins: all} {layers: {M5}}} {via_master: {default}}}
    {{{strategies: {S_vdd_mem}} {layers: {M6}}} {{existing: strap} {layers: {M7}}} {via_master: {default}}}
    {{intersection: undefined} {via_master: NIL}}
  }
  compile_pg -strategies {S_vdd_mem} -via_rule {S_vdd_mem_via}
  create_pg_std_cell_conn_pattern P_rail
  set_pg_strategy S_rail -core -blockage {{macros_with_keepout: $am}} -pattern {{pattern: P_rail} {nets: {VSS VDD}}} \
      -extension {{stop: outermost_ring} {direction: L B R T}}
  set_pg_strategy_via_rule S_rail_via -via_rule {{intersection: all} {via_master: default}}
  compile_pg -strategies {S_rail} -via_rule {S_rail_via}
  # Dai M6 0.3 um bi cat o vai cho; xoa cac mau khong noi voi gi.
  check_pg_connectivity
  foreach_in_collection e [get_drc_errors -quiet -error_data [open_drc_error_data ${D}_floatingPG.err]] {
    set loai [get_attribute $e type_name] ; set hop [get_attribute $e bbox]
    if {[string match "Floating wire*" $loai]} { remove_shapes [get_shapes -quiet -intersect $hop -filter {layer_name==M6 && net_type==power}] }
    if {[string match "Floating via*"  $loai]} { remove_vias   [get_vias   -quiet -intersect $hop -filter {lower_layer_name==M5}] }
  }
  redirect $EXP/check_pg_drc.rpt {check_pg_drc -ignore_std_cells}
}]} { exit }

if {![buoc place_opt      pg             place_opt      {place_opt}]} { exit }
if {![buoc clock_opt_cts  place_opt      clock_opt_cts  {clock_opt -from build_clock -to route_clock}]} { exit }
if {![buoc clock_opt_opto clock_opt_cts  clock_opt_opto {clock_opt -from final_opto -to final_opto}]} { exit }
if {![buoc route_auto     clock_opt_opto route_auto     {route_auto}]} { exit }
if {![buoc route_opt      route_auto     route_opt      {route_opt}]} { exit }
if {![buoc chip_finish    route_opt      chip_finish    {
  create_stdcell_fillers -lib_cells [get_lib_cells */SHFILL*]
  connect_pg_net
  add_redundant_vias
  redirect -tee $EXP/drc_chip_finish.rpt {check_routes}
  puts "MC| hop le hoa: [dem_legality] vi pham"
  redirect -tee $EXP/check_pg_connectivity.rpt {check_pg_connectivity}
  redirect -tee $EXP/check_lvs.rpt {check_lvs -max_errors 0}
  foreach_in_collection e [get_drc_errors -quiet -error_data [open_drc_error_data ${D}_floatingPG.err]] {
    puts "MC| con tha noi: [get_attribute $e error_info] [get_attribute $e bbox]"
  }
}]} { exit }

set_svf -off
write_verilog -exclude {pg_objects filler_cells} $OUT/bit_slice.v
write_parasitics -format spef -output $OUT/bit_slice
foreach c {slow fast} {
  current_scenario func_$c
  write_sdc -output $OUT/${D}_$c.sdc
  redirect $EXP/timing_$c.rpt {
    report_timing -scenarios func_$c -delay_type [expr {$c eq "slow" ? "max" : "min"}] -max_paths 5 -nosplit}
}
puts "MC| TONG = [expr {[clock seconds]-$T0}] giay"
exit
