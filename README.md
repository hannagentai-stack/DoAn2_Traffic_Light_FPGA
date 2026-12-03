# Hệ thống điều khiển đèn giao thông ngã tư trên FPGA Cyclone IV

Thiết kế hệ thống điều khiển đèn giao thông ngã tư 2 làn (Làn A & Làn B) bằng **VHDL-93** trên chip **Intel/Altera Cyclone IV E (`EP4CE6E22C8N`)**, biên dịch bằng **Quartus Prime Lite 20.1** và kiểm chứng mô phỏng bằng **ModelSim Intel FPGA Edition 20.1**.

## 1. Cấu trúc kho lưu trữ

```text
.
├── rtl/
│   ├── traffic_light_top.vhd      # Module đỉnh: chống dội ngõ vào, ghép nối, quét LED 1 kHz, Interlock
│   ├── clk_divider.vhd            # Bộ chia tần 50 MHz -> xung tick 1 Hz & xung chớp vàng 1 Hz
│   ├── fsm_controller.vhd         # Máy trạng thái FSM Moore 7 trạng thái (3-process)
│   ├── timer_counter.vhd          # Bộ đếm lùi thời gian từng pha và chuyển đổi BCD
│   └── seg7_decoder.vhd           # Giải mã BCD sang LED 7 đoạn Anode chung qua ULN2803A
├── sim/
│   └── tb_traffic_light_top.vhd   # Testbench tự kiểm chứng (7 kịch bản + concurrent assertions)
├── bitstream/
│   ├── traffic_light_top.sof      # Nạp SRAM qua JTAG (USB-Blaster)
│   ├── traffic_light_top.jic      # Nạp Flash EPCS4 (SFL EP4CE6)
│   └── traffic_light_top_epcs16.jic # Nạp Flash EPCS16 (SFL EP4CE6)
└── README.md
```

## 2. Thông số hoạt động & kiến trúc

| Pha | Làn A | Làn B | Thời lượng pha |
| --- | --- | --- | --- |
| `PHA_1` | Xanh (25s) | Đỏ (28s) | 25 giây |
| `PHA_2` | Vàng (3s) | Đỏ (3s) | 3 giây |
| `PHA_3` | Đỏ (33s) | Xanh (30s) | 30 giây |
| `PHA_4` | Đỏ (3s) | Vàng (3s) | 3 giây |

- **Thiết kế đồng bộ 1 clock:** Toàn hệ thống dùng chung `CLOCK_50` (50 MHz, chu kỳ 20 ns tại `PIN_24`); nhịp 1 giây là xung *Clock Enable* (`xung_tick_1hz`), không dùng ripple clock.
- **Đồng bộ & chống dội ngõ vào:** `KEY[0..2]` và `SW[0..1]` hoạt động ở mức thấp (**Active-Low**, có điện trở kéo lên nội), đi qua 2 tầng Flip-Flop đồng bộ và bộ lọc ổn định **10 ms** (500.000 chu kỳ 50 MHz). `KEY[0]` kích hoạt Reset bất đồng bộ và nhả đồng bộ sau thời gian lọc.
- **Thứ tự ưu tiên điều khiển:** `KEY[0]` (Reset) > `KEY[1]` (Khẩn cấp Làn A) > `KEY[2]` (Khẩn cấp Làn B) > `SW[0]` (Ban đêm: tắt LED 7 đoạn, chớp vàng 1 Hz cả 2 làn) > `SW[1]` (Tạm dừng Pause: đóng băng bộ đếm và phần lẻ giây, nhịp nhấp nháy vẫn chạy) > Chuyển pha bình thường.
  - Thoát Khẩn cấp A hoặc Ban đêm → quay về `PHA_1`.
  - Thoát Khẩn cấp B → chuyển sang `PHA_3` (Làn B xanh 30s).
- **Hiển thị LED 7 đoạn (Anode chung + ULN2803A):** Quét đa kênh 1 kHz (làm tươi 500 Hz mỗi chữ số), xuất mức **Active-High** cho cả `HEX_*_SEG` (thứ tự bit `g, f, e, d, c, b, a`) và `HEX_*_DIG` (`DIG[0]` hàng đơn vị, `DIG[1]` hàng chục).
- **Khóa an toàn phần cứng (Interlock):** Đặt tại tầng cuối của `traffic_light_top.vhd`, giám sát 3 tổ hợp xung đột (2 Xanh, Xanh A – Vàng B, Vàng A – Xanh B) để lập tức tắt xanh/vàng và cưỡng chế bật cả 2 đèn Đỏ.

## 3. Bảng gán 30 chân FPGA (`EP4CE6E22C8N`, `3.3-V LVTTL`)

