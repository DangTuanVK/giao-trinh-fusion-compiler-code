# Bài thực hành Chương 7: Floorplan và design planning
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch07/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib

# Idiom checkpoint: sao sang nhan moi TRUOC khi lam viec
copy_block -from bit_coin/compile -to bit_coin/thu_ch07
open_block bit_coin/thu_ch07

# 1. Dat khoi cung va o chuan (THO)
create_placement -floorplan
puts "khoi cung da dat = [sizeof_collection [get_cells -hier -quiet \
        -filter {is_hard_macro && is_placed}]]"
puts "o chuan da dat   = [sizeof_collection [get_cells -hier -quiet \
        -filter {is_hierarchical==false && !is_hard_macro && is_placed}]]"

# 2. Do vi pham TRUOC khi hop le hoa
puts "vi pham truoc = [dem_legality]"

# 3. Hop le hoa
legalize_placement
puts "vi pham sau   = [dem_legality]"

# 4. Do kich thuoc that cua mot khoi cung: DUNG boundary_bbox
set m [index_collection [get_cells -hier -filter {is_hard_macro}] 0]
puts "bbox          = [get_attribute $m bbox]"
puts "boundary_bbox = [get_attribute $m boundary_bbox]"
puts "width x hgt   = [get_attribute $m width] x [get_attribute $m height]"

# 5. Do lap day
redirect $LAB_ROOT/expected/ch07/utilization.rpt {report_utilization}
save_block
