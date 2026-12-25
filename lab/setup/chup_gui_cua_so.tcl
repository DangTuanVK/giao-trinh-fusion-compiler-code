################################################################################
# T6.3: nạp error data thật rồi chụp CỬA SỔ ỨNG DỤNG, không phải layout view.
#
# Hai chỗ dễ sai, cả hai đã mắc:
#   1. get_drc_error_data KHÔNG có cờ -all thì trả về rỗng. Phải -all rồi
#      open_drc_error_data ... -readonly, giống lab/setup/tra_rule_drc.tcl.
#   2. gui_write_window_image không có -window thì chụp layout view, mất hết
#      menu và panel. Phải lấy gui_get_current_window -toplevel.
#
# Panel Error Browser vẫn không hiện ra ở chế độ không màn hình, đã ghi rõ
# trong chương 3. CHỈ ĐỌC.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/gui
file mkdir $OUT
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
open_block bit_coin/pg

set eds [get_drc_error_data -all -quiet]
puts "GUI| error data = [sizeof_collection $eds]"
set chon ""
foreach_in_collection e $eds {
  set n [get_object_name $e]
  puts "GUI|   $n"
  if {[string match "*check_pg_drc*" $n] && $chon eq ""} { set chon $n }
}
if {$chon eq "" && [sizeof_collection $eds]} { set chon [get_object_name [index_collection $eds 0]] }
puts "GUI| chon: $chon"
if {$chon ne ""} { catch {open_drc_error_data $chon -readonly} e ; puts "GUI| open -> $e" }

if {[catch {gui_start} e]} { puts "GUI| gui_start LOI: $e" ; exit 1 }
after 6000
if {$chon ne ""} { catch {report_drc_errors -error_data $chon} }
after 3000
catch {gui_create_window -type ErrorBrowser}
after 8000
set top [gui_get_current_window -toplevel]
puts "GUI| toplevel = '$top'"
if {[catch {gui_write_window_image -file $OUT/pg_error_browser.png -window $top} e]} {
  puts "GUI| chup LOI: $e"
} else { puts "GUI| da chup pg_error_browser" }
catch {gui_stop}
puts "GUI| HOAN TAT"
exit
