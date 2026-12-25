# Bài thực hành Chương 1: Fusion Compiler, công cụ hợp nhất RTL tới GDSII
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch01/thuc_hanh.tcl

source lab/setup/fc_setup.tcl    ;# chay fc_shell tu thu muc goc cua bo lab
lab_check_paths

# 1. Phien ban cong cu
puts "Phien ban: [get_app_var sh_product_version]"

# 2. Kiem duong dan thu vien va tech file
lab_check_paths

# 3. Bay giai doan cua compile_fusion.
#    Lenh nay can mot block dang mo, nen tam thoi bo qua o buoc dau;
#    Chuong 9 se chay lai sau khi co block.
