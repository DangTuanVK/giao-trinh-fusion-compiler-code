################################################################################
# Cau 23.09, giai doan 1/2: dat chan bien cho bit_coin
#
# Vao : bit_coin/pg        (nhan cuoi cua chuoi_checkpoint.tcl)
# Ra  : bit_coin/pin_place (nhan moi, khong dung toi bat ky nhan cu nao)
#
# Vi sao khong xuat phat tu macro_place: pg = macro_place + luoi nguon. place_pins
# lam dinh tuyen toan cuc de chon cho cho chan, nen no phai thay luoi M7/M8 lam
# vat can. Chay truoc compile_pg thi chan co the roi dung duoi cho strap se moc len.
# Xuat phat tu pg con giu nguyen moi so lieu PG cua chuong 8.
#
# Giai doan nay chay rieng va nhanh, de xac nhan place_pins that su dat duoc chan
# TRUOC khi bo ra sau tieng dong ho chay lai place_opt toi chip_finish.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D  bit_coin
set T0 [clock seconds]
file mkdir $LAB_ROOT/expected/place_pins

# Dem cong da co toa do. Mot cong duoc dat thi sinh ra terminal (hinh vat ly);
# chua dat thi khong co terminal nao. Dung cach dem nay thay vi loc theo thuoc
# tinh, vi loc sai ten thuoc tinh lam fc_shell chet han.
proc dem_port_da_dat {} {
  set n 0
  foreach_in_collection p [get_ports -quiet] {
    if {[sizeof_collection [get_terminals -of_objects $p -quiet]] > 0} { incr n }
  }
  return $n
}

open_lib $LAB_ROOT/checkpoints/$D.nlib

lab_stamp "copy_block pg -> pin_place"
copy_block -from $D/pg -to $D/pin_place
open_block $D/pin_place

set n_port [sizeof_collection [get_ports -quiet]]
puts "PP| port tong          = $n_port"
puts "PP| port da dat TRUOC   = [dem_port_da_dat]"
redirect $LAB_ROOT/expected/place_pins/check_pin_placement_truoc.rpt {catch {check_pin_placement}}
redirect $LAB_ROOT/expected/place_pins/report_pin_placement_truoc.rpt {catch {report_pin_placement}}

lab_stamp "place_pins -self"
set TA [clock seconds]
if {[catch {place_pins -self} e]} {
  puts "PP| place_pins THAT BAI: $e"
  puts "PP| DUNG"
  exit 1
}
puts "PP| RUNTIME place_pins = [expr {[clock seconds]-$TA}] giay"

set n_sau [dem_port_da_dat]
puts "PP| port da dat SAU     = $n_sau / $n_port"
redirect $LAB_ROOT/expected/place_pins/check_pin_placement_sau.rpt {catch {check_pin_placement}}
redirect $LAB_ROOT/expected/place_pins/report_pin_placement_sau.rpt {catch {report_pin_placement}}

# In toa do vai cong lam bang chung doc duoc bang mat, ke ca goc hai clock.
foreach nc {hclk lclk} {
  set p [get_ports $nc -quiet]
  if {[sizeof_collection $p]} {
    foreach_in_collection t [get_terminals -of_objects $p -quiet] {
      puts "PP| cong $nc terminal bbox = [get_attribute $t bbox -quiet] layer=[get_attribute $t layer_name -quiet]"
    }
  }
}
set dem 0
foreach_in_collection p [get_ports -quiet] {
  set t [get_terminals -of_objects $p -quiet]
  if {[sizeof_collection $t]} {
    puts "PP| mau: [get_object_name $p] bbox=[get_attribute [index_collection $t 0] bbox -quiet]"
    if {[incr dem] >= 5} { break }
  }
}

save_block
save_lib
puts "PP| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "PP| HOAN TAT"
exit
