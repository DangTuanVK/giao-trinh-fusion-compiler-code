# Bài thực hành Chương 13: chip_finish, sign-off và write_data
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch13/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
copy_block -from bit_slice/route_opt -to bit_slice/thu_ch13
open_block bit_slice/thu_ch13

# 1. Truoc chip_finish
puts "--- truoc ---"
puts "o la     = [sizeof_collection [get_cells -hier -quiet \
                   -filter {is_hierarchical==false}]]"
puts "legality = [dem_legality]"

# 2. O dem lap khe. Bao dam da hop le hoa TRUOC
set T [clock seconds]
create_stdcell_fillers -lib_cells [get_lib_cells */*FILL*]
connect_pg_net

# 3. Via du phong. Ten dung la add_, khong phai create_
add_redundant_vias
puts "RUNTIME = [expr {[clock seconds]-$T}] giay"

# 4. Sau chip_finish
puts "--- sau ---"
puts "o la     = [sizeof_collection [get_cells -hier -quiet \
                   -filter {is_hierarchical==false}]]"
puts "o dem    = [sizeof_collection [get_cells xofiller* -quiet]]"
redirect $LAB_ROOT/expected/ch13/drc.rpt  {check_routes}
redirect $LAB_ROOT/expected/ch13/area.rpt {report_area}

# 5. Xuat du lieu
file mkdir $LAB_ROOT/output
write_verilog $LAB_ROOT/output/thu_ch13.v
write_gds     $LAB_ROOT/output/thu_ch13.gds
save_block
