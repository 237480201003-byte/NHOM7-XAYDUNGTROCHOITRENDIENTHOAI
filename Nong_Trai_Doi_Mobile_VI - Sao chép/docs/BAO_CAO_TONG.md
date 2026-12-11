# BÁO CÁO TỔNG — Nông trại đôi (M2 → M9)

Game co-op nông trại 2 người theo `AI_BUILD_SPEC_farm_coop_godot.md`.
Tất cả milestone từ M2 đến M9 đã hoàn thành và được kiểm thử tự động headless
(Godot 4.7.2, script `extends SceneTree` chạy `--headless`).

## Milestone M2: Chu kỳ ngày + công cụ

### Đã làm
- `world/day_cycle.gd`: ngày/đêm 240s, CanvasModulate sáng/tối, ngủ qua ngày, mưa tự tưới, tăng trưởng cây theo ngày (chỉ ô đã tưới), lịch 30 ngày/tháng.
- `world/world_tilemap/world_tilemap.gd` + `soil_data.gd`: cuốc (`till`), tưới (`water`), thu hoạch (`harvest_crop`), tile đất khô/ướt, `crop_ids`.
- `player/clicking_player.gd`: 4 công cụ (cuốc/gieo/tưới/thu hoạch) đổi bằng T/Y hoặc chuột.
- `world/world_save.gd`: lưu/tải JSON đầy đủ (lịch, kho, đất, cây, vật).
- Hotbar hiển thị số lượng nông sản + tiền.
### Cách chạy thử
1. Chạy game: cuốc (F/chuột) → gieo (E) → tưới (G) → ngủ → cây lớn → thu hoạch (H).
2. Test tự động: `test_m2.gd` (đã xóa) — 19/19 PASS.
### File thay đổi / tạo mới
- Tạo: `world/day_cycle.gd`, `world/world_save.gd`
- Sửa: `world/world_tilemap/world_tilemap.gd`, `world/world_tilemap/soil_data.gd`, `player/clicking_player.gd`, `ui/inventories/hot_bar.gd`, `world/world.tscn`

## Milestone M3: Động vật

### Đã làm
- `animals/farm_animal.gd`: gà/bò/cừu/mèo/chó, state machine (đi dạo, ăn, ngủ, theo), cho ăn/thu sản phẩm/vuốt ve, thân thiết, sản phẩm theo ngày (trứng 1 ngày, sữa 2, len 3), lưu/tải.
- `world/emote_bubble.gd`: bong bóng cảm xúc nổi lên.
### Cách chạy thử
1. Đến gần con vật, bấm R (P1) / I (P2) hoặc nút "Nuôi": cho ăn → qua ngày → thu sản phẩm.
2. Test tự động: `test_m3.gd` — 12/12 PASS.
### File thay đổi / tạo mới
- Tạo: `animals/farm_animal.gd`, `animals/farm_animal.tscn`, `world/emote_bubble.gd`
- Sửa: `world/world.gd` (spawn đàn), `coop/coop_manager.gd` (nút Nuôi)

## Milestone M4: Hai người chơi local

### Đã làm
- `coop/coop_manager.gd`: P2 (mũi tên + phím riêng), camera chung tự zoom, markers ô đất, F2 bật/tắt, touch pad 2 bên (joystick ảo + vòng cung nút).
- `coop/couple_actions.gd`: mời–chấp nhận (N/O, B/P đổi; cảm ứng mở panel chọn), 4 hành động đôi (vẫy tay, ngồi cạnh, ôm, tặng quà), từ chối không phạt, trái tim khi cùng tưới gần nhau.
### Cách chạy thử
1. F2 bật co-op; P1 mời (N) → P2 chấp nhận; cùng tưới 2 ô gần nhau → tim.
2. Test tự động: `test_m4.gd` — 12/12 PASS.
### File thay đổi / tạo mới
- Tạo: `coop/couple_actions.gd`
- Sửa: `coop/coop_manager.gd`, `touch/touch_pad.gd`, `player/player_character.gd`

## Milestone M5: Ngôi nhà + sinh hoạt

### Đã làm
- `world/house.gd`: nội thất trên chính map (sofa ngồi, giường ngủ qua ngày, bếp + bàn ăn, lò sưởi, cửa vào/ra), nấu ăn (trứng ốp la, súp cà chua nấu đôi), ăn tại bàn, cảnh kết ngày bên lò sưởi.
### Cách chạy thử
1. Vào nhà bằng cửa; R gần bếp để nấu; gần bàn để ăn; lò sưởi cần cả hai gần.
2. Test tự động: `test_m5.gd` — 18/18 PASS.
### File thay đổi / tạo mới
- Tạo: `world/house.gd`
- Sửa: `world/world.gd`, `coop/coop_manager.gd` (R → nhà trước → vật nuôi)

## Milestone M6: Cốt truyện chương mở đầu + chương 1

### Đã làm
- `story/dialogue_box.gd`: hộp thoại nhiều dòng, Space/click/Tiếp để chuyển, tạm dừng game khi mở.
- `story/quest_manager.gd`: bức thư mở đầu (chơi mới), 6 nhiệm vụ chương 1 (dọn vườn → cuốc → gieo → tưới → nuôi → nấu), sự kiện cuối chương (hội thoại A-B + cảnh lò sưởi), lưu tiến trình.
### Cách chạy thử
1. Xóa save (hoặc chơi mới) → bức thư → làm tuần tự 6 nhiệm vụ → vào nhà → hội thoại cuối → cảnh lò sưởi → hết chương 1.
2. Test tự động: `test_m6.gd` — 19/19 PASS.
### File thay đổi / tạo mới
- Tạo: `story/dialogue_box.gd`, `story/quest_manager.gd`
- Sửa: `world/world.gd`, `world/world_save.gd`, `player/clicking_player.gd`, `coop/coop_manager.gd`, `world/house.gd`

