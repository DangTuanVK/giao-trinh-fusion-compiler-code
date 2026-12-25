################################################################################
# Câu 23.10, bước phân định: bộ tối ưu có hành xử khác khi ràng buộc KHẢ THI không?
#
# Vao : bit_coin/pin_place   (da co chan bien, chua dat cho)
# Ra  : bit_coin/place_opt_t15
#
# CAU HOI. Con so 1,80 ns do duoc o buoc truoc la do tren netlist toi uu voi rang
# buoc 1 ns, tuc rang buoc BAT KHA THI. Khi moi duong deu vo vong, bo toi uu
# chuyen sang keo TNS va rai cong suc deu. Voi muc tieu 1,5 ns thi nhung duong
# dang o 1,6 ns bong thanh cuu duoc, va chung duoc uu tien theo cach chua tung
# co o 1 ns. Neu co che do co that thi 1,80 ns la he qua cua rang buoc bat kha
# thi chu khong phai gioi han cua thiet ke.
#
# NGUONG QUYET DINH, dat TRUOC khi chay:
#   place_opt_pp cho WNS -1,130 o chu ky 1 ns.
#   Neu noi chu ky chi la dich tuyen tinh thi o 1,5 ns phai ra khoang -0,630.
#   Ra TOT HON HAN -0,630  -> co che phan bo lai la that, dang chay tiep toi
#                             route_opt.
#   Ra xap xi -0,630       -> dung lai, ket luan 1,80 ns la vung.
#
# CACH DOI CHU KY. Khong dung remove_sdc + read_sdc: nap lai tron SDC muon trong
# luong lam moi ngoai le khop theo TEN O khong con bam dung, da do duoc o buoc
# truoc (lclk tu -0,06 xuong -1,00, kem hang nghin UIC-009). Chi goi lai
# create_clock roi va lai set_clock_groups, la thu duy nhat create_clock pha huy.
# Chua can set_propagated_clock vi o nhan nay chua co cay clock.
#
# Nhan moi co duoi _t15, khong dung toi nhan nao dang co.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set D   bit_coin
set T   1.5
set OUT $LAB_ROOT/expected/t15
set T0  [clock seconds]
file mkdir $OUT
open_lib $LAB_ROOT/checkpoints/$D.nlib

lab_stamp "copy_block pin_place -> place_opt_t15"
copy_block -from $D/pin_place -to $D/place_opt_t15
open_block $D/place_opt_t15
current_mode func
current_scenario func_slow

puts "T15| chu ky truoc: [get_attribute [get_clocks hclk] period] / [get_attribute [get_clocks lclk] period]"
create_clock -p $T hclk
create_clock -p $T lclk
set_clock_groups -asynchronous -group hclk
puts "T15| chu ky sau  : [get_attribute [get_clocks hclk] period] / [get_attribute [get_clocks lclk] period]"

lab_stamp "place_opt o chu ky $T ns"
set TA [clock seconds]
place_opt
puts "T15| RUNTIME place_opt = [expr {[clock seconds]-$TA}] giay"
puts "T15| leaf = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false}]]"
puts "T15| buf  = [sizeof_collection [get_cells -hier -quiet -filter {is_hierarchical==false && ref_name=~*BUF*}]]"
puts "T15| legality = [dem_legality] vi pham"

redirect $OUT/qor_place_opt_t15.rpt     {catch {report_qor}}
redirect $OUT/timing_place_opt_t15.rpt  {catch {report_timing -max_paths 5}}
redirect $OUT/congestion_place_opt_t15.rpt {catch {report_congestion}}
save_block
save_lib

puts "T15| RUNTIME TONG = [expr {[clock seconds]-$T0}] giay"
puts "T15| HOAN TAT"
exit
