################################################################################
# do_pba_bit_coin.tcl  -  CHI DOC. GBA so voi PBA tren bit_coin, noi con vi pham.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_coin.nlib
foreach nhan {route_opt route_opt_cam} {
  open_block -read bit_coin/$nhan
  update_timing -full
  foreach pba {none path exhaustive} {
    set t0 [clock milliseconds]
    set P [get_timing_paths -delay_type max -max_paths 20000 -slack_lesser_than 0 -pba_mode $pba]
    set ms [expr {[clock milliseconds] - $t0}]
    set wns 0.0; set tns 0.0; set n 0
    foreach s [get_attribute -quiet $P slack] {
      if {$s < 0} { incr n; set tns [expr {$tns + $s}]; if {$s < $wns} {set wns $s} }
    }
    puts [format "DO| %-14s %-10s vipham=%d wns=%.4f tns=%.2f ms=%d" $nhan $pba $n $wns $tns $ms]
  }
  close_blocks -force bit_coin/$nhan
}
exit
