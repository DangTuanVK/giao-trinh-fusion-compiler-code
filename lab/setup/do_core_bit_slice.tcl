# do_core_bit_slice.tcl - CHI DOC. Doc bien block va vung loi cua bit_slice.
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_slice.nlib
open_block -read bit_slice/pg
puts "CB| core  = [get_attribute [get_core_area] bbox]"
puts "CB| block = [get_attribute [current_block] boundary_bbox]"
puts "CB| so hang site = [sizeof_collection [get_site_rows]]"
exit
