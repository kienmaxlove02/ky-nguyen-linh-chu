# GÓI PROMPT RENDER HÌNH ẢNH HD 1024×1024 BẰNG CHATGPT — KỶ NGUYÊN LINH CHỦ

> **Mục tiêu**: Dùng ChatGPT Desktop (`gpt-image-1` / DALL-E HD) trên máy bạn để render bộ **VFX chiêu thức sắc nét 1024×1024** và **hoạt ảnh hành động nhân vật (`attack`, `cast`, `hurt`) 1024×1024** cho game **Kỷ Nguyên Linh Chủ** (Godot 4.8, màn ngang 16:9, phong cách Tiên Hiệp Fantasy kiểu Summoners Era).
>
> **Cách bàn giao cực gọn**: Sau khi render xong (từng phần hoặc toàn bộ), bạn chỉ cần đặt ảnh đúng **tên file** dưới đây vào 1 thư mục hoặc nén `.zip` rồi gửi đường dẫn lại — Antigravity sẽ tự kiểm tra kích thước, khử viền nền trong suốt (nếu cần), chép đúng thư mục `assets/`, chạy `--import` trên Godot 4.8 và kiểm thử trong trận.

---

## QUY TẮC BẮT BUỘC KHI DÁN VÀO CHATGPT

1. **Với VFX (`assets/vfx/*.png`)**:
   - Kích thước: **1024×1024** (vuông 1:1).
   - Nền: **ĐEN THUẦN `#000000`** (pure pitch-black background), **trắng/xám sáng rực** (hoặc màu rực theo hướng dẫn từng file), không có khung, không chữ, không mặt đất.
   - Godot dùng shader **Additive (`Add`)** để nền đen tự biến thành trong suốt và phát sáng sắc nét.
2. **Với Hoạt Ảnh Nhân Vật (`assets/sprites/*.png` và `assets/poses/*.png`)**:
   - **QUAN TRỌNG NHẤT**: Mỗi lần render 1 tướng, **KÉO THẢ đính kèm ảnh gốc** `assets/portraits/<hero_id>.png` vào khung chat ChatGPT cùng prompt để giữ **100% đúng khuôn mặt, tóc, giáp, màu sắc và vũ khí**.
   - Kích thước: **1024×1024** (vuông 1:1), **toàn thân từ đầu tới chân** (có khoảng hở 6–8% các mép, không bị cắt mũi kiếm/đỉnh đầu/bàn chân).
   - Hướng đứng: **LUÔN QUAY MẶT & RA ĐÒN SANG PHẢI (facing RIGHT)**.
   - Nền: **NỀN TRONG SUỐT (transparent background PNG)**. *(Nếu ChatGPT xuất nền đặc, yêu cầu nền phẳng `#FF00FF` thuần để script tách nền tự động sạch tuyệt đối).*

---

## GÓI 1 — 8 VFX CỐT LÕI HD 1024×1024 (`assets/vfx/`)
*(Ưu tiên làm trước — nâng độ sắc nét của MỌI đòn đánh thường & tuyệt kỹ trong game!)*

