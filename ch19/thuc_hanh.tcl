# Bài thực hành Chương 19: Quy hoạch phân cấp
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch19/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
copy_block -from bit_slice/route_opt -to bit_slice/thu_ch19
open_block bit_slice/thu_ch19

# 1. Do kich thuoc TRUOC
puts "o la truoc = [sizeof_collection [get_cells -hier -quiet \
                     -filter {is_hierarchical==false}]]"

# 2. Tao abstract. Dung -read_only de KHONG khoa design view
create_abstract -read_only
create_frame

# 3. Sua roi kiem xem con luu duoc khong
create_cell o_thu [get_lib_cells */NAND2X0_RVT]
if {[catch {save_block} e]} {
  puts "save_block LOI: $e"
} else {
  puts "save_block OK, design view khong bi khoa"
}

# 4. Thu KHONG co -read_only tren mot ban sao khac
copy_block -from bit_slice/route_opt -to bit_slice/thu_ch19b
open_block bit_slice/thu_ch19b
create_abstract
create_cell o_thu [get_lib_cells */NAND2X0_RVT]
if {[catch {save_block} e]} {
  puts "save_block LOI (dung nhu du doan): $e"
} else {
  puts "save_block OK"
}
puts "save_lib tra ve: [save_lib]"

# 5. Dong han roi mo lai: o vua them con khong?
close_blocks -force -purge bit_slice/thu_ch19b
open_block -read bit_slice/thu_ch19b
puts "o_thu sau khi mo lai = [sizeof_collection [get_cells -quiet o_thu]]"
