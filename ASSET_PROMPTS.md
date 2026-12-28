# Bộ Prompt Tạo Hình Ảnh AI — Kỷ Nguyên Linh Chủ (Màn Hình Ngang 16:9)

Tài liệu này cung cấp đầy đủ **prompt tiếng Anh chuẩn** (dùng cho ChatGPT / DALL-E / Midjourney / Flux / Leonardo / Nano Banana) kèm **tên file và thư mục lưu chính xác** để game Godot 4 tự động nhận ảnh ngay khi thả vào thư mục ssets/.

## Phong cách mỹ thuật chung (Style Anchor)
```text
Stylized 2D mobile fantasy Idle RPG game art (AFK Arena / Summoners Era visual quality), crisp dark ink outlines, vibrant cel-shaded painterly rendering, warm gold and bronze ornate accents, dramatic rim lighting, high readability on 16:9 mobile screens, original fantasy design, no text, no watermark, no UI frame.
```

### Cách gắn ảnh vào game (tự động nhận, không cần sửa code)
- **Hình nền 16:9** (1920x1080 hoặc 1280x720 PNG) → lưu vào `assets/bg/<ten_file>.png`
- **41 Linh Tướng & Linh Chủ** (512x512 PNG nền trong suốt) → lưu vào `assets/portraits/<hero_id>.png`
- **24 Trang Bị 4 ô** (256x256 PNG nền trong suốt) → lưu vào `assets/equipment/<equip_id>.png`
- **8 Cổ Ngữ / Rune** (256x256 PNG nền trong suốt) → lưu vào `assets/runes/<rune_id>.png`
- **Biểu tượng Hệ / Tiền tệ / Rương** (256x256 PNG nền trong suốt) → lưu vào `assets/icons/<icon_name>.png`

---
## 1. Hình Nền 16:9 (`assets/bg/*.png` — 1920x1080 hoặc 1280x720 PNG)

### `town_lobby.png` — Sảnh Thị Trấn Đảo Trời Vân Khung
```text
Wide 16:9 fantasy sky-island floating town hub for a mobile idle RPG, majestic ancient stone citadel floating above golden sunset clouds, glowing mystic summoning altar in the north, tall arcane spire tower on the left, ancient stone colosseum arena on the right, cobblestone courtyard in the center, warm golden sunbeams, stylized 2D painterly game background, no UI, no text.
```

### `battle_arena.png` — Sân Đấu Đền Cổ 2.5D (5v5 Ngang)
```text
Wide 16:9 side-view 2.5D fantasy battle stage for a turn-based idle RPG, weathered ancient temple stone courtyard with glowing bronze rune circle in the center, ruined carved pillars and atmospheric mist in the background, clear flat floor on left and right for 5v5 heroes, dramatic dark fantasy lighting, stylized 2D painterly game art, no characters, no UI, no text.
```

### `tower_bg.png` — Nền Tháp Linh Giới (Dragon Tower)
```text
Wide 16:9 fantasy twilight sky background with a colossal ancient arcane spire tower rising on the left side through dramatic clouds, glowing teal and gold arched windows ascending floor by floor, floating spirit runes, darker atmospheric sky on right side for UI card, stylized 2D mobile RPG background art, no text.
```

### `arena_bg.png` — Nền Đấu Trường Cổ Đại
```text
Wide 16:9 grand ancient fantasy colosseum arena under fiery dusk sky, torch-lit stone arches, crimson and gold banners, dramatic spotlight beams onto sandstone combat ring, stylized 2D painterly mobile RPG art, no characters, no text.
```

### `summon_altar.png` — Nền Đài Triệu Hồi Linh Hồn
```text
Wide 16:9 mystical celestial summoning altar chamber at night, giant glowing golden and teal magic circle carved into dark obsidian stone floor on the left-center, floating spirit crystals and stardust beams descending from starry dome, stylized 2D mobile RPG background, no characters, no text.
```