### 1. `assets/vfx/slash.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a razor-sharp sweeping crescent sword slash arc with energetic light streaks and glowing white-silver core trails, curved dynamically to the right. Painted white and luminous light-gray energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp anime fantasy game VFX style, centered with generous margin, no character, no text, no frame, no floor.
```

### 2. `assets/vfx/arrow.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a sleek luminous energy arrow flying straight to the right (+X direction), featuring a sharp glowing arrowhead, blazing comet-like feather trails, and crisp light streaks. Pure luminous white and bright silver-gray energy strictly on a pure solid pitch-black #000000 background for additive blending. High-detail Xianxia fantasy game VFX, centered horizontally, no text, no frame.
```

### 3. `assets/vfx/orb.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a radiant swirling arcane magic energy orb with orbiting spirit runes, intense white core, and soft glowing aura rings around it. Pure luminous white and silver-gray energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp 2D fantasy RPG skill projectile, centered, no text, no frame.
```

### 4. `assets/vfx/impact.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: an explosive high-impact star hit flash burst with sharp radiating light spikes, shockwave flash ring, and flying bright spark shards. Pure luminous white and bright gray energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp anime RPG combat hit effect, centered, no text, no frame.
```

### 5. `assets/vfx/ring.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: an intricate circular shockwave energy ring with delicate Xianxia arcane rune patterns etched along its glowing perimeter and radiating light ripples. Pure luminous white and bright silver-gray strictly on a pure solid pitch-black #000000 background for additive blending. Centered top-down circle, no text, no frame.
```

### 6. `assets/vfx/beam.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a powerful horizontal laser-like spirit energy beam stretching left-to-right across the center with a blinding white core, spiraling lightning filaments, and feathered glowing edges. Pure luminous white and bright gray strictly on a pure solid pitch-black #000000 background for additive blending. No text, no frame.
```

### 7. `assets/vfx/spark.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a crisp 4-point diamond star glint flare with delicate diagonal light rays and sparkling stardust particles around the core. Pure luminous white and bright silver strictly on a pure solid pitch-black #000000 background for additive blending. Centered, no text, no frame.
```

### 8. `assets/vfx/smoke.png`
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a stylized painted puff of ethereal spirit smoke and swirling cloud wisps radiating softly from center, crisp fantasy game brush style. Soft white and light-gray wisps strictly on a pure solid pitch-black #000000 background for additive blending. Centered with soft fade before edges, no text, no frame.
```

---

## GÓI 2 — 8 VFX TUYỆT KỸ ĐẶC TRƯNG 4 HỆ & 5 NGHỀ (`assets/vfx/`)
*(Code game đã nối sẵn tự động — cứ bỏ file vào `assets/vfx/` là tự kích hoạt hiệu ứng cực cháy trong trận!)*

### 9. `assets/vfx/vfx_slash_x.png` *(Sát Thủ song kiếm chém chữ X)*
```text
Create a high-definition 1024x1024 2D mobile RPG VFX sprite: a dramatic cross-shaped X twin-dagger slash burst with two intersecting razor-sharp glowing blades of light and fierce spark trails. Pure luminous white and bright silver-gray energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp anime fantasy style, centered, no character, no text.
```

### 10. `assets/vfx/vfx_fire_phoenix.png` *(Tuyệt kỹ hệ Hỏa — Phượng Hoàng / Thiên Thạch Lửa)*
```text
Create a high-definition 1024x1024 2D mobile RPG ultimate skill VFX: an explosive fiery phoenix wing & meteor flame burst radiating fierce stylized crimson-gold flames, blazing feathers, and glowing embers. Rich luminous fire energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp Xianxia fantasy art style, centered, no text, no frame.
```

### 11. `assets/vfx/vfx_wind_tornado.png` *(Tuyệt kỹ hệ Phong — Lốc Xoáy Kiếm Khí)*
```text
Create a high-definition 1024x1024 2D mobile RPG ultimate skill VFX: a fierce vertical swirling emerald-cyan wind tornado cyclone wrapped with razor-sharp crescent wind blades and glowing spirit leaves. Luminous wind energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp Xianxia fantasy style, centered, no text, no frame.
```

### 12. `assets/vfx/vfx_earth_spikes.png` *(Tuyệt kỹ hệ Địa — Gai Nham Thạch & Chấn Địa)*
```text
Create a high-definition 1024x1024 2D mobile RPG ultimate skill VFX: jagged crystalline golden-amber stone spikes erupting upward from a glowing cracked seismic burst with luminous magma veins and flying rock shards. Bright amber-gold energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp Xianxia fantasy style, centered, no text, no frame.
```

### 13. `assets/vfx/vfx_water_ice.png` *(Tuyệt kỹ hệ Thủy — Tinh Thể Băng Tuyết & Sóng Thần)*
```text
Create a high-definition 1024x1024 2D mobile RPG ultimate skill VFX: razor-sharp faceted sapphire ice crystals and swirling glacial frost waves exploding outward with luminous cyan snowflakes and mist. Radiant ice-blue energy strictly on a pure solid pitch-black #000000 background for additive blending. Crisp Xianxia fantasy style, centered, no text, no frame.
```

