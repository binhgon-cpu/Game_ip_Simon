# Game IP – Trò Chơi Simon (Digilent Arty A7-35T)

## 1. Báo cáo, Video Demo & Ảnh sản phẩm

- **Báo cáo môn học (PDF):** [Bao_cao_Thiet_ke_IP_Simon.pdf](Bao_cao_Thiet_ke_IP_Simon.pdf)
- **Video Demo (trên GitHub):** [video_demo_simon.mp4](video_demo_simon.mp4)
- **Video Demo (Google Drive):** https://drive.google.com/drive/folders/1xWCLSSd59BZacZd2xVFF68CkVVTzuPSD?usp=sharing

### Ảnh sản phẩm thực tế trên Kit Digilent Arty A7-35T
![Ảnh sản phẩm trò chơi Simon trên Kit Digilent Arty A7-35T](anh_san_pham.jpg)

---

## 2. Điều khiển

### Trên Kit Arty A7-35T
- **4 màu Simon trên LED RGB (`LD0..LD3`) tương ứng 4 nút nhấn (`BTN0..BTN3`):**
  - `LD0` (**Đỏ**) ↔ **`BTN0`** (chân `D9`)
  - `LD1` (**Xanh lá**) ↔ **`BTN1`** (chân `C9`)
  - `LD2` (**Xanh dương**) ↔ **`BTN2`** (chân `B9`)
  - `LD3` (**Vàng**) ↔ **`BTN3`** (chân `B8`)
- **4 LED đơn (`LD4..LD7`) báo hiệu chọn ĐÚNG:**
  - Đang phát chuỗi màu / đang nhấn giữ nút: chỉ LED RGB sáng, LED đơn tắt.
  - Chọn đúng 1 bước giữa vòng: LED đơn tương ứng nút vừa bấm sáng `250 ms`.
  - Chọn đúng hết 1 vòng: cả 4 LED đơn cùng sáng và nghỉ `1.5 s` trước khi sang vòng mới.
  - Thắng cuộc: 4 LED đơn sáng đều + 4 LED RGB chạy cầu vồng.
  - Chọn sai (Thua): 4 LED đơn tắt hẳn + 4 LED RGB chớp Đỏ.
- **Chọn độ khó bằng công tắc `SW1..SW0`:**
  - `SW[1:0] = 00`: Dễ (4 vòng)
  - `SW[1:0] = 01`: Vừa (8 vòng)
  - `SW[1:0] = 10`: Khó (12 vòng)
  - `SW[1:0] = 11`: Siêu tốc (16 vòng)
- **Chơi lại sau khi Thắng / Thua:** Bấm bất kỳ nút **`BTN0..BTN3`** nào trên kit.

### Qua Serial Terminal (USB-UART `9600 baud, 8-N-1`)
- `'0'` / `'r'` : Chọn màu Đỏ
- `'1'` / `'g'` : Chọn màu Xanh lá
- `'2'` / `'b'` : Chọn màu Xanh dương
- `'3'` / `'y'` : Chọn màu Vàng
- `'s'` : Bắt đầu ván mới
- `'t'` : Chạy tự kiểm tra phần cứng (`GameIp_SelfTest`)
- `'h'` : Bật / tắt chế độ gợi ý đáp án
