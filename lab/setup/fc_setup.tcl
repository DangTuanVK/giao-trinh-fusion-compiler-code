################################################################################
# fc_setup.tcl  -  Thiet lap chung cho moi bai lab cua quyen 2
#
# Nguon duong dan: kiem chung o buoi 0 (2026-07-29).
# Symlink data/lib va data/tech cua FC-RM tro toi may khac, khong dung duoc.
# Thay bang SAED32 EDK lay tu lab ICC2 tren cung may.
################################################################################

# LAB_ROOT tinh tu vi tri cua chinh file nay, khong phai sua.
set LAB_ROOT  [file dirname [file dirname [file normalize [info script]]]]
# SAED32: thu muc ref/ cua bo SAED32 trong lab IC Compiler II, chua CLIBs/ va tech/.
# Dat bien moi truong SAED32, hoac sua thang dong duoi.
if {[info exists ::env(SAED32)]} { set SAED32 $::env(SAED32) } else { set SAED32 /duong/dan/toi/ref }

# --- Technology file va thu vien tham chieu ---
set TECH_FILE $SAED32/tech/saed32nm_1p9m.tf
set REF_LIBS  [list $SAED32/CLIBs/saed32_rvt.ndm \
                    $SAED32/CLIBs/saed32_lvt.ndm \
                    $SAED32/CLIBs/saed32_hvt.ndm \
                    $SAED32/CLIBs/saed32_sram_lp.ndm]

# --- Duong dan tim kiem ---
set_app_var search_path [list . $SAED32/tech $LAB_ROOT/rtl $LAB_ROOT/sdc $LAB_ROOT/upf]

# --- Kiem tra su ton tai truoc khi chay ---
proc lab_check_paths {} {
  global TECH_FILE REF_LIBS
  set bad 0
  if {![file exists $TECH_FILE]} { puts "LOI: khong thay tech file $TECH_FILE"; incr bad }
  foreach l $REF_LIBS {
    if {![file exists $l]} { puts "LOI: khong thay ref lib $l"; incr bad }
  }
  if {$bad} { error "Thieu $bad duong dan. Xem Phu luc A." }
  puts "OK: tech file va [llength $REF_LIBS] ref lib deu ton tai"
}

# --- Tao design library moi ---
proc lab_create_lib {libpath} {
  global TECH_FILE REF_LIBS
  if {[file exists $libpath]} { file delete -force $libpath }
  create_lib $libpath -technology $TECH_FILE -ref_libs $REF_LIBS
}

# --- Doc RTL cua mot design ---
#   Luon nap SRAM2RW16x4_wrapper.v vi thu vien khong co SRAM2RW16x4.
proc lab_read_rtl {top} {
  global LAB_ROOT
  analyze -format verilog [glob $LAB_ROOT/rtl/*.v]
  elaborate $top
  set_top_module $top
}

# --- In moc thoi gian de do runtime ---
proc lab_stamp {msg} {
  puts "LAB| [clock format [clock seconds] -format {%H:%M:%S}] | $msg"
}

# Dem so vi pham hop le hoa placement. Tra ve "?" neu khong doc duoc.
proc dem_legality {} {
  redirect -variable r {catch {check_legality}}
  set n "?"
  foreach ln [split $r "\n"] {
    if {[regexp {TOTAL\s+(\d+)\s+Violations} $ln -> m]} { set n $m }
  }
  return $n
}

################################################################################
# Doc thong tin ky sinh (TLUPlus) vao thu vien va gan cho corner.
#
# BAT BUOC truoc place_opt. Khong co no thi:
#   Error: Scenario Manager creation failed. Optimization aborted. (OPT-041)
# man OPT-041 ghi ro: "Parasitics may be missing at the corners."
#
# File TLUPlus lay tu lab ICC2 cua chinh thu vien SAED32.
################################################################################
proc lab_doc_parasitic {{corner slow} {spec maxTLU}} {
  set td $::SAED32/tech
  set map $td/saed32nm_tf_itf_tluplus.map
  if {[sizeof_collection [get_parasitic_techs -quiet]] == 0} {
    read_parasitic_tech -layermap $map -tlup $td/saed32nm_1p9m_Cmax.lv.nxtgrd -name maxTLU
    read_parasitic_tech -layermap $map -tlup $td/saed32nm_1p9m_Cmin.lv.nxtgrd -name minTLU
    puts "LAB| da doc parasitic tech: [get_object_name [get_parasitic_techs -quiet]]"
  }
  current_corner $corner
  set_parasitic_parameters -early_spec $spec -late_spec $spec
  puts "LAB| corner $corner dung parasitic spec $spec"
}
