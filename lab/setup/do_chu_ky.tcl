################################################################################
# Câu 23.10, bước dò rẻ: chu kỳ nhỏ nhất mà NETLIST HIỆN TẠI đóng được định thời.
#
# Sách đề nghị dò nhị phân, mỗi lần thử chạy tới route_opt, tức 5 lần x 6 giờ =
# 30 giờ máy. Bước này rẻ hơn hai bậc độ lớn và làm được ngay:
#
#   mở nhãn route_opt_pp (đã tối ưu xong, WNS -0,800 ns ở chu kỳ 1 ns)
#   với mỗi chu kỳ thử: nạp lại SDC đã thay chu kỳ, update_timing, đọc report_qor
#
# CÁI NÀY ĐO GÌ, VÀ KHÔNG ĐO GÌ. Nó đo netlist đã tối ưu cho chu kỳ 1 ns, đem
# tính lại định thời ở chu kỳ khác. Nó KHÔNG chạy lại tối ưu. Vì netlist này đã
# tối ưu ở ràng buộc chặt nhất nên nó là netlist tốt nhất ta có, và chu kỳ tìm
# được ở đây là ước lượng tốt. Muốn khẳng định chắc thì phải chạy lại trọn luồng
# ở chu kỳ đó, đó là bước sau.
#
# BẪY ĐÃ MẮC MỘT LẦN, ĐỪNG LẶP LẠI. Bản đầu chỉ gọi lại create_clock cho hai
# clock. create_clock ĐỊNH NGHĨA LẠI clock nên mọi ngoại lệ gắn với clock cũ
# biến mất, trong đó có set_clock_groups -asynchronous. Hậu quả: đường cắt giữa
# hclk và lclk bỗng bị tính, số đường vi phạm nhảy từ 2.782 lên 31.213 và WNS từ
# -0,800 thành -2,25 ngay ở chu kỳ 1 ns. Phép kiểm tỉnh táo ở T = 1,0 là thứ
# bắt được lỗi này, nên luôn giữ nó trong danh sách thử.
#
# Cách đúng: sinh một SDC tạm giống hệt SDC gốc, chỉ thay số chu kỳ, rồi
# remove_sdc và read_sdc lại toàn bộ.
#
# CHỈ ĐỌC. Không save_block, không save_lib.
################################################################################
source [file join [file dirname [file normalize [info script]]] fc_setup.tcl]
set OUT $LAB_ROOT/expected/chu_ky
file mkdir $OUT
set NHAN [expr {[info exists ::env(LAB_NHAN)] ? $::env(LAB_NHAN) : "route_opt_pp"}]
set DS   [expr {[info exists ::env(LAB_CHU_KY)] ? $::env(LAB_CHU_KY) : "1.0 1.4 1.6 1.8 2.0"}]
set SDC  $LAB_ROOT/sdc/bit_coin.sdc

# Sinh SDC tạm: chỉ đổi con số của hai dòng create_clock, giữ nguyên mọi dòng khác.
proc sdc_chu_ky {goc T ra} {
  set fi [open $goc r] ; set t [read $fi] ; close $fi
  set n 0
  set moi {}
  foreach ln [split $t "\n"] {
    if {[regexp {^create_clock\s+-p\s+[0-9.]+\s+(\S+)\s*$} $ln -> ck]} {
      lappend moi "create_clock -p $T $ck" ; incr n
    } else { lappend moi $ln }
  }
  if {$n != 2} { error "mong doi 2 dong create_clock, thay $n" }
  set fo [open $ra w] ; puts $fo [join $moi "\n"] ; close $fo
}

proc doc_qor {} {
  set f /tmp/.qor_[pid].rpt
  redirect $f {catch {report_qor}}
  set wns "" ; set tns 0.0 ; set nvp 0
  set fh [open $f r] ; set t [read $fh] ; close $fh
  file delete -force $f
  foreach ln [split $t "\n"] {
    if {[regexp {Critical Path Slack:\s*(-?[0-9.]+)} $ln -> v]} {
      if {$wns eq "" || $v < $wns} { set wns $v }
    }
    if {[regexp {Total Negative Slack:\s*(-?[0-9.]+)} $ln -> v]} { set tns [expr {$tns+$v}] }
    if {[regexp {No\. of Violating Paths:\s*([0-9]+)} $ln -> v]} { set nvp [expr {$nvp+$v}] }
  }
  return [list $wns $tns $nvp]
}

open_lib $LAB_ROOT/checkpoints/bit_coin.nlib
open_block bit_coin/$NHAN
puts "CK| nhan = $NHAN"
current_mode func
current_scenario func_slow

set kq {}
foreach T $DS {
  set t0 [clock seconds]
  # KHONG remove_sdc/read_sdc nua. Nap lai SDC muon trong luong thi moi ngoai le
  # khop theo TEN O deu khong con bam dung, vi toi uu da doi ten o. Do duoc:
  # nhom lclk tu -0,06 thanh -1,00 chi vi mat het set_multicycle_path, kem hang
  # nghin canh bao UIC-009. Chi doi CHU KY, roi va lai dung hai thu ma
  # create_clock pha huy.
  create_clock -p $T hclk
  create_clock -p $T lclk
  # 1. create_clock dinh nghia lai clock nen set_clock_groups gan voi clock cu
  #    bien mat. Khong va lai thi duong cat giua hclk va lclk bi tinh.
  set_clock_groups -asynchronous -group hclk
  # 2. create_clock tao clock KHONG LAN TRUYEN theo mac dinh
  #    (time.all_clocks_propagated = false), tuc cay clock that thanh ly tuong.
  #    Voi thiet ke dung CCD thi dieu do xoa sach useful skew da muon: WNS o chu
  #    ky 1 ns ra -2,25 thay vi -0,800, sai 1,45 ns.
  set_propagated_clock [all_clocks]
  if {[catch {update_timing -full} e]} { puts "CK| update_timing LOI: $e" }
  lassign [doc_qor] wns tns nvp
  puts "CHUKY| T=$T wns=$wns tns=$tns violating=$nvp giay=[expr {[clock seconds]-$t0}]"
  lappend kq [list $T $wns $nvp]
  redirect $OUT/qor_T$T.rpt {catch {report_qor}}
}

puts "CK| ---- tom tat ----"
foreach r $kq { puts "CK| chu ky [lindex $r 0] ns : WNS [lindex $r 1] , vi pham [lindex $r 2]" }
close_block -force
close_lib
puts "CK| HOAN TAT"
exit
