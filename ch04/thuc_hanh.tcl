# Bài thực hành Chương 4: Thư viện: từ Liberty tới NDM và technology file
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch04/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
open_block bit_coin/compile

# 1. Bon thu vien tham chieu
foreach_in_collection l [get_libs] { puts "lib: [get_object_name $l]" }

# 2. Chin lop kim loai
foreach L {M1 M2 M3 M4 M5 M6 M7 M8 M9} {
  set l [get_layers $L -quiet]
  if {[sizeof_collection $l]} {
    puts [format "%-3s dir=%-10s pitch=%.3f minW=%.3f minSp=%.3f" $L \
      [get_attribute $l routing_direction -quiet] \
      [get_attribute $l pitch -quiet] \
      [get_attribute $l min_width -quiet] \
      [get_attribute $l min_spacing -quiet]]
  }
}

# 3. Site row: don vi ma o chuan dat len
set r [index_collection [get_site_rows] 0]
puts "site row bbox = [get_attribute $r bbox]  site = [get_attribute $r site_name]"

# 4. Mot o thu vien: kich thuoc that
set c  [index_collection [get_cells -hier -filter {is_hierarchical==false}] 0]
set lc [get_lib_cells -of_objects $c]
puts "[get_object_name $lc]: [get_attribute $lc width] x [get_attribute $lc height]"

# 5. Dem o theo loai nguong dien ap
foreach vt {RVT LVT HVT} {
  puts "$vt = [sizeof_collection [get_cells -hier -quiet \
              -filter "ref_name =~ *_$vt"]]"
}