### 14. `assets/vfx/vfx_holy_pillar.png` *(Tuyệt kỹ Mục Sư — Cột Quang Minh Hồi Máu & Ban Phúc)*
```text
Create a high-definition 1024x1024 2D mobile RPG healing skill VFX: a majestic vertical descending beam of divine golden-jade light with floating sacred lotus petals, soft angelic sparkles, and a glowing halo ring at the base. Luminous energy strictly on a pure solid pitch-black #000000 background for additive blending. Centered, no text, no frame.
```

### 15. `assets/vfx/vfx_magic_circle.png` *(Pháp Trận Tiên Hiệp dưới chân tướng khi tụ Nộ / tung chiêu)*
```text
Create a high-definition 1024x1024 2D mobile RPG VFX: an ornate circular Chinese Xianxia celestial magic array (bagua & sacred arcane geometry, intricate concentric glowing rings and mystical runes). Pure luminous white and bright gold strictly on a pure solid pitch-black #000000 background for additive blending. Perfectly flat top-down view, centered, no text, no frame.
```

### 16. `assets/vfx/vfx_shield_dome.png` *(Hào Quang Khiên Pha Lê bao quanh tướng)*
```text
Create a high-definition 1024x1024 2D mobile RPG buff VFX: a translucent hexagonal crystalline barrier sphere dome glowing with bright cyan-white energy edges and delicate arcane shield runes. Luminous energy strictly on a pure solid pitch-black #000000 background for additive blending. Centered circular dome, no character, no text.
```

---

## GÓI 3 — HOẠT ẢNH 5 TƯỚNG KHỞI ĐẦU (ĐỦ 5 NGHỀ, 1024×1024 NỀN TRONG SUỐT)

> **Nhắc lại**: Với mỗi tướng, **đính kèm file ảnh gốc** từ `assets/portraits/<hero_id>.png` rồi dán prompt tương ứng.
> - Lưu file tư thế đánh vào: `assets/sprites/<hero_id>_attack.png`
> - Lưu file tư thế tung chiêu vào: `assets/poses/<hero_id>_cast.png`
> - Lưu file tư thế trúng đòn (tùy chọn) vào: `assets/sprites/<hero_id>_hurt.png`

### Template dùng chung cho `_hurt.png` *(dùng cho bất kỳ tướng nào khi đính kèm ảnh gốc)*:
```text
Using the attached character reference image, render the EXACT same character (identical face, hairstyle, armor, weapon, colors, and painterly 2D Xianxia RPG art style) in a dynamic hit-recoil / hurt stagger pose: leaning backward defensively to the left, bracing against an incoming impact, robe/hair swept back, slight grimace. Full body head-to-toe inside a 1024x1024 square canvas with margin, facing RIGHT, transparent PNG background (no floor, no scenery, no text, no frame, no shadow).
```

### 1. `hero_thach_ve` — Nham Cố Sơn (Chiến Binh • Địa • SR)
- **Ảnh tham chiếu đính kèm**: `assets/portraits/hero_thach_ve.png`
- **`assets/sprites/hero_thach_ve_attack.png`**:
```text
Using the attached reference of Nham Cố Sơn, render the EXACT same armored Earth Warrior (identical face, beard, obsidian-gold armor, massive greatsword, heavy shield, painterly 2D Xianxia RPG art style) in a powerful forward-lunging greatsword cleave attack pose facing RIGHT: body leaning aggressively right mid-swing, shield braced forward, golden earth sparks trailing the sword edge. Full body head-to-toe inside 1024x1024 canvas with clean margin, transparent PNG background, no floor, no scenery, no text, no frame.
```
- **`assets/poses/hero_thach_ve_cast.png`** *(Tuyệt kỹ: Địa Chấn Hộ Thuẫn)*:
```text
Using the attached reference of Nham Cố Sơn, render the EXACT same armored Earth Warrior in an epic ultimate skill casting pose facing RIGHT: slamming his giant shield down while raising his blazing golden-obsidian greatsword skyward, amber stone aura erupting around his shoulders. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```

