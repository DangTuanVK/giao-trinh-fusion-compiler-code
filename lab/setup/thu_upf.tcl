################################################################################
# T2.8: luong multivoltage tren bit_slice
#
# PHAI chay voi thu muc hien tai la lab/ vi snps_bit_slice.upf goi
# load_upf upf/refine_bs.upf bang duong dan TUONG DOI.
#
# UPF cua bit_slice, dem tu file: 3 power domain (TOP, PD_SIPO, PD_PISO),
# 5 supply set, 6 supply net, 2 power switch, 7 chien luoc isolation,
# 2 chien luoc retention, 9 power state.
#
# BAY DA DO DUOC: dong 88 cua snps_bit_slice.upf yeu cau cell isolation
# ISO_NOR2X4_HVT, cell nay KHONG CO trong SAED32 EDK:
#   Error: Nothing matched for lib_cells (SEL-005)
#   Error: None of library cell specified in map_isolation_cell of isolation
#          strategy ISO_PISO_OUT_SSL is legal. (UPF-108)
# SAED32 dat ten khac: ISOLAND* (clamp 0) va ISOLOR* (clamp 1), moi loai co
# 4 muc drive X1/X2/X4/X8 cho ca 3 loai Vt, tong 48 cell. Chien luoc
# ISO_PISO_OUT_SSL dung -clamp_value 0 nen phai anh xa sang ISOLAND*.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_slice_mv
set LIB $LAB_ROOT/checkpoints/$D.nlib
set T0  [clock seconds]

proc bao_mv {nhan} {
  global LAB_ROOT
  puts "MV| ---------- $nhan ----------"
  catch {puts "MV|   power domain = [sizeof_collection [get_power_domains -quiet]] ([get_object_name [get_power_domains -quiet]])"}
  catch {puts "MV|   supply set   = [sizeof_collection [get_supply_sets -quiet]]"}
  catch {puts "MV|   supply net   = [sizeof_collection [get_supply_nets -quiet]]"}
  catch {puts "MV|   voltage area = [sizeof_collection [get_voltage_areas -quiet]]"}
  catch {puts "MV|   iso cell     = [sizeof_collection [get_cells -hier -quiet -filter {is_isolation}]]"}
  catch {puts "MV|   ret cell     = [sizeof_collection [get_cells -hier -quiet -filter {is_retention}]]"}
  catch {puts "MV|   ls cell      = [sizeof_collection [get_cells -hier -quiet -filter {is_level_shifter}]]"}
  catch {puts "MV|   switch cell  = [sizeof_collection [get_cells -hier -quiet -filter {ref_name=~HEAD*}]]"}
  set f $LAB_ROOT/expected/ch15/check_mv_$nhan.rpt
  redirect $f {catch {check_mv_design}}
  redirect $LAB_ROOT/expected/ch15/report_pd_$nhan.rpt  {catch {report_power_domains}}
  # 2026-07-31: ten dung la report_pst. Ban chay 2026-07-30 dung
  # report_power_state_table va chi ghi duoc dong loi CMD-005 vao file.
  redirect $LAB_ROOT/expected/ch15/report_pst_$nhan.rpt {catch {report_pst}}
  if {[file exists $f]} {
    set fh [open $f r] ; set txt [read $fh] ; close $fh
    set ne 0 ; set nw 0
    foreach ln [split $txt "\n"] {
      if {[string match "Error*" $ln]}   { incr ne }
      if {[string match "Warning*" $ln]} { incr nw }
    }
    puts "MV|   check_mv_design: $ne Error, $nw Warning"
  }
}

lab_stamp "1/4 doc RTL, MCMM, SDC"
lab_create_lib $LIB
lab_read_rtl bit_slice
create_mode func ; create_corner slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func
catch {read_sdc $LAB_ROOT/sdc/bit_slice.sdc}
lab_doc_parasitic slow maxTLU

lab_stamp "2/4 nap UPF"
cd $LAB_ROOT
if {[catch {load_upf upf/snps_bit_slice.upf} e]} { puts "MV| load_upf THAT BAI: $e" ; exit }
puts "MV| ==== sua anh xa cell isolation cho khop SAED32 ===="
if {[catch {map_isolation_cell -domain PD_PISO -lib_cells {ISOLANDX*_HVT} ISO_PISO_OUT_SSL} e]} {
  puts "MV| map_isolation_cell LOI: $e"
} else {
  puts "MV| da doi ISO_NOR2X4_HVT thanh ISOLANDX*_HVT cho ISO_PISO_OUT_SSL"
}
puts "MV| ==== gan dien ap cho supply net tren corner slow ===="
# Muc dien ap KHONG phai tu chon: lay dung tu add_power_state trong
# upf/snps_bit_slice.upf (dong 91 toi 99):
#   SS.power           = 0,85 V   -> VDDH
#   SS.ground          = 0,00 V   -> VSS
#   SSL.power          = 0,78 V   -> VDDL
#   SSL_SIPO_SW.power  = 0,78 V   -> sipo_sw_out
#   SSL_PISO_SW.power  = 0,78 V   -> piso_sw_out
#   SS_MEM_SW.power    = 0,85 V   -> VDDM
# Khong co muc nay thi compile_fusion chet voi:
#   Error: Supply Net 'SS.ground' does not have a voltage defined on corner 'slow'. (UPF-520)
current_corner slow
foreach {net v} {VDDH 0.85 VDDL 0.78 VDDM 0.85 VSS 0.0 sipo_sw_out 0.78 piso_sw_out 0.78} {
  if {[catch {set_voltage $v -object_list $net} e]} {
    puts "MV|   set_voltage $net = $v LOI: $e"
  } else {
    puts "MV|   set_voltage $net = $v V"
  }
}

bao_mv sau_load_upf
save_block ; save_block -as $D/upf_loaded ; save_lib

lab_stamp "3/4 floorplan roi commit_upf"
initialize_floorplan -core_utilization 0.5 -core_offset 5
puts "MV| core bbox = [get_attribute [current_block] boundary_bbox]"
puts "MV| site row  = [sizeof_collection [get_site_rows -quiet]]"
if {[catch {commit_upf} e]} { puts "MV| commit_upf LOI: $e" }
bao_mv sau_commit_upf
save_block ; save_lib

lab_stamp "4/4 compile_fusion"
if {[catch {compile_fusion -to initial_map} e]} { puts "MV| compile LOI: $e" }
bao_mv sau_compile
save_block ; save_block -as $D/compile_mv ; save_lib

puts "MV| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "MV| HOAN TAT"
exit
