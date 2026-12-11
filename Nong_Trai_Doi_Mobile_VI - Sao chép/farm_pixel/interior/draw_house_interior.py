from PIL import Image, ImageDraw
import numpy as np, glob, os

SRC = glob.glob('/home/claude/proj/*/farm_pixel')[0]
W, H = 176, 128
im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)

def C(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2],16), int(h[2:4],16), int(h[4:6],16), a)

OUT   = C('#392724')   # viền nâu đậm (lấy từ ngôi nhà)
CREAM = C('#fff0cf'); CREAM2 = C('#f5e6c2'); CREAM3 = C('#fff4e4')
PINK  = C('#d18696'); PINK_D = C('#bb7f85'); PINK_L = C('#e8a9b5')
MINT  = C('#9fc5af'); MINT_D = C('#7aa68e')
WOOD  = C('#c8936a'); WOOD_D = C('#a87650'); WOOD_L = C('#dba87c'); WOOD_DD = C('#7d5238')
BLUE  = C('#4e82b0'); BLUE_L = C('#8fbbe0')
SKY   = C('#a8d4ee'); SKY2 = C('#c9e6f5')

def R(x0, y0, x1, y1, c):
    d.rectangle([x0, y0, x1, y1], fill=c)
def P(x, y, c):
    if 0 <= x < W and 0 <= y < H: im.putpixel((x, y), c)
def BOX(x0, y0, x1, y1, fill, out=OUT):
    R(x0, y0, x1, y1, out); R(x0+1, y0+1, x1-1, y1-1, fill)

# ---------- khung nhà cắt ngang ----------
R(0, 0, W-1, H-1, OUT)
# tường sau
R(3, 3, W-4, 54, CREAM)
for x in range(4, W-4, 8):            # sọc giấy dán tường
    R(x, 6, x+1, 36, C('#fbe6c0'))
    for y in range(8, 36, 8): P(x+4, y+3, PINK_L)       # chấm hoa nhỏ
# trần / xà nhà
R(3, 3, W-4, 7, PINK); R(3, 7, W-4, 7, PINK_D)
for x in range(3, W-3, 6): P(x, 4, PINK_L)
# ốp tường dưới
R(3, 38, W-4, 54, CREAM2)
R(3, 37, W-4, 37, WOOD_L); R(3, 38, W-4, 38, WOOD)
for x in range(8, W-4, 14):
    R(x, 42, x+9, 51, C('#efdcae')); R(x, 42, x+9, 42, C('#e3cd9a'))
R(3, 53, W-4, 54, WOOD_D)           # len chân tường
# sàn gỗ
R(3, 55, W-4, H-4, WOOD)
for i, y in enumerate(range(55, H-3, 8)):
    R(3, y, W-4, y, WOOD_D)
    off = 0 if i % 2 == 0 else 14
    for x in range(3+off, W-4, 28):
        R(x, y, x, y+7, WOOD_D)
    for x in range(5+off, W-4, 28):
        P(x, y+3, WOOD_L); P(x+1, y+3, WOOD_L)
# tường trước (viền dưới)
R(3, H-6, W-4, H-4, WOOD_DD)

# ---------- bóng đổ / ánh sáng (alpha) ----------
def shade(poly, col, a):
    ov = Image.new('RGBA', (W, H), (0,0,0,0)); ImageDraw.Draw(ov).polygon(poly, fill=col[:3]+(a,))
    global im, d
    im = Image.alpha_composite(im, ov); d = ImageDraw.Draw(im)

# vệt nắng từ cửa sổ xuống sàn
shade([(70,56),(98,56),(112,96),(66,96)], C('#fff4c0'), 70)
shade([(74,56),(94,56),(104,84),(72,84)], C('#fff4c0'), 50)

# ---------- ĐỒ ĐẠC ----------
# --- cửa sổ ---
BOX(68, 11, 100, 38, CREAM3)
BOX(71, 14, 97, 34, SKY)
for y in range(15, 34):                      # chuyển sắc trời
    t = (y-15)/19
    R(72, y, 96, y, tuple(int(SKY2[i]*(1-t)+SKY[i]*t) for i in range(3))+(255,))
R(83, 14, 85, 34, CREAM3); R(71, 23, 97, 25, CREAM3)
R(82, 14, 82, 34, OUT); R(86, 14, 86, 34, OUT); R(71, 22, 97, 22, OUT); R(71, 26, 97, 26, OUT)
for (x,y) in [(75,18),(76,18),(77,18),(76,17),(77,17),(78,17),(90,19),(91,19),(92,19),(91,18),(92,18),(93,18)]:
    P(x, y, C('#ffffff'))                    # mây
# rèm
for x0 in (62, 91+10-3):
    pass
