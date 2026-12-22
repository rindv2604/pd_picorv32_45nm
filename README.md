# PicoRV32 45 nm · So sánh thiết kế vật lý 200 MHz và 300 MHz

Hai phiên bản dùng cùng [RTL PicoRV32](rtl/picorv32.v) của [YosysHQ](https://github.com/YosysHQ/picorv32), top `picorv32` và công nghệ GPDK045. V1 dùng SVT. V2 kết hợp clock gating với HVT, SVT và LVT, tăng mật độ lõi mục tiêu từ 60% lên 68% và thay đổi mức tối ưu P&R.

| V1 · 200 MHz | V2 · 300 MHz |
|:--:|:--:|
| ![Layout V1](results/v1_200mhz/images/03_layout.png) | ![Layout V2](results/v2_300mhz/images/03_layout_v2.png) |
| [Báo cáo V1](results/v1_200mhz/reports) · [Đầu ra V1](results/v1_200mhz/outputs) | [Báo cáo V2](results/v2_300mhz/reports) · [Đầu ra V2](results/v2_300mhz/outputs) |

## Kết quả

| Chỉ tiêu | V1 | V2 |
|---|---:|---:|
| Chu kỳ SDC | 5,00 ns | 3,33 ns |
| Setup WNS sau route | [+389 ps](results/v1_200mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) | [+4 ps](results/v2_300mhz/reports/pnr/07_final_setup/picorv32_postRoute.summary) |
| Hold WNS sau route | [+15 ps](results/v1_200mhz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) | [+21 ps](results/v2_300mhz/reports/pnr/07_final_hold/picorv32_postRoute_hold.summary) |
| TNS setup / hold | 0 / 0 ns | 0 / 0 ns |
| Tổng diện tích ước tính Genus | 28.738,482 µm² | 25.730,943 µm² |
| Diện tích khuôn | 41.125,88 µm² | 33.706,11 µm² |
| Công suất ước tính Innovus | [1,4232 mW](results/v1_200mhz/reports/pnr/07_final_power.rpt) | [0,9528 mW](results/v2_300mhz/reports/pnr/07_final_power.rpt) |
| DRC nội bộ / connectivity / antenna | 0 / 0 / 0 | 0 / 0 / 0 |
| Pegasus LVS | [MATCH](results/v1_200mhz/reports/lvs/summary.txt) | [MATCH trên GDS trial](results/v2_300mhz/reports/lvs_trial/summary.txt) |

V2 giảm 18,04% diện tích khuôn và 33,05% công suất ước tính. Công suất dùng view setup, VDD 0,9 V và activity mặc định 0,2. Báo cáo V1 trích từ `innovus.log2`, dòng 900–941. Cần VCD/SAIF để đánh giá theo chương trình thực. Hai tần số là mục tiêu SDC đã đạt trong các view đã chạy. Để xác định Fmax cần khảo sát thêm, đặc biệt với biên setup 4 ps ở V2.

### Đối chiếu LVS của V2

Pegasus ghi nhận [MISMATCH ở lần xuất ban đầu](results/v2_300mhz/reports/lvs/summary.txt). Lần chạy tiếp theo dùng `picorv32_trial.gds` sau khi xử lý ánh xạ 63 master HVT và 92 master LVT. [Nhật ký kiểm tra ánh xạ](results/v2_300mhz/reports/lvs_trial/check.txt) ghi nhận 155 alias đã xác minh và 0 tham chiếu thiếu. Kết quả MATCH ở bảng trên áp dụng cho bản trial. Kiểm tra DRC trong bảng thuộc Innovus. Sign-off DRC trên GDS cuối vẫn cần thực hiện.

## Ảnh chụp hai lần chạy

| Nội dung | V1 | V2 |
|---|---|---|
| Diện tích Genus | [Xem ảnh](results/v1_200mhz/images/01_area.png) | [Xem ảnh](results/v2_300mhz/images/01_area_v2.png) |
| Cây xung | [Xem ảnh](results/v1_200mhz/images/02_clock.png) | [Xem ảnh](results/v2_300mhz/images/02_clock_v2.png) |
| Layout | [Xem ảnh](results/v1_200mhz/images/03_layout.png) | [Xem ảnh](results/v2_300mhz/images/03_layout_v2.png) |
| Utilization | [Xem ảnh](results/v1_200mhz/images/04_util.png) | [Xem ảnh](results/v2_300mhz/images/04_util_v2.png) |
| Setup STA | [Xem ảnh](results/v1_200mhz/images/05_setup_sta.png) | [Xem ảnh](results/v2_300mhz/images/05_setup_sta_v2.png) |
| Hold STA | [Xem ảnh](results/v1_200mhz/images/06_hold_sta.png) | [Xem ảnh](results/v2_300mhz/images/06_hold_sta_v2.png) |
| DRC | [Xem ảnh](results/v1_200mhz/images/07_drc.png) | [Xem ảnh](results/v2_300mhz/images/07_drc_v2.png) |
| Connectivity | [Xem ảnh](results/v1_200mhz/images/08_net.png) | [Xem ảnh](results/v2_300mhz/images/08_net_v2.png) |
| Công suất | [Xem ảnh](results/v1_200mhz/images/09_power.png) | [Xem ảnh](results/v2_300mhz/images/09_power_v2.png) |
| Antenna | [Xem ảnh](results/v1_200mhz/images/10_antenna.png) | [Xem ảnh](results/v2_300mhz/images/10_antenna_v2.png) |
| Pegasus LVS | [Xem ảnh](results/v1_200mhz/images/11_lvs.png) | [Xem ảnh](results/v2_300mhz/images/11_lvs_v2.png) |

V2 có thêm [ảnh clock gating](results/v2_300mhz/images/clock_gating.png) và [ảnh thống kê Multi-Vt](results/v2_300mhz/images/vt_summary_v2.png). Genus chèn 44 ICG điều khiển 1.398/1.557 flip-flop. Sau P&R có 4.122 HVT, 714 SVT và 1.930 LVT trong tổng số 6.766 cell logic.

## Chạy trên Rocky Linux

Dùng môi trường Cadence đã cấu hình Genus 23.10 và Innovus 23.30 Legacy UI. Bước LVS dùng Pegasus 23.10. Biến `PDK_DIR` trỏ đến thư mục chứa `gpdk045_v_6_0` và `gsclib045_svt_v4.8`. Với V2, thư mục thư viện phải có đủ `gsclib045`, `gsclib045_hvt` và `gsclib045_lvt` như [cấu hình MMMC](v2_300mhz/scripts/picorv32.view). Nếu bộ Multi-Vt có tên khác, tạo liên kết trong thư mục PDK riêng hoặc cập nhật `LIB_ROOT` trong các script V2.

Từ Bash đã nạp môi trường Cadence, chạy V1 ở thư mục gốc.

```bash
git clone https://github.com/rindv2604/pd_picorv32_45nm.git
cd pd_picorv32_45nm
export PDK_DIR=/home/rindv/my_lab/lib/pdk45
./run_all.sh
./check_results.sh
```

Chạy V2 trong [v2_300mhz](v2_300mhz). Các lệnh dưới đây cho phép kiểm tra đầu ra trước khi chạy Pegasus.

```bash
cd v2_300mhz
./run_syn.sh
./run_pnr.sh
./check_results.sh
```

V2 có thêm `./run_all.sh` chạy cả LVS. Mặc định `./run_lvs.sh` dùng `outputs/pnr/picorv32.gds`. Bước xử lý alias của lần chạy trial thực hiện riêng. Khi đã tạo GDS có ánh xạ đúng, cung cấp đường dẫn tuyệt đối bằng `LVS_GDS=/path/to/picorv32_trial.gds ./run_lvs.sh`. Mỗi lần chạy ghi vào một thư mục mới dưới `reports/lvs.*` và kiểm tra dòng kết quả MATCH.

### Kiểm tra và sửa trong Innovus

Mở checkpoint từ thư mục phiên bản đã chạy bằng `innovus -init db/07_final.enc`. Trong cửa sổ Tcl, kiểm tra QoR trước rồi chọn lệnh phù hợp với vi phạm.

```tcl
source scripts/02_check_and_fix.tcl
check_all_qor dbg1
# fix_setup_pass
# fix_hold_pass 0.03
# fix_drc_pass 0
```

### Dữ liệu lưu trong repo

Mỗi thư mục `results/` chứa ảnh gốc, báo cáo tổng hợp, STA theo giai đoạn, báo cáo kiểm tra và các đầu ra nén gzip (SDC, netlist, DEF, SPEF, SDF, GDS). Dùng `gzip -dc file.gz > file` để giải nén một tệp. Một số đường dẫn máy chủ trong dữ liệu đã được rút gọn. Báo cáo chạy mới nằm trong thư mục làm việc của từng phiên bản.

`picorv32_design_only.gds.gz` giữ top và các cấu trúc via của thiết kế từ lần xuất Innovus. Các tham chiếu master cell cần được ghép với GDS thư viện tại máy chạy trước khi xác minh. PDK, GDS thư viện, cơ sở dữ liệu Cadence, file tạm và bản trial đã ghép thư viện được lưu ngoài repo.
