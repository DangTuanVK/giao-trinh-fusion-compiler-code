################################################################################
# do_o_dem.tcl  -  CHI DOC. Vi sao o dem cua chip_finish chong len nhau?
# So hai danh sach o dem tren bit_slice/route_opt: */*FILL* (nhu chuoi chay cua
# lab) va */SHFILL* (chi o cao mot hang). Khong luu gi.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_slice.nlib
open_block -read bit_slice/route_opt
puts "OD| hang site cao [lsort -unique [get_attribute [get_site_rows] site_height]]"
foreach_in_collection c [get_lib_cells */*FILL*_RVT] {
  puts "OD| [get_attribute $c name] rong=[get_attribute $c width] cao=[get_attribute $c height]"
}
puts "OD| truoc khi chen: chong nhau = [dem_legality]"
foreach mau {*/*FILL* */SHFILL*} {
  create_stdcell_fillers -lib_cells [get_lib_cells $mau]
  connect_pg_net
  set ds [get_cells -hier -filter {ref_name=~*FILL*}]
  array unset n ; foreach r [get_attribute $ds ref_name] { incr n($r) }
  puts "OD| $mau : so o dem = [sizeof_collection $ds], chong nhau = [dem_legality]"
  foreach r [lsort [array names n]] { puts "OD|     $r $n($r)" }
  redirect -variable d {check_routes}
  foreach ln [split $d "\n"] { if {[regexp {^Total number of (open nets|DRCs)} $ln]} { puts "OD|     $ln" } }
  remove_cells $ds
}
exit