for (x0, x1) in [(63, 70), (98, 105)]:
    R(x0, 10, x1, 33, PINK)
    for x in range(x0+1, x1, 2): R(x, 11, x, 32, PINK_D)
    R(x0, 10, x1, 10, PINK_L)
    R(x0, 33, x1, 33, PINK_D)
# bệ cửa + chậu hoa
BOX(66, 38, 102, 40, WOOD_L)
BOX(74, 34, 82, 38, C('#c97d5a'))
for (x,y,c) in [(76,31,'#e8607a'),(78,30,'#ffd24a'),(80,32,'#e8607a'),(77,33,'#5fa05a'),(79,33,'#5fa05a')]:
    R(x, y, x+1, y+1, C(c))
BOX(90, 35, 96, 38, C('#c97d5a')); R(91, 32, 95, 34, C('#5fa05a')); R(92, 31, 94, 32, C('#7fc06f'))

# --- tranh trái tim trên tường ---
BOX(54, 14, 66, 28, CREAM3)
R(56, 16, 64, 26, C('#fbd9dc'))
heart = ["..XX.XX..", ".XXXXXXX.", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."]
for j, row in enumerate(heart):
    for i, ch in enumerate(row):
        if ch == 'X': P(56+i, 18+j, C('#e0556b'))
# --- tranh nhỏ khác ---
BOX(108, 12, 118, 20, CREAM3); R(110, 14, 116, 18, C('#b9dca8')); R(110, 17, 116, 18, C('#7fb26e')); P(114, 15, C('#ffe27a'))

# --- giường đôi (góc trái) ---
BOX(9, 25, 49, 44, WOOD_D)                   # đầu giường
R(11, 27, 47, 42, WOOD); R(11, 27, 47, 28, WOOD_L)
for x in range(15, 47, 8): R(x, 30, x+3, 40, WOOD_D)
R(9, 25, 49, 25, OUT)
BOX(10, 43, 48, 82, CREAM3)                  # nệm
BOX(13, 44, 25, 53, C('#ffffff'), C('#cdb89a'))   # gối 1
BOX(33, 44, 45, 53, C('#ffffff'), C('#cdb89a'))   # gối 2
R(15, 46, 23, 47, C('#e9e2d6')); R(35, 46, 43, 47, C('#e9e2d6'))
BOX(11, 55, 47, 80, PINK)                    # chăn
for y in range(57, 79, 4):                   # ô vuông patchwork
    for x in range(13, 46, 4):
        if ((x-13)//4 + (y-57)//4) % 2 == 0: R(x, y, x+3, y+3, PINK_L)
R(11, 55, 47, 57, CREAM3); R(11, 57, 47, 57, PINK_D)
R(11, 79, 47, 80, PINK_D)
BOX(8, 78, 50, 85, WOOD_D); R(10, 80, 48, 83, WOOD); R(10, 80, 48, 80, WOOD_L)   # chân giường
BOX(8, 78, 12, 87, WOOD_DD); BOX(46, 78, 50, 87, WOOD_DD)
shade([(10,88),(52,88),(56,94),(12,94)], C('#000000'), 40)

# --- tủ đầu giường + đèn ---
BOX(52, 40, 63, 56, WOOD)
R(53, 41, 62, 42, WOOD_L); R(53, 47, 62, 47, WOOD_D)
R(56, 44, 59, 45, CREAM3); R(56, 51, 59, 52, CREAM3)
BOX(55, 32, 60, 40, CREAM3, PINK_D)              # chao đèn
R(56, 33, 59, 38, C('#ffe9a0')); R(57, 40, 58, 40, OUT)
shade([(46,58),(70,58),(72,62),(48,62)], C('#000000'), 40)

# --- bếp / quầy bên phải cửa sổ ---
R(108, 20, 136, 20, OUT)
BOX(106, 22, 138, 24, WOOD)                     # kệ treo
for (x,c) in [(109,'#e9c46a'),(115,'#e76f51'),(121,'#8ab17d'),(127,'#e9c46a'),(132,'#f4a261')]:
    BOX(x, 14, x+4, 21, C(c), OUT)               # lọ / hũ
    R(x, 13, x+4, 13, OUT); R(x+1, 12, x+3, 12, WOOD_D)
# chảo treo
R(132, 26, 134, 27, OUT); R(133, 28, 133, 33, OUT); BOX(129, 33, 137, 36, C('#585a63'), OUT)
BOX(104, 38, 140, 56, WOOD_L)                    # quầy
R(105, 39, 139, 41, C('#fff4e4'))                # mặt đá
for x in range(106, 139, 11): R(x, 44, x+9, 54, WOOD); R(x, 44, x+9, 44, WOOD_D); R(x+4, 48, x+5, 49, CREAM3)
# bồn rửa
BOX(108, 36, 118, 40, C('#b8c4cc'))             # (nằm trên mặt quầy)
R(110, 37, 116, 38, C('#8ea2b0')); R(118, 33, 119, 36, C('#8ea2b0')); R(116, 33, 119, 33, C('#8ea2b0'))
# bếp lò + nồi
BOX(124, 34, 136, 40, C('#585a63'))
R(125, 35, 135, 35, C('#7a7d88'))
BOX(126, 28, 134, 34, C('#c0392b'))              # nồi
R(127, 29, 133, 29, C('#e57368')); R(125, 30, 125, 31, OUT); R(135, 30, 135, 31, OUT)
for (x,y) in [(129,25),(131,23),(129,21)]: R(x, y, x+1, y+1, C('#ffffff', 170))  # hơi nước
shade([(102,57),(142,57),(144,62),(104,62)], C('#000000'), 40)

# --- cửa chính (xanh bạc hà, giống ngoài nhà) ---
BOX(144, 14, 166, 55, CREAM3)
BOX(146, 17, 164, 55, MINT)
R(147, 16, 163, 16, OUT); R(148, 15, 162, 15, OUT)
R(147, 18, 163, 18, MINT_D)
R(151, 21, 159, 33, MINT_D); R(152, 22, 158, 32, MINT)
R(151, 38, 159, 52, MINT_D); R(152, 39, 158, 51, MINT)
R(153, 24, 157, 28, SKY)                       # ô kính
BOX(160, 40, 162, 43, C('#e9c46a'))             # tay nắm
R(150, 55, 160, 56, C('#6b4a3a'))
# thảm chùi chân
BOX(147, 58, 163, 64, C('#a0522d')); R(149, 60, 161, 62, C('#c97d5a'))
# giày ủng cạnh cửa
BOX(166, 48, 169, 55, C('#5a3a28'))

# --- thảm lớn giữa phòng ---
rug = Image.new('RGBA', (W, H), (0,0,0,0)); rd = ImageDraw.Draw(rug)
rd.ellipse([50, 72, 126, 116], fill=OUT)
rd.ellipse([51, 73, 125, 115], fill=CREAM3)
rd.ellipse([54, 76, 122, 112], fill=PINK)
rd.ellipse([58, 80, 118, 108], fill=PINK_L)
rd.ellipse([62, 84, 114, 104], fill=C('#fbd9dc'))
im = Image.alpha_composite(im, rug); d = ImageDraw.Draw(im)
for x in range(56, 121, 4):                 # tua rua
    pass

# --- bàn ăn tròn ---
shade([(64,98),(112,98),(116,104),(60,104)], C('#000000'), 55)
R(86, 92, 90, 100, WOOD_D); R(86, 92, 86, 100, WOOD)
BOX(72, 99, 104, 101, WOOD_DD)                  # chân đế
d.ellipse([66, 80, 110, 96], fill=OUT)
d.ellipse([67, 81, 109, 94], fill=WOOD_L)
d.ellipse([69, 82, 107, 92], fill=C('#fff4e4'))   # khăn trải bàn
d.ellipse([71, 84, 105, 90], fill=C('#fbd9dc'))
for x in range(72, 105, 4): P(x, 87, PINK)         # họa tiết
# trên bàn: ấm trà, cốc, bánh mì, bình hoa
BOX(80, 82, 86, 86, C('#9fc5af'))                  # ấm trà
R(86, 83, 88, 83, OUT); R(79, 83, 79, 84, OUT); R(82, 81, 84, 81, OUT)
BOX(73, 85, 76, 88, CREAM3); BOX(100, 85, 103, 88, CREAM3)  # 2 cốc
P(74, 86, C('#a0522d')); P(101, 86, C('#a0522d'))
d.ellipse([89, 84, 98, 88], fill=OUT); d.ellipse([90, 85, 97, 87], fill=C('#e9c46a'))
R(92, 84, 95, 85, C('#c98a3a'))                    # bánh mì
R(87, 79, 88, 83, C('#5fa05a')); R(86, 77, 89, 79, C('#e8607a')); P(87, 78, C('#ffd24a'))  # hoa

# --- ghế ---
def chair(x, y, flip=False):
    R(x+2, y+10, x+3, y+14, OUT); R(x+10, y+10, x+11, y+14, OUT)
    BOX(x, y+4, x+13, y+10, WOOD)
    R(x+1, y+5, x+12, y+5, WOOD_L)
    BOX(x+1, y-6, x+12, y+3, WOOD_D); R(x+3, y-4, x+10, y+1, WOOD)
chair(52, 90); chair(111, 90)
shade([(52,104),(66,104),(68,107),(54,107)], C('#000000'), 50)
shade([(111,104),(125,104),(127,107),(113,107)], C('#000000'), 50)

# --- tủ thấp + cây cảnh góc phải dưới ---
BOX(140, 84, 168, 108, WOOD)
R(141, 85, 167, 87, WOOD_L)
R(141, 96, 167, 96, WOOD_D)
for (x0,x1) in [(143,153),(156,166)]:
    R(x0, 89, x1, 94, WOOD_D); R(x0+1, 90, x1-1, 93, WOOD); P((x0+x1)//2, 91, CREAM3)
    R(x0, 99, x1, 105, WOOD_D); R(x0+1, 100, x1-1, 104, WOOD); P((x0+x1)//2, 102, CREAM3)
# trên tủ: giỏ rau củ
BOX(144, 74, 158, 85, C('#b8864f'))
for x in range(146, 157, 3): R(x, 77, x, 84, C('#8a5d30'))
R(145, 73, 157, 73, OUT)
R(147, 70, 148, 74, C('#f4a261')); R(150, 69, 151, 74, C('#f4a261')); R(153, 71, 154, 74, C('#f4a261'))   # cà rốt
R(147, 68, 148, 69, C('#5fa05a')); R(150, 67, 151, 68, C('#5fa05a')); R(153, 69, 154, 70, C('#5fa05a'))
d.ellipse([158, 74, 167, 84], fill=OUT); d.ellipse([159, 75, 166, 83], fill=C('#f08a24'))   # bí ngô
R(162, 72, 163, 74, C('#5a7a3a'))
shade([(140,110),(170,110),(172,114),(142,114)], C('#000000'), 45)

# --- cây lớn góc trái dưới ---
BOX(10, 102, 24, 116, C('#c97d5a')); R(11, 103, 23, 104, C('#e09a78'))
for (x,y,w,h,c) in [(6,84,10,18,'#4f8f4a'),(14,78,10,24,'#5fa05a'),(20,86,10,16,'#4f8f4a'),(10,90,8,12,'#7fc06f')]:
    d.ellipse([x, y, x+w, y+h], fill=C(c))
for (x,y) in [(12,86),(17,82),(22,92)]: R(x, y, x+1, y+3, C('#8ccf7e'))
shade([(8,118),(28,118),(30,121),(10,121)], C('#000000'), 40)

# ---------- SPRITE NHÂN VẬT (lấy từ game) ----------
def frame(path, i, fw, fh):
    s = Image.open(path).convert('RGBA'); return s.crop((i*fw, 0, (i+1)*fw, fh))
def paste(spr, x, y):
    global im, d
    im.alpha_composite(spr, (x, y)); d = ImageDraw.Draw(im)

girl = frame(f'{SRC}/characters/char_a_down_idle.png', 0, 24, 32)
boy  = frame(f'{SRC}/characters/char_b_down_idle.png', 0, 24, 32)
dog  = frame(f'{SRC}/animals/dog_idle_right.png', 0, 32, 32)
heart = frame(f'{SRC}/effects/fx_heart.png', 3, 24, 24)

shade([(62,112),(90,112),(92,115),(64,115)], C('#000000'), 0)
# bóng dưới chân
shade([(54,100),(76,100),(78,104),(52,104)], C('#000000'), 0)
def foot_shadow(cx, cy, rw=9):
    ov = Image.new('RGBA', (W, H), (0,0,0,0)); ImageDraw.Draw(ov).ellipse([cx-rw, cy-2, cx+rw, cy+2], fill=(0,0,0,70))
    global im, d
    im = Image.alpha_composite(im, ov); d = ImageDraw.Draw(im)

foot_shadow(70, 106); foot_shadow(112, 106)
paste(girl, 58, 76)        # cô gái (đứng bên trái bàn)
paste(boy, 98, 76)         # chàng trai (đứng bên phải bàn)
# trái tim giữa hai người
paste(heart.resize((16, 16), Image.NEAREST), 81, 62)
foot_shadow(42, 119, 11)
paste(dog, 26, 87)         # chó con nằm bên cạnh

# ---------- ánh sáng ấm tổng thể ----------
warm = Image.new('RGBA', (W, H), C('#ffd9a0', 22)); im = Image.alpha_composite(im, warm)
# vignette nhẹ
arr = np.array(im).astype(float)
yy, xx = np.mgrid[0:H, 0:W]
v = 1 - 0.18 * (((xx-W/2)/(W/2))**2 + ((yy-H/2)/(H/2))**2)
arr[..., :3] *= np.clip(v, 0.8, 1)[..., None]
im = Image.fromarray(arr.clip(0, 255).astype('uint8'), 'RGBA')

im.save('/mnt/user-data/outputs/noi_that_nha_1x.png')
big = im.resize((W*6, H*6), Image.NEAREST)
big.save('/mnt/user-data/outputs/noi_that_nha_pixel_art.png')
print('ok', big.size)
