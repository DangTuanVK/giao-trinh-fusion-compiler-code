# Bài thực hành Chương 9: Từ RTL tới netlist: init_design và compile_fusion
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch09/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
lab_create_lib $LAB_ROOT/checkpoints/thu_ch09.nlib

# 1. Doc RTL
lab_read_rtl bit_coin
puts "tong so o    = [sizeof_collection [get_cells -hier -quiet]]"
puts "o la         = [sizeof_collection [get_cells -hier -quiet \
                       -filter {is_hierarchical==false}]]"
puts "khoi cung    = [sizeof_collection [get_cells -hier -quiet \
                       -filter {is_hard_macro}]]"
puts "chua anh xa  = [sizeof_collection [get_cells -hier -quiet \
                       -filter {is_unmapped}]]"
puts "cong         = [sizeof_collection [get_ports -quiet]]"

# 2. MCMM va ky sinh
create_mode func ; create_corner slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func
read_sdc $LAB_ROOT/sdc/bit_coin.sdc
lab_doc_parasitic slow maxTLU

# 3. Floorplan: BAT BUOC truoc compile (OPT-4000, OPT-4008, OPT-4009)
initialize_floorplan -core_utilization 0.5 -core_offset 5

# 4. PRECHECK: chay TRUOC khi mat hang phut
redirect $LAB_ROOT/expected/ch09/precheck.rpt {compile_fusion -check_only}

# 5. Bay giai doan, doc tu cong cu
compile_fusion -list_only

# 6. Anh xa
set T [clock seconds]
compile_fusion -to initial_map
puts "RUNTIME = [expr {[clock seconds]-$T}] giay"
puts "o la        = [sizeof_collection [get_cells -hier -quiet \
                      -filter {is_hierarchical==false}]]"
puts "chua anh xa = [sizeof_collection [get_cells -hier -quiet \
                      -filter {is_unmapped}]]"

redirect $LAB_ROOT/expected/ch09/qor.rpt  {report_qor}
redirect $LAB_ROOT/expected/ch09/area.rpt {report_area}
save_block
