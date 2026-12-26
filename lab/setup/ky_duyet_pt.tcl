################################################################################
# ky_duyet_pt.tcl  -  PrimeTime tinh lai dinh thoi cua ket qua Fusion Compiler.
# Bien moi truong CORNER = slow (setup) hoac fast (hold).
# TEN = bit_slice (mac dinh), hoac bit_slice_eco sau eco_hold.tcl.
# Chay: CORNER=slow pt_shell -f setup/ky_duyet_pt.tcl
################################################################################
set LAB_ROOT [file dirname [file dirname [file normalize [info script]]]]
# SAED32: thu muc ref/ cua bo SAED32, dat bang bien moi truong nhu trong fc_setup.tcl.
set SAED32   $::env(SAED32)
set OUT $LAB_ROOT/output/mcmm
set C [getenv CORNER]
if {[info exists ::env(TEN)]} { set TEN $::env(TEN) } else { set TEN bit_slice }
array set PVT  {slow ss0p75v125c fast ff0p95vn40c}
array set IO   {slow i0p75v      fast i0p95v}
array set RC   {slow maxTLU_125  fast minTLU_-40}
array set KIEU {slow max         fast min}
set link_path "*"
foreach v {rvt lvt hvt} { lappend link_path $SAED32/DBs/saed32${v}_$PVT($C).db }
lappend link_path $SAED32/DBs/saed32sramlp_$PVT($C)_$IO($C).db
read_verilog $OUT/$TEN.v
current_design bit_slice
link_design
read_sdc $OUT/${TEN}_$C.sdc
read_parasitics $OUT/$TEN.$RC($C).spef
report_annotated_parasitics
update_timing -full
report_global_timing
report_timing -delay_type $KIEU($C) -max_paths 5 -slack_lesser_than 1 -nosplit -significant_digits 4
if {$C eq "slow"} { report_timing -delay_type min -max_paths 2 -nosplit -significant_digits 4 }
# Slack cua moi diem cuoi, de so voi cong cu kia.
proc ghi_slack {tep kieu} {
  set f [open $tep w]
  foreach_in_collection p [get_timing_paths -delay_type $kieu -max_paths 2000 -slack_lesser_than 100] {
    puts $f "[get_object_name [get_attribute $p endpoint]] [get_attribute $p slack]"
  }
  close $f
}
ghi_slack $OUT/slack_pt_${TEN}_$C.txt $KIEU($C)
exit
