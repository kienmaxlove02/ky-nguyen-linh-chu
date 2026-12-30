# Kỷ Nguyên Linh Chủ (Godot 4.8 Mobile Idle RPG)

Game mobile idle RPG thu thập tướng **offline 100%**, màn hình ngang **`1280×720` (16:9)** (tự động thích ứng 19.5:9, 20:9 và máy tính bảng, chừa vùng an toàn tai thỏ), phát triển bằng **Godot 4.8**, **GDScript khai báo kiểu chặt**, renderer **GL Compatibility**.

## Tải bản cài đặt Android
Tải bản APK / AAB mới nhất tại mục **[Releases](https://github.com/kienmaxlove02/ky-nguyen-linh-chu/releases/latest)** để cài đặt thử nghiệm trên thiết bị Android.

## Tính năng nổi bật (Bản 1.4.0)
- **41 Linh Tướng gốc & 41 Tuyệt Kỹ:** 4 hệ khắc chế (`Hỏa > Phong > Địa > Thủy > Hỏa`), 5 nghề (`Chiến Binh`, `Sát Thủ`, `Cung Thủ`, `Pháp Sư`, `Mục Sư`), 3 bậc (`R`, `SR`, `SSR`). Toàn bộ 17 tướng chủ lực (5 khởi đầu + 12 SSR) có đầy đủ hoạt ảnh chiến đấu 3 tư thế HD `1024×1024` và 16 VFX tuyệt kỹ riêng biệt.
- **Chiến đấu tự động theo lượt:** Lõi `BattleEngine` tách biệt hoàn toàn với lớp hiển thị (`BattleScreen` + `BattleHudController` + `BattleResultController` + `BattleDirector`). Đội hình 5 tướng 2 hàng (`2-3` / `3-2`), 3 đội mẫu lưu sẵn, kéo-thả sắp xếp, Cộng hưởng Hệ, Nộ 100 tung Tuyệt Kỹ & Cut-in SSR, kỹ năng Linh Chủ (tự động / thủ công), tốc độ `x1 / x2 / x3`, tạm dừng, thống kê sát thương cuối trận.
- **Nội dung Idle & Chiều sâu dài hạn:**
  - **120 ải Chiến Dịch (12 chương)** và **120 tầng Tháp Linh Giới** mở rộng theo trần cấp tướng Lv.140.
  - **Tự Đánh & Tự Vượt Ải ngay trên Sảnh** kết hợp mô phỏng tiến bộ **offline** và Rương Treo Máy (tối đa 12 giờ, giữ phần dư rơi đồ, chống tua ngược đồng hồ).
  - **Trùm Thế Giới Offline** (xoay vòng 4 hệ mỗi ngày, đua sát thương 10 hiệp, 8 mốc thưởng) và **Thử Thách Tuần** (7 ải luật đặc biệt xoay vòng theo tuần).
  - **Đấu Trường AI** (11 bậc Rank, giới hạn 5 lượt/ngày, mùa giải tuần + 3 mốc thắng mùa) & **Nhiệm Vụ Ngày**.
  - **Nâng cấp đa tầng:** Lên cấp (giữ nút nâng liên tục), Nâng sao (bản sao dư 6★ quy đổi Mảnh Linh Hồn), **Cường hóa trang bị (+0 → +15)**, **Hợp thành trang bị (3→1 hoàn 80% Vàng cường hóa)**, **Nâng cấp Tuyệt Kỹ (Lv.1 → Lv.5)**, **8 Cổ Ngữ sở hữu được**, **10 Liên kết Duyên Tướng**, **Hướng dẫn Tân Thủ 6 bước** và mở khóa chức năng dần theo ải.
- **Kinh tế hoàn toàn trong game (Offline):** Triệu hồi dùng Vé/Ngọc trong game (bảo hiểm SSR sau 60 lượt, lịch sử 30 lượt), Cửa hàng đổi Ngọc Linh & Mảnh Linh Hồn (không có nhãn giá tiền thật hay gói nạp giả trong bản phát hành).
- **Âm thanh CC0 & Đa ngôn ngữ:** Gói nhạc nền/hiệu ứng gốc CC0 1.0 trong [assets/audio/LICENSE.txt](assets/audio/LICENSE.txt) và bảng dịch CSV chuẩn Godot trong `data/locales/strings.csv`.
- **Kiến trúc lưu trữ an toàn:** 4 Autoload (`GameState`, `SaveManager`, `IdleManager`, `AudioManager`), Save `SCHEMA_VERSION = 5` hỗ trợ migration tự động từ bản 1.3.0, sao lưu xoay vòng `.bak` và cách ly file hỏng.

## Kiểm thử tự động (Headless)
Chạy bộ test toàn diện (chiến đấu tất định theo seed, nâng cấp, triệu hồi, chế độ chơi, save/migration, âm thanh & i18n):
```bash
Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_all_tests.gd
```
