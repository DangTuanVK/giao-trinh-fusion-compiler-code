################################################################################
# pg_bit_coin_sua.tcl  -  Dung lai mang nguon cua bit_coin tu nhan macro_place.
# Vao: checkpoints/bit_coin.nlib, nhan macro_place (chi mo -read)
# Ra : checkpoints/bit_coin_pg.nlib, nhan macro_place, pg, pin_place
#
# Khac buoc 5/5 cua chuoi_checkpoint.tcl:
#   1. Luat via trong pattern M7/M8 tat han. Luat {adjacent} o do cam ca via tu
#      M7, M8 xuong chan M5 cua SRAM, vi giua chung khong co day nao.
#   2. Moi SRAM co hai dai M6 rong 0,12 um chay tren cot chan nguon, mot VDD mot
#      VSS, thay cho scattered_pin cong -ignore_drc.
#   3. Cam via cho hai dai do TRUOC, roi moi noi M7 voi M8: hai lop via ke nhau
#      khong duoc chong lech, nen cum via M7-M8 co truoc se chiem cho.
#   4. Luoi M5/M6 noi len M7 qua {existing: strap}, khong phai {strategies: S_top}:
#      S_top da compile o lenh truoc nen ten strategy khong khop gi ca.
#   5. Ray M1 dung {intersection: all}.
#   6. Khe hep giua hai cot SRAM khong co dai M6 nao cua mot trong hai net, nen
#      ray M1 trong khe do bi troi: dat them mot dai M6 rong 0,3 um cho moi khe.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
# BAN=pg  (mac dinh): chong via cua ray rong bang dai M8 (4,55 um), ban dau tien cua sach.
# BAN=hep           : chong via chi rong bang dai M6 (1,07 um), bo di day khong bi chan.
set BAN [expr {[info exists env(BAN)] ? $env(BAN) : "pg"}]
set D bit_coin ; set EXP $LAB_ROOT/expected/bit_coin_$BAN ; file mkdir $EXP
set T0 [clock seconds]
proc pgnet {} { return {net_type==power||net_type==ground} }
proc moc {t} { puts "PG| $t : shape [sizeof_collection [get_shapes -quiet -filter [pgnet]]], via [sizeof_collection [get_vias -quiet -filter [pgnet]]], [expr {[clock seconds]-$::T0}] giay" }

open_lib -read $LAB_ROOT/checkpoints/$D.nlib
lab_create_lib $LAB_ROOT/checkpoints/${D}_$BAN.nlib
# Du lieu ky sinh nam o cap thu vien, copy_block khong mang theo.
set td $SAED32/tech ; set map $td/saed32nm_tf_itf_tluplus.map
read_parasitic_tech -layermap $map -tlup $td/saed32nm_1p9m_Cmax.lv.nxtgrd -name maxTLU
read_parasitic_tech -layermap $map -tlup $td/saed32nm_1p9m_Cmin.lv.nxtgrd -name minTLU
copy_block -from $D.nlib:$D/macro_place -to ${D}_$BAN.nlib:$D/macro_place
current_lib ${D}_$BAN.nlib
close_lib $D.nlib -force
copy_block -from $D/macro_place -to $D/pg ; open_block $D/pg
current_corner slow ; set_parasitic_parameters -early_spec maxTLU -late_spec maxTLU

create_net -power VDD ; create_net -ground VSS
connect_pg_net
set am [get_cells -hier -filter "is_hard_macro && !is_physical_only"]
create_keepout_margin -outer {3 3 3 3} $am
# M7/M8
set_pg_via_master_rule pgvia_8x10 -via_array_dimension {8 10}
create_pg_mesh_pattern P_top -layers {
  {{horizontal_layer: M7} {width: 1.104} {spacing: interleaving} {pitch: 13.376} {offset: 0.856} {trim: true}}
  {{vertical_layer:   M8} {width: 4.64 } {spacing: interleaving} {pitch: 19.456} {offset: 6.08 } {trim: true}}
} -via_rule { {intersection: all} {via_master: NIL} }
set_pg_strategy S_top -core -pattern {{name: P_top} {nets: {VSS VDD}} {offset_start: {20 20}}} \
    -extension {{stop: design_boundary_and_generate_pin}}
