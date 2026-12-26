################################################################################
# thu_abstract.tcl  -  Bai thuc hanh Chuong 19 tren BAN SAO cua bit_slice.nlib.
# Do: abstract giu bao nhieu o, frame view co gi, design view co bi khoa khong.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
file mkdir $LAB_ROOT/tmp $LAB_ROOT/expected/ch19
file delete -force $LAB_ROOT/tmp/thu_abstract.nlib
file copy $LAB_ROOT/checkpoints/bit_slice.nlib $LAB_ROOT/tmp/thu_abstract.nlib
open_lib $LAB_ROOT/tmp/thu_abstract.nlib

proc o_la {} { sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}] }
proc du {} { lindex [exec du -sk $::LAB_ROOT/tmp/thu_abstract.nlib] 0 }

copy_block -from bit_slice/route_opt -to bit_slice/thu_a
open_block bit_slice/thu_a
save_lib
puts "DO| design view: o la = [o_la], shape = [sizeof_collection [get_shapes -quiet]], thu vien = [du] KB"

puts "DO| === A. create_abstract -read_only"
if {[catch {create_abstract -read_only} e]} { puts "DO| LOI: $e" }
redirect -tee $LAB_ROOT/expected/ch19/report_abstracts.rpt {catch {report_abstracts}}
puts "DO| sau abstract, thu vien = [du] KB"
if {[catch {create_frame} e]} { puts "DO| create_frame LOI: $e" }
save_lib
puts "DO| sau frame, thu vien = [du] KB"
set r [catch {save_block} e]; puts "DO| save_block: catch=$r tra ve=<$e>"
create_cell o_thu_a [get_lib_cells */NAND2X0_RVT]
set r [catch {save_block} e]; puts "DO| sua roi save_block: catch=$r tra ve=<$e>"
redirect -tee $LAB_ROOT/expected/ch19/list_blocks_a.txt {list_blocks}

puts "DO| === B. create_abstract khong co -read_only"
copy_block -from bit_slice/route_opt -to bit_slice/thu_b
open_block bit_slice/thu_b
create_abstract
create_cell o_thu_b [get_lib_cells */NAND2X0_RVT]
puts "DO| o_thu_b trong bo nho = [sizeof_collection [get_cells -quiet o_thu_b]]"
set r [catch {save_block} e]; puts "DO| sua roi save_block: catch=$r tra ve=<$e>"
set r [catch {save_lib} e]; puts "DO| save_lib: catch=$r tra ve=<$e>"
close_blocks -force -purge bit_slice/thu_b
open_block -read bit_slice/thu_b
puts "DO| dong roi mo lai: o_thu_b = [sizeof_collection [get_cells -quiet o_thu_b]]"
close_blocks -force -purge bit_slice/thu_b
close_blocks -force -purge bit_slice/thu_a
open_block -read bit_slice/thu_a
puts "DO| doi chung A: o_thu_a = [sizeof_collection [get_cells -quiet o_thu_a]]"

puts "DO| === C. ben trong tung view cua thu_a"
close_blocks -force -purge bit_slice/thu_a
foreach v {abstract frame} {
  if {[catch {open_block -read bit_slice/thu_a.$v} e]} { puts "DO| mo $v LOI: $e"; continue }
  current_block bit_slice/thu_a.$v
  puts "DO| $v: o la = [o_la], net = [sizeof_collection [get_nets -hier -quiet]], cong = [sizeof_collection [get_ports -quiet]], shape = [sizeof_collection [get_shapes -quiet]], terminal = [sizeof_collection [get_terminals -quiet]], blockage = [sizeof_collection [get_routing_blockages -quiet]]"
  close_blocks -force -purge bit_slice/thu_a.$v
}
exit
