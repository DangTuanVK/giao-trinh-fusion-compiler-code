# Bài thực hành Chương 17: DFT phần 2: OCC, test point và DRC
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch17/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
lab_create_lib $LAB_ROOT/checkpoints/thu_ch17.nlib
lab_read_rtl bit_slice
create_mode func ; create_corner slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func
catch {read_sdc $LAB_ROOT/sdc/bit_slice.sdc}
lab_doc_parasitic slow maxTLU
if {[sizeof_collection [get_ports test_mode -quiet]] == 0} {
  create_port -direction in test_mode
}

# 1. Khai tin hieu DFT nhu Chuong 16. File nay da khai hclk va lclk la
#    ScanClock (clock ngoai, existing_dft), da goi set_dft_drc_configuration
#    va set_scan_element false.
source $LAB_ROOT/setup/dft_signal.tcl

# 2. Cau hinh chuoi
set_dft_configuration -scan enable
set_scan_configuration -chain_count 4 -voltage_mixing false \
    -power_domain_mixing false -clock_mixing no_mix -test_mode all_dft

# 3. Compile toi logic_opto TRUOC
initialize_floorplan -core_utilization 0.5 -core_offset 5
compile_fusion -to logic_opto

# 4. Tao giao thuc kiem tra
if {[catch {create_test_protocol} e]} {
  puts "create_test_protocol LOI: $e"
} else {
  puts "create_test_protocol OK"
}

# 5. Cac bao cao doc duoc
redirect $LAB_ROOT/expected/ch17/scan_config.rpt {report_scan_configuration}
redirect $LAB_ROOT/expected/ch17/dft_signals.rpt \
         {report_dft_signal}
catch {redirect $LAB_ROOT/expected/ch17/test_modes.rpt {list_test_modes}}
save_block
