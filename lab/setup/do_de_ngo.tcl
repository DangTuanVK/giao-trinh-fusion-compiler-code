################################################################################
# do_de_ngo.tcl  -  Do cac cau "viec con de ngo" chay duoc tren bit_slice.
# Checkpoint goc chi mo -read; moi thu nghiem ghi vao ban sao trong lab/run_de_ngo/.
# Chay:  cd lab/run_de_ngo ; BAI=ndr LAN=1 fc_shell -f ../setup/do_de_ngo.tcl
#   BAI: nhan lop scenario derate le hinh_l giai_doan svf nghen ndr dem gds duong bit_top
# Moi con so in ra bat dau bang "DN|".
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set BAI $::env(BAI)
set LAN [expr {[info exists ::env(LAN)] ? $::env(LAN) : 1}]
set CK  $LAB_ROOT/checkpoints
set OUT $LAB_ROOT/expected/de_ngo
set BS  $LAB_ROOT/run_de_ngo/${BAI}_$LAN.nlib

# Chep ca thu vien. Chep rieng mot nhan bang copy_block sang thu vien moi thi mat
# du lieu ky sinh (nam o cap thu vien), va place_opt dung voi OPT-041.
proc ban_sao {thu_vien nhan} {
  global CK BS
  file delete -force $BS
  file copy $CK/$thu_vien $BS
  open_lib $BS ; open_block $nhan
}
proc nhan_ban {tu den} { copy_block -from $tu -to $den ; open_block $den }
proc giay {lenh} {
  set t [clock milliseconds] ; uplevel #0 $lenh
  return [format %.1f [expr {([clock milliseconds]-$t)/1000.0}]]
}
# Xoay thu tu theo LAN, de khong bien the nao luon chay dau tien.
proc xoay {ds} { set k [expr {$::LAN % [llength $ds]}] ; return [concat [lrange $ds $k end] [lrange $ds 0 [expr {$k-1}]]] }
# Lan toi uu dau tien trong phien gop ca chi phi khoi dong; chay bo mot lan truoc khi do.
proc lam_nong {nhan lenh} { nhan_ban $nhan bit_slice/nong ; puts "DN| lam nong: [giay $lenh] giay" }
# WNS, TNS, so diem vi pham cua dong tong ket report_qor -summary.
proc qor_tom {{kieu Setup}} {
  redirect -variable r {report_qor -summary}
  if {[regexp -line "^Design\\s+\\($kieu\\)\\s+(-?\[0-9.\]+)\\s+(-?\[0-9.\]+)\\s+(\[0-9\]+)" $r -> a b c]} { return "$kieu WNS=$a TNS=$b diem=$c" }
  return "$kieu ?"
}
proc so_o {} { sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}] }

