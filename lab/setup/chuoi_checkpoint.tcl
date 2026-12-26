################################################################################
# Dung toan bo chuoi checkpoint cua bit_coin, tu RTL
#
# DUNG IDIOM CUA FC-RM: moi giai doan bat dau bang
#     copy_block -from <nhan truoc> -to <nhan moi>
# roi moi lam viec tren nhan moi. Mo thang nhan cu ra sua se lam hong
# tat ca cac nhan truoc do (da tai hien duoc, xem thi_nghiem_rail.md).
#
# Thu tu duoi day la thu tu CHAY DUOC, rut ra tu ba phep do:
#   1. std cell rail can netlist DA map
#   2. noi chan PG macro can macro DA dat
#   3. create_placement -floorplan la placement THO, chua hop le hoa
#
#   init_design -> floorplan -> compile -> macro_place -> pg
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set LIB   $LAB_ROOT/checkpoints/bit_coin.nlib
set D     bit_coin
set T0    [clock seconds]
lab_check_paths

################################################################################
# 1/5 (chuong 9): init_design
################################################################################
lab_stamp "1/5 init_design"
set TA [clock seconds]
lab_create_lib $LIB
lab_read_rtl $D
puts "CK| cell sau elaborate = [sizeof_collection [get_cells -hier -quiet]]"
puts "CK| leaf cell          = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
puts "CK| hard macro         = [sizeof_collection [get_cells -hier -quiet -filter {is_hard_macro}]]"
puts "CK| unmapped           = [sizeof_collection [get_cells -hier -quiet -filter {is_unmapped}]]"
puts "CK| port               = [sizeof_collection [get_ports -quiet]]"
create_mode     func
create_corner   slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
# Ky sinh: bat buoc, khong co thi place_opt bao OPT-041
lab_doc_parasitic slow maxTLU
current_mode func
read_sdc $LAB_ROOT/sdc/$D.sdc
puts "CK| clock              = [get_object_name [get_clocks -quiet]]"
puts "CK| RUNTIME init       = [expr {[clock seconds]-$TA}] giay"
save_block
save_block -as $D/init_design

################################################################################
# 2/5 (chuong 7): initialize_floorplan
################################################################################
lab_stamp "2/5 initialize_floorplan"
set TA [clock seconds]
copy_block -from $D/init_design -to $D/floorplan
open_block $D/floorplan
initialize_floorplan -core_utilization 0.5 -core_offset 5
puts "CK| core bbox          = [get_attribute [current_block] boundary_bbox]"
puts "CK| site row           = [sizeof_collection [get_site_rows -quiet]]"
set r0 [index_collection [get_site_rows] 0]
puts "CK| site row\[0\] bbox    = [get_attribute $r0 bbox -quiet]"
puts "CK| RUNTIME fp         = [expr {[clock seconds]-$TA}] giay"
save_block

################################################################################
# 3/5 (chuong 9): compile_fusion
################################################################################
lab_stamp "3/5 compile_fusion -to initial_map"
set TA [clock seconds]
copy_block -from $D/floorplan -to $D/compile
open_block $D/compile
compile_fusion -to initial_map
puts "CK| leaf cell          = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
puts "CK| hard macro         = [sizeof_collection [get_cells -hier -quiet -filter {is_hard_macro}]]"
puts "CK| unmapped           = [sizeof_collection [get_cells -hier -quiet -filter {is_unmapped}]]"
puts "CK| RUNTIME compile    = [expr {[clock seconds]-$TA}] giay"
redirect $LAB_ROOT/expected/ch09/qor_after_compile.rpt  {catch {report_qor}}
redirect $LAB_ROOT/expected/ch09/area_after_compile.rpt {catch {report_area}}
save_block

