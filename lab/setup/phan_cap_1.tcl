################################################################################
# phan_cap_1.tcl  -  Luong phan cap tren bit_top, phan 1: tu RTL toi netlist da
# anh xa con nguyen 32 khoi bit_slice. Lam trong lab/run_phan_cap/.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set W $LAB_ROOT/run_phan_cap
lab_create_lib $W/anh_xa.nlib ; lab_read_rtl bit_top
create_mode func ; create_corner slow ; create_scenario -name func_slow -mode func -corner slow
read_sdc $LAB_ROOT/sdc/bit_top.sdc ; lab_doc_parasitic slow maxTLU
set_app_options -name compile.flow.autoungroup -value false
set_app_options -name compile.flow.boundary_optimization -value false
initialize_floorplan -core_utilization 0.5 -core_offset 5
compile_fusion -to initial_map
set k [get_cells -filter is_hierarchical]
puts "PC| khoi muc mot: [sizeof_collection $k], ref bit_slice*: [sizeof_collection [get_cells -filter {ref_name=~bit_slice*}]], so ref khac nhau: [llength [lsort -unique [get_attribute [get_cells -filter {ref_name=~bit_slice*}] ref_name]]]"
puts "PC| o la [sizeof_collection [get_cells -hier -filter !is_hierarchical]], SRAM [sizeof_collection [get_cells -hier -filter is_hard_macro]]"
write_verilog -exclude {pg_objects} $W/bit_top_map.v
save_block -as bit_top/map ; save_lib
exit
