################################################################################
#  bit_slice.sdc
#
#  KHONG phai file cua Synopsys. Do bien soan giao trinh viet, phong theo
#  lab/sdc/bit_coin.sdc (ban goc cua FC-RM S-2021.06)
#  nhung dung dung danh sach cong cua module bit_slice.
#
#  Cong cua bit_slice doc tu lab/rtl/bit_slice.v:
#    vao : hclk lclk reset sin data_valid memory_sleep
#          shut_down_signals[1:0] isolation_signals[1:0] retention_signals[1:0]
#          scan_enable sipo_scan_in piso_scan_in hv_scan_in lv_scan_in
#    ra  : sout memory_ack PG_ack_signals[1:0]
#          sipo_scan_out piso_scan_out hv_scan_out lv_scan_out
################################################################################

# CLOCK. Giu nguyen chu ky 1 ns va hai clock bat dong bo nhu bit_coin.
create_clock -p 1 hclk
create_clock -p 1 lclk

# INPUT DELAY
set_input_delay 0.1 -clock hclk [list sin]
set_input_delay 0.1 -clock lclk [list data_valid memory_sleep \
                                     shut_down_signals[0] shut_down_signals[1] \
                                     isolation_signals[0] isolation_signals[1] \
                                     retention_signals[0] retention_signals[1]]

# OUTPUT DELAY
set_output_delay 0.1 -clock lclk [list sout memory_ack \
                                       PG_ack_signals[0] PG_ack_signals[1]]

# FALSE PATH. Bo qua duong scan va duong bat tay nguon, giong bit_coin.
set_false_path -from [list scan_enable sipo_scan_in piso_scan_in hv_scan_in lv_scan_in]
set_false_path -to   [list sipo_scan_out piso_scan_out hv_scan_out lv_scan_out]
set_false_path -from shut_down_signals* -to PG_ack_signals*
set_false_path -from reset

# HAI CLOCK BAT DONG BO: khong phan tich duong vuot bien giua chung.
# 2026-07-31 sua chu thich: ban dau ghi "bit_coin khong khai bao cho nay", DIEU DO SAI.
# bit_coin.sdc dong 63 co khai, nhung o dang MOT nhom:
#     set_clock_groups -asynchronous -group hclk
# Dang mot nhom nghia la hclk bat dong bo voi MOI clock con lai, nen voi thiet ke
# hai clock thi hieu qua giong het. Dang hai nhom duoi day noi ro rang hon.
set_clock_groups -asynchronous -group {hclk} -group {lclk}