| Nhóm | Cổng | Chân FPGA | Chức năng / Mức tích cực |
| --- | --- | --- | --- |
| Clock | `CLOCK_50` | `PIN_24` | Xung thạch anh 50 MHz (20 ns) |
| Đèn Làn A | `LEDG[0]` / `LEDR[0]` / `LEDR[1]` | `PIN_39` / `PIN_43` / `PIN_46` | Xanh A / Vàng A / Đỏ A (Active-High) |
| Đèn Làn B | `LEDG[1]` / `LEDR[2]` / `LEDR[3]` | `PIN_50` / `PIN_52` / `PIN_54` | Xanh B / Vàng B / Đỏ B (Active-High) |
| Nút nhấn | `KEY[0]` / `KEY[1]` / `KEY[2]` | `PIN_58` / `PIN_60` / `PIN_65` | Reset / Khẩn cấp A / Khẩn cấp B (Active-Low, Weak Pull-Up) |
| Công tắc | `SW[0]` / `SW[1]` | `PIN_67` / `PIN_69` | Ban đêm / Tạm dừng Pause (Active-Low, Weak Pull-Up) |
| LED 7 đoạn A (SEG) | `HEX_A_SEG[0..6]` (`a..g`) | `PIN_129`, `133`, `136`, `138`, `142`, `144`, `143` | 7 thanh đoạn Làn A qua ULN2803A (Active-High) |
| LED 7 đoạn A (DIG) | `HEX_A_DIG[0]` / `HEX_A_DIG[1]` | `PIN_137` / `PIN_141` | Chọn chữ số Đơn vị / Hàng chục Làn A (Active-High) |
| LED 7 đoạn B (SEG) | `HEX_B_SEG[0..6]` (`a..g`) | `PIN_111`, `113`, `119`, `121`, `125`, `127`, `110` | 7 thanh đoạn Làn B qua ULN2803A (Active-High) |
| LED 7 đoạn B (DIG) | `HEX_B_DIG[0]` / `HEX_B_DIG[1]` | `PIN_112` / `PIN_115` | Chọn chữ số Đơn vị / Hàng chục Làn B (Active-High) |

## 4. Hướng dẫn mô phỏng & nạp mạch

### Mô phỏng bằng ModelSim 20.1
Chạy các lệnh sau từ thư mục gốc dự án (testbench tự động đặt `SIMULATION => true` để rút gọn thời gian mô phỏng):

```tcl
vlib work
vcom -93 -work work rtl/clk_divider.vhd rtl/seg7_decoder.vhd rtl/timer_counter.vhd rtl/fsm_controller.vhd rtl/traffic_light_top.vhd sim/tb_traffic_light_top.vhd
vsim -c work.tb_traffic_light_top -do "run 250 us; quit -f"
```

> Lưu ý: Khi tổng hợp nạp lên chip thật trong Quartus, luôn giữ mặc định `SIMULATION = false`.

### Nạp bitstream lên kit FPGA (Quartus Programmer)
Chọn giao tiếp **USB-Blaster** và chọn đúng tệp trong thư mục `bitstream/`:

| Tệp | Mục đích |
| --- | --- |
| `bitstream/traffic_light_top.sof` | Nạp trực tiếp vào SRAM qua JTAG (chạy thử nhanh, mất khi tắt nguồn) |
| `bitstream/traffic_light_top.jic` | Nạp lưu trữ vào Flash **EPCS4** (SFL `EP4CE6`) |
| `bitstream/traffic_light_top_epcs16.jic` | Nạp lưu trữ vào Flash **EPCS16** (SFL `EP4CE6`) |

## 5. Kết quả tổng hợp & kiểm chứng (Quartus 20.1, `SIMULATION = false`)

- **Tài nguyên FPGA (`EP4CE6E22C8`):** `388 / 6.272 LE (6%)`, `205 registers`, `30 / 92 pins (33%)`.
- **Timing (clock 50 MHz / 20 ns):** Setup slack nhỏ nhất **`+11,661 ns`** (`TNS = 0,000`), Hold slack nhỏ nhất **`+0,186 ns`** (`TNS = 0,000`), phát hiện đủ 5 chuỗi đồng bộ 2 tầng.
- **Mô phỏng ModelSim 20.1:** Biên dịch VHDL-93 đạt `0 errors, 0 warnings`; 7 kịch bản testbench và các kiểm thử chống dội/Interlock đều đạt `PASS`.

---

**Nhóm thực hiện:** Nguyễn Huy Hân, Nguyễn Xuân Bách, Nguyễn Đức Anh Tuấn | **Lớp:** DHDT17A3 | **GVHD:** TS. Trần Thị Thu Hường | **Đồ án 2 chuyên ngành**