### `elem_fire.png` — Nền Hệ Hỏa (Màn Chi Tiết Tướng)
```text
Wide 16:9 dramatic volcanic cavern sanctuary with glowing magma waterfalls, floating embers, warm obsidian pillars, dark center pedestal space for hero showcase, stylized 2D fantasy RPG backdrop, no characters, no text.
```

### `elem_water.png` — Nền Hệ Thủy (Màn Chi Tiết Tướng)
```text
Wide 16:9 sunken crystal water temple beneath bioluminescent ocean waves, glowing frost corals and cerulean light rays piercing water, tranquil stone platform in center, stylized 2D fantasy RPG backdrop, no characters, no text.
```

### `elem_wind.png` — Nền Hệ Phong (Màn Chi Tiết Tướng)
```text
Wide 16:9 high emerald mountain bamboo temple above swirling wind clouds, glowing jade wind currents and floating leaves, ancient stone circle in center, stylized 2D fantasy RPG backdrop, no characters, no text.
```

### `elem_earth.png` — Nền Hệ Địa (Màn Chi Tiết Tướng)
```text
Wide 16:9 ancient amber crystal canyon fortress, towering rune-carved monoliths glowing with golden earth energy, dusty sunbeams, stone pedestal in center, stylized 2D fantasy RPG backdrop, no characters, no text.
```

---
## 2. Nhân Vật Linh Chủ (Summoner) (`assets/portraits/`)

### `summoner_main.png` — Chân dung Linh Chủ (512x512 PNG nền trong suốt)
```text
Full-body stylized 2D mobile fantasy RPG hero character, young charismatic Spirit Lord Summoner wearing dark navy and ornate gold-trimmed mystical coat, holding an ancient jade-and-gold spirit staff surrounded by four tiny glowing elemental orbs (fire, wind, earth, water), heroic stance facing slightly right, crisp ink outlines, vibrant painterly cel-shading, isolated on transparent background, no text.
```

### `summoner_ult_cutin.png` — Ảnh Cut-in Tuyệt Kỹ Linh Chủ (1280x420 PNG)
```text
Dynamic anime-fantasy ultimate skill cut-in banner, dramatic close-up of the Spirit Lord Summoner raising a glowing golden spirit staff with fierce glowing cyan eyes, swirling elemental lightning and golden energy streaks across dark background, epic mobile RPG ultimate frame, no text.
```

---
## 3. Cổ Ngữ / Rune (`assets/runes/*.png` — 256x256 PNG nền trong suốt)

