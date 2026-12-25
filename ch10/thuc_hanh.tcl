# Bài thực hành Chương 10: place_opt: đặt chỗ và tối ưu
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch10/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
copy_block -from bit_slice/pg -to bit_slice/thu_ch10
open_block bit_slice/thu_ch10

# 1. Do trang thai TRUOC
puts "--- truoc place_opt ---"
puts "o la     = [sizeof_collection [get_cells -hier -quiet \
                   -filter {is_hierarchical==false}]]"
puts "legality = [dem_legality]"
redirect $LAB_ROOT/expected/ch10/qor_truoc.rpt {report_qor}

# 2. place_opt
set T [clock seconds]
place_opt
puts "RUNTIME = [expr {[clock seconds]-$T}] giay"

# 3. Do trang thai SAU
puts "--- sau place_opt ---"
puts "o la     = [sizeof_collection [get_cells -hier -quiet \
                   -filter {is_hierarchical==false}]]"
puts "o dem    = [sizeof_collection [get_cells -hier -quiet \
                   -filter {is_hierarchical==false && ref_name=~*BUF*}]]"
puts "legality = [dem_legality]"
redirect $LAB_ROOT/expected/ch10/qor_sau.rpt         {report_qor}
# Ten rieng cho bai tap: congestion.rpt va utilization.rpt
# trong thu muc nay la bao cao tham chieu cua bit_coin
redirect $LAB_ROOT/expected/ch10/congestion_bai_tap.rpt  {report_congestion}
redirect $LAB_ROOT/expected/ch10/utilization_bai_tap.rpt {report_utilization}
save_block