set_pg_strategy_via_rule S_top_via -via_rule {
  {{intersection: undefined} {via_master: NIL}}}
compile_pg -strategies {S_top} -via_rule {S_top_via}
moc M7/M8
# Hai dai M6 hep tren cot chan cua tung SRAM
foreach_in_collection m $am {
  set v [get_pins -of_objects $m -filter {port_type==power||port_type==ground}]
  set xl 1e9 ; set xh -1e9
  foreach b [get_attribute $v bbox] {
    set a [lindex $b 0 0] ; set c [lindex $b 1 0]
    if {$a<$xl} {set xl $a} ; if {$c>$xh} {set xh $c}
  }
  lassign [join [get_attribute $m boundary_bbox]] x1 y1 x2 y2
  set xm1 [expr {$xl+0.12}] ; set xm2 [expr {$xh-0.12}]
  create_shape -shape_type rect -layer M6 -net VDD -shape_use stripe -boundary [list [list $xl $y1] [list $xm1 $y2]]
  create_shape -shape_type rect -layer M6 -net VSS -shape_use stripe -boundary [list [list $xm2 $y1] [list $xh $y2]]
}
moc "dai M6 tren SRAM"
create_pg_vias -nets {VDD VSS} -from_layers M7 -to_layers M6 -from_types stripe -to_types stripe
moc "via M7-M6"
create_pg_vias -nets {VDD VSS} -from_layers M8 -to_layers M7 -from_types stripe -to_types stripe -via_masters pgvia_8x10
moc "via M8-M7"
create_pg_vias -nets {VDD VSS} -from_layers M6 -to_layers M5 -from_types stripe -to_types macro_pin -allow_parallel_objects -mark_as macro_pin_connect
moc "via M6-M5 xuong chan"
# Luoi M5/M6 ngoai SRAM
create_pg_mesh_pattern P_mid -layers {
  {{horizontal_layer: M5} {width: 1.104} {spacing: interleaving} {pitch: 20.064} {offset: 2.508} {trim: true}}
  {{vertical_layer:   M6} {width: 1.104} {spacing: interleaving} {pitch: 19.456} {offset: 3.04} {trim: true}}
} -via_rule { {intersection: adjacent} {via_master: default} }
set_pg_strategy S_mid -core -pattern {{name: P_mid} {nets: {VSS VDD}}} -blockage {{{layers: {M5}} {macros_with_keepout: $am}}} \
    -extension {{stop: design_boundary_and_generate_pin}}
set_pg_strategy_via_rule S_mt -via_rule {
  {{{strategies: {S_mid}} {layers: {M6}}} {{existing: strap} {layers: {M7}}} {via_master: {default}}}
  {{{strategies: {S_mid}} {layers: {M5}}} {{strategies: {S_mid}} {layers: {M6}}} {via_master: {default}}}
  {{intersection: undefined} {via_master: NIL}}}
compile_pg -strategies {S_mid} -via_rule {S_mt}
moc M5/M6
create_pg_std_cell_conn_pattern P_rail
set_pg_strategy S_rail -core -blockage {{macros_with_keepout: $am}} -pattern {{pattern: P_rail} {nets: {VSS VDD}}} \
    -extension {{stop: outermost_ring} {direction: L B R T}}
