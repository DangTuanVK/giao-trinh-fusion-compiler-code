################################################################################
#  bit_top.sdc
#  KHONG phai file cua Synopsys. Do bien soan giao trinh viet, cung quy tac voi
#  bit_slice.sdc. Cong doc tu dong khai bao module bit_top trong lab/rtl/bit_top.v:
#    vao : hclk lclk reset data_in_serial data_valid memory_sleep
#          shut_down_signals[1:0] isolation_signals[1:0] retention_signals[1:0]
#          scan_enable sipo_scan_in piso_scan_in hv_scan_in lv_scan_in
#    ra  : sout[1:0] memory_ack memory_address[3:0] PG_ack_signals[3:0]
#          sipo_scan_out piso_scan_out hv_scan_out lv_scan_out
################################################################################
create_clock -p 1 hclk
create_clock -p 1 lclk
set_input_delay 0.1 -clock lclk [get_ports {data_in_serial data_valid memory_sleep \
    shut_down_signals[*] isolation_signals[*] retention_signals[*]}]
set_output_delay 0.1 -clock lclk [get_ports {sout[*] memory_ack memory_address[*] PG_ack_signals[*]}]
set_false_path -from [get_ports {scan_enable sipo_scan_in piso_scan_in hv_scan_in lv_scan_in}]
set_false_path -to   [get_ports {sipo_scan_out piso_scan_out hv_scan_out lv_scan_out}]
set_false_path -from [get_ports shut_down_signals[*]] -to [get_ports PG_ack_signals[*]]
set_false_path -from [get_ports reset]
set_clock_groups -asynchronous -group {hclk} -group {lclk}
