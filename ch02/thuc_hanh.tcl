# Bài thực hành Chương 2: Mô hình dữ liệu NDM và fc_shell
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch02/thuc_hanh.tcl

source lab/setup/fc_setup.tcl    ;# chay fc_shell tu thu muc goc cua bo lab
lab_check_paths

# 1. Tao thu vien va doc RTL
lab_create_lib $LAB_ROOT/checkpoints/thu_ch02.nlib
lab_read_rtl bit_coin

# 2. Dem doi tuong bang sizeof_collection
puts "cell (hier)  = [sizeof_collection [get_cells -hier -quiet]]"
puts "cell la      = [sizeof_collection [get_cells -hier -quiet \
                        -filter {is_hierarchical == false}]]"
puts "khoi cung    = [sizeof_collection [get_cells -hier -quiet \
                        -filter {is_hard_macro}]]"
puts "chua anh xa  = [sizeof_collection [get_cells -hier -quiet \
                        -filter {is_unmapped}]]"
puts "cong         = [sizeof_collection [get_ports -quiet]]"

# 3. Lay MOT doi tuong ra xem: dung index_collection, KHONG dung lindex
set m  [index_collection [get_cells -hier -filter {is_hard_macro}] 0]
set lc [get_lib_cells -of_objects $m]
puts "khoi cung mau = [get_object_name $m]"
puts "  ref_name    = [get_attribute $m ref_name]"
puts "  lib_cell    = [get_object_name $lc]"
puts "  width x hgt = [get_attribute $lc width] x [get_attribute $lc height]"

# 4. Cac thu vien dang mo: design library va bon thu vien tham chieu
foreach_in_collection l [get_libs] { puts "lib: [get_object_name $l]" }
