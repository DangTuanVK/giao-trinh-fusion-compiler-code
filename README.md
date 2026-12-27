# Mã nguồn của sách "Thiết kế vật lý với Fusion Compiler"

Mã đi kèm sách **Thiết kế vật lý với Fusion Compiler** (TS. Đặng Minh Tuấn), quyển 2 của
bộ Giáo trình Thiết kế Vi mạch số. Các số đo trong sách do những script ở đây sinh ra.
Trong sách, mọi đường dẫn bắt đầu bằng `lab/` tính từ thư mục gốc của kho này.

## Kho này có gì, và không có gì

Kho chỉ chứa phần do sách viết. Muốn chạy được, bạn cần ba thứ lấy qua hợp đồng của đơn
vị mình với Synopsys:

| Thứ cần có | Dùng để | Bản mà sách đã chạy |
|---|---|---|
| Fusion Compiler và license | chạy mọi script | V-2023.12 |
| Bộ FC-RM (Reference Methodology) | RTL, SDC, UPF của `bit_coin` và `bit_slice` | S-2021.06 |
| Thư viện SAED32 kèm lab IC Compiler II | bốn thư viện ô, technology file, TLUPlus | 2022.12-SP2 |

RTL, `bit_coin.sdc`, UPF và cấu hình DFT của hai thiết kế là tài sản của Synopsys, có ghi
"confidential and proprietary", nên không nằm trong kho. Script `lay_du_lieu.sh` chép chúng
từ bộ FC-RM của bạn, và `.gitignore` chặn để chúng không bị commit nhầm. Báo cáo do công cụ
in ra cũng không nằm ở đây; các số cần đối chiếu đã in trong sách.

## Chạy thử

```bash
git clone https://github.com/DangTuanVK/giao-trinh-fusion-compiler-code.git
cd giao-trinh-fusion-compiler-code
./lay_du_lieu.sh /duong/dan/toi/FC-RM_S_2021.06_lab
export SAED32=/duong/dan/toi/ref          # thư mục chứa CLIBs/ và tech/

fc_shell -f lab/setup/chuoi_bit_slice.tcl # trọn luồng thiết kế nhỏ, khoảng 90 giây
```

Luôn chạy từ thư mục gốc của kho. Các bài thực hành và script đo đọc những nhãn checkpoint
do chuỗi chạy luồng tạo ra, nên chạy chuỗi trước:

1. `chuoi_bit_slice.tcl` cho mọi bài dùng `bit_slice`.
2. `chuoi_checkpoint.tcl` rồi `chuoi_luong.tcl` cho `bit_coin`. Chuỗi thứ hai mất khoảng
   6 giờ 30 phút trên máy của sách.
3. `place_pins.tcl` rồi `chuoi_luong_pp.tcl` cho các nhãn đuôi `_pp`, thêm hơn 6 giờ.

## Script trong `lab/setup/`

**Thiết lập**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `fc_setup.tcl` | Đường dẫn thư viện và sáu thủ tục dùng chung; script nào cũng nạp file này |  |  | mọi chương, pl A |

**Chuỗi chạy luồng**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `chuoi_bit_slice.tcl` | Trọn 11 bước của bit_slice, từ RTL tới GDSII | RTL | 11 nhãn | 14, 23 |
| `chuoi_checkpoint.tcl` | bit_coin từ RTL tới mạng nguồn | RTL | init_design tới pg | 2, 7, 8, 9 |
| `chuoi_luong.tcl` | bit_coin từ place_opt tới GDSII, lượt gốc | pg | place_opt tới chip_finish | 10 tới 13, 23 |
| `place_pins.tcl` | Đặt chân biên cho bit_coin | pg | pin_place | 11, 19, 23 |
| `chuoi_luong_pp.tcl` | Chạy lại sáu bước sau khi đặt chân biên | pin_place | các nhãn đuôi _pp | 11, 14, 23 |
| `chuoi_ccd_off.tcl` | clock_opt với CCD tắt | place_opt_pp | hai nhãn đuôi _noccd | 11 |
| `chuoi_t15.tcl` | place_opt với chu kỳ 1,5 ns | pin_place | place_opt_t15 | 23 |
| `chuoi_luong_cam.tcl` | Chạy lại sáu bước với DFFARX1_HVT bị cấm | pin_place | các nhãn đuôi _cam | 14, 23 |
| `chuoi_bit_slice_mcmm.tcl` | bit_slice với hai corner và mạng nguồn đã sửa; BAN=... cấm ô đệm LVT | RTL | thư viện bit_slice_mcmm | 6, 8, 13 |
| `eco_hold.tcl` | ECO sửa đường hold mà PrimeTime báo | chip_finish (bit_slice_mcmm) | nhãn eco_hold | 21 |

