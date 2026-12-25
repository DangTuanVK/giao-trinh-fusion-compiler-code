################################################################################
# do_pvt.tcl  -  CHI DOC. Kiem xem thu vien SAED32 co may diem dac trung hoa,
# va corner khai PVT khac nhau co cho dinh thoi khac nhau khong.
# Khong save_block, khong save_lib. Do tren bit_slice/route_opt.
# Chay: fc_shell -f setup/do_pvt.tcl | tee expected/ch06/do_pvt.log
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/ch06
file mkdir $OUT
open_lib -read $LAB_ROOT/checkpoints/bit_slice.nlib
open_block -read bit_slice/route_opt

puts "PVT| ===== 1. Corner slow nhu lab da dung (chua khai PVT) ====="
redirect -tee $OUT/pvt_slow_goc.rpt {report_pvt}
redirect $OUT/qor_slow_goc.rpt {report_qor -summary}

puts "PVT| ===== 2. Khai PVT cho corner slow: slow, 0.75 V, 125 C ====="
current_corner slow
set_process_label slow
set_process_number 0.99
set_voltage 0.75 -object_list VDD
set_voltage 0.00 -object_list VSS
set_temperature 125
redirect -tee $OUT/pvt_slow_khai.rpt {report_pvt}
update_timing -full
redirect $OUT/qor_slow_khai.rpt {report_qor -summary}

puts "PVT| ===== 3. Them corner fast: fast, 0.95 V, -40 C ====="
create_corner fast
current_corner fast
lab_doc_parasitic fast
set_process_label fast
set_process_number 1.01
set_voltage 0.95 -object_list VDD
set_voltage 0.00 -object_list VSS
set_temperature -40
create_scenario -name func_fast -mode func -corner fast
source $LAB_ROOT/sdc/bit_slice.sdc
redirect -tee $OUT/pvt_fast.rpt {report_pvt}
update_timing -full
redirect $OUT/qor_2corner.rpt {report_qor -summary}
redirect $OUT/qor_2corner_chitiet.rpt {report_qor}
report_corners
puts "PVT| XONG, khong luu gi."
exit
