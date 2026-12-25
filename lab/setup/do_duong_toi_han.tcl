# do_duong_toi_han.tcl - CHI DOC. In duong toi han cua bit_coin/route_opt_pp, kem duong clock.
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
open_block -read bit_coin/route_opt_pp
redirect $LAB_ROOT/expected/ch14/duong_toi_han_bit_coin_pp.rpt {report_timing -max_paths 1 -path_type full_clock -nosplit -significant_digits 3}
puts "DTH| xong"
exit