- **`rune_fire_atk.png`** (Cổ Ngữ Hỏa Viêm (Tăng ATK)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved obsidian hexagonal rune stone glowing with blazing crimson-orange flame sigil and golden cracks, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_water_hp.png`** (Cổ Ngữ Băng Tâm (Tăng HP)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved frost-sapphire hexagonal rune stone glowing with crystalline azure water wave sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_wind_spd.png`** (Cổ Ngữ Cuồng Phong (Tăng SPD)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved jade-emerald hexagonal rune stone glowing with swirling luminous turquoise wind sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_earth_def.png`** (Cổ Ngữ Huyền Thạch (Tăng DEF)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved ancient granite and gold hexagonal rune stone glowing with amber fortress shield sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_crit_rate.png`** (Cổ Ngữ Sát Phạt (Tăng Chí Mạng)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved dark-crimson diamond rune stone glowing with sharp scarlet crosshair blade sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_crit_dmg.png`** (Cổ Ngữ Cuồng Bạo (Tăng STCM)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved royal-purple hexagonal rune stone glowing with volatile violet lightning burst sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_lifesteal.png`** (Cổ Ngữ Huyết Hồn (Hút Máu)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved blood-ruby rune stone glowing with glowing magenta-crimson crescent soul sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`
- **`rune_shield.png`** (Cổ Ngữ Hộ Thuẫn (Tạo Khiên)):
  > `Stylized 2D mobile fantasy RPG game icon of a carved radiant-gold hexagonal rune stone glowing with protective celestial barrier sigil, ornate bronze rim, glowing magical aura, crisp ink outlines, centered on transparent background, 256x256, no text.`

---
## 4. 24 Trang Bị 4 Ô — 6 Bộ Set (`assets/equipment/*.png` — 256x256 PNG nền trong suốt)

- **`eq_weapon_r.png`** — Kiếm Thiết Linh [R • Bộ Thiết Linh]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy weapon blade or spear, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_armor_r.png`** — Giáp Bì Thạch [R • Bộ Thiết Linh]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy chestplate armor, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_helm_r.png`** — Mão Thanh Đồng [R • Bộ Thiết Linh]:
  > `Stylized 2D mobile fantasy RPG item icon of a ornate fantasy helmet or crown, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_boots_r.png`** — Hài Phong Bộ [R • Bộ Thiết Linh]:
  > `Stylized 2D mobile fantasy RPG item icon of a enchanted fantasy armored boots, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_weapon_r2.png`** — Đao Tinh Thiết [R • Bộ Tinh Thiết]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy weapon blade or spear, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_armor_r2.png`** — Giáp Tinh Thiết [R • Bộ Tinh Thiết]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy chestplate armor, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_helm_r2.png`** — Mão Tinh Thiết [R • Bộ Tinh Thiết]:
  > `Stylized 2D mobile fantasy RPG item icon of a ornate fantasy helmet or crown, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_boots_r2.png`** — Hài Truy Ảnh [R • Bộ Tinh Thiết]:
  > `Stylized 2D mobile fantasy RPG item icon of a enchanted fantasy armored boots, rare polished silver-blue iron, clean adventurer craftsmanship, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_weapon_sr.png`** — Xích Viêm Trường Thương [SR • Bộ Huyền Thạch]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy weapon blade or spear, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_armor_sr.png`** — Huyền Thạch Chiến Giáp [SR • Bộ Huyền Thạch]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy chestplate armor, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_helm_sr.png`** — Mão Nguyệt Ảnh [SR • Bộ Huyền Thạch]:
  > `Stylized 2D mobile fantasy RPG item icon of a ornate fantasy helmet or crown, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_boots_sr.png`** — Chiến Hài Truy Phong [SR • Bộ Huyền Thạch]:
  > `Stylized 2D mobile fantasy RPG item icon of a enchanted fantasy armored boots, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_weapon_sr2.png`** — Song Kiếm Băng Hỏa [SR • Bộ Băng Hỏa]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy weapon blade or spear, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_armor_sr2.png`** — Chiến Khải Băng Hỏa [SR • Bộ Băng Hỏa]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy chestplate armor, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_helm_sr2.png`** — Mão Băng Tinh [SR • Bộ Băng Hỏa]:
  > `Stylized 2D mobile fantasy RPG item icon of a ornate fantasy helmet or crown, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_boots_sr2.png`** — Hài Đạp Tuyết [SR • Bộ Băng Hỏa]:
  > `Stylized 2D mobile fantasy RPG item icon of a enchanted fantasy armored boots, epic glowing amethyst-purple runes, refined steel and bronze craft, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_weapon_ssr.png`** — Vân Khung Thần Kiếm [SSR • Bộ Vân Khung]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy weapon blade or spear, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_armor_ssr.png`** — Long Lân Hộ Giáp [SSR • Bộ Vân Khung]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy chestplate armor, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_helm_ssr.png`** — Vương Miện Tinh Tú [SSR • Bộ Vân Khung]:
  > `Stylized 2D mobile fantasy RPG item icon of a ornate fantasy helmet or crown, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_boots_ssr.png`** — Thần Hài Ngự Vân [SSR • Bộ Vân Khung]:
  > `Stylized 2D mobile fantasy RPG item icon of a enchanted fantasy armored boots, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_weapon_ssr2.png`** — Thái Cổ Linh Chủ Kiếm [SSR • Bộ Linh Chủ Chí Tôn]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy weapon blade or spear, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_armor_ssr2.png`** — Chí Tôn Thần Giáp [SSR • Bộ Linh Chủ Chí Tôn]:
  > `Stylized 2D mobile fantasy RPG item icon of a fantasy chestplate armor, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_helm_ssr2.png`** — Quan Miện Nguyên Sơ [SSR • Bộ Linh Chủ Chí Tôn]:
  > `Stylized 2D mobile fantasy RPG item icon of a ornate fantasy helmet or crown, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`
- **`eq_boots_ssr2.png`** — Thần Hài Phá Không [SSR • Bộ Linh Chủ Chí Tôn]:
  > `Stylized 2D mobile fantasy RPG item icon of a enchanted fantasy armored boots, legendary radiant golden aura, intricate mythical dragon-gold engravings, clean crisp outlines, vibrant painterly shading, centered on transparent background, 256x256, no text.`

---
## 5. Biểu Tượng Hệ, Tiền Tệ, Rương & Công Trình Thị Trấn (`assets/icons/*.png` — 256x256 PNG)

- **`elem_fire.png`** (Biểu tượng Hệ Hỏa):
  > `Circular bronze-rimmed mobile RPG emblem icon featuring a blazing crimson-gold phoenix flame, vibrant cel-shaded, transparent background, no text.`
- **`elem_wind.png`** (Biểu tượng Hệ Phong):
  > `Circular bronze-rimmed mobile RPG emblem icon featuring a swirling emerald-teal wind cyclone leaf, vibrant cel-shaded, transparent background, no text.`
- **`elem_earth.png`** (Biểu tượng Hệ Địa):
  > `Circular bronze-rimmed mobile RPG emblem icon featuring a glowing amber-brown crystalline mountain rock, vibrant cel-shaded, transparent background, no text.`
- **`elem_water.png`** (Biểu tượng Hệ Thủy):
  > `Circular bronze-rimmed mobile RPG emblem icon featuring a luminous sapphire-cyan tidal frost wave, vibrant cel-shaded, transparent background, no text.`
- **`currency_gold.png`** (Vàng):
  > `Mobile RPG icon of a shiny stack of embossed golden fantasy coins with sparkles, bold outlines, transparent background, no text.`
- **`currency_exp.png`** (Đá EXP):
  > `Mobile RPG icon of a glowing emerald-cyan spirit crystal shard radiating magic energy, bold outlines, transparent background, no text.`
- **`currency_gem.png`** (Ngọc Linh):
  > `Mobile RPG icon of a faceted radiant violet-magenta arcane diamond gem, sparkling highlights, transparent background, no text.`
- **`currency_ticket.png`** (Vé Triệu Hồi):
  > `Mobile RPG icon of an ornate golden summoning scroll tied with a glowing teal ribbon and wax seal, transparent background, no text.`
- **`idle_chest_closed.png`** (Rương Treo Máy (Đóng)):
  > `Mobile RPG icon of an ornate wooden and gold-trimmed fantasy treasure chest with glowing keyhole, warm lighting, transparent background, no text.`
- **`idle_chest_open.png`** (Rương Treo Máy (Đầy Quà)):
  > `Mobile RPG icon of an open ornate fantasy treasure chest overflowing with gold coins, purple gems, and radiant golden light beams, transparent background, no text.`
- **`ui_parchment_frame.png`** (Khung Giấy Da 9-Slice):
  > `Clean rectangular warm aged parchment panel frame with ornate dark-brown ink border and subtle gold corner flourishes for mobile fantasy RPG UI, flat front view, isolated on transparent background, no text.`

---
## 6. Toàn Bộ 41 Linh Tướng (`assets/portraits/<hero_id>.png` — 512x512 PNG nền trong suốt)

> Mẹo: Toàn bộ tướng nên để dáng **full-body quay nhẹ sang phải (facing slightly right)** trên **nền trong suốt PNG** để hiển thị khớp hoàn hảo trên Thẻ Tướng, Bệ Trưng Bày 3 cột và Sân Đấu 5v5 Ngang 16:9!

### 1. `hero_viem_long.png` — **Viêm Hoàng Kiệt** (*Hộ Vệ Xích Viêm* • SSR • FIRE • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Viêm Hoàng Kiệt - Hộ Vệ Xích Viêm'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, crimson-orange flame armor accents, glowing ember aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 2. `hero_anh_vu.png` — **Lâm Ảnh Vũ** (*Dạ Phong Kiếm Khách* • SSR • WIND • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Lâm Ảnh Vũ - Dạ Phong Kiếm Khách'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, emerald-jade flowing wind robes and feather accents, swirling green wind aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 3. `hero_thien_bang.png` — **Tuyết Dao Liên** (*Hàn Tinh Pháp Sư* • SSR • WATER • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Tuyết Dao Liên - Hàn Tinh Pháp Sư'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 4. `hero_thach_ve.png` — **Nham Cố Sơn** (*Thạch Đỉnh Trấn Quân* • SR • EARTH • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Nham Cố Sơn - Thạch Đỉnh Trấn Quân'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 5. `hero_lien_tiem.png` — **Phong Lệ Tiễn** (*Ưng Nhãn Xạ Thủ* • SR • WIND • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Phong Lệ Tiễn - Ưng Nhãn Xạ Thủ'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, emerald-jade flowing wind robes and feather accents, swirling green wind aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 6. `hero_linh_nguyet.png` — **Nguyệt Tâm Dao** (*Thủy Nguyệt Tế Tư* • SR • WATER • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Nguyệt Tâm Dao - Thủy Nguyệt Tế Tư'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 7. `hero_xich_phap.png` — **Hỏa Đan Nhi** (*Chu Tước Thuật Sĩ* • SR • FIRE • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hỏa Đan Nhi - Chu Tước Thuật Sĩ'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, crimson-orange flame armor accents, glowing ember aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 8. `hero_am_dinh.png` — **Độc Nham Đinh** (*Ẩn Thạch Sát Thủ* • R • EARTH • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Độc Nham Đinh - Ẩn Thạch Sát Thủ'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 9. `hero_hoa_cung.png` — **Xích Tiễn Minh** (*Hỏa Vũ Thiện Xạ* • R • FIRE • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Xích Tiễn Minh - Hỏa Vũ Thiện Xạ'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, crimson-orange flame armor accents, glowing ember aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 10. `hero_moc_linh.png` — **Thanh Phong Sứ** (*Phong Linh Dược Sư* • R • WIND • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Thanh Phong Sứ - Phong Linh Dược Sư'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, emerald-jade flowing wind robes and feather accents, swirling green wind aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 11. `hero_fire_04.png` — **Xích Linh Y** (*Viêm Mạng Tế Sư* • SR • FIRE • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Xích Linh Y - Viêm Mạng Tế Sư'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, crimson-orange flame armor accents, glowing ember aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 12. `hero_fire_05.png` — **Cửu Vĩ Viêm Cơ** (*Hồ Ly Thiên Hỏa* • SSR • FIRE • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Cửu Vĩ Viêm Cơ - Hồ Ly Thiên Hỏa'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, crimson-orange flame armor accents, glowing ember aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 13. `hero_fire_06.png` — **Huyết Ảnh Đao** (*Phá Giáp Sát Khách* • SR • FIRE • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Huyết Ảnh Đao - Phá Giáp Sát Khách'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, crimson-orange flame armor accents, glowing ember aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 14. `hero_fire_07.png` — **Nhật Quang Tế Tư** (*Thánh Hỏa Chiếu Diệu* • SSR • FIRE • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Nhật Quang Tế Tư - Thánh Hỏa Chiếu Diệu'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, crimson-orange flame armor accents, glowing ember aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 15. `hero_fire_08.png` — **Hỏa Chùy Thiết Vệ** (*Thợ Rèn Dung Nham* • SR • FIRE • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hỏa Chùy Thiết Vệ - Thợ Rèn Dung Nham'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, crimson-orange flame armor accents, glowing ember aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 16. `hero_fire_09.png` — **Tàn Hỏa Quỷ Ảnh** (*Ẩn Thân Hậu Tuyến* • R • FIRE • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Tàn Hỏa Quỷ Ảnh - Ẩn Thân Hậu Tuyến'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, crimson-orange flame armor accents, glowing ember aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 17. `hero_fire_10.png` — **Phần Thiên Xạ Thần** (*Liệt Tiễn Viễn Chinh* • SR • FIRE • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Phần Thiên Xạ Thần - Liệt Tiễn Viễn Chinh'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, crimson-orange flame armor accents, glowing ember aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 18. `hero_fire_11.png` — **Xích Vũ Thần Tiễn** (*Hỏa Phụng Xạ Vương* • SSR • FIRE • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Xích Vũ Thần Tiễn - Hỏa Phụng Xạ Vương'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, crimson-orange flame armor accents, glowing ember aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 19. `hero_water_03.png` — **Hải Yêu Đoạt Mệnh** (*Hải Vực Ám Ảnh* • R • WATER • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hải Yêu Đoạt Mệnh - Hải Vực Ám Ảnh'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 20. `hero_water_04.png` — **Băng Tiễn Sương Nhi** (*Sương Mù Cung Thủ* • R • WATER • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Băng Tiễn Sương Nhi - Sương Mù Cung Thủ'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 21. `hero_water_05.png` — **Vụ Ảnh Kiếm Cơ** (*Băng Sương Kiếm Thánh* • SSR • WATER • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Vụ Ảnh Kiếm Cơ - Băng Sương Kiếm Thánh'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 22. `hero_water_06.png` — **Thủy Liên Cổ Sư** (*Liên Kết Hải Triều* • SR • WATER • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Thủy Liên Cổ Sư - Liên Kết Hải Triều'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 23. `hero_water_07.png` — **Hàn Lôi Pháp Nữ** (*Băng Lôi Thuật Sĩ* • SR • WATER • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hàn Lôi Pháp Nữ - Băng Lôi Thuật Sĩ'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 24. `hero_water_08.png` — **Hải Long Trấn Quân** (*Kình Ngư Chiến Tướng* • SR • WATER • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hải Long Trấn Quân - Kình Ngư Chiến Tướng'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 25. `hero_water_09.png` — **Băng Thương Xạ Thủ** (*Liên Xạ Hàn Tinh* • R • WATER • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Băng Thương Xạ Thủ - Liên Xạ Hàn Tinh'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, sapphire-blue frost-crystal silk and ice armor accents, glowing water mist aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 26. `hero_wind_04.png` — **Cổ Mộc Hộ Vệ** (*Thiết Mộc Chiến Sĩ* • R • WIND • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Cổ Mộc Hộ Vệ - Thiết Mộc Chiến Sĩ'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, emerald-jade flowing wind robes and feather accents, swirling green wind aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 27. `hero_wind_05.png` — **Thanh Vân Pháp Sư** (*Linh Phong Đạo Sĩ* • SR • WIND • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Thanh Vân Pháp Sư - Linh Phong Đạo Sĩ'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, emerald-jade flowing wind robes and feather accents, swirling green wind aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 28. `hero_wind_06.png` — **Độc Điệp Linh Nữ** (*Bướm Độc Rừng Sâu* • R • WIND • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Độc Điệp Linh Nữ - Bướm Độc Rừng Sâu'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, emerald-jade flowing wind robes and feather accents, swirling green wind aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 29. `hero_wind_07.png` — **Cổ Thụ Hiền Giả** (*Đại Thụ Thủ Hộ* • SR • WIND • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Cổ Thụ Hiền Giả - Đại Thụ Thủ Hộ'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, emerald-jade flowing wind robes and feather accents, swirling green wind aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 30. `hero_wind_08.png` — **Lục Ảnh Độc Khách** (*Thảo Nguyên Ám Sát* • SR • WIND • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Lục Ảnh Độc Khách - Thảo Nguyên Ám Sát'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, emerald-jade flowing wind robes and feather accents, swirling green wind aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 31. `hero_wind_09.png` — **Lâm Vương Thần Thú** (*Chúa Tể Rừng Già* • SSR • WIND • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Lâm Vương Thần Thú - Chúa Tể Rừng Già'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, emerald-jade flowing wind robes and feather accents, swirling green wind aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 32. `hero_wind_10.png` — **Thanh Long Cung Hậu** (*Long Huyết Thần Xạ* • SSR • WIND • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Thanh Long Cung Hậu - Long Huyết Thần Xạ'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, emerald-jade flowing wind robes and feather accents, swirling green wind aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 33. `hero_earth_03.png` — **Địa Mẫu Linh Sư** (*Đại Địa Thủ Hộ* • SR • EARTH • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Địa Mẫu Linh Sư - Đại Địa Thủ Hộ'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 34. `hero_earth_04.png` — **Thạch Xà Yêu Hậu** (*Hóa Đá Pháp Sư* • SR • EARTH • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Thạch Xà Yêu Hậu - Hóa Đá Pháp Sư'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 35. `hero_earth_05.png` — **Nham Nỏ Liệt Chiến** (*Trọng Nỏ Hậu Tuyến* • R • EARTH • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Nham Nỏ Liệt Chiến - Trọng Nỏ Hậu Tuyến'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 36. `hero_earth_06.png` — **Hắc Thạch Dược Tế** (*Độc Dược Địa Cung* • R • EARTH • PRIEST)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hắc Thạch Dược Tế - Độc Dược Địa Cung'), serene radiant fantasy spirit priest holding a sacred luminous lantern-staff with healing aura, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 37. `hero_earth_07.png` — **Huyền Thạch Xạ Sĩ** (*Bất Tử Thạch Cung* • R • EARTH • ARCHER)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Huyền Thạch Xạ Sĩ - Bất Tử Thạch Cung'), sharp-eyed fantasy archer drawing an ornate elemental longbow with glowing energy arrow, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, clean stylized R tier adventurer design, crisp practical fantasy gear, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 38. `hero_earth_08.png` — **U Minh Đoạt Phách** (*Phán Quan Địa Giới* • SSR • EARTH • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('U Minh Đoạt Phách - Phán Quan Địa Giới'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 39. `hero_earth_09.png` — **Thạch Quỷ Khải Giáp** (*Thiết Giáp Nham Vương* • SR • EARTH • WARRIOR)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Thạch Quỷ Khải Giáp - Thiết Giáp Nham Vương'), heroic frontline warrior wielding a massive greatblade and heavy runic shield, armored stance, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, epic SR tier detail, refined decorated armor and glowing weapon, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 40. `hero_earth_10.png` — **Vô Ảnh Địa Kiếm** (*Thiên Ma Kiếm Tôn* • SSR • EARTH • ASSASSIN)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Vô Ảnh Địa Kiếm - Thiên Ma Kiếm Tôn'), agile masked fantasy assassin wielding glowing twin daggers in a swift dynamic stance, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```

### 41. `hero_earth_11.png` — **Hắc Nham Linh Chủ** (*Chúa Tể Hắc Thạch* • SSR • EARTH • MAGE)
```text
Stylized 2D mobile fantasy Idle RPG full-body character illustration of an original hero inspired by Eastern-Western dark fantasy ('Hắc Nham Linh Chủ - Chúa Tể Hắc Thạch'), mystical fantasy archmage levitating slightly while channeling elemental magic from an ornate crystal staff, obsidian-amber runic stone armor and gold trim, glowing earth crystal aura, mythic SSR tier elegance, intricate ornate gold details, radiant halo energy, facing slightly right, bold crisp ink outlines, vibrant painterly cel-shading, dramatic rim lighting, isolated on clean transparent background, 512x512, no text, no watermark.
```
