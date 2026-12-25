# Bài thực hành Chương 15: Multivoltage và UPF
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch15/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
lab_create_lib $LAB_ROOT/checkpoints/thu_ch15.nlib
lab_read_rtl bit_slice

# 1. MCMM va ky sinh
create_mode func ; create_corner slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func
catch {read_sdc $LAB_ROOT/sdc/bit_slice.sdc}
lab_doc_parasitic slow maxTLU

# 2. KIEM o thu vien TRUOC khi nap UPF
foreach pat {HEAD2X* RSDFFAR* ISO_NOR2X4_HVT ISOLANDX*_HVT} {
  puts "$pat : [sizeof_collection [get_lib_cells */$pat -quiet]]"
}

# 3. Nap UPF (cwd phai la lab/)
cd $LAB_ROOT
load_upf upf/snps_bit_slice.upf

# 4. TRO NGAI 1: sua anh xa o cach ly cho khop SAED32
map_isolation_cell -domain PD_PISO -lib_cells {ISOLANDX*_HVT} ISO_PISO_OUT_SSL

# 5. TRO NGAI 2: gan dien ap, lay tu add_power_state cua chinh UPF
current_corner slow
foreach {net v} {VDDH 0.85 VDDL 0.78 VDDM 0.85 VSS 0.0 \
                 sipo_sw_out 0.78 piso_sw_out 0.78} {
  set_voltage $v -object_list $net
}

# 6. Floorplan roi commit
initialize_floorplan -core_utilization 0.5 -core_offset 5
commit_upf
redirect $LAB_ROOT/expected/ch15/check_mv_truoc.rpt {check_mv_design}

# 7. Compile: cong cu chen o dac biet o day
compile_fusion -to initial_map
puts "o cach ly       = [sizeof_collection [get_cells -hier -quiet \
                          -filter {is_isolation}]]"
puts "o giu trang thai= [sizeof_collection [get_cells -hier -quiet \
                          -filter {is_retention}]]"
puts "o doi muc       = [sizeof_collection [get_cells -hier -quiet \
                          -filter {is_level_shifter}]]"
redirect $LAB_ROOT/expected/ch15/check_mv_sau.rpt  {check_mv_design}
redirect $LAB_ROOT/expected/ch15/power_domains.rpt {report_power_domains}
redirect $LAB_ROOT/expected/ch15/pst.rpt           {report_pst}
save_block
