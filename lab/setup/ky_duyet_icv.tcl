################################################################################
# ky_duyet_icv.tcl  -  Antenna, DRC ky duyet va chen kim loai tren bit_slice hai corner.
#
# Lam tren BAN SAO cua thu vien, dat trong lab/run_ky_duyet/, nen checkpoint goc
# khong doi. Can them IC Validator (lenh icv tren PATH) va hai runset cua SAED32.
# Chay: fc_shell -f setup/ky_duyet_icv.tcl
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set RUN $LAB_ROOT/run_ky_duyet
file mkdir $RUN
file delete -force $RUN/bit_slice_mcmm.nlib
file copy $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib $RUN/bit_slice_mcmm.nlib
cd $RUN
open_lib $RUN/bit_slice_mcmm.nlib

# DRC ky duyet, in so loi theo luat.
proc drc {nhan} {
  global RUN SAED32
  set_app_options -name signoff.check_drc.runset -value $SAED32/icv_runsets/saed32nm_1p9m_drc_rules.rs
  set_app_options -name signoff.check_drc.run_dir -value $RUN/drc_$nhan
  redirect $RUN/drc_$nhan.rpt {signoff_check_drc}
  set f [open $RUN/drc_$nhan/bit_slice.LAYOUT_ERRORS] ; set s [read $f] ; close $f
  set luat "" ; set tong 0
  foreach ln [split $s "\n"] {
    if {[regexp {^ (\S+): } $ln -> x]} { set luat $x }
    if {[regexp {(\d+) violations? found} $ln -> n]} { puts "KD| drc $nhan : $luat = $n" ; incr tong $n }
  }
  puts "KD| drc $nhan : TONG = $tong"
}

# Mat do kim loai cua ca khuon, doc tu file IC Validator de lai.
proc mat_do {nhan} {
  global RUN
  set_app_options -name signoff.report_metal_density.run_dir -value $RUN/mat_do_$nhan
  redirect $RUN/mat_do_$nhan.rpt {signoff_report_metal_density}
  set f [open $RUN/mat_do_$nhan/tmp_fullChip_density_report.txt] ; set s [read $f] ; close $f
  foreach ln [split $s "\n"] {
    if {[regexp {MX__(\d+) = (\S+)} $ln -> lop md]} { puts "KD| mat do $nhan : lop GDS $lop = $md %" }
  }
}

puts "KD| ===== 1. DRC ky duyet ngay sau route_opt ====="
copy_block -from bit_slice/route_opt -to bit_slice/ky_duyet0
open_block bit_slice/ky_duyet0
save_block
drc route_opt

puts "KD| ===== 2. Antenna, tai chip_finish: nap luat roi kiem ====="
copy_block -from bit_slice/chip_finish -to bit_slice/ky_duyet
open_block bit_slice/ky_duyet
save_block
source $SAED32/tech/saed32nm_ant_1p9m.tcl
redirect -tee $RUN/antenna.rpt {check_routes -antenna true}

puts "KD| ===== 3. DRC sau khi them o dem va via du phong ====="
drc chip_finish

puts "KD| ===== 4. Chen kim loai ====="
mat_do truoc
set_app_options -name signoff.create_metal_fill.runset -value $SAED32/icv_runsets/saed32nm_1p9m_mfill_rules.rs
set_app_options -name signoff.create_metal_fill.run_dir -value $RUN/fill
signoff_create_metal_fill
save_block
mat_do sau
drc sau_kim_loai
save_lib
exit
