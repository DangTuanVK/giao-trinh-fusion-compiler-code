################################################################################
# do_setup_lon.tcl - CHI DOC. Dieu tra vi sao thoi gian setup cua thanh ghi bat
# tren duong toi han cua bit_coin/route_opt_pp lon toi 1,174 ns.
# Khong save_block, khong save_lib.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/ch14
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
open_block -read bit_coin/route_opt_pp
set B bit_secure_4/slice_6/sync_add2mem/dut_sync
set FF $B/sync_out_reg[0]
set LF $B/t_sync_out_reg[0]

puts "SL| ===== 1. Duong toi han, kem do doc va tai ====="
redirect $OUT/setup_lon_duong.rpt {report_timing -to $FF/D -path_type full_clock -transition_time -capacitance -input_pins -nets -nosplit -significant_digits 3}

puts "SL| ===== 2. Phep tinh setup cua chinh cung nay ====="
redirect $OUT/setup_lon_tinh.rpt {catch {report_delay_calculation -from $FF/CLK -to $FF/D}}

puts "SL| ===== 3. Net clock lai thanh ghi bat va thanh ghi phat ====="
foreach f [list $FF $LF] {
  set n [get_nets -of_objects [get_pins $f/CLK]]
  set d [get_pins -leaf -of_objects $n -filter {direction==out}]
  set s [get_pins -leaf -of_objects $n -filter {direction==in}]
  puts "SL| $f/CLK : net [get_object_name $n]"
  puts "SL|    o lai = [get_object_name $d] ([get_attribute [get_cells -of_objects $d] ref_name]) ; so chan nhan = [sizeof_collection $s]"
}
puts "SL| ===== 4. Net du lieu giua hai thanh ghi ====="
set n [get_nets -of_objects [get_pins $FF/D]]
puts "SL| net [get_object_name $n] ; so chan nhan = [sizeof_collection [get_pins -leaf -of_objects $n -filter {direction==in}]]"

puts "SL| ===== 5. Khao sat: thoi gian setup cua 3000 duong xau nhat nhom hclk ====="
set ps [get_timing_paths -max_paths 3000 -slack_lesser_than 0 -groups hclk]
puts "SL| so duong lay duoc = [sizeof_collection $ps]"
array unset dem
set f [open $OUT/setup_lon_khao_sat.tsv w]
puts $f "slack\tsetup\tref_bat\tref_phat\tso_diem\tend"
foreach_in_collection p $ps {
  set ep [get_attribute $p endpoint]
  set c [get_cells -of_objects $ep]
  set rb [get_attribute $c ref_name]
  set sp [get_attribute $p startpoint]
  set rp [get_attribute [get_cells -quiet -of_objects $sp] ref_name]
  set st [get_attribute -quiet $p check_value]
  set np [sizeof_collection [get_attribute $p points]]
  puts $f "[get_attribute $p slack]\t$st\t$rb\t$rp\t$np\t[get_object_name $ep]"
}
close $f
puts "SL| xong"
exit
