# ASSETS MISSING

Danh sách asset còn thiếu / đang dùng placeholder (theo spec mục 3).

| Asset | Trạng thái | Ghi chú |
|---|---|---|
| `SeasonsGoneLogoTransparent.png` | **PLACEHOLDER** | File gốc biến mất khỏi thư mục; đã tạo logo pixel-art pastel thay thế bằng script. Có bản gốc thì chép đè vào lại. |
| Nhân vật người chơi | Placeholder (AnimatedSprite2D khối màu) | Bộ asset Craftpix không có sprite người; cần sprite 4 hướng đi/đứng cho P1, P2. |
| Vịt, thỏ, chó, ngựa | Thiếu | Chỉ có gà/bò/cừu/mèo trong `1/PNG/`; vịt/thỏ/chó/ngựa cần sprite hoặc dùng lại sprite sẵn. |
| Đồ nấu ăn / món ăn | Thiếu | Icon món ăn cho UI nấu ăn (M5). |
| Icon UI (tim,Water drop, công cụ) | Thiếu | Nút công cụ đang vẽ bằng chữ trên vòng tròn màu. |
| Nhạc / SFX | Một phần | Có sẵn trong `sounds/`; thiếu tiếng tưới nước, tiếng ngỏ lời, nhạc lễ hội. |
| Rừng / hồ / NPC / lễ hội (M7-M8) | **PLACEHOLDER vẽ code** | Cây gỗ, mặt hồ, Ông Câu, cây cầu, vườn hoa, bàn chế tạo, điểm lễ hội, đèn thả, pháo hoa — tất cả vẽ bằng `_draw()` trong `world/expansions.gd`, `world/festival.gd`, `world/firework.gd`. Cần sprite khi có asset. |
| Nội thất nhà (M5) | **PLACEHOLDER vẽ code** | Sofa, giường, bếp, bàn ăn, lò sưởi, cửa — vẽ bằng `_draw()` trong `world/house.gd`. |

## Ghi chú cắt frame động vật (docs/ASSETS.md rút gọn)

- Sprite động vật đặt tại `1/PNG/With_shadow/*_animation_with_shadow.png`, frame giả định **32x32**, mỗi hàng là một animation/hướng.
- Trước khi cắt frame thật, phải mở ảnh kiểm tra bố cục và cập nhật lại mục này.
- Hiện tại động vật (M3) dùng AnimatedSprite2D khối màu placeholder để chạy logic trước.
