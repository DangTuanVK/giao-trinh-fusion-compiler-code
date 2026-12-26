################################################################################
# do_loi_nen.tcl  -  Cau 8.10: loi nen cua check_pg_drc thuoc luat nao, khoi nao.
# Vao: thu vien co nhan bit_coin/pg da sua mang nguon (chi mo -read).
#      Mac dinh checkpoints/bit_coin_pg.nlib; doi bang bien moi truong LOI_NEN_LIB,
#      LOI_NEN_NHAN.
# Ra : cac dong LN| tren man hinh
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set lib $LAB_ROOT/checkpoints/bit_coin_pg.nlib ; set nhan bit_coin/pg
if {[info exists env(LOI_NEN_LIB)]}  { set lib  $env(LOI_NEN_LIB) }
if {[info exists env(LOI_NEN_NHAN)]} { set nhan $env(LOI_NEN_NHAN) }
open_lib -read $lib ; open_block -read $nhan
redirect /dev/null {check_pg_drc -ignore_std_cells}
set ed [open_drc_error_data DRC_report_by_check_pg_drc]

# 1. Dem theo ten luat
set es [get_drc_errors -error_data $ed]
puts "LN| tong so loi [sizeof_collection $es]"
array unset luat
foreach i [get_attribute $es error_info] {
  if {![regexp {Required by (\S+) rule} $i -> t]} { set t khong_ro }
  incr luat($t)
}
foreach t [array names luat] { puts "LN| luat $t : $luat($t)" }

# 2. Gan tung loi M2 ve khoi SRAM chua no, theo o luoi 10 um cho nhanh
array unset o
foreach_in_collection m [get_cells -hier -filter is_hard_macro] {
  lassign [join [get_attribute $m boundary_bbox]] x1 y1 x2 y2
  set n [get_object_name $m] ; set goc($n) $x1 ; set dem($n) 0
  for {set i [expr {int($x1/10)}]} {$i <= int($x2/10)} {incr i} {
    for {set j [expr {int($y1/10)}]} {$j <= int($y2/10)} {incr j} { lappend o($i,$j) [list $n $x1 $y1 $x2 $y2] }
  }
}
set ngoai 0
foreach_in_collection e $es {
  if {[lindex [get_attribute -quiet [get_attribute -quiet $e layers] name] 0] ne "M2"} continue
  lassign [join [get_attribute $e bbox]] a b c d
  set x [expr {($a+$c)/2.0}] ; set y [expr {($b+$d)/2.0}] ; set thay 0
  set k [expr {int($x/10)}],[expr {int($y/10)}]
  if {[info exists o($k)]} {
    foreach m $o($k) {
      lassign $m n x1 y1 x2 y2
      if {$x>=$x1 && $x<=$x2 && $y>=$y1 && $y<=$y2} { incr dem($n) ; set thay 1 ; break }
    }
  }
  if {!$thay} { incr ngoai }
}
array unset bang
foreach n [array names dem] { incr bang($dem($n)) }
foreach v [lsort -integer [array names bang]] { puts "LN| M2: $bang($v) khoi co $v loi" }
puts "LN| M2: $ngoai loi nam ngoai moi khoi"
foreach n [lsort [array names dem]] { if {$dem($n)<16} { puts "LN| thieu: $n x=$goc($n)" } }
exit
