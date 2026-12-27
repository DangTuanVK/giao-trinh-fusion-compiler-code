################################################################################
# sua_loi_icv.tcl  -  Go cac loi IC Validator cua bit_slice hai corner, tu chip_finish:
#   1-2. signoff_fix_drc cho net du lieu, roi cho net clock
#   3.   doi ba o dem LVT co loi nam trong hinh hoc cua chinh o (VT=RVT hoac HVT)
#   4.   signoff_fix_drc them mot vong cho net clock
# Lam tren BAN SAO trong lab/run_ky_duyet/sua_$VT; checkpoint goc khong doi.
# Chay: VT=RVT fc_shell -f setup/sua_loi_icv.tcl
# VT=doi_chung, cam_lvt, cam_lvt_lon hoac cam_lvt_het: lay ket qua cua
# chuoi_bit_slice_mcmm.tcl voi BAN cung ten; lam buoc 1-2, roi route_opt va sua them mot vong.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set VT [expr {[info exists env(VT)] ? $env(VT) : "RVT"}] ; set RUN $LAB_ROOT/run_ky_duyet/sua_$VT
file mkdir $RUN ; file delete -force $RUN/bit_slice_mcmm.nlib
set GOC [expr {$VT in {RVT HVT} ? "$LAB_ROOT/checkpoints" : "$LAB_ROOT/run_ky_duyet/$VT"}]
file copy $GOC/bit_slice_mcmm.nlib $RUN/bit_slice_mcmm.nlib
cd $RUN ; open_lib $RUN/bit_slice_mcmm.nlib

proc dem {nhan} {
  global RUN SAED32
  save_block
  set_app_options -name signoff.check_drc.runset -value $SAED32/icv_runsets/saed32nm_1p9m_drc_rules.rs
  set_app_options -name signoff.check_drc.run_dir -value $RUN/drc_$nhan
  redirect $RUN/drc_$nhan.rpt {signoff_check_drc}
  set f [open $RUN/drc_$nhan.rpt] ; set s [read $f] ; close $f ; set tong 0
  foreach ln [split $s "\n"] { if {[regexp {^Rule:\s+(\S+):.*\s(\d+) errors?} $ln -> l n]} { puts "SI| $nhan : $l = $n" ; incr tong $n } }
  redirect -variable r {check_routes} ; set d ? ; set h ? ; regexp {DRCs = (\d+)} $r -> d ; regexp {open nets = (\d+)} $r -> h
  redirect -variable l {check_lvs -max_errors 0} ; redirect $RUN/lvs_$nhan.rpt {puts $l}
  redirect $RUN/qor_$nhan.rpt {report_qor -summary}
  redirect -append $RUN/qor_$nhan.rpt {report_global_timing}
  puts "SI| $nhan : TONG ICV = $tong ; check_routes DRC $d, net ho $h"
}
proc dem_via {} { array unset h
  foreach_in_collection v [get_vias -filter {via_def_name=~VIA12* && shape_use==detail_route}] {
    incr h([get_attribute $v number_of_rows]x[get_attribute $v number_of_columns]/[get_attribute $v orientation]) }
  puts "SI| via M1-M2: [array get h]" }

copy_block -from bit_slice/chip_finish -to bit_slice/sua ; open_block bit_slice/sua
dem_via ; dem truoc
proc sua {nhan clk tu} {
  global RUN
  set_app_options -name signoff.fix_drc.target_clock_nets -value $clk
  set_app_options -name signoff.fix_drc.run_dir -value $RUN/fix_$nhan
  set_app_options -name signoff.fix_drc.init_drc_error_db -value $RUN/drc_$tu
  redirect $RUN/fix_$nhan.rpt {signoff_fix_drc}
  dem_via ; dem $nhan
}
sua net_du_lieu false truoc
sua net_clock   true  net_du_lieu
if {$VT ni {RVT HVT}} {
  # Dong not phan setup lech vai ps sau chip_finish: go o dem trong, route_opt, dat lai, sua lai.
  remove_cells [get_cells -hier -filter {ref_name=~SHFILL*}]
  redirect $RUN/route_opt.rpt {route_opt}
  create_stdcell_fillers -lib_cells [get_lib_cells */SHFILL*] ; connect_pg_net
  puts "SI| hop le: [dem_legality] vi pham ; o dem LVT: [get_attribute -quiet [get_cells -hier -quiet -filter {ref_name=~NBUFF*_LVT}] ref_name]"
  dem_via ; dem route_opt
  sua net_du_lieu_2 false route_opt
  sua net_clock_2   true  net_du_lieu_2
  save_lib ; puts "SI| XONG" ; exit
}

# Loi M1.W.1 nam trong hinh hoc cua NBUFFX4_LVT va NBUFFX8_LVT, di day lai khong go
# duoc. Doi sang ban cung co, khac nguong.
foreach co {X4 X8} { foreach_in_collection c [get_cells -hier -filter "ref_name==NBUFF${co}_LVT"] {
  puts "SI| doi [get_object_name $c] sang NBUFF${co}_${VT}, rong [get_attribute $c width]"
  size_cell $c */NBUFF${co}_${VT} ; puts "SI|   rong moi [get_attribute $c width]" } }
connect_pg_net
puts "SI| hop le sau khi doi o: [dem_legality] vi pham"
redirect $RUN/route_eco.rpt {route_eco}
dem_via ; dem doi_o
sua net_clock_2 true doi_o
save_lib ; puts "SI| XONG" ; exit
