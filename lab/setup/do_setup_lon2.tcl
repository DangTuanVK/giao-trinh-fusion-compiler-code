################################################################################
# do_setup_lon2.tcl - CHI DOC. Luot hai: so setup cua DFFARX1 theo ba nguong,
# va tim ly do cac thanh ghi sync_out_reg van o nguong cao.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/ch14
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
open_block -read bit_coin/route_opt_pp

puts "S2| ===== 1. Cac thanh ghi sync_out_reg va t_sync_out_reg: ref_name ====="
foreach mau {*/dut_sync/sync_out_reg* */dut_sync/t_sync_out_reg*} {
  set c [get_cells -hier -quiet -filter "full_name =~ $mau"]
  array unset d
  foreach_in_collection x $c { set r [get_attribute $x ref_name] ; if {[info exists d($r)]} {incr d($r)} else {set d($r) 1} }
  puts "S2| $mau : [sizeof_collection $c] o"
  foreach r [lsort [array names d]] { puts "S2|    $r = $d($r)" }
}
puts "S2| ===== 2. Thuoc tinh cua thanh ghi bat ====="
set FF [get_cells bit_secure_4/slice_6/sync_add2mem/dut_sync/sync_out_reg[0]]
foreach a {dont_touch size_only is_fixed physical_status is_soft_fixed dont_touch_reasons} {
  puts "S2|    $a = [get_attribute -quiet $FF $a]"
}
catch {redirect -variable rdt {report_dont_touch $FF}; puts "S2| report_dont_touch:\n$rdt"}
catch {redirect -variable rso {report_size_only $FF}; puts "S2| report_size_only:\n$rso"}

puts "S2| ===== 3. Setup cua chan D theo ba nguong, cung do doc ====="
foreach vt {HVT RVT LVT} {
  set c [index_collection [get_cells -hier -quiet -filter "ref_name == DFFARX1_$vt"] 0]
  if {[sizeof_collection $c] == 0} { puts "S2| khong co o DFFARX1_$vt" ; continue }
  puts "S2| ---- DFFARX1_$vt : [get_object_name $c]"
  redirect -variable t {report_delay_calculation -from [get_pins [get_object_name $c]/CLK] -to [get_pins [get_object_name $c]/D] -transition 0.10}
  set in 0
  foreach ln [split $t "\n"] {
    if {[string match "*setup_clk_rise*" $ln]} { set in 1 }
    if {$in && [regexp {late rise} $ln]} { puts "S2|    $ln" }
  }
}
puts "S2| ===== 4. So o DFFARX1 moi nguong trong ca thiet ke ====="
foreach vt {HVT RVT LVT} { puts "S2|    DFFARX1_$vt = [sizeof_collection [get_cells -hier -quiet -filter "ref_name == DFFARX1_$vt"]]" }

puts "S2| ===== 5. Duong xau nhat ket thuc o khoi cung ====="
redirect $OUT/setup_lon_duong_sram.rpt {report_timing -to [get_pins bit_secure_11/slice_13/nibble_1/u_mem/I2[0]] -path_type full_clock -transition_time -input_pins -nosplit -significant_digits 3}
puts "S2| xong"
exit
