################################################################################
# chuoi_luong_pg.tcl  -  Luong bit_coin tu place_opt toi chip_finish tren mang nguon
# da sua (pg_bit_coin_sua.tcl), cong da co toa do, DFFARX1_HVT bi cam.
#
# Vao : checkpoints/bit_coin_pg.nlib, nhan pin_place
# Ra  : cung thu vien, nhan place_opt ... chip_finish; bao cao o expected/bit_coin_pg/
#
# So voi chuoi_luong_cam.tcl: khac mang nguon, va chip_finish chi chen */SHFILL*
# (mau */*FILL* bat ca o DHFILL cao hai hang, chung chong len nhau). Nho the so
# sanh hai luot la so anh huong cua mang nguon.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_coin
# BAN=pg (mac dinh) hoac hep: xem pg_bit_coin_sua.tcl. Ban hep con mo khoa o tie.
set BAN [expr {[info exists env(BAN)] ? $env(BAN) : "pg"}]
set OUT $LAB_ROOT/expected/bit_coin_$BAN
set T0  [clock seconds]
file mkdir $OUT
file delete -force $OUT/chi_so.txt
open_lib $LAB_ROOT/checkpoints/${D}_$BAN.nlib

# Bon chi so cua cau 23.09, gom dan trong suot lan chay.
array set CHI_SO {}
proc ghi_chi_so {ten gia_tri} {
  global CHI_SO OUT
  set CHI_SO($ten) $gia_tri
  puts "CHISO| $ten = $gia_tri"
  set f [open $OUT/chi_so.txt a]
  puts $f "$ten\t$gia_tri"
  close $f
}

################################################################################
# QoR: WNS nho nhat, TNS tong, so duong vi pham tong.
################################################################################
proc qor {nhan} {
  global OUT
  # Sua 2026-12-25: ban truoc tim chuoi "Critical Path Slack" trong dau ra cua
  # report_qor -summary, von khong in chuoi do, nen moi dong QOR| deu ra "?".
  # Doc thang dong "Design (Setup)" cua bang tom tat: WNS, TNS, so duong vi pham.
  redirect -variable r {catch {report_qor -summary}}
  set wns "" ; set tns 0.0 ; set nvp 0 ; set co_tns 0
  foreach ln [split $r "\n"] {
    if {[regexp {^Design\s+\(Setup\)\s+(-?[0-9.]+)\s+(-?[0-9.]+)\s+([0-9]+)} $ln -> a b c]} {
      set wns $a ; set tns $b ; set nvp $c ; set co_tns 1
    }
  }
  if {$wns eq ""}  { set wns "?" }
  if {!$co_tns}    { set tns "?" }
  set leaf [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]
  set buf  [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && ref_name=~*BUF*}]]
  puts "QOR| $nhan : leaf=$leaf buf=$buf wns=$wns tns=$tns violating=$nvp"
  redirect $OUT/qor_$nhan.rpt    {catch {report_qor}}
  redirect $OUT/qor_summary_$nhan.rpt {catch {report_qor -summary}}
  redirect $OUT/area_$nhan.rpt   {catch {report_area}}
  redirect $OUT/timing_$nhan.rpt {catch {report_timing -max_paths 5}}
  return $wns
}

proc giai_doan {ten tu den lenh} {
  global D BAN
  set T [clock seconds]
  lab_stamp "BAT DAU $ten"
  if {[catch {
    copy_block -from $D/$tu -to $D/$den
    open_block $D/$den
    set lc [get_lib_cells */DFFARX1_HVT]
    set_lib_cell_purpose -include none $lc
    if {$BAN eq "hep"} {
      # SAED32 khoa san TIEH, TIEL; khong mo thi bo di day tu keo day VSS toi tung chan
      set tie [get_lib_cells */TIE*]
      set_attribute $tie dont_touch false ; set_attribute $tie dont_use false
      set_lib_cell_purpose -include optimization $tie
      set_app_options -name opt.tie_cell.max_fanout -value 20
    }
    puts "LG| $ten : DFFARX1_HVT bi cam, purpose = '[get_attribute -quiet $lc valid_purposes]'"
    uplevel #0 $lenh
    puts "LG| $ten : so o DFFARX1_HVT cuoi giai doan = [sizeof_collection [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT}]]"
    set_lib_cell_purpose -include all $lc
  } e]} {
    catch {set_lib_cell_purpose -include all [get_lib_cells */DFFARX1_HVT]}
    puts "LG| $ten THAT BAI: $e"
    return 0
  }
  puts "LG| RUNTIME $ten = [expr {[clock seconds]-$T}] giay"
  qor $den
  save_block
  save_lib
  return 1
}

# Doc so lieu tu mot file bao cao check_routes.
#   ZRT-740 : so cong chua dat ma bo dinh tuyen phai doan
#   open    : Total number of open nets
#   drc     : Total number of DRCs
proc doc_check_routes {duong nhan} {
  if {![file exists $duong]} { puts "LG| khong thay $duong" ; return }
  set fh [open $duong r] ; set noi_dung [read $fh] ; close $fh
  set zrt 0 ; set opn "?" ; set drc "?"
  foreach ln [split $noi_dung "\n"] {
    if {[string match {*ZRT-740*} $ln]} { incr zrt }
    if {[regexp {Total number of open nets = ([0-9]+)} $ln -> v]} { set opn $v }
    if {[regexp {Total number of DRCs = ([0-9]+)} $ln -> v]}      { set drc $v }
  }
  ghi_chi_so "${nhan}_ZRT740" $zrt
  ghi_chi_so "${nhan}_net_ho" $opn
  ghi_chi_so "${nhan}_DRC"    $drc
}