################################################################################
# 4/5 (chuong 7): dat macro va std cell
################################################################################
lab_stamp "4/5 create_placement -floorplan"
set TA [clock seconds]
copy_block -from $D/compile -to $D/macro_place
open_block $D/macro_place
create_placement -floorplan
puts "CK| macro da dat       = [sizeof_collection [get_cells -hier -quiet -filter {is_hard_macro && is_placed}]]"
# create_placement -floorplan la placement THO: do duoc 112.711 vi pham chong lan,
# toan bo la std cell. Dung PG len tren do thi check_pg_drc bao 266.859 loi ma
# khong lien quan gi toi tham so mesh. legalize_placement mat 7 giay va dua ve 0.
# dem_legality dinh nghia trong lab/setup/fc_setup.tcl
puts "CK| legality truoc     = [dem_legality] vi pham"
set TL [clock seconds]
legalize_placement
puts "CK| RUNTIME legalize   = [expr {[clock seconds]-$TL}] giay"
puts "CK| legality sau       = [dem_legality] vi pham"
puts "CK| std cell da dat    = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && !is_hard_macro && is_placed}]]"
puts "CK| RUNTIME dat        = [expr {[clock seconds]-$TA}] giay"
set m0 [index_collection [get_cells -hier -filter "is_hard_macro"] 0]
puts "CK| macro bbox         = [get_attribute $m0 bbox -quiet]"
puts "CK| macro boundary_bbox= [get_attribute $m0 boundary_bbox -quiet]"
puts "CK| macro w x h        = [get_attribute $m0 width -quiet] x [get_attribute $m0 height -quiet]"
redirect $LAB_ROOT/expected/ch07/report_utilization.rpt {catch {report_utilization}}
redirect $LAB_ROOT/expected/ch07/check_legality.rpt     {catch {check_legality -verbose}}
save_block

################################################################################
# 5/5 (chuong 8): mang nguon PG
################################################################################
lab_stamp "5/5 compile_pg"
set TA [clock seconds]
copy_block -from $D/macro_place -to $D/pg
open_block $D/pg
puts "CK| ---- huong uu tien cac lop ----"
foreach L {M1 M2 M4 M5 M6 M8 M9} {
  set l [get_layers $L -quiet]
  if {[sizeof_collection $l]} {
    puts "CK| $L dir=[get_attribute $l routing_direction -quiet] pitch=[get_attribute $l pitch -quiet]"
  }
}
set m0 [index_collection [get_cells -hier -filter "is_hard_macro"] 0]
puts "CK| ---- chan PG macro ----"
foreach_in_collection p [get_pins -of_objects $m0 -filter "port_type==power||port_type==ground" -quiet] {
  puts "CK| [get_object_name $p] layer=[get_attribute $p layer_name -quiet]"
}
create_net -power VDD ; create_net -ground VSS
connect_pg_net
set all_macros [get_cells -hier -filter "is_hard_macro && !is_physical_only"]
create_keepout_margin -outer {3 3 3 3} $all_macros

# --------------------------------------------------------------------------
# Moi con so duoi day suy ra tu pitch va min_spacing THAT cua SAED32,
# khong phai so tu nghi ra:
#   M7, M8 : pitch 1,216   min_spacing 0,056
#   M2     : pitch 0,152   min_spacing 0,056
#   width  = n*pitch - n*min_spacing        (n = so track chiem)
#   pitch  = boi so nguyen cua pitch layer  (giu strap nam dung tren track)
# Kiem chung:
#   M7 width  1,104 = 1*1,216 - 2*0,056
#   M8 width  4,640 = 4*1,216 - 4*0,056
#   M7 pitch 13,376 = 11 * 1,216
#   M8 pitch 19,456 = 16 * 1,216
#   M2 pitch  9,728 = 64 * 0,152
# Bo tham so tu dat (width 2, pitch 40) da do duoc: 607.186 loi DRC.
# --------------------------------------------------------------------------
set_pg_via_master_rule pgvia_8x10 -via_array_dimension {8 10}

create_pg_mesh_pattern P_top -layers {
  {{horizontal_layer: M7} {width: 1.104} {spacing: interleaving} {pitch: 13.376} {offset: 0.856} {trim: true}}
  {{vertical_layer:   M8} {width: 4.64 } {spacing: interleaving} {pitch: 19.456} {offset: 6.08 } {trim: true}}
} -via_rule { {intersection: adjacent} {via_master: pgvia_8x10} }
set_pg_strategy S_top -core -pattern {{name: P_top} {nets: {VSS VDD}} {offset_start: {20 20}}} \
    -extension {{stop: design_boundary_and_generate_pin}}
compile_pg -strategies {S_top}
puts "CK| shape sau M7/M8    = [sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]"

