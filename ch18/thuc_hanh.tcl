# Bài thực hành Chương 18: Phân tích công suất, IR drop và nhiệt
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch18/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
open_block bit_slice/route_opt
file mkdir $LAB_ROOT/expected/ch18

# 1. Bat phan tich cong suat cho scenario
set_scenario_status -leakage_power true -dynamic_power true \
                    [get_scenarios func_slow]

# 2. Bao cao cong suat
redirect $LAB_ROOT/expected/ch18/power.rpt {catch {report_power}}

# 3. So sanh voi mot nhan khac de thay xu huong
close_block -force
open_block bit_slice/place_opt
set_scenario_status -leakage_power true -dynamic_power true \
                    [get_scenarios func_slow]
redirect $LAB_ROOT/expected/ch18/power_place_opt.rpt {catch {report_power}}
