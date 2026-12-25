################################################################################
# T2.9: luong DFT tren bit_slice, so sanh pre-compile va in-compile
#
# Cau hinh DFT lay tu file that cua FC-RM S-2021.06:
#   .../FC-RM_S_2021.06_lab/scripts/bit_coin_dft.tcl
#
# THU TU LENH LA DIEU QUAN TRONG NHAT, doc tu man DFT-1159:
#   - Luong PRE-COMPILE : dat app option dft.insertion_pre_compile_fusion = true
#                         ngay sau current_design, roi insert_dft truoc compile.
#   - Luong IN-COMPILE hoac POST-COMPILE: create_test_protocol, preview_dft,
#                         insert_dft phai chay SAU compile_fusion -to logic_opto.
# Goi create_test_protocol truoc compile se bao:
#   Error: Design-state not compatible with requested starting point
#          'create_test_protocol' (DFT-1159)
# roi keo theo:
#   Error: Invalid test protocol. Create a test protocol again. (DFT-1311)
#
# DIEU CHINH so voi file goc: bit_slice khong co cong test_mode, phai tao.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set T0 [clock seconds]

# Ban in trong lab ghi thang 13 lenh cau hinh cua FC-RM o day. Ban cong khai nap
# chung tu dft_signal.tcl, file do lay_du_lieu.sh dung tu bo FC-RM cua ban.
proc dat_dft_signal {} {
  global LAB_ROOT
  source $LAB_ROOT/setup/dft_signal.tcl
}

proc dem_scan {} {
  # is_scan_cell KHONG phai thuoc tinh hop le (FLT-005). Dem theo ref_name:
  # scan flop cua SAED32 co tien to SDFF (so voi DFF cho flop thuong).
  set sdff [sizeof_collection [get_cells -hier -quiet -filter {ref_name=~SDFF*}]]
  set dff  [sizeof_collection [get_cells -hier -quiet -filter {ref_name=~DFF*}]]
  return "$sdff scan-flop / $dff flop-thuong"
}

proc dem_drc {nhan} {
  global LAB_ROOT
  set f $LAB_ROOT/expected/ch16/dft_drc_$nhan.rpt
  redirect $f {catch {dft_drc}}
  set ne 0 ; set nw 0 ; set rules {}
  if {[file exists $f]} {
    set fh [open $f r] ; set txt [read $fh] ; close $fh
    foreach ln [split $txt "\n"] {
      if {[string match "Error*" $ln]}   { incr ne }
      if {[string match "Warning*" $ln]} { incr nw }
      if {[regexp {\b([DSCZ]\d+)\b} $ln -> r]} { lappend rules $r }
    }
  }
  puts "DF|   $nhan : dft_drc $ne Error, $nw Warning"
  if {[llength $rules]} { puts "DF|     rule: [lsort -unique $rules]" }
  catch {puts "DF|     scan chain = [sizeof_collection [get_scan_chains -quiet]]"}
  puts "DF|     [dem_scan]"
  redirect $LAB_ROOT/expected/ch16/report_chains_$nhan.rpt {catch {report_scan_chains}}
  redirect $LAB_ROOT/expected/ch16/report_scan_$nhan.rpt   {catch {report_scan_configuration}}
}

proc khoi_tao {D} {
  global LAB_ROOT
  lab_create_lib $LAB_ROOT/checkpoints/$D.nlib
  lab_read_rtl bit_slice
  create_mode func ; create_corner slow
  create_scenario -name func_slow -mode func -corner slow
  current_scenario func_slow
  set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
  current_mode func
  catch {read_sdc $LAB_ROOT/sdc/bit_slice.sdc}
  lab_doc_parasitic slow maxTLU
  if {[sizeof_collection [get_ports test_mode -quiet]] == 0} { create_port -direction in test_mode }
}

################################################################################
# Bien the A: luong PRE-COMPILE
################################################################################
lab_stamp "===== A: pre-compile ====="
set TA [clock seconds]
khoi_tao bit_slice_dft_pre
set_app_options -name dft.insertion_pre_compile_fusion -value true
dat_dft_signal
set_dft_configuration -scan enable
set_scan_configuration -chain_count 4 -voltage_mixing false -power_domain_mixing false -clock_mixing no_mix -test_mode all_dft
foreach cmd {create_test_protocol preview_dft insert_dft} {
  if {[catch {eval $cmd} e]} { puts "DF| A: $cmd LOI: $e" } else { puts "DF| A: $cmd OK" }
}
puts "DF| A sau insert_dft:"
dem_drc A_sau_insert_dft
puts "DF| A: leaf = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
if {[catch {compile_fusion -to initial_map} e]} { puts "DF| A: compile LOI: $e" }
puts "DF| A sau compile:"
dem_drc A_sau_compile
puts "DF| A: leaf = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
puts "DF| RUNTIME A = [expr {[clock seconds]-$TA}] giay"
save_block ; save_lib ; close_lib -all

################################################################################
# Bien the B: luong IN-COMPILE (compile toi logic_opto roi moi chen DFT)
################################################################################
lab_stamp "===== B: in-compile ====="
set TB [clock seconds]
khoi_tao bit_slice_dft_in
dat_dft_signal
set_dft_configuration -scan enable
set_scan_configuration -chain_count 4 -voltage_mixing false -power_domain_mixing false -clock_mixing no_mix -test_mode all_dft
if {[catch {compile_fusion -to logic_opto} e]} { puts "DF| B: compile toi logic_opto LOI: $e" }
puts "DF| B: leaf sau logic_opto = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
foreach cmd {create_test_protocol preview_dft insert_dft} {
  if {[catch {eval $cmd} e]} { puts "DF| B: $cmd LOI: $e" } else { puts "DF| B: $cmd OK" }
}
puts "DF| B sau insert_dft:"
dem_drc B_sau_insert_dft
if {[catch {compile_fusion -from initial_place -to initial_map} e]} { puts "DF| B: compile phan con lai LOI: $e" }
puts "DF| B sau compile het:"
dem_drc B_sau_compile
puts "DF| B: leaf = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
puts "DF| RUNTIME B = [expr {[clock seconds]-$TB}] giay"
save_block ; save_lib

puts "DF| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "DF| HOAN TAT"
exit
