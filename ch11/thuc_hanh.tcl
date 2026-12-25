# Bài thực hành Chương 11: clock_opt: CTS và CCD
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch11/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
copy_block -from bit_slice/place_opt -to bit_slice/thu_ch11
open_block bit_slice/thu_ch11

# 1. Truoc CTS
puts "--- truoc CTS ---"
puts "o la = [sizeof_collection [get_cells -hier -quiet \
               -filter {is_hierarchical==false}]]"
redirect $LAB_ROOT/expected/ch11/qor_truoc.rpt {report_qor}

# 2. Giai doan 1: dung cay clock
set T [clock seconds]
clock_opt -from build_clock -to route_clock
puts "RUNTIME CTS = [expr {[clock seconds]-$T}] giay"
puts "--- sau CTS ---"
puts "o la = [sizeof_collection [get_cells -hier -quiet \
               -filter {is_hierarchical==false}]]"
redirect $LAB_ROOT/expected/ch11/qor_sau_cts.rpt   {report_qor}
# Ten rieng: clock_qor.rpt la bao cao tham chieu cua bit_coin
redirect $LAB_ROOT/expected/ch11/clock_qor_bai_tap.rpt \
         {report_clock_qor -type summary}
redirect $LAB_ROOT/expected/ch11/clock_skew.rpt    {report_clock_timing -type skew}

# 3. Giai doan 2: toi uu sau CTS
set T [clock seconds]
clock_opt -from final_opto -to final_opto
puts "RUNTIME opto = [expr {[clock seconds]-$T}] giay"
puts "--- sau opto ---"
puts "o la = [sizeof_collection [get_cells -hier -quiet \
               -filter {is_hierarchical==false}]]"
redirect $LAB_ROOT/expected/ch11/qor_sau_opto.rpt {report_qor}
save_block
