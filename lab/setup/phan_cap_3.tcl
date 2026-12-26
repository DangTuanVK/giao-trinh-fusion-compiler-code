################################################################################
# phan_cap_3.tcl  -  Luong phan cap tren bit_top, phan 3: uoc luong va ngan sach.
# Vao: run_phan_cap/top.nlib va khoi/*.nlib da dat chan (phan_cap_2.tcl)
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set W $LAB_ROOT/run_phan_cap ; cd $W ; set EXP $LAB_ROOT/expected/ch20
set T0 [clock milliseconds]
proc moc {t} { puts "PC| [format %6.1f [expr {([clock milliseconds]-$::T0)/1000.0}]] s | $t" }
file delete -force ngan_sach
open_lib top.nlib ; open_block bit_top
set_constraint_mapping_file split/mapfile

# 6. Uoc luong dinh thoi roi chia ngan sach
load_block_constraints -all_blocks -type SDC
moc "load_block_constraints"
create_abstract -estimate_timing -all_blocks -force_recreate
moc "create_abstract -estimate_timing"
estimate_timing
moc "estimate_timing"
redirect -tee $EXP/pc_uoc_luong.rpt {report_timing -corners estimated_corner -modes [all_modes] -max_paths 3 -nosplit}
redirect $EXP/pc_uoc_luong_qor.rpt {report_qor -summary}
compute_budget_constraints -setup_delay -boundary
moc "compute_budget_constraints"
redirect $EXP/pc_budget.rpt {report_budget -latency -nosplit}
write_budgets -output ngan_sach -force
moc "write_budgets"
save_lib -all
exit