## Milestone M7: Mở rộng thế giới (chương 2-3)

### Đã làm
- `world/expansions.gd`: rừng (chặt gỗ, hồi sinh qua ngày), hồ câu cá, NPC Ông Câu (hội thoại xoay vòng), cây cầu (5 gỗ + hai người), vườn hoa bí mật (hai người cùng tưới), bàn chế tạo (đèn lồng, giá hoa, nâng cấp nhà 10 gỗ + 50 tiền).
- Chương 2: 3 nhiệm vụ phối hợp (sửa cầu, vườn hoa, bữa tối đôi) trong `quest_manager`.
- Nhà nâng cấp mở món "Súp cá"; thêm món "Cá nướng" từ cá câu được.
### Cách chạy thử
1. Chặt cây lấy gỗ → sửa cầu cùng nhau → cùng tưới vườn hoa → nấu món đôi rồi cả hai ăn ở bàn → hết chương 2.
2. Test tự động: `test_m7.gd` — 22/22 PASS.
### File thay đổi / tạo mới
- Tạo: `world/expansions.gd`
- Sửa: `story/quest_manager.gd` (chương 2), `world/house.gd`, `world/world_save.gd`, `player/clicking_player.gd`, `ui/inventories/hot_bar.gd`, `coop/coop_manager.gd`

## Milestone M8: Lễ hội ánh sáng + chế độ tự do

### Đã làm
- `world/festival.gd`: chuẩn bị lễ hội — chế tạo đèn lồng (3 gỗ) rồi thả ở bờ hồ; đủ 3 đèn → đêm hội: cả hai được đưa đến điểm lễ hội, pháo hoa (`world/firework.gd`), tình cảm +8, ghi kỷ niệm.
- `world/memories.gd`: album kỷ niệm (F3 hoặc nút "Kỷ niệm" bên phải trên cảm ứng) — chương 1/2, sửa cầu, vườn hoa, nâng cấp nhà, lễ hội; lưu/tải theo game.
### Cách chạy thử
1. Chế 3 đèn lồng → thả đèn ở bờ hồ → đêm hội chạy tự động.
2. F3 (hoặc nút Kỷ niệm) xem album.
3. Test tự động: `test_m8.gd` — 14/14 PASS.
### File thay đổi / tạo mới
- Tạo: `world/festival.gd`, `world/firework.gd`, `world/memories.gd`
- Sửa: `world/world.gd`, `world/expansions.gd`, `world/house.gd`, `story/quest_manager.gd`, `world/world_save.gd`, `coop/coop_manager.gd`

## Milestone M9: Hoàn thiện mobile

### Đã làm
- `ui/settings_menu.gd`: cài đặt âm lượng Master, toàn màn hình, bật/tắt điều khiển cảm ứng; lưu `user://settings.json`; mở bằng F4 hoặc nút ⚙ góc phải (dùng được trên cảm ứng).
- Hiệu năng: bỏ `queue_redraw()` mỗi frame trong house/expansions/festival (chỉ vẽ lại khi trạng thái đổi); pháo hoa tự vẽ.
- Touch: nút "Kỷ niệm" thêm vào vòng cung phải; tắt cảm ứng sẽ nhả mọi phím đang giữ.
- Âm nhạc đã có sẵn (SoundHandler + `Untitled_Farming_Sim_-_overture.mp3`).
- Export Android: cài đặt export template + keystore theo `README_MOBILE.md`; không thể chạy trong môi trường này (cần Android SDK/templates máy người dùng).
### Cách chạy thử
1. F4 → kéo âm lượng, bật/tắt cảm ứng → khởi động lại game, cài đặt vẫn còn.
2. Test tự động: `test_m9.gd` — 15/15 PASS.
### File thay đổi / tạo mới
- Tạo: `ui/settings_menu.gd`
- Sửa: `world/world.gd`, `touch/touch_pad.gd`, `coop/coop_manager.gd`, `world/house.gd`, `world/expansions.gd`, `world/festival.gd`

## Lỗi đã sửa trong quá trình làm

- `soil_data.gd`: setter `current_crop` crash khi gán null (so sánh với null).
- Logo title screen thiếu/UID sai → tạo placeholder + sửa `title_screen.tscn`.
- `class_name` không được nhận khi chạy headless → chuyển sang `preload()` cho mọi script mới.
- Lỗi suy luận kiểu GDScript (`:=` từ giá trị untyped) ở nhiều file mới.
- Vòng lặp tìm ô đất không giới hạn trong test → quét `get_used_rect()` có chặn.
- `expansions` truy cập `day_cycle` trước khi tạo → đổi thứ tự khởi tạo trong `world.gd`.
- `touch_pad.gd` vỡ dòng hàm khi sửa → phục hồi cú pháp.

## Điểm còn lại (nếu có)

- Asset thật cho nhân vật, rừng/hồ/NPC/festival, nội thất nhà — đang placeholder vẽ code (xem `docs/ASSETS_MISSING.md`).
- Chơi qua mạng (NetworkManager) — ngoài phạm vi các milestone đã yêu cầu (mục 8 của spec, cần quyết định giải pháp mạng ở mục 10).
- Export Android/iOS và kiểm thử thiết bị thật — cần máy có SDK/templates.
