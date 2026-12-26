################################################################################
# do_hold.tcl - 510 duong vi pham hold cua route_opt_pp roi vao dau.
# Thu vien mo bang open_lib -read, khong luu gi vao checkpoint.
# Cot cua file ra: slack, o phat, o bat, do tre clock phat, do tre clock bat,
#                  diem dau, diem cuoi, clock phat, clock bat.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
open_block bit_coin/route_opt_pp
set ps [get_timing_paths -delay_type min -max_paths 2000 -slack_lesser_than 0]
puts "HO| so duong = [sizeof_collection $ps]"
set f [open $LAB_ROOT/expected/ch14/hold_route_opt_pp.tsv w]
foreach_in_collection p $ps {
  set s [get_attribute $p startpoint] ; set e [get_attribute $p endpoint]
  puts $f [join [list [get_attribute $p slack] \
    [get_attribute [get_cells -of_objects $s] ref_name] \
    [get_attribute [get_cells -of_objects $e] ref_name] \
    [get_attribute $p startpoint_clock_latency] [get_attribute $p endpoint_clock_latency] \
    [get_object_name $s] [get_object_name $e] \
    [get_object_name [get_attribute $p startpoint_clock]] \
    [get_object_name [get_attribute $p endpoint_clock]]] "\t"]
}
close $f
exit
