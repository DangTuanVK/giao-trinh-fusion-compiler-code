################################################################################
# T2.4: biến thể TẮT CCD, để so với biến thể bật CCD.
#
# Vao : bit_coin/place_opt_pp
# Ra  : bit_coin/{clock_opt_cts_noccd, clock_opt_opto_noccd}
#
# Vi sao xuat phat tu place_opt_pp chu khong phai place_opt: o chuoi cu, hclk
# KHONG co cay clock nao (0 o dem, skew 0,00 ns) vi cong chua co toa do. So CCD
# bat va tat tren chuoi do la so voi nhieu. Chuoi _pp co cay clock that cho ca
# hai clock, nen phep so moi co nghia. Doi chung la:
#     clock_opt_cts_pp  va  clock_opt_opto_pp
#
# clock_opt.flow.enable_ccd mac dinh true. Dat false cung tat theo hai option
# local skew (cts.compile.enable_local_skew, cts.optimize.enable_local_skew),
# xem man page cua chinh option do.
#
# Moi nhan cu giu nguyen. Nhan moi deu co duoi _noccd.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_coin
set OUT $LAB_ROOT/expected/ccd_off
set T0  [clock seconds]
file mkdir $OUT
open_lib $LAB_ROOT/checkpoints/$D.nlib

# WNS nho nhat trong cac path group, TNS va so duong vi pham la TONG.
proc qor {nhan} {
  global OUT
  redirect $OUT/qor_$nhan.rpt    {catch {report_qor}}
  redirect $OUT/area_$nhan.rpt   {catch {report_area}}
  redirect $OUT/timing_$nhan.rpt {catch {report_timing -max_paths 5}}
  set leaf [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]
  set buf  [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && ref_name=~*BUF*}]]
  puts "QOR| $nhan : leaf=$leaf buf=$buf"
}

proc giai_doan {ten tu den lenh} {
  global D
  set T [clock seconds]
  lab_stamp "BAT DAU $ten"
  if {[catch {
    copy_block -from $D/$tu -to $D/$den
    open_block $D/$den
    # Dat TRUOC moi lenh clock_opt, va doc lai de chung minh no da vao.
    set_app_options -name clock_opt.flow.enable_ccd -value false
    puts "CCD| enable_ccd = [get_app_option_value -name clock_opt.flow.enable_ccd]"
    foreach o {cts.compile.enable_local_skew cts.optimize.enable_local_skew} {
      catch {puts "CCD| $o = [get_app_option_value -name $o]"}
    }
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

################################################################################
# 1/2 CTS, tat CCD
################################################################################
if {[giai_doan "clock_opt_cts_noccd" place_opt_pp clock_opt_cts_noccd {
  clock_opt -from build_clock -to route_clock
  redirect $OUT/clock_qor_cts_noccd.rpt    {catch {report_clock_qor}}
  redirect $OUT/clock_timing_cts_noccd.rpt {catch {report_clock_timing -type skew}}
}]} {} else { puts "LG| DUNG o clock_opt_cts_noccd" ; exit 1 }

################################################################################
# 2/2 final_opto, tat CCD
################################################################################
if {[giai_doan "clock_opt_opto_noccd" clock_opt_cts_noccd clock_opt_opto_noccd {
  clock_opt -from final_opto -to final_opto
  redirect $OUT/clock_qor_opto_noccd.rpt {catch {report_clock_qor}}
}]} {} else { puts "LG| DUNG o clock_opt_opto_noccd" ; exit 1 }

puts "LG| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "LG| HOAN TAT"
exit
