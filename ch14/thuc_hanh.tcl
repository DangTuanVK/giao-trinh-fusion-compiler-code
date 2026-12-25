# Bài thực hành Chương 14: Phân tích định thời trong Fusion Compiler
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch14/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
file mkdir $LAB_ROOT/expected/ch14

foreach nhan {init_design floorplan compile macro_place pg place_opt \
              clock_opt_cts clock_opt_opto route_auto route_opt chip_finish} {
  open_block bit_slice/$nhan
  redirect $LAB_ROOT/expected/ch14/qor_$nhan.rpt {report_qor}
  close_block -force
  puts "CH14| da xuat $nhan"
}
exit
