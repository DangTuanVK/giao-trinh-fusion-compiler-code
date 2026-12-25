# Bài thực hành Chương 21: ECO: functional và timing
# Trích nguyên văn từ sách. Chạy từ thư mục gốc của kho:
#   fc_shell -f ch21/thuc_hanh.tcl

source lab/setup/fc_setup.tcl
open_lib $LAB_ROOT/checkpoints/bit_slice.nlib
copy_block -from bit_slice/route_opt -to bit_slice/thu_ch21
open_block bit_slice/thu_ch21

# 1. Trang thai truoc
redirect $LAB_ROOT/expected/ch21/qor_truoc.rpt {report_qor}
redirect $LAB_ROOT/expected/ch21/drc_truoc.rpt {check_routes}

# 2. Tim mot o tren duong toi han
redirect -variable r {report_timing -max_paths 1}
puts $r

# 3. Doi kich thuoc mot o. Thay <TEN_O> bang o tim duoc o buoc 2.
#    Chon mot bien the cung ham nhung drive manh hon, vi du X1 -> X2
catch {size_cell [get_cells <TEN_O>] [get_lib_cells */<REF_MOI>]}

# 4. Cap nhat dat cho cho o vua doi
catch {place_eco_cells -eco_changed_cells}

# 5. Them o dem, CHI kiem DRC cho o hau ECO
catch {create_stdcell_fillers -lib_cells [get_lib_cells */*FILL*] -post_eco}
catch {remove_stdcell_fillers_with_violation -post_eco true}

# 6. Cap nhat dinh tuyen
catch {route_eco}

# 7. Trang thai sau
redirect $LAB_ROOT/expected/ch21/qor_sau.rpt {report_qor}
redirect $LAB_ROOT/expected/ch21/drc_sau.rpt {check_routes}
save_block
