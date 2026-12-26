################################################################################
# do_pba_derate.tcl  -  CHI DOC. Hai phep do cho Chuong 14:
#   1. GBA so voi PBA tren cung mot ket qua.
#   2. He so derating lam do du thay doi bao nhieu, co va khong co CRPR.
# He so derating chi dat trong bo nho; khong luu gi xuong dia.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]

proc tom_tat {nhan kieu sc pba} {
  set t0 [clock milliseconds]
  set P [get_timing_paths -delay_type $kieu -max_paths 2000 -scenarios $sc -pba_mode $pba]
  set ms [expr {[clock milliseconds] - $t0}]
  set n 0; set am 0; set tns 0.0; set wns 1e9
  foreach s [get_attribute $P slack] {
    if {![string is double -strict $s]} continue
    incr n
    if {$s < $wns} { set wns $s }
    if {$s < 0} { incr am; set tns [expr {$tns + $s}] }
  }
  puts [format "DO| %-34s %-3s %-10s n=%d wns=%.4f tns=%.4f vipham=%d ms=%d" \
        $nhan $kieu $pba $n $wns $tns $am $ms]
}
proc ghi {tep kieu sc pba} {
  set f [open $tep w]
  foreach_in_collection p [get_timing_paths -delay_type $kieu -max_paths 2000 -scenarios $sc -pba_mode $pba] {
    puts $f "[get_object_name [get_attribute $p endpoint]] [get_attribute $p slack]"
  }
  close $f
}

puts "DO| === 1. bit_slice_mcmm/chip_finish: GBA so voi PBA"
open_lib -read $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib
open_block -read bit_slice/chip_finish
set_scenario_status -hold true [get_scenarios func_slow]
update_timing -full
file mkdir $LAB_ROOT/output/pba
foreach pba {none path exhaustive} {
  tom_tat chip_finish/slow max func_slow $pba
  tom_tat chip_finish/slow min func_slow $pba
  tom_tat chip_finish/fast min func_fast $pba
  ghi $LAB_ROOT/output/pba/setup_slow_$pba.txt max func_slow $pba
}
redirect $LAB_ROOT/expected/ch14/pba_duong_gba.rpt {
  report_timing -scenarios func_slow -delay_type max -nosplit -significant_digits 4 -transition_time}
redirect $LAB_ROOT/expected/ch14/pba_duong_pba.rpt {
  report_timing -scenarios func_slow -delay_type max -nosplit -significant_digits 4 -transition_time -pba_mode path}

puts "DO| === 2. derating"
puts "DO| CRPR = [get_app_option_value -name time.remove_clock_reconvergence_pessimism]"
redirect -tee $LAB_ROOT/expected/ch14/derate_mac_dinh.rpt {report_timing_derate}
foreach crpr {false true} {
  set_app_options -name time.remove_clock_reconvergence_pessimism -value $crpr
  foreach d {0 3 5 10} {
    foreach c {slow fast} {
      current_corner $c
      reset_timing_derate
      if {$d > 0} {
        set_timing_derate -early [expr {1 - $d/100.0}]
        set_timing_derate -late  [expr {1 + $d/100.0}]
      }
    }
    update_timing -full
    tom_tat "derate=$d% crpr=$crpr/slow" max func_slow none
    tom_tat "derate=$d% crpr=$crpr/slow" min func_slow none
    tom_tat "derate=$d% crpr=$crpr/fast" min func_fast none
  }
}
exit
