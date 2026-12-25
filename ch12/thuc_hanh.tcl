# Bài thực hành Chương 12: route_auto và route_opt
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch12/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
copy_block -from bit_slice/clock_opt_opto -to bit_slice/thu_ch12
open_block bit_slice/thu_ch12

# 1. Kiem san sang TRUOC khi dinh tuyen
redirect $LAB_ROOT/expected/ch12/routability.rpt {check_routability}

# 2. route_auto
set T [clock seconds]
route_auto
puts "RUNTIME route_auto = [expr {[clock seconds]-$T}] giay"
redirect $LAB_ROOT/expected/ch12/drc_auto.rpt {check_routes}
redirect $LAB_ROOT/expected/ch12/qor_auto.rpt {report_qor}

# 3. route_opt
set T [clock seconds]
route_opt
puts "RUNTIME route_opt = [expr {[clock seconds]-$T}] giay"
redirect $LAB_ROOT/expected/ch12/drc_opt.rpt {check_routes}
redirect $LAB_ROOT/expected/ch12/qor_opt.rpt {report_qor}
save_block