**Dựng lại mạng nguồn của bit_coin**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `pg_bit_coin_sua.tcl` | Mạng nguồn không trôi, không thiếu via, không sinh lỗi vẽ | macro_place | thư viện bit_coin_pg, hoặc bit_coin_hep với BAN=hep | 8 |
| `va_chong_via.tcl` | Thử thu hẹp chồng via M6 xuống M1 rồi đi dây lại, trên bản sao | route_opt (bit_coin_pg) | thư viện bit_coin_via | 8 |
| `chuoi_luong_pg.tcl` | place_opt tới GDSII trên mạng nguồn đó; BAN=hep thì thêm ô tie | pin_place (bit_coin_pg, bit_coin_hep) | place_opt tới chip_finish | 8, 23 |

**Luồng phân cấp trên bit_top**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `phan_cap_1.tcl` | Đọc RTL, chia ràng buộc cho 32 khối | RTL | split/ | 19, 20 |
| `phan_cap_2.tcl` | Tạo khối mềm, tạo hình khối, đặt chân khối | kết quả phần 1 | top.nlib và khoi/ | 19, 20 |
| `phan_cap_3.tcl` | Ước lượng định thời và chia ngân sách | kết quả phần 2 | ngan_sach/ | 19, 20 |
| `phan_cap_4.tcl` | Hiện thực một khối theo ngân sách, tạo abstract và frame | kết quả phần 3 | khoi/ | 19, 20 |
| `phan_cap_5.tcl` | Hiện thực mức top với abstract, rồi kiểm cả chip bằng design view | kết quả phần 4 | top.nlib, báo cáo | 19, 20 |
| `phan_cap_soi.tcl` | Phân loại vi phạm ở mức top và trong khối, so abstract với design view | kết quả phần 5 | số liệu in ra màn hình | 20 |
| `phan_cap_phang.tcl` | Đối chứng: cùng netlist, chạy phẳng | kết quả phần 1 | báo cáo | 20 |

**Kiểm bằng công cụ ký duyệt**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `ky_duyet_icv.tcl` | Antenna, DRC và chèn kim loại, cần IC Validator | route_opt, chip_finish (bit_slice_mcmm) | bản sao trong run_ky_duyet | 13 |
| `sua_loi_icv.tcl` | Gỡ lỗi IC Validator bằng signoff_fix_drc, đổi ô đệm hoặc lấy bản đã cấm ô | chip_finish (bit_slice_mcmm) | bản sao trong run_ky_duyet | 13 |
| `ky_duyet_fm.tcl` | So RTL với netlist cuối, chạy bằng fm_shell | netlist và SVF | báo cáo | 13, 21 |
| `fm_eco_chuc_nang.tcl` | So netlist trước và sau một ECO đổi chức năng, chạy bằng fm_shell | hai netlist | báo cáo | 21 |
| `ky_duyet_pt.tcl` | Tính lại định thời từng corner, chạy bằng pt_shell | netlist, SDC, SPEF | báo cáo | 14, 21 |

