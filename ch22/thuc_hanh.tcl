# Bài thực hành Chương 22: An toàn chức năng cho ô tô theo ISO 26262
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch22/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
lab_create_lib $LAB_ROOT/checkpoints/thu_ch22.nlib
lab_read_rtl bit_slice
create_mode func ; create_corner slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func
catch {read_sdc $LAB_ROOT/sdc/bit_slice.sdc}
lab_doc_parasitic slow maxTLU
initialize_floorplan -core_utilization 0.5 -core_offset 5

# 1. Dem thanh ghi TRUOC khi tong hop, theo ten
set truoc [sizeof_collection [get_cells -hier -quiet *_reg*]]
puts "thanh ghi truoc = $truoc"

# 2. Tao quy tac TMR va GAN no cho mot thanh ghi, truoc compile_fusion
set rc [catch {
  create_safety_register_rule -name RULE_TMR -type triple_mode -distance {10 10}
  set_safety_register_rule -rule RULE_TMR \
      -registers [get_cells lreset_sync/reset_sync_reg]
}]
puts "gan quy tac: ma tra ve = $rc"

# 3. Tong hop: cau truc an toan duoc chen o buoc nay
compile_fusion -to initial_map

# 4. Xem cong cu bao cao gi
file mkdir $LAB_ROOT/expected/ch22
set rc [catch {redirect -tee $LAB_ROOT/expected/ch22/safety.rpt {report_safety_status}}]
puts "report_safety_status: ma tra ve = $rc"

# 5. Dem lai, theo o thu vien
set sau [sizeof_collection [get_cells -hier -quiet -filter {ref_name=~*DFF*}]]
puts "thanh ghi sau   = $sau"
puts "tang them       = [expr {$sau - $truoc}]"
