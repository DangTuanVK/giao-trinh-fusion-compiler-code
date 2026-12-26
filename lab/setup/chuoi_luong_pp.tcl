################################################################################
# Cau 23.09, giai doan 2/2: chay lai luong tu place_opt toi chip_finish
# tren thiet ke DA co chan bien.
#
# Vao : bit_coin/pin_place  (do lab/setup/place_pins.tcl tao)
# Ra  : bit_coin/{place_opt_pp, clock_opt_cts_pp, clock_opt_opto_pp,
#                 route_auto_pp, route_opt_pp, chip_finish_pp}
#
# MOI NHAN CU GIU NGUYEN. Nhan moi deu co duoi _pp, bao cao moi deu nam trong
# lab/expected/place_pins/, khong de len so lieu da in trong sach.
#
# Khac chuoi_luong.tcl o ba diem:
#   1. Xuat phat tu pin_place chu khong phai pg.
#   2. proc qor lay WNS = NHO NHAT trong cac path group, TNS va so duong vi pham
#      = TONG. Ban cu lay gia tri CUOI CUNG doc duoc, dung sai tuy thu tu in.
#      Xem cau 14.08 phu luc G: lay dong dau tien ra +5,54 ns trong khi WNS that
#      la -0,46 ns.
#   3. Ghi thang bon chi so cua cau 23.09 ra lab/expected/place_pins/chi_so.txt.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_coin
set OUT $LAB_ROOT/expected/place_pins
set T0  [clock seconds]
file mkdir $OUT
file delete -force $OUT/chi_so.txt
open_lib $LAB_ROOT/checkpoints/$D.nlib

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
  redirect -variable r {catch {report_qor -summary}}
  set wns "" ; set tns 0.0 ; set nvp 0 ; set co_tns 0
  foreach ln [split $r "\n"] {
    if {[regexp {Critical Path Slack:\s*(-?[0-9.]+)} $ln -> v]} {
      if {$wns eq "" || $v < $wns} { set wns $v }
    }
    if {[regexp {Total Negative Slack:\s*(-?[0-9.]+)} $ln -> v]} {
      set tns [expr {$tns + $v}] ; set co_tns 1
    }
    if {[regexp {No\. of Violating Paths:\s*([0-9]+)} $ln -> v]} { set nvp [expr {$nvp + $v}] }
  }
  if {$wns eq ""}  { set wns "?" }
  if {!$co_tns}    { set tns "?" }
  set leaf [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]
  set buf  [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && ref_name=~*BUF*}]]
  puts "QOR| $nhan : leaf=$leaf buf=$buf wns=$wns tns=$tns violating=$nvp"
  redirect $OUT/qor_$nhan.rpt    {catch {report_qor}}
  redirect $OUT/area_$nhan.rpt   {catch {report_area}}
  redirect $OUT/timing_$nhan.rpt {catch {report_timing -max_paths 5}}
  return $wns
}

proc giai_doan {ten tu den lenh} {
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
if {[giai_doan "place_opt_pp" pin_place place_opt_pp {
  place_opt
  redirect $OUT/congestion_place_opt_pp.rpt  {catch {report_congestion}}
  redirect $OUT/utilization_place_opt_pp.rpt {catch {report_utilization}}
  puts "LG| legality sau place_opt: [dem_legality] vi pham"
  ghi_chi_so "place_opt_legality" [dem_legality]
}]} {} else { puts "LG| DUNG o place_opt_pp" ; exit 1 }

################################################################################
# 2/6 clock_opt giai doan 1: CTS
################################################################################
if {[giai_doan "clock_opt_cts_pp" place_opt_pp clock_opt_cts_pp {
  clock_opt -from build_clock -to route_clock
  redirect $OUT/clock_qor_cts_pp.rpt    {catch {report_clock_qor}}
  redirect $OUT/clock_timing_cts_pp.rpt {catch {report_clock_timing -type skew}}
  catch {puts "LG| cell trong mang clock: [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && is_in_clock_network}]]"}
}]} {} else { puts "LG| DUNG o clock_opt_cts_pp" ; exit 1 }
doc_clock_repeater $OUT/clock_qor_cts_pp.rpt cts

################################################################################
# 3/6 clock_opt giai doan 2: final_opto
################################################################################
if {[giai_doan "clock_opt_opto_pp" clock_opt_cts_pp clock_opt_opto_pp {
  clock_opt -from final_opto -to final_opto
  redirect $OUT/clock_qor_opto_pp.rpt {catch {report_clock_qor}}
}]} {} else { puts "LG| DUNG o clock_opt_opto_pp" ; exit 1 }
doc_clock_repeater $OUT/clock_qor_opto_pp.rpt opto

################################################################################
# 4/6 route_auto
################################################################################
if {[giai_doan "route_auto_pp" clock_opt_opto_pp route_auto_pp {
  route_auto
  redirect $OUT/drc_route_auto_pp.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_auto_pp" ; exit 1 }
doc_check_routes $OUT/drc_route_auto_pp.rpt route_auto

################################################################################
# 5/6 route_opt
################################################################################
if {[giai_doan "route_opt_pp" route_auto_pp route_opt_pp {
  route_opt
  redirect $OUT/drc_route_opt_pp.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_opt_pp" ; exit 1 }
doc_check_routes $OUT/drc_route_opt_pp.rpt route_opt

################################################################################
# 6/6 chip_finish va write_data
################################################################################
if {[giai_doan "chip_finish_pp" route_opt_pp chip_finish_pp {
  # LOI DA BIET, giu lai de so trong sach khop: mau nay bat ca o DHFILL cao hai hang,
  # chung chong len nhau. Lam that thi dung */SHFILL*. Xem Chuong 13.
  catch {create_stdcell_fillers -lib_cells [get_lib_cells */*FILL*]}
  catch {connect_pg_net}
  catch {add_redundant_vias}
  redirect $OUT/drc_chip_finish_pp.rpt {catch {check_routes}}
  file mkdir $LAB_ROOT/output/pp
  catch {write_verilog $LAB_ROOT/output/pp/bit_coin.v}
  catch {write_gds     $LAB_ROOT/output/pp/bit_coin.gds}
  catch {write_def     $LAB_ROOT/output/pp/bit_coin.def}
}]} {} else { puts "LG| DUNG o chip_finish_pp" ; exit 1 }
doc_check_routes $OUT/drc_chip_finish_pp.rpt chip_finish

puts "LG| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "LG| HOAN TAT"
exit
