################################################################################
# chuoi_luong_cam.tcl - Chay lai luong tu place_opt toi chip_finish voi o thu vien
# DFFARX1_HVT BI CAM. Ly do: o corner cua lab, o nay co setup chan D 1,25 ns va
# CLK toi Q hon 2 ns; 649 o con ket o no dung sau gan het vi pham setup cua
# bit_coin/route_opt_pp (xem book/chapters/ch14, muc "Vi sao thoi gian setup lon").
#
# Vao : bit_coin/pin_place  (da co chan bien)
# Ra  : bit_coin/{place_opt_cam, clock_opt_cts_cam, clock_opt_opto_cam,
#                 route_auto_cam, route_opt_cam, chip_finish_cam}
# MOI NHAN CU GIU NGUYEN. Bao cao nam trong lab/expected/cam_dff_hvt/.
#
# Khac chuoi_luong_pp.tcl o dung hai diem:
#   1. Truoc place_opt, doi moi o DFFARX1_HVT dang co sang DFFARX1_RVT (tai nhan
#      pin_place co 21.118 o nhu vay, vi compile anh xa het thanh ghi vao HVT).
#   2. O moi giai doan, DFFARX1_HVT bi loai khoi moi muc dich bang
#      set_lib_cell_purpose -include none, va duoc tra lai (-include all) truoc
#      khi luu, de thu vien checkpoint khong mang theo thiet lap nay.
# Them: moi giai doan luu report_qor -summary (co ca hold) ra qor_summary_<nhan>.rpt.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_coin
set OUT $LAB_ROOT/expected/cam_dff_hvt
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
  global D
  set T [clock seconds]
  lab_stamp "BAT DAU $ten"
  if {[catch {
    copy_block -from $D/$tu -to $D/$den
    open_block $D/$den
    set lc_cam [get_lib_cells */DFFARX1_HVT]
    set_lib_cell_purpose -include none $lc_cam
    puts "LG| $ten : DFFARX1_HVT bi cam, purpose = '[get_attribute -quiet $lc_cam valid_purposes]'"
    uplevel #0 $lenh
    puts "LG| $ten : so o DFFARX1_HVT cuoi giai doan = [sizeof_collection [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT}]]"
    set_lib_cell_purpose -include all $lc_cam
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
if {[giai_doan "place_opt_cam" pin_place place_opt_cam {
  set c_hvt [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT}]
  puts "LG| doi [sizeof_collection $c_hvt] o DFFARX1_HVT sang DFFARX1_RVT"
  size_cell $c_hvt -lib_cell [get_lib_cells */DFFARX1_RVT]
  puts "LG| con lai [sizeof_collection [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT}]] o DFFARX1_HVT"
  place_opt
  redirect $OUT/congestion_place_opt_cam.rpt  {catch {report_congestion}}
  redirect $OUT/utilization_place_opt_cam.rpt {catch {report_utilization}}
  puts "LG| legality sau place_opt: [dem_legality] vi pham"
  ghi_chi_so "place_opt_legality" [dem_legality]
}]} {} else { puts "LG| DUNG o place_opt_cam" ; exit 1 }

################################################################################
# 2/6 clock_opt giai doan 1: CTS
################################################################################
if {[giai_doan "clock_opt_cts_cam" place_opt_cam clock_opt_cts_cam {
  clock_opt -from build_clock -to route_clock
  redirect $OUT/clock_qor_cts_cam.rpt    {catch {report_clock_qor}}
  redirect $OUT/clock_timing_cts_cam.rpt {catch {report_clock_timing -type skew}}
  catch {puts "LG| cell trong mang clock: [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && is_in_clock_network}]]"}
}]} {} else { puts "LG| DUNG o clock_opt_cts_cam" ; exit 1 }
doc_clock_repeater $OUT/clock_qor_cts_cam.rpt cts

################################################################################
# 3/6 clock_opt giai doan 2: final_opto
################################################################################
if {[giai_doan "clock_opt_opto_cam" clock_opt_cts_cam clock_opt_opto_cam {
  clock_opt -from final_opto -to final_opto
  redirect $OUT/clock_qor_opto_cam.rpt {catch {report_clock_qor}}
}]} {} else { puts "LG| DUNG o clock_opt_opto_cam" ; exit 1 }
doc_clock_repeater $OUT/clock_qor_opto_cam.rpt opto

################################################################################
# 4/6 route_auto
################################################################################
if {[giai_doan "route_auto_cam" clock_opt_opto_cam route_auto_cam {
  route_auto
  redirect $OUT/drc_route_auto_cam.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_auto_cam" ; exit 1 }
doc_check_routes $OUT/drc_route_auto_cam.rpt route_auto

################################################################################
# 5/6 route_opt
################################################################################
if {[giai_doan "route_opt_cam" route_auto_cam route_opt_cam {
  route_opt
  redirect $OUT/drc_route_opt_cam.rpt {catch {check_routes}}
}]} {} else { puts "LG| DUNG o route_opt_cam" ; exit 1 }
doc_check_routes $OUT/drc_route_opt_cam.rpt route_opt

################################################################################
# 6/6 chip_finish va write_data
################################################################################
if {[giai_doan "chip_finish_cam" route_opt_cam chip_finish_cam {
  # LOI DA BIET, giu lai de so trong sach khop: mau nay bat ca o DHFILL cao hai hang,
  # chung chong len nhau. Lam that thi dung */SHFILL*. Xem Chuong 13.
  catch {create_stdcell_fillers -lib_cells [get_lib_cells */*FILL*]}
  catch {connect_pg_net}
  catch {add_redundant_vias}
  redirect $OUT/drc_chip_finish_cam.rpt {catch {check_routes}}
  file mkdir $LAB_ROOT/output/cam
  catch {write_verilog $LAB_ROOT/output/cam/bit_coin.v}
  catch {write_gds     $LAB_ROOT/output/cam/bit_coin.gds}
  catch {write_def     $LAB_ROOT/output/cam/bit_coin.def}
}]} {} else { puts "LG| DUNG o chip_finish_cam" ; exit 1 }
doc_check_routes $OUT/drc_chip_finish_cam.rpt chip_finish

puts "LG| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "LG| HOAN TAT"
exit
