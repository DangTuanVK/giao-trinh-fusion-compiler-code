################################################################################
# chup_hinh_sach.tcl  -  CHI DOC. Chup anh layout cho cac hinh cua sach.
# Chay o che do khong man hinh:
#   LAB_TK=bit_slice LAB_NHAN="pg place_opt" fc_shell -batch -f setup/chup_hinh_sach.tcl
# Bien moi truong:
#   LAB_TK    ten thiet ke (bit_slice | bit_coin)
#   LAB_NHAN  danh sach nhan can chup toan canh
#   LAB_VUNG  (tuy chon) "x1 y1 x2 y2": chup them mot anh phong to vung nay o moi nhan
#   LAB_CLOCK (tuy chon) 1: to mau net clock truoc khi chup
# Khong save_block, khong save_lib. Anh ghi vao lab/expected/hinh/.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/hinh
file mkdir $OUT
set TK   $::env(LAB_TK)
set NHAN $::env(LAB_NHAN)
set VUNG  [expr {[info exists ::env(LAB_VUNG)]  ? $::env(LAB_VUNG)  : ""}]
set CLOCK [expr {[info exists ::env(LAB_CLOCK)] ? $::env(LAB_CLOCK) : 0}]
open_lib -read $LAB_ROOT/checkpoints/$TK.nlib
set da_mo_gui 0
foreach n $NHAN {
  if {[catch {open_block -read $TK/$n} e]} { puts "HS| $TK/$n KHONG MO DUOC: $e" ; continue }
  if {!$da_mo_gui} { start_gui ; after 4000 ; set da_mo_gui 1 }
  after 2000
  set w [gui_get_current_window -types Layout -mru]
  gui_zoom -window $w -full
  after 1500
  if {$CLOCK} {
    set cn [get_nets -hier -quiet -filter {net_type==clock}]
    puts "HS| $TK/$n : so net clock = [sizeof_collection $cn]"
    catch {gui_change_highlight -add -color yellow -collection $cn}
    after 1500
  }
  set duoi [expr {$CLOCK ? "_clock" : ""}]
  if {[catch {gui_write_window_image -file $OUT/${TK}_${n}${duoi}.png -size {1400 1400} -window $w -format png} e]} {
    puts "HS| chup $TK/$n LOI: $e"
  } else { puts "HS| da chup ${TK}_${n}${duoi}.png" }
  if {$VUNG ne ""} {
    lassign $VUNG x1 y1 x2 y2
    gui_zoom -window $w -rect [list [list $x1 $y1] [list $x2 $y2]] -fit
    after 2500
    if {[catch {gui_write_window_image -file $OUT/${TK}_${n}${duoi}_vung.png -size {1400 1400} -window $w -format png} e]} {
      puts "HS| chup vung $TK/$n LOI: $e"
    } else { puts "HS| da chup ${TK}_${n}${duoi}_vung.png" }
  }
  catch {gui_change_highlight -remove -all_colors}
  close_blocks -force
}
exit
