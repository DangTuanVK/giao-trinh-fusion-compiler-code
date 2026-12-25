# Bài thực hành Chương 20: Phân rã, budget và tích hợp
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch20/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
copy_block -from bit_coin/compile -to bit_coin/thu_ch20
open_block bit_coin/thu_ch20

# 1. Xem cau truc phan cap: RTL co 16 bit_top
set tops [get_cells -filter {is_hierarchical} -quiet]
puts "so khoi muc mot = [sizeof_collection $tops]"
foreach_in_collection c $tops { puts "  [get_object_name $c]" }
# Rieng cac bit_top con nguyen sau compile
set bt [get_cells -quiet -filter {is_hierarchical && ref_name=~bit_top*}]
puts "so bit_top con nguyen = [sizeof_collection $bt]"

# 2. Uoc luong kich thuoc bang bien module
catch {explore_logic_hierarchy -create_module_boundary \
         -cell [get_object_name [index_collection $bt 0]]}
redirect $LAB_ROOT/expected/ch20/hierarchy.rpt {catch {report_hierarchy}}

# 3. Chia rang buoc cho hai bit_top dau tien
catch {
  set_budget_options -add_blocks [lrange [get_object_name $bt] 0 1]
  split_constraints
}
redirect $LAB_ROOT/expected/ch20/budget.rpt {catch {report_budget}}
