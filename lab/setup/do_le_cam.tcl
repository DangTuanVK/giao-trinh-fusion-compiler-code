################################################################################
# do_le_cam.tcl - Vi sao bit_coin con 3.577 vi pham hop le hoa sau place_opt.
# Thu vien mo bang open_lib -read, khong save_block, khong save_lib.
#
# Phan 1: thu le cam cua khoi cung tren nhan place_opt, trong bo nho.
# Phan 2: dat lai khoi cung tu nhan compile voi le kieu hard_macro.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib

# --- Phan 1 -------------------------------------------------------------------
open_block bit_coin/place_opt
set m [get_cells -hier -filter is_hard_macro]
puts "LC| le hard 3 um nhu lab : [dem_legality]"
remove_keepout_margins [get_keepout_margins -of_objects $m]
puts "LC| bo het le            : [dem_legality]"
foreach w {1.6 1.7 1.8 1.9} {
  create_keepout_margin -outer [list $w $w $w $w] $m
  puts "LC| le hard $w um        : [dem_legality]"
  remove_keepout_margins [get_keepout_margins -of_objects $m]
}
close_blocks -force

# --- Phan 2 -------------------------------------------------------------------
# hard_macro giu khe giua cac khoi cung, nen phai co TRUOC create_placement.
# hard giu o chuan ra xa khoi cung, them sau roi hop le hoa lai.
open_block bit_coin/compile
set m [get_cells -hier -filter is_hard_macro]
create_keepout_margin -type hard_macro -outer {3 3 3 3} $m
create_placement -floorplan
legalize_placement
puts "LC| hard_macro, da dat   : [dem_legality]"
create_keepout_margin -type hard -outer {3 3 3 3} $m
puts "LC| them le hard         : [dem_legality]"
legalize_placement
puts "LC| hop le hoa lan hai   : [dem_legality]"
puts "LC| xong, KHONG luu"
exit
