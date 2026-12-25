################################################################################
# T6.3: chụp ảnh giao diện từ chính lab của sách, thay cho ảnh trích từ PDF
# của Synopsys ở chương 3.
#
# Chạy trên màn hình ảo:
#   Xvnc :77 -geometry 1600x1200 -depth 24 -SecurityTypes None \
#        -fp /usr/share/X11/fonts/misc,/usr/share/X11/fonts/Type1
#   LAB_NHAN=route_opt DISPLAY=:77 fc_shell -f lab/setup/chup_gui.tcl
#
# CHỈ ĐỌC. Mở nhãn ra xem rồi thoát, không save_block, không save_lib.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/gui
file mkdir $OUT
set D    bit_coin
set NHAN [expr {[info exists ::env(LAB_NHAN)] ? $::env(LAB_NHAN) : "route_opt"}]
set MAPS [expr {[info exists ::env(LAB_MAPS)] ? $::env(LAB_MAPS) : ""}]

open_lib $LAB_ROOT/checkpoints/$D.nlib
open_block $D/$NHAN
puts "GUI| da mo $D/$NHAN"

if {[catch {gui_start} e]} { puts "GUI| gui_start LOI: $e" ; exit 1 }
after 5000
puts "GUI| gui_start OK"

# Ghi ảnh cửa sổ hiện tại ra file, kèm kích thước cố định cho ba khổ in.
proc chup {ten} {
  global OUT
  set f $OUT/$ten.png
  if {[catch {gui_write_window_image -file $f -size {1600 1100}} e]} {
    puts "GUI| chup $ten LOI: $e" ; return 0
  }
  puts "GUI| da chup $ten"
  return 1
}

# Ảnh nền: toàn cảnh layout, chưa bật map nào
chup "${NHAN}_layout"

foreach m $MAPS {
  puts "GUI| ---- bat map: $m ----"
  if {[catch {gui_show_map -map $m -show true} e]} {
    puts "GUI| show_map $m LOI: $e" ; continue
  }
  after 8000
  set ten [string map {" " "_"} $m]
  chup "${NHAN}_${ten}"
  catch {gui_show_map -map $m -show false}
  after 1000
}

catch {gui_stop}
puts "GUI| HOAN TAT"
exit
