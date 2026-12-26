################################################################################
# do_mcmm_hold.tcl  -  CHI DOC. Bat kiem hold o corner cham cho ket qua hai corner.
# Luong chuoi_bit_slice_mcmm.tcl chi kiem hold o corner nhanh; phep do nay cho
# biet corner cham con duong hold nao khong.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
open_lib -read $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib
open_block -read bit_slice/chip_finish
set_scenario_status -hold true [get_scenarios func_slow]
update_timing -full
redirect -tee $LAB_ROOT/expected/mcmm/qor_hold_ca_hai.rpt {report_qor -summary}
redirect -tee $LAB_ROOT/expected/mcmm/hold_slow.rpt {
  report_timing -scenarios func_slow -delay_type min -max_paths 2 -nosplit -significant_digits 4}
redirect -tee $LAB_ROOT/expected/mcmm/setup_slow_4so.rpt {
  report_timing -scenarios func_slow -delay_type max -max_paths 5 -nosplit -significant_digits 4 -path_type end}
redirect -tee $LAB_ROOT/expected/mcmm/hold_fast_4so.rpt {
  report_timing -scenarios func_fast -delay_type min -max_paths 5 -nosplit -significant_digits 4 -path_type end}
# Slack cua moi diem cuoi, de so voi cong cu kia.
proc ghi_slack {tep kieu sc} {
  set f [open $tep w]
  foreach_in_collection p [get_timing_paths -delay_type $kieu -max_paths 2000 -scenarios $sc] {
    puts $f "[get_object_name [get_attribute $p endpoint]] [get_attribute $p slack]"
  }
  close $f
}
ghi_slack $LAB_ROOT/output/mcmm/slack_fc_bit_slice_slow.txt max func_slow
ghi_slack $LAB_ROOT/output/mcmm/slack_fc_bit_slice_fast.txt min func_fast
exit
