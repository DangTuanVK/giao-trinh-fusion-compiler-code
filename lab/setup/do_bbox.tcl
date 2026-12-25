################################################################################
# do_bbox.tcl  -  CHI DOC. Doc bbox va boundary_bbox cua khoi cung dau tien
# tai hai nhan macro_place va pg. Khong save_block, khong save_lib.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
foreach n {macro_place pg} {
  open_block -read bit_coin/$n
  set m [index_collection [get_cells -hier -filter {is_hard_macro}] 0]
  puts "BB| nhan $n : [get_object_name $m]"
  puts "BB|   bbox          = [get_attribute $m bbox]"
  puts "BB|   boundary_bbox = [get_attribute $m boundary_bbox]"
  puts "BB|   width x hgt   = [get_attribute $m width] x [get_attribute $m height]"
  puts "BB|   orientation   = [get_attribute $m orientation]"
  puts "BB|   so le cam     = [sizeof_collection [get_keepout_margins -quiet -of_objects [get_cells -hier -filter {is_hard_macro}]]]"
  puts "BB|   core          = [get_attribute [get_core_area] bbox]"
  puts "BB|   block         = [get_attribute [current_block] boundary_bbox]"
  close_blocks -force
}
exit
