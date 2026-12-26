################################################################################
# chup_hinh_sach3.tcl  -  Anh cho Chuong 5, 9, 20 va 21.
#   HINH=clock|giai_doan|eco|phan_cap [NHAN=chip_finish|eco_hold] fc_shell -batch -f setup/chup_hinh_sach3.tcl
# Anh ghi vao lab/expected/hinh3/. Checkpoint goc chi mo -read; giai_doan chay tren ban sao.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/hinh3 ; file mkdir $OUT
set GUI 0
proc mo {thu_vien nhan} {
  global GUI W
  catch {gui_change_highlight -remove -all_colors}
  catch {close_blocks -force} ; catch {close_lib -force -all}
  open_lib -read $thu_vien ; open_block -read $nhan
  if {!$GUI} { start_gui ; after 4000 ; set GUI 1 }
  after 1500 ; set W [gui_get_current_window -types Layout -mru]
}
proc mau {m c} { if {[sizeof_collection $c]} { gui_change_highlight -add -color $m -collection $c } }
proc chup {ten {vung ""}} {
  global OUT W
  if {$vung ne ""} { gui_zoom -window $W -rect $vung -fit ; after 2500 ; gui_zoom -window $W -rect $vung -fit } else { gui_zoom -window $W -full }
  after 2000
  gui_write_window_image -file $OUT/$ten.png -size {1400 1400} -window $W -format png
  puts "H3| da chup $ten"
}
switch $env(HINH) {
clock {
  mo $LAB_ROOT/checkpoints/bit_slice.nlib bit_slice/route_opt
  gui_set_layout_layer_visibility [get_layers M1] -only -window $W
  foreach {ck m} {hclk red lclk blue} {
    set c [get_cells -of_objects [all_registers -clock $ck -clock_pins]]
    puts "H3| $ck : [sizeof_collection $c] o" ; mau $m $c
  }
  chup clock_hai_mien
}
giai_doan {
  # Hai moc cua compile_fusion, chay tren ban sao tu cung nhan floorplan
  set B $LAB_ROOT/run_de_ngo/gd_hinh.nlib
  file delete -force $B ; file copy $LAB_ROOT/checkpoints/bit_slice.nlib $B
  open_lib $B
  foreach g {initial_place final_opto} {
    copy_block -from bit_slice/floorplan -to bit_slice/gd_$g ; open_block bit_slice/gd_$g
    compile_fusion -to $g ; save_block ; close_blocks -force
  }
  save_lib ; close_lib
  foreach g {initial_place final_opto} {
    mo $B bit_slice/gd_$g
    set s [get_cells -hier -filter {!is_hierarchical && !is_hard_macro}]
    puts "H3| $g : [sizeof_collection $s] o, hop le: [dem_legality]"
    mau yellow $s ; chup gd_$g
  }
}
eco {
  set o {}
  foreach n $env(NHAN) {   ;# moi nhan mot phien, mo nhan thu hai thi khung ngam khong doi
    mo $LAB_ROOT/checkpoints/bit_slice_mcmm.nlib bit_slice/$n
    set p [get_cells clock_gate_sipo_bit/tmp_reg]
    set b [join [get_attribute $p boundary_bbox]] ; puts "H3| chot $b"
    set d [get_cells -quiet eco_hold_dly]
    if {[sizeof_collection $d]} { puts "H3| o moi [get_attribute $d boundary_bbox] [get_attribute $d ref_name]" }
    after 2000 ; gui_set_layout_layer_visibility [get_layers {M2 M3}] -only -window $W ; after 1500
    mau blue $p ; mau red $d
    mau yellow [get_nets -of_objects [get_pins clock_gate_sipo_bit/tmp_reg/EN]]
    mau orange [get_nets -quiet -of_objects [get_pins -quiet -of_objects $d -filter {direction==in&&port_type==signal}]]
    lassign $b x1 y1 x2 y2
    chup eco_$n [list [list [expr {$x1-18}] [expr {$y1-11}]] [list [expr {$x2+3}] [expr {$y2+11}]]]
  }
}
phan_cap {
  mo $LAB_ROOT/run_phan_cap/top.nlib bit_top
  mau yellow [get_cells -filter is_soft_macro]
  chup phan_cap_mat_bang
}
}
exit
