################################################################################
# ky_duyet_fm.tcl  -  Formality: RTL co tuong duong netlist cuoi khong?
# Nguon: lab/output/mcmm/, do chuoi_bit_slice_mcmm.tcl sinh ra.
# NETLIST = file khac neu muon kiem ban da ECO, hay ban co tinh lam sai.
# Chay: fm_shell -f setup/ky_duyet_fm.tcl
################################################################################
set LAB_ROOT [file dirname [file dirname [file normalize [info script]]]]
# SAED32: thu muc ref/ cua bo SAED32, dat bang bien moi truong nhu trong fc_setup.tcl.
set SAED32   $::env(SAED32)
set OUT $LAB_ROOT/output/mcmm
if {[info exists ::env(NETLIST)]} { set NETLIST $::env(NETLIST) } else { set NETLIST $OUT/bit_slice.v }
set synopsys_auto_setup true
set_svf $OUT/bit_slice.svf
read_db [glob $SAED32/DBs/saed32{rvt,lvt,hvt}_ss0p75v125c.db $SAED32/DBs/saed32sramlp_ss0p75v125c_i0p75v.db]
read_verilog -r [glob $LAB_ROOT/rtl/*.v]
set_top r:/WORK/bit_slice
read_verilog -i $NETLIST
set_top i:/WORK/bit_slice
match
report_unmatched_points
verify
report_status
report_failing_points
exit
