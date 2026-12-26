################################################################################
# fm_eco_chuc_nang.tcl  -  Formality: netlist truoc va sau change_link AND2 -> OR2.
# Ket qua DUNG la FAILED. Vao: run_de_ngo/eco_truoc.v, eco_sau.v (do_eco_bai_tap.tcl)
# Chay: fm_shell -f setup/fm_eco_chuc_nang.tcl
################################################################################
set LAB_ROOT [file dirname [file dirname [file normalize [info script]]]]
# SAED32: thu muc ref/ cua bo SAED32, dat bang bien moi truong nhu trong fc_setup.tcl.
set SAED32   $::env(SAED32)
set verification_set_undriven_signals 0  ;# cong khong ai lai: coi nhu nhau o hai ben
read_db [glob $SAED32/DBs/saed32{rvt,lvt,hvt}_ss0p75v125c.db $SAED32/DBs/saed32sramlp_ss0p75v125c_i0p75v.db]
read_verilog -r $LAB_ROOT/run_de_ngo/eco_truoc.v ; set_top r:/WORK/bit_slice
read_verilog -i $LAB_ROOT/run_de_ngo/eco_sau.v   ; set_top i:/WORK/bit_slice
match ; verify
report_status ; report_failing_points
exit
