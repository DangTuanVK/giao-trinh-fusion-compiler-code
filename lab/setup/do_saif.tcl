################################################################################
# do_saif.tcl  -  CHI DOC. Cong suat bit_slice voi hoat do that so voi mac dinh.
# Hoat do lay tu mo phong netlist bang VCS (lab/tb/), chay truoc buoc nay.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set W $LAB_ROOT/run_de_ngo/w_vcs
open_lib -read $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib ; open_block -read bit_slice/route_opt
current_scenario func_slow
proc bao {ten} {
  redirect -variable r {report_power -nosplit -scenarios func_slow}
  redirect $::LAB_ROOT/expected/de_ngo/power_$ten.rpt {puts $r}
  foreach ln [split $r "\n"] { if {[regexp {^\s*(Net Switching|Cell Internal|Cell Leakage|Total Dynamic)|^(clock_network|register|combinational|memory|sequential|Total) } $ln]} { puts "DN| $ten [string trim $ln]" } }
}
bao mac_dinh
foreach b {100 50 10 0} {
  reset_switching_activity
  puts "DN| read_saif $b: [read_saif $W/b$b.saif -strip_path tb/dut -scenarios func_slow]"
  redirect -tee $LAB_ROOT/expected/de_ngo/saif_$b.rpt {report_activity -driver}
  bao ban$b
}
exit