if {$BAN eq "hep"} {
  set_pg_strategy_via_rule S_rail_via -via_rule {{{intersection: undefined} {via_master: NIL}}}
  compile_pg -strategies {S_rail} -via_rule {S_rail_via}
  # -drc no_check: phep kiem cua lenh nay bac het 102.659 giao diem; check_pg_drc o cuoi moi la can cu
  create_pg_vias -nets {VDD VSS} -from_layers M6 -to_layers M1 -from_types stripe -to_types lib_cell_pin_connect -drc no_check
} else {
  set_pg_strategy_via_rule S_rail_via -via_rule {{intersection: all} {via_master: default}}
  compile_pg -strategies {S_rail} -via_rule {S_rail_via}
}
moc ray

# Cac doan ray M1 ngan trong khe hep giua hai SRAM: khong dai M6 nao cung net di qua.
# Gom chung theo khe, dat cho moi khe mot dai M6 rong 0,3 um cua net con thieu.
check_pg_connectivity
array unset khe
foreach_in_collection e [get_drc_errors -quiet -error_data [open_drc_error_data ${D}_floatingPG.err] -filter {type_name=~"Floating wire*"}] {
  regexp {of (VDD|VSS)} [get_attribute $e error_info] -> n
  set b [get_attribute $e bbox]
  lappend khe($n,[lindex $b 0 0],[lindex $b 1 0]) [lindex $b 0 1]
}
set so_dai 0 ; set bo 0 ; set hop {}
lassign [join [get_attribute [current_block] core_area_bbox]] cx1 cy1 cx2 cy2
foreach k [array names khe] {
  lassign [split $k ,] n x1 x2
  # tach thanh cum: hai ray lien tiep cach nhau hon 40 um la hai khe khac nhau
  set cum {} ; set truoc -1e9
  foreach y [lsort -real $khe($k)] {
    if {$y-$truoc > 40} { lappend cum [list $y $y] } else { lset cum end 1 $y }
    set truoc $y
  }
  foreach c $cum {
    # noi dai 14 um moi phia de chac chan cat mot dai M7 cung net (buoc 13,376)
    set y1 [expr {max([lindex $c 0]-14.0,$cy1)}] ; set y2 [expr {min([lindex $c 1]+14.0,$cy2)}]
    set dat 0
    for {set x [expr {$x1+0.5}]} {$x+0.3 < $x2-0.3} {set x [expr {$x+0.3}]} {
      set vung [list [list [expr {$x-0.3}] $y1] [list [expr {$x+0.6}] $y2]]
      if {[sizeof_collection [get_shapes -quiet -intersect $vung -filter {layer_name==M6}]]==0} { set dat 1 ; break }
    }
    if {!$dat} { incr bo ; puts "VA| khong tim duoc cho: $n $x1 $x2 $c" ; continue }
    create_shape -shape_type rect -layer M6 -net $n -shape_use stripe -boundary [list [list $x $y1] [list [expr {$x+0.3}] $y2]]
    lappend hop [list [list $x $y1] [list [expr {$x+0.3}] $y2]] ; incr so_dai
  }
}
puts "VA| them $so_dai dai M6, bo $bo khe"
if {$so_dai} {
  create_pg_vias -nets {VDD VSS} -within_bbox $hop -from_layers M7 -to_layers M6 -from_types stripe -to_types stripe
  create_pg_vias -nets {VDD VSS} -within_bbox $hop -from_layers M6 -to_layers M1 -from_types stripe -to_types lib_cell_pin_connect -drc no_check
}
moc "va khe hep"

redirect $EXP/check_pg_connectivity.rpt {check_pg_connectivity}
redirect $EXP/check_pg_drc.rpt          {check_pg_drc -ignore_std_cells}
redirect $EXP/check_pg_missing_vias.rpt {check_pg_missing_vias}
moc "kiem"
save_block ; save_lib

copy_block -from $D/pg -to $D/pin_place ; open_block $D/pin_place
place_pins -self
puts "PG| cong [sizeof_collection [get_ports]], terminal [sizeof_collection [get_terminals]]"
save_block ; save_lib
puts "PG| HOAN TAT" ; exit