### 2. `hero_am_dinh` — Độc Nham Đinh (Sát Thủ • Địa • R)
- **Ảnh tham chiếu đính kèm**: `assets/portraits/hero_am_dinh.png`
- **`assets/sprites/hero_am_dinh_attack.png`**:
```text
Using the attached reference of Độc Nham Đinh, render the EXACT same nimble Earth Assassin (identical face, silver hair, obsidian-gold rogue outfit, dual amber crystal daggers, painterly 2D Xianxia RPG art style) in a lightning-fast low crouched dash pose facing RIGHT, lunging forward slashing both daggers in a deadly X-cross strike. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```
- **`assets/poses/hero_am_dinh_cast.png`** *(Tuyệt kỹ: Toái Thạch Đột Kích)*:
```text
Using the attached reference of Độc Nham Đinh, render the EXACT same Earth Assassin in a dramatic mid-air acrobatic assassin ultimate pose facing RIGHT, body coiled for a lethal diving strike with both daggers blazing with amber crystal energy. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```

### 3. `hero_hoa_cung` — Xích Tiễn Minh (Cung Thủ • Hỏa • R)
- **Ảnh tham chiếu đính kèm**: `assets/portraits/hero_hoa_cung.png`
- **`assets/sprites/hero_hoa_cung_attack.png`**:
```text
Using the attached reference of Xích Tiễn Minh, render the EXACT same Fire Archer (identical face, crimson-gold Xianxia archer armor, quiver, flame bow, painterly 2D Xianxia RPG art style) in a dynamic combat shooting pose facing RIGHT: leaning forward, bowstring drawn to full tension aiming right with a blazing fire arrow glowing intensely. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```
- **`assets/poses/hero_hoa_cung_cast.png`** *(Tuyệt kỹ: Hỏa Vũ Xuyên Tâm)*:
```text
Using the attached reference of Xích Tiễn Minh, render the EXACT same Fire Archer in an epic leaping ultimate skill pose facing RIGHT, hovering mid-leap aiming his flame bow diagonally upward/right with three blazing fire-phoenix arrows nocked at once. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```

### 4. `hero_xich_phap` — Hỏa Đan Nhi (Pháp Sư • Hỏa • SR)
- **Ảnh tham chiếu đính kèm**: `assets/portraits/hero_xich_phap.png`
- **`assets/sprites/hero_xich_phap_attack.png`**:
```text
Using the attached reference of Hỏa Đan Nhi, render the EXACT same Vermilion Bird Fire Mage (identical face, hair ornaments, crimson-gold flowing dress, ornate phoenix staff, painterly 2D Xianxia RPG art style) in a graceful spellcasting attack pose facing RIGHT: stepping forward sweeping her phoenix staff right to launch a bright vermilion fire orb from the tip. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```
- **`assets/poses/hero_xich_phap_cast.png`** *(Tuyệt kỹ: Phượng Hỏa Phần Thiên)*:
```text
Using the attached reference of Hỏa Đan Nhi, render the EXACT same Vermilion Bird Fire Mage in a breathtaking floating ultimate skill pose facing RIGHT: robes billowing dramatically, raising her phoenix staff high with radiant fiery vermilion wings unfolding behind her. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```

