################################################################################
# do_setup_lon3.tcl - Phep thu "neu nhu", CHI TRONG BO NHO.
# Thu vien mo bang open_lib -read nen khong ghi duoc gi xuong dia; script cung
# khong goi save_block hay save_lib. Doi 649 thanh ghi sync_out_reg dang o
# DFFARX1_HVT sang DFFARX1_RVT roi tinh lai dinh thoi, khong toi uu, khong di lai day.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/ch14
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
if {[catch {open_block bit_coin/route_opt_pp} e]} { puts "S3| open_block LOI: $e" ; exit }
redirect $OUT/neu_nhu_truoc.rpt {report_qor -summary}
set c [get_cells -hier -filter {ref_name == DFFARX1_HVT && full_name =~ */dut_sync/sync_out_reg*}]
puts "S3| so o se doi = [sizeof_collection $c]"
set lc [get_lib_cells */DFFARX1_RVT]
puts "S3| o thu vien dich = [get_object_name $lc]"
if {[catch {size_cell $c -lib_cell [index_collection $lc 0]} e]} { puts "S3| size_cell LOI: $e" } else { puts "S3| size_cell tra ve: $e" }
puts "S3| con lai o HVT = [sizeof_collection [get_cells -hier -quiet -filter {ref_name == DFFARX1_HVT && full_name =~ */dut_sync/sync_out_reg*}]]"
update_timing -full
redirect $OUT/neu_nhu_sau.rpt {report_qor -summary}
redirect $OUT/neu_nhu_sau_duong.rpt {report_timing -max_paths 1 -path_type full_clock -nosplit -significant_digits 3}
puts "S3| xong, KHONG luu"
exit
