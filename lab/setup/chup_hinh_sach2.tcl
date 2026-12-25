################################################################################
# chup_hinh_sach2.tcl  -  CHI DOC. Dot anh chup thu hai cho sach: anh phong to,
# anh theo lop, anh to mau theo nguong, theo phan cap, duong toi han, ban do.
#   LAB_TK=bit_slice fc_shell -batch -f setup/chup_hinh_sach2.tcl
# Khong save_block, khong save_lib. Anh ghi vao lab/expected/hinh2/.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/hinh2
file mkdir $OUT
set TK $::env(LAB_TK)
open_lib -read $LAB_ROOT/checkpoints/$TK.nlib
set GUI 0
set W ""

proc mo {nhan} {
  global TK GUI W
  catch {gui_change_highlight -remove -all_colors}
  catch {close_blocks -force}
  if {[catch {open_block -read $TK/$nhan} e]} { puts "H2| $TK/$nhan KHONG MO DUOC: $e" ; return 0 }
  if {!$GUI} { start_gui ; after 4000 ; set GUI 1 }
  after 2000
  set W [gui_get_current_window -types Layout -mru]
  catch {gui_set_layout_layer_visibility [get_layers *] -only -window $W}
  gui_zoom -window $W -full
  after 1500
  puts "H2| ---- $TK/$nhan ----"
  return 1
}
proc chup {ten {vung ""}} {
  global OUT TK W
  if {$vung ne ""} {
    lassign $vung x1 y1 x2 y2
    gui_zoom -window $W -rect [list [list $x1 $y1] [list $x2 $y2]] -fit
  } else { gui_zoom -window $W -full }
  after 2500
  if {[catch {gui_write_window_image -file $OUT/${TK}_$ten.png -size {1400 1400} -window $W -format png} e]} {
    puts "H2| chup $ten LOI: $e"
  } else { puts "H2| da chup ${TK}_$ten.png" }
}
proc bando {map ten {vung ""}} {
  if {[catch {gui_show_map -map $map -show true} e]} { puts "H2| map $map LOI: $e" ; return }
  after 8000
  chup $ten $vung
  catch {gui_show_map -map $map -show false}
  after 1000
}
proc to_nguong {} {
  foreach {vt mau} {RVT blue LVT red HVT green} {
    set c [get_cells -hier -quiet -filter "ref_name =~ *_$vt"]
    puts "H2| nguong $vt = [sizeof_collection $c] o, mau $mau"
    catch {gui_change_highlight -add -color $mau -collection $c}
  }
}
# To mau duong toi han: tra ve bbox {x1 y1 x2 y2} bao cac o tren duong
proc to_duong_toi_han {} {
  set p [get_timing_paths -max_paths 1]
  set pts [get_attribute $p points]
  set pins [get_attribute $pts object]
  set cells [get_cells -quiet -of_objects [get_pins -quiet $pins]]
  set nets  [get_nets -quiet -of_objects [get_pins -quiet $pins]]
  puts "H2| duong toi han: slack = [get_attribute $p slack] ; so o = [sizeof_collection $cells] ; so net = [sizeof_collection $nets]"
  puts "H2|   tu [get_object_name [get_attribute $p startpoint]] toi [get_object_name [get_attribute $p endpoint]]"
  catch {gui_change_highlight -add -color yellow -collection $nets}
  catch {gui_change_highlight -add -color red -collection $cells}
  set x1 1e9 ; set y1 1e9 ; set x2 -1e9 ; set y2 -1e9
  foreach_in_collection c $cells {
    lassign [get_attribute $c boundary_bbox] a b
    lassign $a ax ay ; lassign $b bx by
    if {$ax<$x1} {set x1 $ax} ; if {$ay<$y1} {set y1 $ay}
    if {$bx>$x2} {set x2 $bx} ; if {$by>$y2} {set y2 $by}
  }
  puts "H2|   bbox cac o tren duong = $x1 $y1 $x2 $y2"
  return [list $x1 $y1 $x2 $y2]
}
proc noi {v le} { lassign $v a b c d ; return [list [expr {$a-$le}] [expr {$b-$le}] [expr {$c+$le}] [expr {$d+$le}]] }

if {$TK eq "bit_slice"} {
  if {[mo floorplan]} { chup floorplan_hang {60 5 90 35} }
  if {[mo pg]} {
    foreach {ls ten} {{M1} pg_lop_M1 {M5 M6} pg_lop_M5M6 {M7 M8} pg_lop_M7M8} {
      if {[catch {gui_set_layout_layer_visibility [get_layers $ls] -only -window $W} e]} { puts "H2| lop $ls LOI: $e" }
      after 1500 ; chup $ten
    }
    catch {gui_set_layout_layer_visibility [get_layers *] -only -window $W}
    chup pg_mep_khoi_cung {48 50 72 74}
  }
  if {[mo place_opt]} {
    chup place_opt_o_chuan {88 58 108 78}
    bando cellDensityMap place_opt_mat_do_o
    bando pinDensityMap place_opt_mat_do_chan
  }
  if {[mo clock_opt_opto]} { bando "Clock Tree" clock_opt_opto_ban_do_clock }
  if {[mo route_opt]} {
    chup route_opt_day {94 64 104 74}
    to_nguong ; chup route_opt_nguong ; chup route_opt_nguong_vung {86 45 122 81}
    catch {gui_change_highlight -remove -all_colors}
    set bb [to_duong_toi_han] ; chup route_opt_duong_toi_han ; chup route_opt_duong_toi_han_vung [noi $bb 4]
  }
  if {[mo chip_finish]} { chup chip_finish_o_dem {94 64 104 74} }
}
if {$TK eq "bit_coin"} {
  if {![info exists ::env(LAB_BO_PLACE)] && [mo place_opt]} {
    chup place_opt
    bando cellDensityMap place_opt_mat_do_o
    set mau {blue yellow red green orange purple light_blue light_red light_green light_orange light_purple blue}
    set i 0
    foreach k {2 3 4 5 6 7 8 9 12 13 14 15} {
      set c [get_cells -hier -quiet -filter "full_name =~ bit_secure_$k/* && is_hierarchical==false"]
      puts "H2| bit_secure_$k : [sizeof_collection $c] o, mau [lindex $mau $i]"
      catch {gui_change_highlight -add -color [lindex $mau $i] -collection $c}
      incr i
    }
    chup place_opt_phan_cap
  }
  # Anh to net clock o nhan clock_opt_cts (chua dat chan bien) da thu va BO:
  # net hclk chua co cay, 14.384 chan, cong cu ve hon 12 phut khong xong.
  if {[mo pin_place]} {
    set t [get_terminals -quiet *]
    puts "H2| pin_place: so terminal = [sizeof_collection $t]"
    catch {gui_change_highlight -add -color yellow -collection [get_ports *]}
    chup pin_place_chan_bien {1150 -15 1350 185}
  }
  if {[mo route_opt_pp]} {
    set bb [to_duong_toi_han] ; chup route_opt_pp_duong_toi_han ; chup route_opt_pp_duong_toi_han_vung [noi $bb 20]
    catch {gui_change_highlight -remove -all_colors}
    bando globalCongestionMap route_opt_pp_nghen
  }
}
exit