### 5. `hero_moc_linh` — Thanh Phong Sứ (Mục Sư • Phong • R)
- **Ảnh tham chiếu đính kèm**: `assets/portraits/hero_moc_linh.png`
- **`assets/sprites/hero_moc_linh_attack.png`**:
```text
Using the attached reference of Thanh Phong Sứ, render the EXACT same emerald Wind Priest (identical face, emerald-white flowing Xianxia robes, jade spirit staff/flute, painterly 2D Xianxia RPG art style) in a graceful combat casting pose facing RIGHT: leaning forward sweeping her jade staff to send luminous emerald wind ribbons forward. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```
- **`assets/poses/hero_moc_linh_cast.png`** *(Tuyệt kỹ: Linh Phong Khởi Tử)*:
```text
Using the attached reference of Thanh Phong Sứ, render the EXACT same Wind Priest in a serene floating ultimate blessing pose facing RIGHT: robes swirling weightlessly, holding her jade spirit staff aloft channeling radiant emerald-gold healing breeze and floating petals. Full body head-to-toe inside 1024x1024 canvas with margin, transparent PNG background, no floor, no scenery, no text, no frame.
```

---

## GÓI 4 — HOẠT ẢNH 12 TƯỚNG SSR (1024×1024 NỀN TRONG SUỐT)

*(Cả 12 SSR đã có ảnh `_cast.png` `512×512` trong `assets/poses/`; bạn ưu tiên render 12 file **`assets/sprites/<hero_id>_attack.png`** trước để mỗi SSR có hành động đánh thường cực khác biệt, rồi nâng cấp `_cast.png` lên `1024×1024` nếu muốn!)*

| # | `hero_id` | Tên Tướng | Hệ / Nghề | Ảnh tham chiếu đính kèm | Mô tả động tác cho `_attack.png` (dán vào template dưới) |
|---|---|---|---|---|---|
| 1 | `hero_viem_long` | Viêm Hoàng Kiệt | Hỏa • Chiến Binh | `assets/portraits/hero_viem_long.png` | Heavy forward-lunging crimson dragon-blade cleave facing RIGHT, flame trails erupting from the greatsword |
| 2 | `hero_anh_vu` | Lâm Ảnh Vũ | Phong • Sát Thủ | `assets/portraits/hero_anh_vu.png` | Razor-fast low horizontal wind-katana blink slash facing RIGHT, bamboo-wind gusts trailing the blade |
| 3 | `hero_thien_bang` | Tuyết Dao Liên | Thủy • Pháp Sư | `assets/portraits/hero_thien_bang.png` | Floating forward spellcast sweep facing RIGHT, projecting jagged glowing sapphire ice lances from her hand/staff |
| 4 | `hero_fire_05` | Cửu Vĩ Viêm Cơ | Hỏa • Mục Sư | `assets/portraits/hero_fire_05.png` | Nine-tailed fire fox spirit leaning forward gracefully facing RIGHT, launching a blooming crimson lotus fireball while tails flare |
| 5 | `hero_fire_07` | Nhật Quang Tế Tư | Hỏa • Mục Sư | `assets/portraits/hero_fire_07.png` | Sun High Priest thrusting solar scepter forward facing RIGHT, releasing a radiant golden sunbeam pulse |
| 6 | `hero_fire_11` | Xích Vũ Thần Tiễn | Hỏa • Cung Thủ | `assets/portraits/hero_fire_11.png` | Phoenix Archer leaning forward drawing grand crimson-gold bow to full draw facing RIGHT with a blazing phoenix feather arrow |
| 7 | `hero_water_05` | Vụ Ảnh Kiếm Cơ | Thủy • Sát Thủ | `assets/portraits/hero_water_05.png` | Glacial Mist Swordmistress darting forward in a rapid double-blade frost thrust facing RIGHT with icy mist ribbons |
| 8 | `hero_wind_09` | Lâm Vương Thần Thú | Phong • Chiến Binh | `assets/portraits/hero_wind_09.png` | Forest Guardian Beast Warrior charging forward facing RIGHT delivering a ferocious emerald-clawed antler slam |
| 9 | `hero_wind_10` | Thanh Long Cung Hậu | Phong • Cung Thủ | `assets/portraits/hero_wind_10.png` | Azure Dragon Archer Empress leaning forward drawing jade dragon bow facing RIGHT firing a spiraling dragon-wind arrow |
| 10 | `hero_earth_08` | U Minh Đoạt Phách | Địa • Sát Thủ | `assets/portraits/hero_earth_08.png` | Underworld Judge Assassin sweeping giant obsidian-amber spirit scythe forward in a wide reaping slash facing RIGHT |
| 11 | `hero_earth_10` | Vô Ảnh Địa Kiếm | Địa • Sát Thủ | `assets/portraits/hero_earth_10.png` | Shadow Earth Swordmaster lunging forward in a piercing thrust facing RIGHT with twin phantom dark-gold blades |
| 12 | `hero_earth_11` | Hắc Nham Linh Chủ | Địa • Pháp Sư | `assets/portraits/hero_earth_11.png` | Obsidian Dark-Stone Archmage raising clawed hand & staff forward facing RIGHT summoning a swirling dark-amber gravity orb |

