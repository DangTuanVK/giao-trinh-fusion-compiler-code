################################################################################
# T2.3 tới T2.7: place_opt -> clock_opt -> route_auto -> route_opt -> chip_finish
#
# Vao : bit_coin/pg  (do lab/setup/chuoi_checkpoint.tcl tao)
# Ra  : bit_coin/{place_opt, clock_opt_cts, clock_opt_opto, route_auto, route_opt, chip_finish}
#
# Moi giai doan: copy_block -from <nhan truoc> -to <nhan moi> roi moi lam viec,
# theo dung idiom FC-RM. Moi buoc boc trong catch de mot buoc hong khong mat
# cong cua cac buoc truoc.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D  bit_coin
set T0 [clock seconds]
open_lib $LAB_ROOT/checkpoints/$D.nlib

# Thu vien duoc tao truoc khi biet can thong tin ky sinh, nen doc bo sung o day.
# Neu dung lai chuoi tu dau thi chuoi_checkpoint.tcl da lo phan nay roi.
open_block $D/pg
lab_doc_parasitic slow maxTLU
save_block
save_lib
close_block -force

proc qor {nhan thumuc} {
  global LAB_ROOT
  redirect -variable r {catch {report_qor -summary}}
  set wns "?" ; set tns "?" ; set nvp "?"
  foreach ln [split $r "\n"] {
    if {[regexp {Total Negative Slack:\s*(\S+)} $ln -> v]} { set tns $v }
    if {[regexp {Critical Path Slack:\s*(\S+)} $ln -> v]}  { set wns $v }
    if {[regexp {No. of Violating Paths:\s*(\S+)} $ln -> v]} { set nvp $v }
  }
  set leaf  [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]
  set buf   [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && ref_name=~*BUF*}]]
  puts "QOR| $nhan : leaf=$leaf buf=$buf slack=$wns tns=$tns violating=$nvp"
  redirect $LAB_ROOT/expected/$thumuc/qor_$nhan.rpt   {catch {report_qor}}
  redirect $LAB_ROOT/expected/$thumuc/area_$nhan.rpt  {catch {report_area}}
  redirect $LAB_ROOT/expected/$thumuc/timing_$nhan.rpt {catch {report_timing -max_paths 5}}
}

proc giai_doan {ten tu den thumuc lenh} {
  global D
  set T [clock seconds]
  lab_stamp "BAT DAU $ten"
  if {[catch {
    copy_block -from $D/$tu -to $D/$den
    open_block $D/$den
    uplevel #0 $lenh
  } e]} {
    puts "LG| $ten THAT BAI: $e"
    return 0
  }
  puts "LG| RUNTIME $ten = [expr {[clock seconds]-$T}] giay"
  qor $den $thumuc
  save_block
  save_lib
  return 1
}

################################################################################
# T2.3 (chuong 10): place_opt
################################################################################
if {[giai_doan "place_opt" pg place_opt ch10 {
  place_opt
  redirect $LAB_ROOT/expected/ch10/congestion.rpt {catch {report_congestion}}
  redirect $LAB_ROOT/expected/ch10/utilization.rpt {catch {report_utilization}}
  puts "LG| legality sau place_opt: [dem_legality] vi pham"
}]} {} else { puts "LG| DUNG o place_opt" ; exit }

################################################################################
# T2.4 (chuong 11): clock_opt, hai giai doan CTS roi opto
################################################################################
if {[giai_doan "clock_opt_cts" place_opt clock_opt_cts ch11 {
  clock_opt -from build_clock -to route_clock
  redirect $LAB_ROOT/expected/ch11/clock_qor.rpt   {catch {report_clock_qor}}
  redirect $LAB_ROOT/expected/ch11/clock_timing.rpt {catch {report_clock_timing -type skew}}
  catch {puts "LG| cell clock: [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && is_in_clock_network}]]"}
}]} {} else { puts "LG| DUNG o clock_opt_cts" ; exit }

if {[giai_doan "clock_opt_opto" clock_opt_cts clock_opt_opto ch11 {
  clock_opt -from final_opto -to final_opto
}]} {} else { puts "LG| DUNG o clock_opt_opto" ; exit }

################################################################################
# T2.5 (chuong 12): route_auto
################################################################################
if {[giai_doan "route_auto" clock_opt_opto route_auto ch12 {
  route_auto
  redirect $LAB_ROOT/expected/ch12/drc_route_auto.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_auto" ; exit }

################################################################################
# T2.6 (chuong 12): route_opt
################################################################################
if {[giai_doan "route_opt" route_auto route_opt ch12 {
  route_opt
  redirect $LAB_ROOT/expected/ch12/drc_route_opt.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_opt" ; exit }

################################################################################
# T2.7 (chuong 13): chip_finish va write_data
################################################################################
if {[giai_doan "chip_finish" route_opt chip_finish ch13 {
  # LOI DA BIET, giu lai de so trong sach khop: mau nay bat ca o DHFILL cao hai hang,
  # chung chong len nhau. Lam that thi dung */SHFILL*. Xem Chuong 13.
  catch {create_stdcell_fillers -lib_cells [get_lib_cells */*FILL*] }
  catch {connect_pg_net}
  # 2026-07-31: ten dung la add_, khong phai create_. Ban chay 2026-07-30
  # dung ten sai va catch nuot loi CMD-005, nen log cu KHONG co buoc nay.
  catch {add_redundant_vias}
  redirect $LAB_ROOT/expected/ch13/drc_chip_finish.rpt {catch {check_routes}}
  file mkdir $LAB_ROOT/output
  catch {write_verilog $LAB_ROOT/output/bit_coin.v}
  catch {write_gds     $LAB_ROOT/output/bit_coin.gds}
  catch {write_def     $LAB_ROOT/output/bit_coin.def}
}]} {} else { puts "LG| DUNG o chip_finish" ; exit }

puts "LG| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "LG| HOAN TAT"
exit
