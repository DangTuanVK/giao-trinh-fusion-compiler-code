################################################################################
# phan_cap_soi.tcl  -  Sau phan_cap_5: vi pham nam trong khoi hay o bien khoi, khi nhin
# muc top bang design view. NHIN=top (phan cap) hoac NHIN=phang (doi chung).
#   NHIN=top fc_shell -f setup/phan_cap_soi.tcl
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set W $LAB_ROOT/run_phan_cap
if {$env(NHIN) eq "top"} {
  cd $W/ht ; file delete -force soi.nlib ; file copy top.nlib soi.nlib
  open_lib soi.nlib ; open_block bit_top
  change_abstract -view design -references [lsort -unique [get_attribute [get_cells -filter {ref_name=~bit_slice*}] ref_name]]
  update_timing -full
} else { cd $W/phang ; open_lib -read phang.nlib ; open_block -read bit_top }
proc khoi {o} { set n [get_object_name $o] ; if {[regexp {^(slice_\d+)/} $n -> k]} { return $k } else { return top } }
foreach kieu {max min} {
  array unset d ; array unset x
  foreach_in_collection p [get_timing_paths -delay_type $kieu -max_paths 2000 -slack_lesser_than 0] {
    set a [khoi [get_attribute $p startpoint]] ; set b [khoi [get_attribute $p endpoint]]
    if {$a eq "top" && $b eq "top"} { set l top } elseif {$a eq $b} { set l trong_khoi } elseif {$a eq "top" || $b eq "top"} { set l top_khoi } else { set l khoi_khoi }
    incr d($l) ; set s [get_attribute $p slack]
    if {![info exists x($l)] || $s < $x($l)} { set x($l) $s }
  }
  foreach l [array names d] { puts "XS| $env(NHIN) | $kieu | $l | $d($l) duong, xau nhat $x($l)" }
}
foreach {a b} {memory_sleep memory_ack piso_slice_first/temp_reg[13]/CLK piso_slice_first/temp_reg[14]/D} {
  set p [get_timing_paths -from $a -to $b] ; puts "XS| $env(NHIN) | $a -> $b : [get_attribute $p slack]"
}
foreach c {piso_slice_first/temp_reg[13] piso_slice_first/temp_reg[14]} { puts "XS| $env(NHIN) | $c [get_attribute [get_cells $c] boundary_bbox]" }
report_clock_qor
puts "XS| XONG" ; exit