### Template nhanh cho 12 SSR `_attack.png` *(đính kèm ảnh gốc + thay `<MÔ TẢ ĐỘNG TÁC>` từ bảng trên)*:
```text
Using the attached character reference image, render the EXACT same character (keep identical face, hairstyle, armor, outfit colors, weapon, and painterly 2D Chinese Xianxia RPG art style) performing this combat attack pose: <MÔ TẢ ĐỘNG TÁC>. Full body head-to-toe clearly inside a 1024x1024 square canvas with 8% margin around all edges, facing RIGHT, transparent PNG background (no floor, no scenery, no text, no frame, no cast shadow).
```

---

## GÓI 5 — NÂNG CẤP 12 ẢNH TUYỆT KỸ / CUT-IN SSR HD 1024×1024 (`assets/poses/<hero_id>_cast.png`)

*(Thay thế 12 file `assets/poses/*_cast.png` cũ `512×512` bằng bản HD `1024×1024` sắc nét — vừa hiển thị trong khung Cut-in Tuyệt Kỹ SSR, vừa hiển thị trực tiếp trên sân đấu khi tướng tung chiêu!)*

| # | File đích (`assets/poses/`) | Tên Tướng | Tuyệt Kỹ | Ảnh tham chiếu (`assets/portraits/`) | Mô tả động tác tuyệt kỹ cho `_cast.png` |
|---|---|---|---|---|---|
| 1 | `hero_viem_long_cast.png` | Viêm Hoàng Kiệt | Liệt Hỏa Trảm | `hero_viem_long.png` | Epic ultimate pose facing RIGHT: rearing back mid-air raising his massive crimson dragon greatsword high overhead as blazing dragon-fire spirals intensely around the blade and shoulders |
| 2 | `hero_anh_vu_cast.png` | Lâm Ảnh Vũ | Bão Ảnh Đoạt Hồn | `hero_anh_vu.png` | Epic ultimate pose facing RIGHT: crouching weightlessly mid-air drawing his wind-katana in an explosive iaijutsu stance surrounded by swirling emerald-cyan phantom wind rings and bamboo petals |
| 3 | `hero_thien_bang_cast.png` | Tuyết Dao Liên | Hàn Tinh Lạc Vũ | `hero_thien_bang.png` | Epic ultimate pose facing RIGHT: levitating gracefully with flowing frost robes billowing outward, raising her crystal staff high to summon radiant sapphire ice stars and glacial mist behind her |
| 4 | `hero_fire_05_cast.png` | Cửu Vĩ Viêm Cơ | Cửu Hỏa Liên Hoa | `hero_fire_05.png` | Epic ultimate pose facing RIGHT: floating majestically with all nine fiery fox tails fanned out in full blazing glory, hands cradling a radiant blooming crimson-gold fire lotus |
| 5 | `hero_fire_07_cast.png` | Nhật Quang Tế Tư | Dương Viêm Cổ Vũ | `hero_fire_07.png` | Epic ultimate pose facing RIGHT: hovering serenely with golden solar robes flaring, raising his radiant sun scepter skyward with a blazing celestial solar halo wheel unfolding behind his shoulders |
| 6 | `hero_fire_11_cast.png` | Xích Vũ Thần Tiễn | Phượng Vũ Chấn Thiên | `hero_fire_11.png` | Epic ultimate pose facing RIGHT: soaring mid-leap aiming his crimson-gold bow diagonally upward-right at full draw, nocking a dazzling blazing phoenix-wing arrow with fiery feathers erupting around him |
| 7 | `hero_water_05_cast.png` | Vụ Ảnh Kiếm Cơ | Sương Nhận Phá Giáp | `hero_water_05.png` | Epic ultimate pose facing RIGHT: darting mid-air in a razor-sharp crossed dual-blade frost guard stance, swirling glacial ice mist and crystalline sword-qi arcs erupting around her blades |
| 8 | `hero_wind_09_cast.png` | Lâm Vương Thần Thú | Sừng Rừng Trấn Áp | `hero_wind_09.png` | Epic ultimate pose facing RIGHT: roaring fiercely while rearing up with massive jade-glowing forest antlers and emerald beast-spirit aura bursting violently around his armored frame |
| 9 | `hero_wind_10_cast.png` | Thanh Long Cung Hậu | Long Hống Trấn Uy | `hero_wind_10.png` | Epic ultimate pose facing RIGHT: levitating regally drawing her ornate jade dragon bow skyward-right as a coiled luminous azure spirit dragon winds powerfully around the arrow and bow |
| 10 | `hero_earth_08_cast.png` | U Minh Đoạt Phách | Lưỡi Hái Kết Liễu | `hero_earth_08.png` | Epic ultimate pose facing RIGHT: floating ominously with dark underworld cloak billowing, sweeping his giant obsidian-amber soul scythe high overhead charged with crackling golden-shadow spirit runes |
| 11 | `hero_earth_10_cast.png` | Vô Ảnh Địa Kiếm | Đoạn Hồn Nhất Kiếm | `hero_earth_10.png` | Epic ultimate pose facing RIGHT: coiled mid-air in a lethal converging dual-sword ultimate stance, twin dark-gold phantom blades glowing intensely with earth-gold rune energy |
| 12 | `hero_earth_11_cast.png` | Hắc Nham Linh Chủ | Hắc Nham Hấp Hồn | `hero_earth_11.png` | Epic ultimate pose facing RIGHT: levitating menacingly with robes floating upward, both clawed hands and obsidian staff channeling a fierce swirling dark-amber soul vortex around him |

