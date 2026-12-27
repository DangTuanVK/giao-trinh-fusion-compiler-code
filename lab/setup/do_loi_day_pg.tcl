################################################################################
# do_loi_day_pg.tcl  -  Loi di day con lai cua bit_coin: loai nao, lop nao, dung net
# nguon hay net tin hieu, nam tren SRAM hay khong. Chi doc.
#   LUOT=pg|hep|cam [VIEC=day|vss] fc_shell -f setup/do_loi_day_pg.tcl
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set L $env(LUOT)
if {$L in {pg hep}} {
  open_lib -read $LAB_ROOT/checkpoints/bit_coin_$L.nlib ; open_block -read bit_coin/route_opt
} else {
  open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib ; open_block -read bit_coin/route_opt_cam
}
foreach b [get_attribute [get_cells -hier -filter "is_hard_macro"] boundary_bbox] { lappend MB [join $b] }
proc tren_sram {b} {
  global MB ; lassign [join $b] a c d e ; set x [expr {($a+$d)/2}] ; set y [expr {($c+$e)/2}]
  foreach m $MB { lassign $m x1 y1 x2 y2 ; if {$x>=$x1&&$x<=$x2&&$y>=$y1&&$y<=$y2} { return tren_SRAM } }
  return ngoai_SRAM
}
# Dem loi theo o 50 x 200 um, de thay loi co don vao mot cho khong
proc vung {b} { global o ; lassign [join $b] x y ; incr o([expr {int($x/50)*50}],[expr {int($y/200)*200}]) }
proc ghi {k vd} { global d v ; incr d($k) ; if {![info exists v($k)]} { set v($k) $vd } }
if {[info exists env(VIEC)] && $env(VIEC) eq "vss"} {
  check_pg_connectivity -nets VSS
  foreach_in_collection e [get_drc_errors -error_data [open_drc_error_data bit_coin_floatingPG.err]] {
    set b [get_attribute $e bbox]
    set s [get_shapes -quiet -intersect $b -filter {net_type==ground}]
    ghi "[get_attribute $e type_name]|[lsort -unique [get_attribute -quiet $s layer_name]]|[lsort -unique [get_attribute -quiet $s shape_use]]|[tren_sram $b]" "$b [get_attribute -quiet $e error_info]"
  }
} else {
  check_routes
  foreach_in_collection e [get_drc_errors -error_data [open_drc_error_data zroute.err]] {
    set b [get_attribute $e bbox] ; vung $b
    set nt [lsort -unique [get_attribute -quiet [get_attribute -quiet $e objects] net_type]]
    ghi "[get_attribute $e type_name]|[get_object_name [get_attribute -quiet $e layers]]|$nt|[tren_sram $b]" "$b [get_attribute -quiet $e error_info]"
  }
}
foreach k [array names d] { puts "LD| $L | $d($k) | $k | vd: [string range $v($k) 0 200]" }
foreach m [lrange [lsort -integer -decreasing -index 1 [lmap {k n} [array get o] {list $k $n}]] 0 9] { puts "LD| $L | o goc ([lindex $m 0]) um: [lindex $m 1] loi" }
puts "LD| XONG" ; exit