**Thử nghiệm riêng**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `thu_upf.tcl` | Luồng đa điện áp trên bit_slice | RTL và UPF | thư viện riêng | 15 |
| `thu_upf_top.tcl` | Nạp UPF mức top của bit_coin rồi chạy check_mv_design | RTL và UPF | báo cáo | 15 |
| `do_voltage_area.tcl` | Tạo hai voltage area rồi kiểm ô có nằm đúng vùng không | compile_mv | báo cáo và ảnh | 15 |
| `do_eco_bai_tap.tcl` | Bốn bài ECO của Chương 21, chọn bằng biến BAI | route_opt (bit_slice_mcmm) | bản sao và báo cáo | 21 |
| `thu_abstract.tcl` | Tạo abstract và frame view, kiểm thay đổi có lưu được không | route_opt (bit_slice) | bản sao trong lab/tmp | 19 |
| `thu_dft.tcl` | So ba biến thể chèn DFT trên bit_slice | RTL | thư viện riêng | 16 |

**Tiện ích Tcl**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `tcl_tom_tat_qor.tcl` | Bảng tóm tắt WNS, vi phạm và số ô từ các file report_qor | file báo cáo | bảng in ra màn hình | pl H |

**Script đo, không lưu gì vào checkpoint**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `do_utilization.tcl` | Độ lấp đầy của bit_coin ở ba nhãn | compile, macro_place, pg | báo cáo | 7 |
| `do_bbox.tcl` | bbox và boundary_bbox của khối cứng đầu tiên | macro_place, pg | báo cáo | 7 |
| `do_core_bit_slice.tcl` | Lõi và khuôn của bit_slice | pg | báo cáo | 7 |
| `tra_rule_drc.tcl` | Tên luật thật bị vi phạm, đọc từ error data | pg | báo cáo | 8, pl C |
| `do_bo_sung.tcl` | Các số lẻ của bảng ở Chương 10 và 11 | nhiều nhãn | báo cáo | 10, 11 |
| `do_le_cam.tcl` | Vì sao còn 3.577 vi phạm hợp lệ hóa: thử lề cấm của SRAM | compile, place_opt | báo cáo | 10 |
| `do_pvt.tcl` | Pane của thư viện và hai corner thật | route_opt (bit_slice) | báo cáo | 6 |
| `do_noi_nguon.tcl` | Ray M1 có nối lên lưới không, ô chuẩn nào hở nguồn | route_opt (nhiều thư viện) | báo cáo | 8 |
| `do_o_dem.tcl` | Hai danh sách ô đệm: có và không có loại cao hai hàng | route_opt (bit_slice) | báo cáo | 13 |
| `do_mcmm_hold.tcl` | Bật kiểm hold ở corner chậm cho kết quả hai corner | chip_finish (bit_slice_mcmm) | báo cáo | 6, 14 |
| `do_chu_ky.tcl` | WNS theo chu kỳ clock, chín điểm | route_opt_pp | báo cáo | 23 |
| `do_duong_toi_han.tcl` | Đường tới hạn của bit_coin kèm đường clock | route_opt_pp | báo cáo | 14 |
| `do_setup_lon.tcl` | Vì sao setup lớn, bước 1: độ dốc và khảo sát đường vi phạm | route_opt_pp | báo cáo | 14 |
| `do_setup_lon2.tcl` | Bước 2: so setup của ba ngưỡng | route_opt_pp | báo cáo | 14 |
| `do_setup_lon3.tcl` | Bước 3: đổi 649 ô trong bộ nhớ rồi tính lại | route_opt_pp | báo cáo | 14 |
| `do_pba_derate.tcl` | GBA so với PBA và ảnh hưởng của derating trên bit_slice | chip_finish (bit_slice_mcmm) | báo cáo | 14 |
| `do_pba_bit_coin.tcl` | Ba chế độ -pba_mode trên bit_coin | route_opt, route_opt_cam | báo cáo | 14 |
| `do_loi_day_pg.tcl` | Lỗi đi dây còn lại thuộc loại nào, lớp nào, net nào | route_opt (bit_coin_pg, bit_coin_hep) | số liệu in ra màn hình | 8 |
| `do_loi_nen.tcl` | Lỗi nền của check_pg_drc thuộc luật nào, khối nào | pg (bit_coin_pg) | số liệu in ra màn hình | 8, pl C |
| `do_de_ngo.tcl` | Các phép đo cho đáp án Phụ lục G, chọn bằng biến BAI | nhiều nhãn | số liệu in ra màn hình | pl G |
| `do_saif.tcl` | Công suất với hoạt độ mô phỏng, cần VCS | route_opt (bit_slice_mcmm) | báo cáo | 18 |
| `do_hold.tcl` | Các đường vi phạm hold: ô phát, ô bắt, độ trễ clock | route_opt_pp | báo cáo | 14 |

