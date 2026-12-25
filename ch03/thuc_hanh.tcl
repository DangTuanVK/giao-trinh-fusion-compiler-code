# Bài thực hành Chương 3: Giao diện đồ họa Fusion Compiler
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -batch -f ch03/thuc_hanh.tcl

source lab/setup/fc_setup.tcl    ;# chay fc_shell tu thu muc goc cua bo lab
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
file mkdir $LAB_ROOT/expected/ch03

foreach nhan {macro_place pg place_opt route_opt} {
  open_block bit_coin/$nhan
  start_gui
  gui_write_window_image -file $LAB_ROOT/expected/ch03/$nhan.png \
      -size {1600 1600} -format png \
      -window [gui_get_current_window -types Layout -mru]
  gui_stop
  close_block -force
  puts "CH03| da chup $nhan"
}
exit
