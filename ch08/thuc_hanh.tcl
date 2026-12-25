# Bài thực hành Chương 8: Mạng nguồn: PG theo pattern
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch08/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
copy_block -from bit_coin/macro_place -to bit_coin/thu_ch08
open_block bit_coin/thu_ch08

# 0. Chuan bi
create_net -power VDD ; create_net -ground VSS
connect_pg_net
set all_macros [get_cells -hier -filter "is_hard_macro && !is_physical_only"]
create_keepout_margin -outer {3 3 3 3} $all_macros
set_pg_via_master_rule pgvia_8x10 -via_array_dimension {8 10}

# 1. Mesh tren cung M7 ngang / M8 doc
create_pg_mesh_pattern P_top -layers {
  {{horizontal_layer: M7} {width: 1.104} {spacing: interleaving}
   {pitch: 13.376} {offset: 0.856} {trim: true}}
  {{vertical_layer:   M8} {width: 4.64 } {spacing: interleaving}
   {pitch: 19.456} {offset: 6.08 } {trim: true}}
} -via_rule { {intersection: adjacent} {via_master: pgvia_8x10} }
set_pg_strategy S_top -core \
    -pattern {{name: P_top} {nets: {VSS VDD}} {offset_start: {20 20}}} \
    -extension {{stop: design_boundary_and_generate_pin}}
compile_pg -strategies {S_top}
puts "shape sau M7/M8 = [sizeof_collection [get_shapes -quiet \
        -filter {net_type==power||net_type==ground}]]"

# 2. Mesh trung gian M5 ngang / M6 doc
create_pg_mesh_pattern P_mid -layers {
  {{horizontal_layer: M5} {width: 1.104} {spacing: interleaving}
   {pitch: 19.456} {offset: 3.04} {trim: true}}
  {{vertical_layer:   M6} {width: 1.104} {spacing: interleaving}
   {pitch: 19.456} {offset: 3.04} {trim: true}}
} -via_rule { {intersection: adjacent} {via_master: default} }
set_pg_strategy S_mid -core -pattern {{name: P_mid} {nets: {VSS VDD}}} \
    -extension {{stop: design_boundary_and_generate_pin}}
set_pg_strategy_via_rule S_via_mid_top -via_rule {
  {{{strategies: {S_mid}} {layers: {M6}}}
   {{strategies: {S_top}} {layers: {M7}}} {via_master: {default}}}
}
compile_pg -strategies {S_mid} -via_rule {S_via_mid_top}

# 3. Noi chan nguon cua 1024 khoi cung
suppress_message PGR-599
create_pg_macro_conn_pattern P_macro -pin_conn_type scattered_pin -layers {M5 M6}
set_pg_strategy S_macro -macros $all_macros \
    -pattern {{pattern: P_macro} {nets: {VSS VDD}}}
compile_pg -strategies {S_macro} -ignore_drc
unsuppress_message PGR-599

# 4. Ray M1 cho o chuan
create_pg_std_cell_conn_pattern P_rail
set_pg_strategy S_rail -core \
    -blockage  {{macros_with_keepout: $all_macros}} \
    -pattern   {{pattern: P_rail} {nets: {VSS VDD}}} \
    -extension {{stop: outermost_ring} {direction: L B R T}}
set_pg_strategy_via_rule S_rail_via \
    -via_rule {{intersection: adjacent} {via_master: default}}
compile_pg -strategies {S_rail} -via_rule {S_rail_via}

# 5. Do phan bo theo lop
foreach L {M1 M2 M3 M4 M5 M6 M7 M8 M9} {
  puts "  $L = [sizeof_collection [get_shapes -quiet \
        -filter "layer_name==$L && (net_type==power||net_type==ground)"]]"
}
puts "via PG = [sizeof_collection [get_vias -quiet]]"

# 6. Kiem tra
redirect $LAB_ROOT/expected/ch08/drc.rpt  {check_pg_drc -ignore_std_cells}
redirect $LAB_ROOT/expected/ch08/conn.rpt \
    {check_pg_connectivity -check_std_cell_pins none}
save_block