# So o dem clock cua tung clock, cot Clock Repeater Count cua report_clock_qor.
proc doc_clock_repeater {duong nhan} {
  if {![file exists $duong]} { puts "LG| khong thay $duong" ; return }
  set fh [open $duong r] ; set noi_dung [read $fh] ; close $fh
  foreach ln [split $noi_dung "\n"] {
    if {[regexp {^(hclk|lclk)\s+\S+\s+([0-9]+)\s+([0-9]+)\s+([0-9]+)\s} $ln -> ck sinks levels rep]} {
      ghi_chi_so "${nhan}_o_dem_clock_$ck" $rep
      ghi_chi_so "${nhan}_sink_$ck"        $sinks
    }
  }
}

################################################################################
# 1/6 place_opt, lan nay cong DA co toa do
################################################################################
if {[giai_doan "place_opt" pin_place place_opt {
  set c_hvt [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT}]
  puts "LG| doi [sizeof_collection $c_hvt] o DFFARX1_HVT sang DFFARX1_RVT"
  size_cell $c_hvt -lib_cell [get_lib_cells */DFFARX1_RVT]
  puts "LG| con lai [sizeof_collection [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT}]] o DFFARX1_HVT"
  place_opt
  if {$BAN eq "hep"} { connect_pg_net ; puts "LG| o tie = [sizeof_collection [get_cells -hier -quiet -filter {ref_name=~TIE*}]]" }
  redirect $OUT/congestion_place_opt.rpt  {catch {report_congestion}}
  redirect $OUT/utilization_place_opt.rpt {catch {report_utilization}}
  puts "LG| legality sau place_opt: [dem_legality] vi pham"
  ghi_chi_so "place_opt_legality" [dem_legality]
}]} {} else { puts "LG| DUNG o place_opt" ; exit 1 }

################################################################################
# 2/6 clock_opt giai doan 1: CTS
################################################################################
if {[giai_doan "clock_opt_cts" place_opt clock_opt_cts {
  clock_opt -from build_clock -to route_clock
  redirect $OUT/clock_qor_cts.rpt    {catch {report_clock_qor}}
  redirect $OUT/clock_timing_cts.rpt {catch {report_clock_timing -type skew}}
  catch {puts "LG| cell trong mang clock: [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && is_in_clock_network}]]"}
}]} {} else { puts "LG| DUNG o clock_opt_cts" ; exit 1 }
doc_clock_repeater $OUT/clock_qor_cts.rpt cts

################################################################################
# 3/6 clock_opt giai doan 2: final_opto
################################################################################
if {[giai_doan "clock_opt_opto" clock_opt_cts clock_opt_opto {
  clock_opt -from final_opto -to final_opto
  redirect $OUT/clock_qor_opto.rpt {catch {report_clock_qor}}
}]} {} else { puts "LG| DUNG o clock_opt_opto" ; exit 1 }
doc_clock_repeater $OUT/clock_qor_opto.rpt opto

################################################################################
# 4/6 route_auto
################################################################################
if {[giai_doan "route_auto" clock_opt_opto route_auto {
  route_auto
  redirect $OUT/drc_route_auto.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_auto" ; exit 1 }
doc_check_routes $OUT/drc_route_auto.rpt route_auto

################################################################################
# 5/6 route_opt
################################################################################
if {[giai_doan "route_opt" route_auto route_opt {
  route_opt
  redirect $OUT/drc_route_opt.rpt {catch {check_routes}}
  redirect $OUT/pg_route_opt.rpt {check_pg_connectivity}
}]} {} else { puts "LG| DUNG o route_opt" ; exit 1 }
doc_check_routes $OUT/drc_route_opt.rpt route_opt

################################################################################
# 6/6 chip_finish va write_data
################################################################################
if {[giai_doan "chip_finish" route_opt chip_finish {
  catch {create_stdcell_fillers -lib_cells {*/SHFILL128* */SHFILL64* */SHFILL3* */SHFILL2* */SHFILL1_*}}
  catch {connect_pg_net}
  catch {add_redundant_vias}
  redirect $OUT/drc_chip_finish.rpt {catch {check_routes}}
  redirect $OUT/pg_chip_finish.rpt {check_pg_connectivity}
  puts "LG| hop le: [dem_legality] vi pham"
  file mkdir $LAB_ROOT/output/bit_coin_$BAN
  catch {write_verilog $LAB_ROOT/output/bit_coin_$BAN/bit_coin.v}
  catch {write_gds     $LAB_ROOT/output/bit_coin_$BAN/bit_coin.gds}
  catch {write_def     $LAB_ROOT/output/bit_coin_$BAN/bit_coin.def}
}]} {} else { puts "LG| DUNG o chip_finish" ; exit 1 }
doc_check_routes $OUT/drc_chip_finish.rpt chip_finish

puts "LG| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "LG| HOAN TAT"
exit
