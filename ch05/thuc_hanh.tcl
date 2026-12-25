# Bài thực hành Chương 5: Ràng buộc thiết kế và SDC
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch05/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
lab_create_lib $LAB_ROOT/checkpoints/thu_ch05.nlib
lab_read_rtl bit_coin

# 1. Dung MCMM toi thieu: PHAI co truoc khi doc SDC
create_mode     func
create_corner   slow
create_scenario -name func_slow -mode func -corner slow
current_scenario func_slow
set_scenario_status -active true -setup true -hold true [get_scenarios func_slow]
current_mode func

# 2. Kiem cu phap TRUOC khi ap
read_sdc -syntax_only $LAB_ROOT/sdc/bit_coin.sdc

# 3. Ap that
read_sdc $LAB_ROOT/sdc/bit_coin.sdc
puts "clock = [get_object_name [get_clocks]]"

# 4. Tim rang buoc thieu
redirect $LAB_ROOT/expected/ch05/check_timing.rpt {check_timing}

# 5. Xuat lai de doi chieu
write_sdc -output $LAB_ROOT/expected/ch05/bit_coin_xuat.sdc
