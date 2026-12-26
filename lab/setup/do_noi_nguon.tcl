################################################################################
# do_noi_nguon.tcl  -  CHI DOC. Ray M1 cua o chuan co noi len luoi nguon khong?
# Dem via PG theo lop va chay check_pg_connectivity KHONG kem
# "-check_std_cell_pins none", vi tuy chon do giau dung phan o chuan ho nguon.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
foreach {d n lib} {bit_slice route_opt bit_slice.nlib bit_coin route_opt_cam bit_coin.nlib bit_slice route_opt bit_slice_mcmm.nlib} {
  open_lib -read $LAB_ROOT/checkpoints/$lib
  open_block -read $d/$n
  puts "NN| ===== $lib : $d/$n ====="
  array unset k
  foreach y [get_attribute [get_vias -filter {net_type==power||net_type==ground}] lower_layer_name] { incr k($y) }
  foreach y [lsort [array names k]] { puts "NN| via tu $y len : $k($y)" }
  redirect -variable r {check_pg_connectivity}
  foreach ln [split $r "\n"] {
    if {[regexp {Verify net|Number of (floating (wires|std|hard)|Standard|VDD Wires|VSS Wires)} $ln]} { puts "NN| [string trim $ln *]" }
  }
  close_block -force ; close_lib
}
exit
