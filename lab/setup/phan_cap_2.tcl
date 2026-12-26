################################################################################
# phan_cap_2.tcl  -  Luong phan cap tren bit_top, phan 2: quy hoach o muc top.
# Vao: run_phan_cap/bit_top_map.v (phan_cap_1.tcl), sdc/bit_top.sdc
# Ra : mot thu vien cho moi khoi, ngan sach dinh thoi trong run_phan_cap/ngan_sach/
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set W $LAB_ROOT/run_phan_cap ; cd $W
set EXP $LAB_ROOT/expected/ch20 ; file mkdir $EXP
set T0 [clock milliseconds]
proc moc {t} { puts "PC| [format %6.1f [expr {([clock milliseconds]-$::T0)/1000.0}]] s | $t" }
file delete -force top.nlib khoi split ngan_sach ; file mkdir khoi

# Du lieu ky sinh nam o cap thu vien, nen thu vien nao cung phai doc.
proc doc_tlu {} {
  set td $::SAED32/tech ; set map $td/saed32nm_tf_itf_tluplus.map
  read_parasitic_tech -layermap $map -tlup $td/saed32nm_1p9m_Cmax.lv.nxtgrd -name maxTLU
  read_parasitic_tech -layermap $map -tlup $td/saed32nm_1p9m_Cmin.lv.nxtgrd -name minTLU
}

# 1. Chia rang buoc: can netlist day du va SDC cua ca thiet ke
create_lib split.nlib -technology $TECH_FILE -ref_libs $REF_LIBS
read_verilog -top bit_top $W/bit_top_map.v
create_mode func ; create_corner slow ; create_scenario -name func_slow -mode func -corner slow
read_sdc $LAB_ROOT/sdc/bit_top.sdc
set KHOI [lsort -dictionary [get_attribute [get_cells -filter {ref_name=~bit_slice*}] ref_name]]
set_budget_options -add_blocks [get_object_name [get_cells -filter {ref_name=~bit_slice*}]]
split_constraints -output split -force
moc "split_constraints: [llength [glob split/*]] muc trong split/"
close_block -force ; close_lib -force ; file delete -force split.nlib

# 2. Doc lai netlist, chot tung khoi vao thu vien rieng
create_lib top.nlib -technology $TECH_FILE -ref_libs $REF_LIBS
foreach k $KHOI {
  create_lib khoi/$k.nlib -technology $TECH_FILE -ref_libs $REF_LIBS
  doc_tlu ; save_lib ; close_lib
}
current_lib top.nlib
foreach k $KHOI { set_ref_libs -add khoi/$k.nlib }
foreach k $KHOI { open_lib khoi/$k.nlib }
current_lib top.nlib
read_verilog -top bit_top $W/bit_top_map.v
foreach k $KHOI { commit_block -library $k.nlib $k }
moc "commit_block: [sizeof_collection [get_cells -filter {is_soft_macro}]] khoi mem"
save_lib -all

# 3. Rang buoc muc top, ky sinh, abstract dat cho
source split/bit_top/top.tcl
doc_tlu ; current_corner slow ; set_parasitic_parameters -early_spec maxTLU -late_spec maxTLU
foreach k $KHOI { exec sh -c "echo 'current_corner slow; set_parasitic_parameters -early_spec maxTLU -late_spec maxTLU' >> split/$k/top.tcl" }
set_constraint_mapping_file split/mapfile
create_abstract -placement -all_blocks -force_recreate
moc "create_abstract -placement"

# 4. Mat bang muc top, chia hinh khoi, dat khoi cung
initialize_floorplan -core_utilization 0.6 -core_offset 5
set_app_options -name plan.shaping.import_tcl_shaping_constraints -value false
shape_blocks
moc "shape_blocks"
create_placement -floorplan
moc "create_placement -floorplan"
foreach_in_collection c [get_cells -filter is_soft_macro] { puts "PC| khoi [get_object_name $c] [get_attribute $c ref_name] [get_attribute $c boundary_bbox]" }
puts "PC| bien chip [get_attribute [current_block] boundary_bbox]"

# 5. Chan bien khoi
set_block_pin_constraints -allowed_layers {M3 M4 M5 M6} -self
set_block_pin_constraints -allowed_layers {M3 M4 M5 M6}
place_pins -self
place_pins
moc "place_pins"
redirect $EXP/pc_check_pin.rpt {check_pin_placement}
save_lib -all

exit
