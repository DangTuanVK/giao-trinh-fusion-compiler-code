################################################################################
# T6.1: đo nốt năm ô còn ghi "chưa đo" trong sách
#
#   1. Số ô đệm của bit_slice sau place_opt, clock_opt_cts, clock_opt_opto
#      (bảng ch10 và ch11 so hai thiết kế, cột bit_slice bỏ trống)
#   2. WNS/TNS của bit_coin tại nhãn pg, tức TRƯỚC place_opt
#      (bảng ch10 so "WNS trước", cột bit_coin bỏ trống)
#
# CHỈ ĐỌC. Mở nhãn ra xem rồi close_block -force, không save_block, không
# save_lib. Giống lab/setup/tra_rule_drc.tcl.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set T0 [clock seconds]

# WNS nhỏ nhất trong các path group, TNS và số đường vi phạm là tổng.
proc doc_qor {} {
  redirect -variable r {catch {report_qor -summary}}
  set wns "" ; set tns 0.0 ; set nvp 0 ; set co 0
  foreach ln [split $r "\n"] {
    if {[regexp {Critical Path Slack:\s*(-?[0-9.]+)} $ln -> v]} {
      if {$wns eq "" || $v < $wns} { set wns $v } ; set co 1
    }
    if {[regexp {Total Negative Slack:\s*(-?[0-9.]+)} $ln -> v]} { set tns [expr {$tns+$v}] }
    if {[regexp {No\. of Violating Paths:\s*([0-9]+)} $ln -> v]} { set nvp [expr {$nvp+$v}] }
  }
  if {!$co} { return "khong doc duoc report_qor -summary" }
  return "wns=$wns tns=$tns violating=$nvp"
}

# Đếm ô đệm đúng cách sách vẫn đếm: ref_name khớp *BUF*.
proc dem_buf {} {
  return [sizeof_collection [get_cells -hier -quiet \
      -filter {is_hierarchical==false && ref_name=~*BUF*}]]
}

################################################################################
# 1. bit_slice: ô đệm ở ba nhãn
################################################################################
lab_stamp "bit_slice: dem o dem"
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
foreach nhan {place_opt clock_opt_cts clock_opt_opto} {
  open_block bit_slice/$nhan
  set leaf [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]
  set buf  [dem_buf]
  set inv  [sizeof_collection [get_cells -hier -quiet \
      -filter {is_hierarchical==false && ref_name=~*INV*}]]
  puts "DO| bit_slice/$nhan : leaf=$leaf buf=$buf inv=$inv"
  close_block -force
}
close_lib

################################################################################
# 2. bit_coin: QoR tại nhãn pg, tức trước place_opt
################################################################################
lab_stamp "bit_coin/pg: doc QoR"
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
open_block bit_coin/pg
puts "DO| bit_coin/pg leaf = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
puts "DO| bit_coin/pg buf  = [dem_buf]"
puts "DO| bit_coin/pg [doc_qor]"
file mkdir $LAB_ROOT/expected/ch10
redirect $LAB_ROOT/expected/ch10/qor_pg.rpt {catch {report_qor}}
close_block -force
close_lib

puts "DO| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "DO| HOAN TAT"
exit
