################################################################################
# T2.10: chay tron luong tren bit_slice, luu du 8 moc
#
# bit_slice la ban thu nho cua bit_coin (191 cell, 2 macro) dung cho bai tap.
# Cung RTL, cung thu vien; SDC rieng (bit_slice.sdc), cung chu ky 1 ns.
#
# Thu tu giong chuoi cua bit_coin, da rut ra tu do dac:
#   init -> floorplan -> compile -> place -> pg -> place_opt
#        -> clock_opt_cts -> clock_opt_opto -> route_auto -> route_opt -> chip_finish
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D  bit_slice
set LIB $LAB_ROOT/checkpoints/$D.nlib
set T0 [clock seconds]
lab_check_paths

proc bao {nhan thumuc} {
  global LAB_ROOT
  set leaf [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]
  set unm  [sizeof_collection [get_cells -hier -quiet -filter {is_unmapped}]]
  set shp  [sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]
  redirect -variable r {catch {report_qor -summary}}
  set wns "?" ; set tns "?"
  foreach ln [split $r "\n"] {
    if {[regexp {Critical Path Slack:\s*(\S+)} $ln -> v]}  { set wns $v }
    if {[regexp {Total Negative Slack:\s*(\S+)} $ln -> v]} { set tns $v }
  }
  puts "BS| $nhan : leaf=$leaf unmapped=$unm shapePG=$shp slack=$wns tns=$tns"
  redirect $LAB_ROOT/expected/bit_slice/qor_$nhan.rpt  {catch {report_qor}}
  redirect $LAB_ROOT/expected/bit_slice/area_$nhan.rpt {catch {report_area}}
}

proc buoc {ten tu den lenh} {
  global D
  set T [clock seconds]
  lab_stamp "bit_slice: $ten"
  if {[catch {
    if {$tu ne ""} { copy_block -from $D/$tu -to $D/$den ; open_block $D/$den }
    uplevel #0 $lenh
  } e]} { puts "BS| $ten THAT BAI: $e" ; return 0 }
  puts "BS| RUNTIME $ten = [expr {[clock seconds]-$T}] giay"
  bao $den ""
  save_block ; save_lib
  return 1
}

################################################################################
# 1. init_design
################################################################################
lab_stamp "bit_slice: init_design"
set T [clock seconds]
lab_create_lib $LIB
lab_read_rtl $D
create_mode func
create_corner slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func
catch {read_sdc $LAB_ROOT/sdc/$D.sdc}
lab_doc_parasitic slow maxTLU
puts "BS| RUNTIME init_design = [expr {[clock seconds]-$T}] giay"
bao init_design ""
save_block ; save_block -as $D/init_design ; save_lib

################################################################################
# 2..11
################################################################################
if {![buoc floorplan  init_design floorplan  {initialize_floorplan -core_utilization 0.5 -core_offset 5
  puts "BS| core bbox = [get_attribute [current_block] boundary_bbox]"
  puts "BS| site row  = [sizeof_collection [get_site_rows -quiet]]"}]} { exit }

if {![buoc compile    floorplan   compile     {compile_fusion -to initial_map}]} { exit }

if {![buoc place      compile     macro_place {create_placement -floorplan
  puts "BS| legality truoc = [dem_legality]"
  legalize_placement
  puts "BS| legality sau   = [dem_legality]"}]} { exit }

if {![buoc pg         macro_place pg          {
  create_net -power VDD ; create_net -ground VSS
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
    {{horizontal_layer: M5} {width: 1.104} {spacing: interleaving} {pitch: 19.456} {offset: 3.04} {trim: true}}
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
  create_pg_std_cell_conn_pattern P_rail
  set_pg_strategy S_rail -core -pattern {{pattern: P_rail} {nets: {VSS VDD}}} \
      -extension {{stop: outermost_ring} {direction: L B R T}}
  # LOI DA BIET, giu lai de so trong sach khop: "adjacent" de troi moi ray M1.
  # Lam that thi dung {intersection: all}. Xem muc "Ray M1 khong noi len luoi", Chuong 8.
  set_pg_strategy_via_rule S_rail_via -via_rule {{intersection: adjacent} {via_master: default}}
  compile_pg -strategies {S_rail} -via_rule {S_rail_via}
  redirect $LAB_ROOT/expected/bit_slice/check_pg_drc.rpt {catch {check_pg_drc -ignore_std_cells}}
}]} { exit }

if {![buoc place_opt      pg            place_opt      {place_opt}]} { exit }
if {![buoc clock_opt_cts  place_opt     clock_opt_cts  {clock_opt -from build_clock -to route_clock
  redirect $LAB_ROOT/expected/bit_slice/clock_qor.rpt {catch {report_clock_qor}}}]} { exit }
if {![buoc clock_opt_opto clock_opt_cts clock_opt_opto {clock_opt -from final_opto -to final_opto}]} { exit }
if {![buoc route_auto     clock_opt_opto route_auto    {route_auto
  redirect $LAB_ROOT/expected/bit_slice/drc_route_auto.rpt {catch {check_routes}}}]} { exit }
if {![buoc route_opt      route_auto    route_opt      {route_opt
  redirect $LAB_ROOT/expected/bit_slice/drc_route_opt.rpt {catch {check_routes}}}]} { exit }
if {![buoc chip_finish    route_opt     chip_finish    {
  # LOI DA BIET, giu lai de so trong sach khop: mau nay bat ca o DHFILL cao hai hang,
  # chung chong len nhau. Lam that thi dung */SHFILL*. Xem Chuong 13.
  catch {create_stdcell_fillers -lib_cells [get_lib_cells */*FILL*]}
  catch {connect_pg_net}
  # 2026-07-31: ten dung la add_, khong phai create_. Xem chuoi_luong.tcl
  catch {add_redundant_vias}
  redirect $LAB_ROOT/expected/bit_slice/drc_chip_finish.rpt {catch {check_routes}}
  file mkdir $LAB_ROOT/output
  catch {write_verilog $LAB_ROOT/output/bit_slice.v}
  catch {write_gds     $LAB_ROOT/output/bit_slice.gds}
}]} { exit }

puts "BS| ---- kiem chung cac nhan ----"
foreach n {init_design floorplan compile macro_place pg place_opt clock_opt_cts clock_opt_opto route_auto route_opt chip_finish} {
  if {[catch {open_block $D/$n} e]} { puts "BS| NHAN $n : KHONG MO DUOC" ; continue }
  puts "BS| NHAN $n : leaf=[sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]] unmapped=[sizeof_collection [get_cells -hier -quiet -filter {is_unmapped}]] shapePG=[sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]"
  close_block -force
}
puts "BS| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "BS| HOAN TAT"
exit
