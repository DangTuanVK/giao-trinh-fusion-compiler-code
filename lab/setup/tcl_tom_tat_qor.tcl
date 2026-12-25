# Tom tat QoR cua chuoi chay tu cac file van ban report_qor.
# Chi dung Tcl chuan, khong can mo thiet ke.
#   source $LAB_ROOT/setup/tcl_tom_tat_qor.tcl
#   tom_tat_qor $LAB_ROOT/expected/bit_slice {compile place_opt route_opt}

# Doc mot file report_qor, tra ve dict: wns, nhom, vi_pham, o_la
proc doc_qor {duong_dan} {
  set f [open $duong_dan r]
  set noi_dung [read $f]
  close $f

  set kq [dict create wns "" nhom "" vi_pham 0 o_la "?"]
  set nhom "?"
  foreach dong [split $noi_dung "\n"] {
    if {[regexp {^Timing Path Group\s+'([^']+)'} $dong -> ten]} {
      set nhom $ten
    } elseif {[regexp {^Critical Path Slack:\s+(-?[\d.]+)} $dong -> so]} {
      set cu [dict get $kq wns]
      if {$cu eq "" || $so < $cu} {
        dict set kq wns $so
        dict set kq nhom $nhom
      }
    } elseif {[regexp {^No\. of Violating Paths:\s+(\d+)} $dong -> so]} {
      dict incr kq vi_pham $so
    } elseif {[regexp {^Leaf Cell Count:\s+(\d+)} $dong -> so]} {
      dict set kq o_la $so
    }
  }
  return $kq
}

# In bang tom tat, moi buoc mot dong
proc tom_tat_qor {thu_muc cac_buoc} {
  puts [format "%-16s %8s  %-10s %8s %8s" buoc WNS nhom vi_pham o_la]
  foreach buoc $cac_buoc {
    set tep [file join $thu_muc qor_$buoc.rpt]
    if {[catch {doc_qor $tep} kq]} {
      puts [format "%-16s %s" $buoc "BO QUA: $kq"]
      continue
    }
    puts [format "%-16s %8s  %-10s %8s %8s" $buoc \
            [dict get $kq wns] [dict get $kq nhom] \
            [dict get $kq vi_pham] [dict get $kq o_la]]
  }
}
