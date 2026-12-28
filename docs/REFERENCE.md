# Kỷ Nguyên Linh Chủ · Tham chiếu giao diện và nhịp chiến đấu

**Ưu tiên ở 1280×720** — Để người chơi nhìn rõ ai ra đòn, ai mất máu và lúc nào có thể thao tác. Trước khi tăng số hạt, sửa ba vấn đề đã thấy trong ảnh QA của game mình gồm chấm đỏ xuyên lớp, nhân vật tối và viền nút chạm chữ.

[Nguồn video dài 15 phút 30 giây](https://youtu.be/N8BRtPa0ezc). Tài liệu mô tả các màn phân biệt được khi lấy mẫu dọc video và xem từng khung ở hai đoạn đánh. Một số màn thoáng qua có thể chưa được ghi nhận. Không sử dụng hình, nhận diện, nội dung hội thoại hoặc tên riêng của nguồn.

- **THẤY** là điều đọc được trực tiếp trên khung video ở mốc ghi kèm. **THẤY · QA** là ảnh game mình đã chụp trên Windows, Godot 4.8 GL Compatibility.
- **ƯỚC TÍNH** là vị trí, kích cỡ và khoảng thời gian suy ra từ mẫu. **SUY ĐOÁN** là diễn giải chưa xác minh được, chẳng hạn ý nghĩa một biểu tượng.
- **MÃ** là hành vi thấy trong mã nguồn hiện tại. **ĐỀ XUẤT** là phương án dành cho game mình, không phải thông số của nguồn. Chỉ tác động lớp hiển thị.

## 1. Bố cục màn ngang 16:9

Gốc ở góc trên trái vùng game, bỏ giao diện trình phát. Ký hiệu X/Y đều theo %, ví dụ 20–40/10–30 là vùng từ 20% đến 40% chiều ngang và 10% đến 30% chiều cao. Tại 1280×720, 1% ngang bằng 12,8 px và 1% dọc bằng 7,2 px. Sai số đọc vùng khoảng 2–4 điểm %. Các cỡ chữ bên dưới là **đề xuất** theo px logic Godot ở 720p, theo thứ tự ưu tiên từ trái sang phải. Không suy ra chính xác cỡ font gốc từ video nén.

| Màn và mốc video | THẤY và vùng ƯỚC TÍNH X/Y | Thứ bậc đọc và cỡ chữ đề xuất |
|---|---|---|
| [Chuẩn bị trận · 00:04](https://youtu.be/N8BRtPa0ezc?t=4) | So lực chiến 27–73/0–7. Chọn sơ đồ 0–11/39–79. Phe ta 10–45/20–79, địch 53–93/18–80. Nút vào trận 40–60/73–82. Dải thẻ có dấu chọn 9–92/84–99. | Vào trận 26 → lực chiến 22 → sơ đồ 20 → cấp và thưởng ô 16. |
| [Trong trận · 00:08](https://youtu.be/N8BRtPa0ezc?t=8), [10:51](https://youtu.be/N8BRtPa0ezc?t=651) | Chân dung và năng lượng 1–21/1–12. Hiệp 42–59/0–6. Tốc độ 60–68/1–8. Phe ta 7–44/13–91, địch 56–96/10–92. Khoảng giữa dành cho đòn bay. Nút tự động ở sát phải trong mẫu sau. | Số nổi 32–38 → hiệp 22 → tốc độ 18 → cấp 16. Không đặt nhật ký giữa sân. |
| [Cảnh tuyệt kỹ · 00:24](https://youtu.be/N8BRtPa0ezc?t=24) | Nền đổi toàn khung. Chủ thể ở 43–61/36–78, vòng sáng bên dưới, tia phủ phần trên. Thanh điều khiển tạm biến mất. | Chủ thể → hướng phát lực → mục tiêu. Không thấy chữ bắt buộc. Nếu dùng dải tên của mình, tên chiêu 30 và tên tướng 20. |
| [Nhận thưởng · 00:35](https://youtu.be/N8BRtPa0ezc?t=35) | Sân còn hiện. Hai ô thưởng nằm ở 43–59/50–63, nút dạng danh sách gần 84/51. Đây là khung chuyển tiếp. | Giá trị thưởng 22 → loại vật phẩm 17. Giữ hành động tiếp theo 24 trên bảng kết quả của mình. |
| [Tháp · 00:40](https://youtu.be/N8BRtPa0ezc?t=40) | Cột tầng 15–39/0–100, chỉ báo ở 40/58. Bảng phải 54–99/16–99 có tầng, thưởng, lực chiến, hàng đối thủ, nút dưới. Bộ đếm 68–86/3–14. | Tầng 28 → khiêu chiến 24 → lực chiến 20 → số lượng 16. |
| [Sảnh · 00:50](https://youtu.be/N8BRtPa0ezc?t=50), [11:31](https://youtu.be/N8BRtPa0ezc?t=691) | Hồ sơ 2–34/2–16, tài nguyên 81–100/2–15. Cụm lối vào trên cảnh 12–81/18–81. Tiện ích 1–10/19–51 và 83–100/18–61. Hai mẫu cho thấy các phần khác nhau của sảnh. | Điểm đến chính 23 → tài nguyên 20 → nhãn phụ 16. Giữ một nút chiến dịch nổi bật trên sảnh của mình. |
| [Chi tiết tướng · 01:08](https://youtu.be/N8BRtPa0ezc?t=68), [03:06](https://youtu.be/N8BRtPa0ezc?t=186) | Tên, sao, cấp và chỉ số 1–23/12–67, kỹ năng bên dưới. Tướng 34–68/20–81. Hai dãy trang bị ở X 28–35 và 68–75. Thẻ chức năng 82–100/10–95. Số tăng hiện trên nhân vật. | Tên 28 → cấp và mức tăng 22 → chỉ số 18 → điều kiện mở 16. |
| [Liên kết nhóm · 01:33](https://youtu.be/N8BRtPa0ezc?t=93) | Thẻ dọc 2–17/17–73. Mỗi hàng có mốc và tiến độ 18–57/20–83, ô thành viên 58–95/20–83. Dấu cộng ở vị trí còn thiếu. | Nhóm 22 → tiến độ 20 → điều kiện và thưởng 17. |
| [Trò chuyện · 02:08](https://youtu.be/N8BRtPa0ezc?t=128) | Ngăn tối phủ 0–55/0–100. Chọn kênh trên cùng 1–54/1–10, nội dung theo dòng bên dưới. Sảnh còn thấy ở phải. | Kênh 20 → nội dung 18 → thời gian 16. Chỉ học bố cục ngăn bên cho nhật ký offline. |
| [Danh sách tướng · 03:51](https://youtu.be/N8BRtPa0ezc?t=231), [07:45](https://youtu.be/N8BRtPa0ezc?t=465) | Thẻ trái 2–17/17–74. Số lượng, tiêu đề, sắp xếp 17–97/5–15. Lưới 17–96/18–83 có 7 cột, hai hàng trọn và một phần hàng kế. Hệ ở góc trái, cấp ở phải, tên và sao dưới. | Tiêu đề 24 → tên 18 → cấp 16. Với tên tiếng Việt dài, thử 5–6 cột trước. |
| [Mốc thưởng · 06:12](https://youtu.be/N8BRtPa0ezc?t=372) | Danh mục và thời hạn 1–19/17–96. Tiêu đề 25–91/8–26. Các rương theo đường cong 22–92/28–79, nút nhận ở dưới phải. | Mốc sắp đạt 26 → nhận thưởng 22 → yêu cầu 18 → thời hạn 16. |
| [Hồ sơ nổi · 09:18](https://youtu.be/N8BRtPa0ezc?t=558) | Hộp 30–71/28–73 phủ nền tối. Thông tin ở trên, hàng đội hình giữa, hai hành động ở 34–67/62–70. | Tên 22 → lực chiến và nút 19 → thông tin phụ 16. |
| [Chuyển màn · 10:03](https://youtu.be/N8BRtPa0ezc?t=603) | Minh họa toàn màn, dòng gợi ý ở 9–94/82–90. | Một mẹo 18–20, tối đa hai dòng. Chỉ hiện nếu có thời gian chờ thực. |
| [Thất bại · 15:12](https://youtu.be/N8BRtPa0ezc?t=912) | Sân tối, kết quả 28–73/12–40. Ba lối cải thiện đội 35–65/48–68. Biểu tượng danh sách ở 84/51. | Kết quả 44 → hành động 21 → giải thích 17. |

**THẤY · QA** — Trong setup.png, các ô chuẩn bị của mình chủ yếu là thẻ chữ, đội địch chưa nổi hình như phe ta. Trong orb.png, thanh trên chiếm gần 0–10% chiều cao, thanh dưới 92,5–98,6%. Mỗi thanh máu rộng khoảng 19,5% màn hình. Trong ssr-hero_anh_vu_cast.png, dải chiêu phủ X 8–92%, Y 27–56%. Trong heroes.png, năm cột đủ chỗ cho tên dài nhưng góc khung cạnh tranh với cấp và sao.

**ĐỀ XUẤT** — Giữ HUD trận trong Y 0–11%, sân 12–90%, nhật ký 91–100%. Dùng tâm cột X 15, 34, 66, 85%. Với ba tướng, đặt tâm thân Y 26, 51, 76%. Với hai tướng dùng 36 và 67%. Thu thanh máu về 11–14% ngang, đặt trạng thái ngay trên, chừa khoảng cho số nổi. Các nút có vùng chạm tối thiểu thử nghiệm 64×56 px logic, kiểm tra lại trên điện thoại thực. Không co chữ để vừa viền.

## 2. Nhịp đánh và tuyệt kỹ

Mốc dưới đây tính theo thời gian phát video. Có nút nhân tốc độ trên hình nhưng chưa xác nhận hệ số đang chạy. Khoảng giữa hai mẫu không phải thời lượng chính xác của tween. Không dùng các mốc này để đổi logic lượt.

### Đòn đơn mục tiêu · [00:08,49–00:09,23](https://youtu.be/N8BRtPa0ezc?t=8)

| Mốc | THẤY |
|---|---|
| 08,49 s | Đội hình còn nguyên vị trí, chưa thấy đường đạn của lượt này. |
| 08,76 s | Từ giữa bên trái có vệt sáng ngắn hướng chéo xuống phải. Người phóng còn ở hàng cũ. |
| 08,99 s | Vệt kết thúc ở mục tiêu dưới bên phải. Có chớp sáng cục bộ và số âm màu trắng nghiêng, viền sẫm, phía trên thân. |
| 09,23 s | Số và đốm sáng đã biến mất. Một đơn vị khác bắt đầu chuyển động. |

**ƯỚC TÍNH** — Từ mẫu có đạn đến mẫu có số khoảng 0,23 s. Cả chuỗi nằm trong cửa sổ khoảng 0,74 s. **SUY ĐOÁN** — Đây có thể là đánh thường vì chỉ thấy một đích và không đổi cảnh. Không đủ bằng chứng về rung camera hoặc dừng hình. Ở 26,60–27,00 s còn thấy một đòn áp sát, người đánh tiến qua giữa sân trước khi số hiện. Không áp chuyển động lao tới cho mọi lớp tướng.

**ĐỀ XUẤT x1** — 0–80 ms lùi vai 4 px. 80–260 ms bay đạn hoặc lướt tới, tùy lớp. 260–330 ms lóe tại đích và cập nhật HP cùng nhịp. 330–520 ms hồi thế. Số nổi từ 260 đến 680 ms, nhô 32 px, thu từ 115% về 100% rồi mờ. Không rung cả HUD. Nếu cần nhấn đòn mạnh, chỉ rung sân 2 px trong 70 ms.

### Tuyệt kỹ diện rộng · [00:23,50–00:25,80](https://youtu.be/N8BRtPa0ezc?t=23)

| Mốc | THẤY |
|---|---|
| 23,50–24,00 s | Thanh góc trái gần đầy rồi chân dung phát sáng. Sân còn hiện. Số đang có ở 24,00 s thuộc khung trước chuyển cảnh, chưa tính vào đợt sát thương sau. |
| 24,50 s | HUD biến mất. Một chủ thể ở giữa giơ tay, vòng sáng dưới chân, tia sáng phía trên. |
| 25,00 s | Chủ thể nhỏ hơn trong khung. Vòng lan rộng và ánh sáng phủ nền. |
| 25,40 s | Trở về sân. Ba cột sáng cùng khói ở ba vị trí địch. Ba số âm tách theo đích, một số cam lớn hơn hai số trắng. Thanh góc trái đã cạn. |
| 25,80 s | Cột và số mất, trạng thái trên đầu còn hiện. Hành động tiếp theo đã bắt đầu. |

**ƯỚC TÍNH** — Cảnh riêng nhìn thấy ít nhất 0,50 s và nằm trong khoảng 1,40 s giữa hai khung còn sân. Từ chân dung sáng đến khi lượt mới xuất hiện khoảng 1,80 s. **SUY ĐOÁN** — Có thể là tuyệt kỹ tiêu hao năng lượng của chủ thể ở góc trái. Số cam có thể chỉ chí mạng. Chưa tách được rung khỏi chuyển cảnh và thay đổi tỷ lệ hình. Không có căn cứ gán biên độ rung cho video.

**ĐỀ XUẤT x1** — 0–140 ms nhấn chân dung, 140–660 ms đưa dải tên và tư thế SSR vào rồi rút, 660–850 ms hiện vòng tại đích, 850–1.000 ms nổ và hiện số, 1.000–1.350 ms tan khói. Rung riêng sân ±4 px giảm về 0 trong 110 ms, chỉ một lần cho cả nhóm. Đặt số thường 32 px, chí mạng 44 px khi sự kiện xác nhận, lệch các số cùng mục tiêu 16–24 px. Ở x2/x3 rút chuyển động theo tốc độ nhưng cho số tồn tại tối thiểu 300 ms độc lập với lượt. Khi bỏ qua, hủy tween và dọn VFX.

**MÃ** — scenes/screens/battle_screen.gd đã có dải SSR 0,14 + 0,24 + 0,14 s, hiệu ứng riêng cho Linh Chủ và rung sân ba nhịp 0,045 s ở x1. Điều chỉnh trên cơ chế hiện có. Lấy màu hệ qua GameEnums.element_color(), dùng PNG trắng/xám với blend Add. Khi thiếu pose dùng chân dung, thiếu VFX dùng hình vẽ dự phòng.

## 3. Chức năng nhìn thấy và đối chiếu dự án

**Có** dựa trên ảnh QA hoặc mã. **Một phần** là đã có chức năng gần nhất nhưng khác cách thể hiện hoặc thiếu lựa chọn. **Chưa thấy** là chưa tìm được chức năng tương ứng trong scenes/, scripts/ và ảnh QA. Nút xuất hiện trong video chỉ chứng minh có lối vào. Không suy ra dịch vụ phía sau. Các khác biệt liên quan tài khoản, kinh tế hay luật chiến đấu chỉ để đối chiếu.

| THẤY trên video | Game mình | Căn cứ và điểm khác |
|---|---|---|
| 00:04 · So lực chiến, chọn tướng, sơ đồ 1–4, 4–1, 2–3, 3–2 | **Một phần** | setup.png và formation_screen.gd có 2–3, 3–2, xếp nhanh và xóa đội. Chưa thấy 1–4, 4–1. Giữ nguyên hai sơ đồ được hỗ trợ. |
| 00:04 · Ô có chỉ số cộng và dấu chọn trên thẻ | **Một phần** | Có thưởng theo hàng và đánh dấu tướng đã vào trận. Chưa có bố cục đối đầu bằng hình ở từng ô như mẫu. |
| 00:08, 10:51 · Số hiệp, năng lượng, trạng thái và x2/x3 | **Có** | battle_screen.gd và battle_unit_view.gd. orb.png, burn.png, ssr-stun.png xác nhận HUD. Game mình tự phát trận, chưa thấy nút bật/tắt tự động riêng. |
| 00:24 · Chuyển cảnh kỹ năng và số nhiều mục tiêu | **Có** | BattleScreen có hiệu ứng Linh Chủ và dải SSR. Ảnh ssr-hero_anh_vu_cast.png cho thấy dải tên. Chưa xác minh mọi chiêu trên Android. |
| 00:35 · Ô phần thưởng có số lượng | **Một phần** | result.png cho thấy tổng thưởng dạng chữ, có ải kế, đánh lại, về thành. Chưa có hàng ô vật phẩm trên sân. |
| 00:40 · Tháp, đối thủ, thưởng, nút lịch sử, bộ đếm | **Một phần** | scenes/modes/tower_screen.gd có tầng, thưởng, lực chiến và tên địch. Chưa thấy hàng chân dung, lịch sử theo tầng hoặc bộ đếm tương ứng. |
| 00:50, 11:31 · Chiến dịch, tháp, đấu trường, triệu hồi | **Có** | home.png, scenes/main.gd và scenes/modes/. Đấu trường offline dùng AI. Video không chứng minh giao đấu trực tiếp. |
| 01:08, 03:06 · Đổi tướng, trang bị, cấp, tăng chỉ số | **Một phần** | hero_detail_popup.gd có chuyển tướng, nâng cấp, tăng sao, chọn đồ, rune và hiệu ứng nâng cấp. Chưa thấy bảng chênh lệch từng chỉ số nổi trên tướng hoặc thẻ đổi ngoại hình. |
| 01:33 · Liên kết thành viên theo nhóm và mốc sao | **Chưa thấy** | formation_synergy.gd có cộng hưởng theo hệ. Chưa thấy bảng liên kết theo danh sách tướng chỉ định. Không tự thêm thưởng. |
| 02:08, 09:18 · Kênh trò chuyện, hồ sơ, thư, chặn | **Chưa thấy** | Ngoài phạm vi offline. Không đưa dịch vụ mạng vào kế hoạch. |
| 03:51, 07:45 · Kho tướng, bộ sưu tập và sắp xếp | **Có** | heroes.png, hero_list_screen.gd có sở hữu, từ điển, lọc hệ, xếp theo lực chiến, cấp và độ hiếm. |
| 06:12 · Mốc theo cấp, thời hạn, nhận tất cả | **Một phần** | quest_screen.gd có nhận tất cả. Chưa thấy bản đồ rương theo cấp có đếm ngược. |
| 10:03 · Mẹo trong màn tải | **Chưa thấy** | Không thấy scene tải kèm mẹo. Không kéo dài thời gian tải chỉ để hiển thị. |
| 15:12 · Lối tắt cải thiện đội sau thất bại | **Chưa thấy** | BattleScreen có nút đánh lại và thoát. Chưa thấy nhóm lối tắt nâng tướng, trang bị và triệu hồi từ bảng thua. |

## 4. Mười cải tiến theo hiệu quả trên công sức

**ĐỀ XUẤT** — Điểm = hiệu quả / công sức. Hiệu quả 5 ảnh hưởng mọi trận, 4 ảnh hưởng thao tác thường xuyên, 3 ảnh hưởng một ngữ cảnh. Công sức 1 là sửa cục bộ, 2 là phối hợp nhiều thành phần, 3 là thay bố cục và kiểm tra nhiều trạng thái. Đồng điểm ưu tiên lỗi đã tái hiện. Điểm là ước tính để chọn việc, chưa phải số liệu người chơi.

| Hạng | Cải tiến | Điểm | Điều kiện nghiệm thu ở 1280×720 |
|---|---|---|---|
| 1 | Cô lập lớp trận khỏi sảnh trong scenes/main.gd | 5/1 = 5 | Không còn ba chấm đỏ của sảnh trên thanh HP và nhật ký ở orb.png, kể cả khi mở kết quả. Quay lại sảnh vẫn có thông báo. |
| 2 | Kiểm tra việc nhân texture hai lần ở shaders/unit_fx.gdshader | 5/1 = 5 | So ssr-grid0.png với ssr-grid1.png. Khi trung tính, tóc và giáp giữ chi tiết. Khi trúng đòn vẫn lóe, khi gục vẫn chuyển xám. |
| 3 | Dùng viền 9-slice gọn cho nút nhỏ, tăng khoảng đệm nhật ký | 5/1 = 5 | SpeedBtn rộng 66 px từng nhỏ hơn tổng lề 72 px. Ở x1–x3, cả bốn nút và hai đầu nhật ký không chạm góc. |
| 4 | Thu thanh HP và gom trạng thái theo thân tướng | 4/1 = 4 | Kiểm tra cả hai sơ đồ. Không che tên người phía trên. Bốn icon cùng lúc vẫn tách được. |
| 5 | Rung theo vị trí gốc, không kéo lệch sân | 4/1 = 4 | Trong _shake_arena lưu X gốc thay vì luôn trả về 0. Sau ba lần rung liên tiếp và khi bỏ qua, sân về đúng vị trí, HUD đứng yên. |
| 6 | Gắn thời điểm hiện số với va chạm của từng VFX | 5/2 = 2,5 | Quay x1 và x3. HP đổi cùng khung va chạm hoặc lệch tối đa một khung. Số cùng đích không đè nhau. |
| 7 | Rút dải SSR ở tốc độ cao và tránh hiện trùng tên chiêu | 4/2 = 2 | Một lần đọc tên trước lúc đánh. Dải biến mất trước đợt số chính. Không để lớp mờ sau khi bỏ qua. |
| 8 | Đưa chân dung có sẵn vào ô địch trước trận và thông tin tầng | 4/2 = 2 | Nhìn ra hàng trước, hàng sau, hệ và cấp khi chưa vào trận. Thiếu ảnh vẫn có hình thay thế. |
| 9 | Dùng icon tài nguyên cho từng khoản thưởng | 3/2 = 1,5 | Đọc được loại và lượng ở lần đầu và đánh lại. Chỉ lấy giá trị kết quả sẵn có, không gọi nhận thưởng lần hai. |
| 10 | Thêm lối tắt sau thua tới màn tướng và đội hình | 3/3 = 1 | Thoát lớp trận trước khi chuyển tab. Quay lại vẫn chọn đúng ải. Giữ đường đánh lại và không phát sinh giao dịch. |

**Kiểm tra sau sửa** — Dùng lại ải 1-1 và 1-3 ở x1, x2, x3. Thử tướng có và không có ảnh tung chiêu, nhiều mục tiêu, bỏ qua giữa chiêu, thua, đánh lại và thoát. Đối chiếu trên Android riêng trước khi kết luận về độ mượt. Không thay BattleEngine, data/, định dạng save hay thêm plugin. Tất cả tên tệp PNG nhắc trong tài liệu đều thuộc ảnh QA game mình trong gói bàn giao.