switch $BAI {
nhan {
  open_lib -read $CK/bit_coin.nlib
  foreach n {init_design floorplan compile macro_place pg} {
    open_block -read bit_coin/$n
    puts [format "DN| %-14s %8d %8d %6d %8d" $n [so_o] \
      [sizeof_collection [get_cells -hier -quiet -filter {is_unmapped}]] \
      [sizeof_collection [get_cells -hier -quiet -filter {is_hard_macro && is_placed}]] \
      [sizeof_collection [get_shapes -quiet -filter {net_type==power||net_type==ground}]]]
    close_block -force
  }
}
lop {
  open_lib -read $CK/bit_slice.nlib ; open_block -read bit_slice/route_opt
  puts "DN| | Lop | Huong | Pitch | minWidth | minSpacing |"
  foreach L {M1 M2 M3 M4 M5 M6 M7 M8 M9} {
    set l [get_layers $L -quiet] ; set h "DN| | $L"
    foreach a {routing_direction pitch min_width min_spacing} { append h " | [get_attribute $l $a -quiet]" }
    puts "$h |"
  }
}
scenario {
  # 1, 2, 4 scenario tren cung nhan pg cua luong hai corner
  ban_sao bit_slice_mcmm.nlib bit_slice/pg
  lam_nong bit_slice/pg place_opt
  foreach n [xoay {1 2 4}] {
    nhan_ban bit_slice/pg bit_slice/sc$n
    if {$n==1} { set_scenario_status -active false [get_scenarios func_fast] }
    if {$n==4} {
      create_mode func2
      foreach c {slow fast} {
        create_scenario -name func2_$c -mode func2 -corner $c
        current_scenario func2_$c ; source $LAB_ROOT/sdc/bit_slice.sdc
        set_scenario_status -active true -setup [expr {$c eq "slow"}] -hold [expr {$c eq "fast"}] [get_scenarios func2_$c]
      }
    }
    update_timing -full
    set t [giay place_opt]
    puts "DN| scenario=$n lan=$LAN place_opt=$t giay [qor_tom] [qor_tom Hold]"
  }
}
derate {
  # corner nhanh that (do_pvt.tcl) so voi nhan he so tren pane cham
  open_lib -read $CK/bit_slice.nlib ; open_block -read bit_slice/route_opt
  puts "DN| goc [qor_tom] [qor_tom Hold]"
  redirect -variable p {report_power -nosplit}
  puts "DN| ro_goc: [regexp -inline -line {^Total.*$} $p]"
  foreach k {0.95 0.90 0.80 0.70 0.60 0.50 0.40 0.30} {
    set_timing_derate -early $k -cell_delay -net_delay
    set_timing_derate -late  $k -cell_delay -net_delay
    update_timing -full
    puts "DN| ca hai he so $k : [qor_tom] [qor_tom Hold]"
  }
}
le {
  # Le cam tren bit_coin/macro_place; ban sao chi co trong bo nho
  open_lib -read $CK/bit_coin.nlib ; open_block -read bit_coin/macro_place
  set am [get_cells -hier -filter "is_hard_macro && !is_physical_only"]
  foreach m {0 1 2 3 4 5 5.45 6} {
    set cu [get_keepout_margins -quiet] ; if {[sizeof_collection $cu]} { remove_keepout_margins $cu }
    if {$m>0} { create_keepout_margin -outer [list $m $m $m $m] $am }
    redirect -variable r {report_utilization}
    foreach ln [split $r "\n"] { if {[regexp {Utilization Ratio|Total Capacity|Ratio of excluded|macro_keepouts|hard_macros} $ln]} { puts "DN| le=$m [string trim $ln]" } }
  }
}
hinh_l {
  ban_sao bit_slice.nlib bit_slice/init_design
  foreach tl {{1 1 1 1} {2 1 1 1}} {
    set n l_[join $tl _]
    nhan_ban bit_slice/init_design bit_slice/$n
    initialize_floorplan -core_utilization 0.5 -core_offset 5 -shape L -side_ratio $tl
    puts "DN| ti le $tl : bien [get_attribute [current_block] boundary]"
    puts "DN| ti le $tl : bien loi [get_attribute -quiet [get_core_area] boundary]"
    compile_fusion -to initial_map
    create_placement -floorplan ; legalize_placement
    foreach_in_collection m [get_cells -hier -filter is_hard_macro] { puts "DN| ti le $tl : [get_object_name $m] [get_attribute $m boundary_bbox] [get_attribute $m orientation]" }
    puts "DN| ti le $tl : hop le [dem_legality] vi pham, [sizeof_collection [get_site_rows]] hang"
    save_block
    start_gui ; after 4000
    set W [gui_get_current_window -types Layout -mru]
    gui_zoom -window $W -full ; after 1500
    gui_write_window_image -file $OUT/bit_slice_$n.png -size {1400 1400} -window $W -format png
  }
}
giai_doan {
  # compile_fusion -to <giai doan>, moi lan tu cung mot nhan floorplan
  ban_sao bit_slice.nlib bit_slice/floorplan
  lam_nong bit_slice/floorplan compile_fusion
  foreach g [xoay {initial_map logic_opto initial_place initial_drc initial_opto final_place final_opto}] {
    nhan_ban bit_slice/floorplan bit_slice/gd_$g
    set t [giay "compile_fusion -to $g"]
    puts "DN| lan=$LAN den=$g $t giay o=[so_o] [qor_tom]"
  }
}
svf {
  set_svf $LAB_ROOT/run_de_ngo/ckpt.svf
  set_verification_checkpoints
  lab_create_lib $BS ; lab_read_rtl bit_slice
  create_mode func ; create_corner slow ; create_scenario -name func_slow -mode func -corner slow
  source $LAB_ROOT/sdc/bit_slice.sdc ; lab_doc_parasitic slow maxTLU
  initialize_floorplan -core_utilization 0.5 -core_offset 5
  compile_fusion
  puts "DN| compile xong, o=[so_o]"
  set_svf -off
}
nghen {
  ban_sao bit_slice.nlib bit_slice/pg
  puts "DN| mac dinh = [get_app_option_value -name place.coarse.cong_restruct_effort]"
  lam_nong bit_slice/pg place_opt
  foreach m [xoay {low medium high}] {
    nhan_ban bit_slice/pg bit_slice/ng_$m
    set_app_options -name place.coarse.cong_restruct_effort -value $m
    set t [giay place_opt]
    redirect -variable r {report_congestion}
    puts "DN| muc=$m lan=$LAN $t giay o=[so_o] [qor_tom]"
    foreach ln [split $r "\n"] { if {[regexp {^(Both Dirs|H routing|V routing)} $ln]} { puts "DN| muc=$m $ln" } }
  }
}
ndr {
  ban_sao bit_slice.nlib bit_slice/place_opt
  foreach v {thuong ndr} {
    nhan_ban bit_slice/place_opt bit_slice/$v
    if {$v eq "ndr"} {
      create_routing_rule clk_ndr -multiplier_width 2.0
      set_clock_routing_rules -clocks [get_clocks {hclk lclk}] -rules clk_ndr
      report_clock_routing_rules
    }
    clock_opt ; route_auto ; route_opt
    redirect -tee $OUT/ndr_clock_qor_$v.rpt {report_clock_qor -nosplit}
    set nc [get_nets -hier -quiet -filter {net_type==clock}]
    set d 0.0 ; foreach_in_collection s [get_shapes -quiet -of_objects $nc -filter {layer_name=~M*}] {
      set b [get_attribute $s bbox] ; set w [expr {[lindex $b 1 0]-[lindex $b 0 0]}] ; set h [expr {[lindex $b 1 1]-[lindex $b 0 1]}]
      set d [expr {$d+max($w,$h)-min($w,$h)}]
      incr rong($v,[get_attribute $s layer_name],[format %.3f [expr {min($w,$h)}]])
    }
    redirect -variable r {check_routes}
    regexp {Total number of DRCs = ([0-9]+)} $r -> drc
    puts "DN| $v : [sizeof_collection $nc] net clock, dai [format %.1f $d] um, DRC $drc, [qor_tom] [qor_tom Hold]"
  }
  foreach k [lsort [array names rong]] { puts "DN| be rong $k : $rong($k)" }
}
dem {
  ban_sao bit_slice.nlib bit_slice/route_opt
  set lc [get_lib_cells */SHFILL*]
  set xuoi [sort_collection -descending $lc area] ; set nguoc [sort_collection $lc area]
  foreach v {xuoi nguoc} {
    nhan_ban bit_slice/route_opt bit_slice/dem_$v
    puts "DN| $v : [get_object_name [set $v]]"
    set t [giay "create_stdcell_fillers -lib_cells \$$v"]
    set f [get_cells -quiet xofiller*]
    puts "DN| $v : [sizeof_collection $f] o dem, $t giay"
    array unset k ; foreach r [get_attribute $f ref_name] { incr k($r) }
    puts "DN| $v : [array get k]"
  }
}
gds {
  open_lib -read $CK/bit_slice.nlib ; open_block -read bit_slice/chip_finish
  puts "DN| goc: o la [so_o], net [sizeof_collection [get_nets -hier]], cong [sizeof_collection [get_ports]], shape [sizeof_collection [get_shapes]], via [sizeof_collection [get_vias]]"
  write_gds $LAB_ROOT/run_de_ngo/bs.gds
  close_block -force ; close_lib -force
  file delete -force $BS
  create_lib $BS -technology $TECH_FILE -ref_libs $REF_LIBS
  read_gds $LAB_ROOT/run_de_ngo/bs.gds
  puts "DN| thu vien doc lai co: [get_object_name [get_blocks -all -quiet]]"
  puts "DN| so block = [sizeof_collection [get_blocks -all -quiet]]"
  foreach b {bit_slice} {
    open_block $b ; puts "DN| $b: o [sizeof_collection [get_cells -hier -quiet]], net [sizeof_collection [get_nets -hier -quiet]], cong [sizeof_collection [get_ports -quiet]], shape [sizeof_collection [get_shapes -quiet]], via [sizeof_collection [get_vias -quiet]]"
  }
}
duong {
  # 20 diem cuoi xau nhat cua route_auto: con lai gi o route_opt?
  open_lib -read $CK/bit_coin.nlib
  foreach n {route_auto route_opt} {
    open_block -read bit_coin/$n
    redirect $OUT/duong_$n.rpt {report_timing -max_paths 20 -nosplit -path_type end}
    set f [open $OUT/duong_$n.tsv w]
    foreach_in_collection p [get_timing_paths -max_paths 6000 -slack_lesser_than 0] {
      puts $f "[get_object_name [get_attribute $p endpoint]]\t[get_attribute $p slack]\t[get_object_name [get_attribute $p startpoint]]\t[get_object_name [get_attribute $p path_group]]" }
    close $f ; close_block -force
  }
}
bit_top {
  file delete -force $BS
  lab_create_lib $BS ; lab_read_rtl bit_top
  puts "DN| read_sdc -syntax_only: [read_sdc -syntax_only $LAB_ROOT/sdc/bit_top.sdc]"
  create_mode func ; create_corner slow ; create_scenario -name func_slow -mode func -corner slow
  puts "DN| read_sdc: [read_sdc $LAB_ROOT/sdc/bit_top.sdc]"
  lab_doc_parasitic slow maxTLU
  redirect -tee $OUT/bit_top_check_timing.rpt {check_timing}
  puts "DN| cong [sizeof_collection [get_ports]], SRAM [sizeof_collection [get_cells -hier -filter is_hard_macro]]"
  save_block -as bit_top/init_design ; save_lib
}
}
puts "DN| XONG $BAI"
exit
