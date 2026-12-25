################################################################################
# T6.1: đo lại report_utilization trên chuỗi checkpoint HIỆN TẠI.
#
# Lý do: lab/expected/ch07/ có HAI báo cáo utilization cho hai trạng thái khác
# nhau, cho hai bộ số khác nhau (0,1637 và 0,1445), và cả hai đều là log thăm dò
# ngày 2026-07-29 trước khi chuỗi checkpoint được dựng lại. Chương 7 đang dùng
# bộ 0,1637. Phải biết chuỗi hiện tại cho số nào.
#
# CHỈ ĐỌC.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
foreach nhan {compile macro_place pg} {
  open_block bit_coin/$nhan
  puts "DO| ---- nhan $nhan ----"
  puts "DO| keepout margin = [sizeof_collection [get_keepout_margins -quiet]]"
  redirect -variable r {catch {report_utilization}}
  foreach ln [split $r "\n"] {
    if {[regexp {(Utilization Ratio|Total Area|Total Capacity Area|Total Area of cells|hard_macros|macro_keepouts|Ratio of excluded)} $ln]} {
      puts "DO| $nhan | [string trim $ln]"
    }
  }
  redirect $LAB_ROOT/expected/ch07/utilization_$nhan.rpt {catch {report_utilization}}
  close_block -force
}
close_lib
puts "DO| HOAN TAT"
exit