# Luoi trung gian M5/M6. KHONG dung M2 nhu lab ICC2: da do duoc M2 chi tao 66 shape
# tren tong so khoang 846 strap ky vong, vi 1024 macro phu gan nua dien tich core nen
# strap M2 khong di qua duoc. M5 va M6 nam TREN lop kim loai noi bo cua macro nen
# vuot qua macro duoc, va M5 cung la lop dat chan PG cua macro.
#   M5, M6 : pitch 0,608   min_spacing 0,056
#   width 1,104 = 2 x 0,608 - 2 x 0,056   (chiem 2 track)
#   pitch 19,456 = 32 x 0,608
create_pg_mesh_pattern P_mid -layers {
  {{horizontal_layer: M5} {width: 1.104} {spacing: interleaving} {pitch: 19.456} {offset: 3.04} {trim: true}}
  {{vertical_layer:   M6} {width: 1.104} {spacing: interleaving} {pitch: 19.456} {offset: 3.04} {trim: true}}
} -via_rule { {intersection: adjacent} {via_master: default} }
set_pg_strategy S_mid -core -pattern {{name: P_mid} {nets: {VSS VDD}}} \
    -extension {{stop: design_boundary_and_generate_pin}}
set_pg_strategy_via_rule S_via_mid_top -via_rule {
  {{{strategies: {S_mid}} {layers: {M6}}} {{strategies: {S_top}} {layers: {M7}}} {via_master: {default}}}
}
compile_pg -strategies {S_mid} -via_rule {S_via_mid_top}
puts "CK| shape sau M5/M6    = [sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]"

# Noi chan PG cua 1024 macro (chan nam tren M5).
# -ignore_drc la bat buoc: khong co no thi tao duoc 0 shape (da do). DRC that
# duoc doi chieu lai bang check_pg_drc o buoc 5.
suppress_message PGR-599
create_pg_macro_conn_pattern P_macro -pin_conn_type scattered_pin -layers {M5 M6}
set_pg_strategy S_macro -macros $all_macros -pattern {{pattern: P_macro} {nets: {VSS VDD}}}
compile_pg -strategies {S_macro} -ignore_drc
unsuppress_message PGR-599
puts "CK| shape sau macro    = [sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]"

# Rail M1 cho standard cell
create_pg_std_cell_conn_pattern P_rail
set_pg_strategy S_rail -core \
    -blockage  {{macros_with_keepout: $all_macros}} \
    -pattern   {{pattern: P_rail} {nets: {VSS VDD}}} \
    -extension {{stop: outermost_ring} {direction: L B R T}}
# LOI DA BIET, giu lai de so trong sach khop: "adjacent" de troi moi ray M1.
# Lam that thi dung {intersection: all}. Xem muc "Ray M1 khong noi len luoi", Chuong 8.
set_pg_strategy_via_rule S_rail_via -via_rule {{intersection: adjacent} {via_master: default}}
compile_pg -strategies {S_rail} -via_rule {S_rail_via}
puts "CK| shape sau rail     = [sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]"
puts "CK| via PG             = [sizeof_collection [get_vias -quiet]]"
puts "CK| RUNTIME PG         = [expr {[clock seconds]-$TA}] giay"

redirect $LAB_ROOT/expected/ch08/check_pg_missing_vias.rpt {catch {check_pg_missing_vias}}
redirect $LAB_ROOT/expected/ch08/check_pg_drc.rpt          {catch {check_pg_drc -ignore_std_cells}}
redirect $LAB_ROOT/expected/ch08/check_pg_connectivity.rpt {catch {check_pg_connectivity -check_std_cell_pins none}}
redirect $LAB_ROOT/expected/ch08/report_pg_patterns.rpt    {catch {report_pg_patterns}}
redirect $LAB_ROOT/expected/ch08/report_pg_strategies.rpt  {catch {report_pg_strategies}}
save_block
save_lib

################################################################################
# Kiem chung: mo lai tung nhan, xac nhan khong nhan nao bi hong
################################################################################
lab_stamp "kiem chung cac nhan"
foreach nhan {init_design floorplan compile macro_place pg} {
  open_block $D/$nhan
  puts "CK| NHAN $nhan : unmapped=[sizeof_collection [get_cells -hier -quiet -filter {is_unmapped}]] macro_da_dat=[sizeof_collection [get_cells -hier -quiet -filter {is_hard_macro && is_placed}]] shapePG=[sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]"
  close_block -force
}
puts "CK| RUNTIME TONG       = [expr {[clock seconds]-$T0}] giay"
puts "CK| HOAN TAT"
exit