**Chụp ảnh giao diện**

| Script | Việc | Đọc | Sinh ra | Chương |
|---|---|---|---|---|
| `chup_gui.tcl` | Ảnh layout và bản đồ, cần màn hình ảo | tùy biến LAB_NHAN | ảnh PNG | 3 |
| `chup_gui_cua_so.tcl` | Ảnh cả cửa sổ ứng dụng, cần màn hình ảo | pg | ảnh PNG | 3 |
| `chup_hinh_sach.tcl` | Ảnh mặt bằng theo nhãn, chạy -batch | tùy biến LAB_NHAN | ảnh PNG | 7, 8, 11 tới 13 |
| `chup_hinh_sach2.tcl` | Ảnh phóng to, theo lớp, tô màu theo thuộc tính | nhiều nhãn | ảnh PNG | 8, 10, 12 tới 14, 18 tới 20 |
| `chup_hinh_sach3.tcl` | Ảnh hai miền clock, giai đoạn compile, ECO, phân cấp | nhiều nhãn | ảnh PNG | 5, 9, 20, 21 |

## Bài thực hành theo chương

`chNN/thuc_hanh.tcl` là khối mã của mục "Thực hành" trong chương NN, trích nguyên văn. Có 21
chương: 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 17, 18, 19, 20, 21, 22. Chương 16 không có file vì khối mã của nó in lại cấu hình DFT của FC-RM, hãy gõ
theo sách; Chương 23 không có khối Tcl.

Nhiều bài tạo nhãn mới tên `thu_chNN` trong thư viện checkpoint. Cả 21 bài đã chạy thử từ
đúng bộ mã này ngày 2026-12-25. Vài bài có dòng `Error` là chủ ý hoặc do môi trường:

- Chương 3 phải thêm `-batch`, và cần các nhãn của `bit_coin` tới `route_opt`.
- Chương 15 và `thu_upf.tcl` gặp lỗi UPF mà sách phân tích.
- Chương 19 cố ý lưu một block đang bị khóa chỉ đọc.
- Chương 21 cần bạn điền tên ô vào chỗ `<TEN_O>` và `<REF_MOI>`.
- Chương 22 dừng nếu máy không có license `Fusion-Compiler-FuSa`.
- `thu_dft.tcl` cần license và engine DFT mà máy của sách không có đủ.

## Lưu ý

- Lệnh và option đã kiểm trên V-2023.12. Bản khác có thể đổi tên hoặc giá trị mặc định, xem
  Phụ lục E của sách.
- Chú thích trong script phần lớn viết không dấu, vì giữ nguyên bản đã chạy.
- `lab/rtl/SRAM2RW16x4_wrapper.v` do sách viết, để nối `SRAM2RW16x4` mà RTL gọi với
  `SRAMLP2RW32x4` mà SAED32 có. Thiếu file này thì thiết kế mất toàn bộ khối bộ nhớ.

## Giấy phép

MIT, xem `LICENSE`. Giấy phép chỉ áp dụng cho nội dung của kho này, không áp dụng cho dữ liệu
của Synopsys mà bạn chép vào. Synopsys, Fusion Compiler và IC Compiler là nhãn hiệu của
Synopsys, Inc.; kho này không do Synopsys phát hành.
