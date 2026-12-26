################################################################################
# do_voltage_area.tcl  -  Tao hai voltage area cho bit_slice co UPF, dat cho roi
# kiem o cua tung mien co nam trong vung cua no khong. Chup anh ket qua.
#   fc_shell -batch -f setup/do_voltage_area.tcl      (chay tu lab/)
# Vao : checkpoints/bit_slice_mv.nlib, nhan compile_mv. Lam tren ban sao.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set B $LAB_ROOT/run_de_ngo/va_mv.nlib ; set EXP $LAB_ROOT/expected/ch15
file mkdir $LAB_ROOT/run_de_ngo $LAB_ROOT/expected/hinh3
file delete -force $B ; file copy $LAB_ROOT/checkpoints/bit_slice_mv.nlib $B
open_lib $B ; open_block bit_slice_mv/compile_mv
array set VUNG {PD_SIPO {{80 5} {125 45}} PD_PISO {{80 85} {125 125}}}
array set REF  {PD_SIPO sipo_bit PD_PISO piso_bit}
foreach d {PD_SIPO PD_PISO} { create_voltage_area -power_domains $d -region [list $VUNG($d)] -guard_band {{1.672 1.672}} }
redirect $EXP/voltage_area.rpt {report_voltage_areas}
create_placement -floorplan
set_fixed_objects [get_cells -hier -filter is_hard_macro]
create_placement
legalize_placement
foreach_in_collection m [get_cells -hier -filter is_hard_macro] { puts "VA| [get_object_name $m] [get_attribute $m boundary_bbox]" }
array unset trong ; array unset ngoai
foreach d {PD_SIPO PD_PISO} { set trong($d) 0 ; set ngoai($d) 0 ; set xam($d) 0 }
foreach_in_collection c [get_cells -hier -filter "!is_hierarchical && !is_hard_macro"] {
  set n [get_object_name $c] ; lassign [join [get_attribute $c boundary_bbox]] x1 y1 x2 y2
  foreach d {PD_SIPO PD_PISO} {
    lassign [join $VUNG($d)] a b e f
    set o_trong [expr {$x1>=$a-0.01 && $x2<=$e+0.01 && $y1>=$b-0.01 && $y2<=$f+0.01}]
    if {[string match "$REF($d)/*" $n]} { if {$o_trong} {incr trong($d)} else {incr ngoai($d)} } elseif {$o_trong} { incr xam($d) }
  }
}
foreach d {PD_SIPO PD_PISO} { puts "VA| $d : $trong($d) o cua mien nam trong vung, $ngoai($d) nam ngoai, $xam($d) o la mien khac lot vao" }
puts "VA| hop le: [dem_legality] vi pham"
redirect $EXP/voltage_area_check_mv.rpt {check_mv_design}
save_block ; save_lib
start_gui ; after 4000
set W [gui_get_current_window -types Layout -mru]
gui_change_highlight -add -color red   -collection [get_cells -hier -filter {!is_hierarchical && full_name=~sipo_bit/*}]
gui_change_highlight -add -color green -collection [get_cells -hier -filter {!is_hierarchical && full_name=~piso_bit/*}]
gui_change_highlight -add -color blue  -collection [get_cells -hier -filter {!is_hierarchical && !is_hard_macro && full_name!~sipo_bit/* && full_name!~piso_bit/*}]
gui_zoom -window $W -full ; after 2500
gui_write_window_image -file $LAB_ROOT/expected/hinh3/voltage_area.png -size {1400 1400} -window $W -format png
puts "VA| XONG" ; exit
