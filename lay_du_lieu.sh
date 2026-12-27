#!/bin/bash
# lay_du_lieu.sh  -  Chép phần dữ liệu của Synopsys mà kho này không được phép chứa.
#
#   ./lay_du_lieu.sh /duong/dan/toi/FC-RM_S_2021.06_lab
#
# Bộ FC-RM (Fusion Compiler Reference Methodology) S-2021.06 tải từ SolvNetPlus bằng
# tài khoản của đơn vị bạn. RTL, SDC, UPF và cấu hình DFT trong đó là tài sản của
# Synopsys: dùng theo hợp đồng của bạn, đừng đưa lên kho công khai.
set -e
FC=${1:?Cach dung: ./lay_du_lieu.sh /duong/dan/toi/FC-RM_S_2021.06_lab}
cd "$(dirname "$0")"
for d in data/rtl data/sdc data/upf scripts; do
  [ -d "$FC/$d" ] || { echo "Khong thay $FC/$d. Kiem lai duong dan bo FC-RM."; exit 1; }
done
mkdir -p lab/rtl lab/sdc lab/upf lab/checkpoints lab/output
for f in bit_coin bit_slice bit_top header piso reset_sync secure_data sipo sync sync_wrapper; do
  cp "$FC/data/rtl/$f.v" lab/rtl/
done
cp "$FC/data/sdc/bit_coin.sdc" lab/sdc/
for f in snps_bit_coin snps_bit_coin_flat snps_bit_top snps_bit_slice refine_bc refine_bc_flat refine_bt refine_bs; do
  cp "$FC/data/upf/$f.upf" lab/upf/
done
# Khai tín hiệu DFT: lấy các dòng cấu hình đang bật trong file gốc của FC-RM.
{ echo "# Dung boi lay_du_lieu.sh tu scripts/bit_coin_dft.tcl cua FC-RM"
  grep -E '^set_dft_signal |^set_dft_drc_configuration ' "$FC/scripts/bit_coin_dft.tcl"
  echo 'catch {set_scan_element false [get_cells -hierarchical -filter "ref_name==reset_sync"]}'
} > lab/setup/dft_signal.tcl
for n in $(seq -w 1 23); do mkdir -p lab/expected/ch$n; done
for n in bit_coin_ bit_coin_pg bit_coin_via bit_slice cam_dff_hvt ccd_off chu_ky de_ngo gui hinh hinh2 hinh3 mcmm place_pins t15; do mkdir -p lab/expected/$n; done
echo "Xong: $(ls lab/rtl/*.v | wc -l) file RTL, $(ls lab/sdc/*.sdc | wc -l) SDC, $(ls lab/upf/*.upf | wc -l) UPF."
