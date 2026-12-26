################################################################################
# do_eco_bai_tap.tcl  -  Bai thuc hanh va cau 6 toi 10 cua Chuong 21.
# Lam tren ban sao cua bit_slice_mcmm.nlib (thuc hanh: bit_slice.nlib) trong run_de_ngo/.
# Chay: BAI=thuc_hanh|bo_buoc|change_link|du_phong fc_shell -f setup/do_eco_bai_tap.tcl
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set BAI $::env(BAI) ; set OUT $LAB_ROOT/expected/ch21 ; set W $LAB_ROOT/run_de_ngo
set GOC [expr {$BAI in {thuc_hanh bo_buoc} ? "bit_slice.nlib" : "bit_slice_mcmm.nlib"}]
file delete -force $W/eco_$BAI.nlib ; file copy $LAB_ROOT/checkpoints/$GOC $W/eco_$BAI.nlib
open_lib $W/eco_$BAI.nlib
copy_block -from bit_slice/route_opt -to bit_slice/thu_ch21 ; open_block bit_slice/thu_ch21
proc do {nhan} {
  redirect $::OUT/${::BAI}_qor_$nhan.rpt {report_qor -summary}
  redirect -variable r {check_routes} ; set f [open $::OUT/${::BAI}_drc_$nhan.rpt w] ; puts $f $r ; close $f
  regexp {Total number of open nets = ([0-9]+)} $r -> o ; regexp {Total number of DRCs = ([0-9]+)} $r -> d
  redirect -variable q {report_qor -summary}
  foreach ln [split $q "\n"] { if {[regexp {^Design\s+\((Setup|Hold)\)} $ln]} { puts "EC| $nhan : $ln" } }
  puts "EC| $nhan : DRC=$d net_ho=$o hop_le=[dem_legality] o=[sizeof_collection [get_cells -hier -filter !is_hierarchical]] dem=[sizeof_collection [get_cells -hier -quiet -filter {ref_name=~*FILL*}]]"
}
# O to hop X1 dau tien tren duong toi han, co ban X2 cung ho.
proc chon_o {} {
  foreach_in_collection p [get_timing_paths -max_paths 50] {
    foreach_in_collection t [get_attribute $p points] {
      set c [get_cells -quiet -of_objects [get_pins -quiet [get_attribute [get_attribute $t object] full_name]]]
      if {[sizeof_collection $c]==0} continue
      set r [get_attribute $c ref_name]
      if {[regexp {^(?!.*(DFF|SRAM|CG|NBUFF|TIE)).*X1_[RLH]VT$} $r]} {
        set m [string map {X1_ X2_} $r]
        if {[sizeof_collection [get_lib_cells -quiet */$m]]} { return [list [get_object_name $c] $r $m] }
      }
    }
  }
}
do truoc
switch $BAI {
thuc_hanh {
  lassign [chon_o] o cu moi ; puts "EC| doi $o : $cu -> $moi"
  size_cell [get_cells $o] [get_lib_cells */$moi]
  place_eco_cells -eco_changed_cells
  create_stdcell_fillers -lib_cells [get_lib_cells */SHFILL*] -post_eco
  remove_stdcell_fillers_with_violation -post_eco true
  route_eco
  do sau
}
bo_buoc {
  lassign [chon_o] o cu moi ; puts "EC| doi $o : $cu -> $moi"
  size_cell [get_cells $o] [get_lib_cells */$moi] ; do "sau_buoc_1"
  place_eco_cells -eco_changed_cells            ; do "sau_buoc_2"
  route_eco                                     ; do "sau_route_eco"
}
change_link {
  set c [index_collection [get_cells -hier -filter {ref_name=~AND2X*_*VT}] 0]
  set cu [get_attribute $c ref_name] ; set moi [string map {AND2 OR2} $cu]
  puts "EC| [get_object_name $c] : $cu -> $moi"
  write_verilog -exclude {pg_objects filler_cells} $W/eco_truoc.v
  change_link [get_object_name $c] [get_object_name [index_collection [get_lib_cells */$moi] 0]] ; puts "EC| sau change_link ref = [get_attribute $c ref_name]"
  place_eco_cells -eco_changed_cells ; connect_pg_net ; route_eco -reroute modified_nets_only
  do sau
  write_verilog -exclude {pg_objects filler_cells} $W/eco_sau.v
  # Cau 7: de FC tu suy lenh ECO tu netlist dich
  close_block -force ; copy_block -from bit_slice/route_opt -to bit_slice/thu_nl ; open_block bit_slice/thu_nl
  puts "EC| eco_netlist: [eco_netlist -by_verilog_file $W/eco_sau.v -write_changes $OUT/eco_changes.tcl]"
}
du_phong {
  proc dt {} { set s 0; foreach a [get_attribute [get_cells -hier -filter {!is_hierarchical && !is_hard_macro}] area] {set s [expr {$s+$a}]} ; return $s }
  proc ro {} { redirect -variable r {report_power -nosplit -scenarios func_slow} ; regexp {Cell Leakage Power\s+= (\S+ \S+)} $r -> v ; return $v }
  puts "EC| truoc: dien tich o chuan [dt], ro [ro]"
  add_spare_cells -cell_name du_phong -lib_cell {INVX2_RVT NBUFFX2_RVT NAND2X1_RVT NOR2X1_RVT DFFARX1_RVT} -num_instances 2
  set sp [get_cells -hier du_phong*] ; puts "EC| them [sizeof_collection $sp] o: [lsort [get_attribute $sp ref_name]]"
  place_eco_cells -cells $sp -legalize_only
  foreach_in_collection s $sp { puts "EC| [get_object_name $s] [get_attribute $s ref_name] [get_attribute $s boundary_bbox]" }
  connect_pg_net ; do chua_di_day ; route_eco -reroute modified_nets_first_then_others ; puts "EC| sau: dien tich o chuan [dt], ro [ro]"
  do sau
}
}
save_block ; save_lib
puts "EC| XONG $BAI" ; exit
