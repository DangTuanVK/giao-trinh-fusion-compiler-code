# Bài thực hành Chương 6: MCMM: mode, corner, scenario
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch06/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
lab_create_lib $LAB_ROOT/checkpoints/thu_ch06.nlib
lab_read_rtl bit_coin

# 1. Mot mode, mot corner, mot scenario
create_mode     func
create_corner   slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func

# 2. Ky sinh: BAT BUOC, neu khong place_opt bao OPT-041
lab_doc_parasitic slow maxTLU

# 3. Rang buoc
read_sdc $LAB_ROOT/sdc/bit_coin.sdc

# 4. Kiem chung
redirect $LAB_ROOT/expected/ch06/modes.rpt     {report_modes}
redirect $LAB_ROOT/expected/ch06/corners.rpt   {report_corners}
redirect $LAB_ROOT/expected/ch06/scenarios.rpt {report_scenarios}
puts "mode     = [get_object_name [get_modes]]"
puts "corner   = [get_object_name [get_corners]]"
puts "scenario = [get_object_name [get_scenarios]]"
puts "parasitic tech = [get_object_name [get_parasitic_techs -quiet]]"