### Template nhanh cho 12 SSR `_cast.png` *(đính kèm ảnh gốc + thay `<MÔ TẢ ĐỘNG TÁC>` từ bảng trên)*:
```text
Using the attached character reference image, render the EXACT same character (keep identical face, hairstyle, armor, outfit colors, weapon, and painterly 2D Chinese Xianxia RPG art style) performing this epic ultimate skill casting pose: <MÔ TẢ ĐỘNG TÁC>. Full body head-to-toe clearly inside a 1024x1024 square canvas with 8% margin around all edges, facing RIGHT, transparent PNG background (no floor, no scenery, no text, no frame, no cast shadow).
```

---

## CÁCH GỬI ẢNH ĐỂ ANTIGRAVITY TÍCH HỢP TỰ ĐỘNG

1. Render xong nhóm nào (ví dụ xong Gói 1 + Gói 2 VFX, hoặc xong 5 tướng Gói 3), lưu ảnh đúng tên file (ví dụ `slash.png`, `vfx_fire_phoenix.png`, `hero_thach_ve_attack.png`, `hero_viem_long_attack.png`...) vào một thư mục trên máy bạn (ví dụ `D:\ChatGPT_Assets\`) hoặc nén `.zip`.
2. Nhắn cho tôi đường dẫn thư mục hoặc gửi file `.zip` — tôi sẽ:
   - Kiểm tra & chuẩn hóa độ nét `1024×1024` (tự động tách nền sạch viền nếu ChatGPT xuất nền đặc),
   - Đặt vào đúng `assets/vfx/`, `assets/sprites/`, `assets/poses/`,
   - Chạy `Godot --import` và chụp ảnh trong trận kiểm chứng 0 lỗi ngay!
