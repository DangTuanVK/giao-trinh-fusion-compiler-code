################################################################################
# tra_rule_drc.tcl  -  Doc ten rule that bi vi pham tu error data cua check_pg_drc
#
# Muc dich: bao cao van ban cua check_pg_drc chi cho biet LOAI vi pham
# ("insufficient spacings on M1"), khong cho biet RULE nao trong technology file
# bi vi pham. Ten rule nam trong error data dinh kem block.
#
# Day la buoc 1 va buoc 2 cua quy trinh nam buoc o phu luc C.
#
# CHI DOC. Khong goi save_block, khong goi save_lib.
################################################################################

source [file dirname [info script]]/fc_setup.tcl

set LIB $LAB_ROOT/checkpoints/bit_coin.nlib
set OUT $LAB_ROOT/expected/ch08

open_lib $LIB

proc soi_block {nhan} {
  global OUT
  puts "\n================ NHAN $nhan ================"
  open_block $nhan

  # Buoc 1: liet ke moi error data dinh kem block, ke ca cai chua mo
  set eds [get_drc_error_data -all -quiet]
  puts "SO ERROR DATA = [sizeof_collection $eds]"
  foreach_in_collection ed $eds {
    puts "  error data: [get_object_name $ed]"
  }
  if {[sizeof_collection $eds] == 0} {
    puts "  (khong co error data nao)"
    close_block -force
    return
  }

  foreach_in_collection ed $eds {
    set ten [get_object_name $ed]
    puts "\n---- mo '$ten' che do chi doc ----"
    if {[catch {open_drc_error_data $ed -readonly} e]} {
      puts "  KHONG MO DUOC: $e"
      continue
    }
    # Buoc 2: liet ke tung LOAI loi kem so luong. Ten loai chinh la manh moi
    # de tra nguoc ve rule trong technology file.
    set types [get_drc_error_types -error_data $ed -quiet]
    puts "  SO LOAI LOI = [sizeof_collection $types]"
    foreach_in_collection t $types {
      set tn [get_object_name $t]
      set n  [sizeof_collection [get_drc_errors -error_data $ed -of_objects $t -quiet]]
      puts [format "  %8d  %s" $n $tn]
    }
    # In het thuoc tinh cua mot loai loi, de biet con doc duoc gi nua
    set t1 [index_collection $types 0]
    if {$t1 ne ""} {
      puts "\n  ---- thuoc tinh cua loai loi dau tien ----"
      redirect -variable r {catch {report_attributes -application $t1}}
      puts $r
    }
  }
  close_block -force
}

redirect -tee $OUT/tra_rule_drc.log {
  soi_block bit_coin/pg
}

puts "XONG"
exit
