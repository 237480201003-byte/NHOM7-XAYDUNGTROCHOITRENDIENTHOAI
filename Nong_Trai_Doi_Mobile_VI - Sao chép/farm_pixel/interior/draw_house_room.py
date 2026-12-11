from PIL import Image, ImageDraw
import math, random

W, H = 320, 180          # 1 px ảnh = 2 px thế giới; phóng x2 = đúng khung camera 640x360
im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
random.seed(7)

def C(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2],16), int(h[2:4],16), int(h[4:6],16), a)

OUT=C('#392724'); CREAM=C('#fff0cf'); CREAM2=C('#f5e6c2'); CREAM3=C('#fff4e4'); CREAM4=C('#e9d3a8')
PINK=C('#d18696'); PINK_D=C('#bb7f85'); PINK_L=C('#e8a9b5')
MINT=C('#9fc5af'); MINT_D=C('#7aa68e')
WOOD=C('#c8936a'); WOOD_D=C('#a87650'); WOOD_L=C('#dba87c'); WOOD_DD=C('#7d5238')
SKY=C('#a8d4ee'); SKY2=C('#c9e6f5'); RED=C('#c8553d'); RED_D=C('#9c3f31')
GREEN=C('#6aa84f'); GREEN_D=C('#4a7f3a'); GREEN_L=C('#8cc96a'); YEL=C('#f2c94c'); ORG=C('#e8913a')
STONE=C('#b9a59b'); STONE_D=C('#8f7a72'); STONE_L=C('#d3c1b6')

def R(x0,y0,x1,y1,c): d.rectangle([x0,y0,x1,y1],fill=c)
def P(x,y,c):
    if 0<=x<W and 0<=y<H: im.putpixel((x,y),c)
def BOX(x0,y0,x1,y1,fill,out=OUT):
    R(x0,y0,x1,y1,out); R(x0+1,y0+1,x1-1,y1-1,fill)
def blend(kind, geom, col, a):
    ov=Image.new('RGBA',(W,H),(0,0,0,0)); o=ImageDraw.Draw(ov); f=col[:3]+(a,)
    if kind=='rect': o.rectangle(geom,fill=f)
    elif kind=='ell': o.ellipse(geom,fill=f)
    elif kind=='poly': o.polygon(geom,fill=f)
    im.alpha_composite(ov)
def shadow_rect(x0,y0,x1,y1,a=70): blend('rect',[x0+1,y1-1,x1+2,y1+3],OUT,a)
def shadow_ell(cx,cy,rx,ry,a=70): blend('ell',[cx-rx,cy-ry,cx+rx,cy+ry],OUT,a)

# ================= KHUNG PHÒNG =================
R(0,0,W-1,H-1,OUT)
# tường sau
R(2,2,W-3,39,CREAM)
for x in range(3,W-3,8):
    R(x,8,x+1,28,C('#fbe6c0'))
    for y in range(10,28,9): P(x+4,y+3,PINK_L)
R(2,2,W-3,6,PINK); R(2,7,W-3,7,PINK_D)
for x in range(2,W-2,6): P(x,4,PINK_L)
R(2,29,W-3,38,CREAM2); R(2,28,W-3,28,WOOD_L)
for x in range(6,W-4,14): R(x,31,x+9,36,C('#efdcae'))
R(2,38,W-3,40,WOOD_D); R(2,38,W-3,38,WOOD)
# tường hai bên (thấy mặt trong, tối hơn)
R(2,41,8,H-9,CREAM4); R(W-9,41,W-3,H-9,CREAM4)
for y in range(44,H-10,10): R(3,y,4,y+3,C('#dcc08e')); R(W-8,y,W-7,y+3,C('#dcc08e'))
R(8,41,8,H-9,WOOD_D); R(W-9,41,W-9,H-9,WOOD_D)
# sàn gỗ
R(9,41,W-10,H-9,WOOD)
for i,y in enumerate(range(41,H-8,8)):
    R(9,y,W-10,y,WOOD_D)
    off=0 if i%2==0 else 14
    for x in range(9+off,W-10,28): R(x,y,x,y+7,WOOD_D)
    for x in range(12+off,W-10,28): P(x,y+3,WOOD_L); P(x+1,y+3,WOOD_L)
# tường trước
R(2,H-8,W-3,H-3,WOOD_DD); R(2,H-8,W-3,H-8,WOOD_D)
blend('rect',[9,41,W-10,46],OUT,38)          # bóng tường đổ xuống sàn

# ================= ÁNH NẮNG CỬA SỔ =================
blend('poly',[(14,41),(38,41),(66,100),(32,100)],C('#fff4c0'),52)
blend('poly',[(184,41),(210,41),(236,96),(204,96)],C('#fff4c0'),48)

# ================= THẢM =================
shadow_ell(150,113,53,25,40)
d.ellipse([97,89,203,137],fill=CREAM)
d.ellipse([100,92,200,134],fill=PINK_L)
d.ellipse([108,98,192,128],fill=PINK)
d.ellipse([112,101,188,125],outline=CREAM,width=1)
for x in range(118,184,10): P(x,113,CREAM); P(x+3,108,PINK_L); P(x+5,119,PINK_L)
# thảm tròn dưới bàn ăn
d.ellipse([224,82,276,122],fill=MINT_D); d.ellipse([226,84,274,120],fill=MINT)
d.ellipse([231,89,269,115],outline=CREAM,width=1)

# ================= CỬA RA VÀO (dưới trái) =================
R(21,H-8,41,H-3,C('#6e4a33'))
BOX(20,H-24,42,H-9,C('#d9b48a'))                       # thảm chùi chân
for x in range(22,41,3): R(x,H-22,x,H-11,C('#c19a6b'))
R(21,H-9,41,H-9,WOOD_DD)
# giày ủng
for bx in (50,57):
    BOX(bx,H-22,bx+5,H-13,C('#4e82b0')); R(bx-1,H-14,bx+6,H-12,OUT)
BOX(64,H-18,70,H-11,C('#c8553d'))
# móc áo trên tường trái
BOX(10,10,16,34,WOOD_D)

# ================= BẾP (đảo bếp) =================
shadow_rect(206,124,234,150,80)
BOX(206,126,234,150,WOOD_L)
R(207,137,233,137,WOOD_D)
for x0 in (209,222): BOX(x0,139,x0+10,148,WOOD); R(x0+4,143,x0+6,144,YEL)
BOX(206,124,234,135,C('#d8d6dc'))
R(207,125,233,125,C('#f2f0f4'))
BOX(210,126,230,133,C('#4a4a52'))
for cx in (216,224): d.ellipse([cx-3,127,cx+3,132],outline=C('#2c2c32'))
BOX(212,118,222,127,RED); R(213,119,221,119,C('#e07a66')); R(210,121,213,122,OUT); R(221,121,224,122,OUT)   # nồi
R(225,121,228,127,STONE_L); R(225,121,228,121,OUT)
# ================= TỦ BÊN TƯỜNG PHẢI =================
shadow_rect(291,120,311,150,70)
BOX(291,122,311,150,WOOD)
R(292,135,310,135,WOOD_D)
BOX(294,138,308,148,WOOD_L); R(300,142,302,143,YEL)
BOX(294,113,308,123,C('#b98a55'))                          # giỏ rau
for (x,y,c) in [(296,109,ORG),(299,108,ORG),(302,109,GREEN),(305,109,RED)]: R(x,y,x+2,y+5,c)
# cây trong chậu góc phải dưới
shadow_ell(300,168,10,3,60)
BOX(293,158,307,168,C('#b0623f')); R(294,159,306,160,C('#c97a52'))
for (x,y,rx,ry,c) in [(300,150,7,9,GREEN),(295,153,5,7,GREEN_D),(305,153,5,7,GREEN_L),(300,146,4,5,GREEN_L)]:
    d.ellipse([x-rx,y-ry,x+rx,y+ry],fill=c,outline=OUT)
# ổ chó
shadow_ell(268,158,13,4,50)
d.ellipse([256,148,280,164],fill=PINK_D,outline=OUT); d.ellipse([259,150,277,161],fill=PINK_L)
d.ellipse([262,152,274,159],fill=C('#f7d6dc'))
# cây lớn bên trái
shadow_ell(20,138,10,3,60)
BOX(12,128,28,140,C('#b0623f')); R(13,129,27,130,C('#c97a52'))
for (x,y,rx,ry,c) in [(20,114,9,13,GREEN),(13,120,6,9,GREEN_D),(27,120,6,9,GREEN_L),(20,108,5,7,GREEN_L)]:
    d.ellipse([x-rx,y-ry,x+rx,y+ry],fill=c,outline=OUT)

# ================= CỬA SỔ TRÁI + PHẢI =================
def window(x0,x1):
    BOX(x0,9,x1,31,CREAM3)
    BOX(x0+3,12,x1-3,28,SKY)
    h=28-12
    for i in range(h):
        t=i/h; col=tuple(int(SKY2[k]*(1-t)+SKY[k]*t) for k in range(3))+(255,)
        R(x0+4,13+i,x1-4,13+i,col)
    mx=(x0+x1)//2
    R(mx-1,12,mx+1,28,CREAM3); R(x0+3,19,x1-3,21,CREAM3)
    R(mx-2,12,mx-2,28,OUT); R(mx+2,12,mx+2,28,OUT); R(x0+3,18,x1-3,18,OUT); R(x0+3,22,x1-3,22,OUT)
    for (dx,dy) in [(-8,4),(-7,4),(-6,4),(-7,3),(-6,3),(5,5),(6,5),(7,5),(6,4),(7,4)]: P(mx+dx,13+dy,C('#ffffff'))
    R(x0-4,8,x0+1,30,PINK); R(x1-1,8,x1+4,30,PINK)
    R(x0-4,8,x0+1,8,PINK_D); R(x1-1,8,x1+4,8,PINK_D)
    for yy in range(12,30,5): R(x0-3,yy,x0-3,yy+2,PINK_D); R(x1+2,yy,x1+2,yy+2,PINK_D)
    BOX(x0-1,31,x1+1,33,CREAM3)
window(14,38)
window(184,210)
# chậu hoa trên bệ cửa sổ phải
BOX(194,29,200,33,C('#b0623f')); R(195,25,199,28,PINK); R(196,24,198,25,YEL)
BOX(20,29,26,33,C('#b0623f')); R(21,25,25,28,GREEN); R(22,23,24,25,GREEN_L)

# ================= TRANH + KỆ SÁCH =================
BOX(50,10,66,26,CREAM3); R(52,12,64,24,PINK_L)
for (x,y) in [(55,16),(56,16),(59,16),(60,16),(54,17),(55,17),(56,17),(57,17),(58,17),(59,17),(60,17),(61,17),(55,18),(56,18),(57,18),(58,18),(59,18),(60,18),(56,19),(57,19),(58,19),(59,19),(57,20),(58,20)]:
    P(x,y,RED)
BOX(88,8,120,39,WOOD)
for y in (17,26,35): R(89,y,119,y+1,WOOD_D)
random.seed(3)
cols=[RED,MINT_D,PINK,YEL,C('#4e82b0'),ORG,GREEN_D,PINK_D]
for (y0,y1) in [(10,16),(19,25),(28,34)]:
    x=90
    while x<117:
        w=random.randint(2,4); c=random.choice(cols)
        R(x,y0+random.randint(0,2),x+w-1,y1,c); R(x,y0+random.randint(0,2),x,y1,OUT) if False else None
        x+=w+(1 if random.random()<0.3 else 0)
R(104,29,110,34,C('#f2f0f4'))
# tranh nhỏ bên phải tường
BOX(278,10,296,26,CREAM3); R(280,12,294,24,SKY2); R(280,20,294,24,GREEN_L); R(286,14,290,18,YEL)
d.ellipse([302,9,310,17],fill=CREAM3,outline=OUT); P(306,10,OUT); P(306,13,OUT); R(306,13,308,13,OUT)  # đồng hồ

# ================= LÒ SƯỞI (giữa tường sau) =================
shadow_rect(130,40,170,54,60)
BOX(133,6,167,40,C('#b98a78'))                       # ống khói
for y in range(10,40,6):
    R(134,y,166,y,C('#a67a6a'))
    for x in range(134+(0 if (y//6)%2 else 5),166,10): R(x,y,x,y+5,C('#a67a6a'))
BOX(128,8,172,14,WOOD_L); R(129,9,171,9,C('#efc8a0'))    # kệ lò sưởi
BOX(133,14,167,40,C('#b98a78'))
for y in range(17,40,6):
    R(134,y,166,y,C('#a67a6a'))
    for x in range(134+(0 if (y//6)%2 else 5),166,10): R(x,y,x,y+5,C('#a67a6a'))
BOX(139,22,161,41,C('#2b1a17'))                       # lòng lò
R(140,23,160,24,C('#3b2824'))
R(141,40,159,41,STONE_D)
BOX(131,41,169,53,STONE)                              # bệ đá
R(132,42,168,42,STONE_L)
for x in range(137,168,12): R(x,43,x,52,STONE_D)
R(132,48,168,48,STONE_D)
# củi
R(143,38,156,40,WOOD_DD); R(145,36,154,38,WOOD_D); R(143,38,144,40,OUT); R(155,38,156,40,OUT)
# đồ trên kệ
BOX(131,2,135,8,CREAM3) if False else None
d.rectangle([134,3,137,8],fill=CREAM3,outline=OUT); R(135,1,136,3,YEL)           # nến
BOX(160,3,166,8,MINT); R(162,1,164,3,PINK_L)                                       # bình hoa
BOX(146,2,154,8,C('#fff4e4')); R(148,4,152,6,SKY2); R(150,4,150,5,OUT)             # khung ảnh nhỏ

# ================= SOFA =================
shadow_rect(42,35,78,55,80)
BOX(42,35,78,44,PINK_D); R(44,36,76,37,PINK)
BOX(42,39,48,55,PINK_D); BOX(72,39,78,55,PINK_D)
R(43,40,47,41,PINK); R(73,40,77,41,PINK)
BOX(48,43,72,54,PINK); R(49,44,71,45,PINK_L); R(60,44,60,53,PINK_D)
BOX(50,45,56,51,MINT); R(51,46,55,46,C('#b9dcc8'))                          # gối
# bàn trà nhỏ trước sofa
shadow_rect(52,66,72,76,60)
BOX(52,62,72,72,WOOD_L); R(53,63,71,63,C('#efc8a0'))
R(54,72,55,76,WOOD_D); R(69,72,70,76,WOOD_D)
BOX(58,57,64,63,CREAM3); R(60,55,62,57,RED)                                # tách trà

# ================= GIƯỜNG =================
shadow_rect(226,24,254,68,80)
BOX(226,22,254,34,WOOD_D)
for x in (231,238,245): R(x,24,x+3,32,WOOD)
BOX(227,33,253,64,CREAM3)
BOX(230,35,240,43,CREAM); R(231,36,239,36,C('#ffffff'))
BOX(242,35,252,43,CREAM); R(243,36,251,36,C('#ffffff'))
BOX(227,44,253,65,PINK)
for yy in range(46,64,4):
    for xx in range(229+(0 if (yy//4)%2 else 2),252,4): R(xx,yy,xx+1,yy+1,PINK_L)
R(227,44,253,45,PINK_D)
BOX(226,62,254,68,WOOD_D); R(227,63,253,63,WOOD)
# tủ đầu giường + đèn
shadow_rect(257,34,269,48,60)
BOX(257,34,269,48,WOOD_L); BOX(259,40,267,46,WOOD); R(262,43,264,43,YEL)
R(262,28,264,34,OUT); BOX(259,22,267,29,C('#ffe39a')); R(260,23,266,24,C('#fff2c4'))

# ================= BÀN ĂN + GHẾ =================
for (cx,cy,vertical) in [(228,100,True),(272,100,True)]:
    shadow_rect(cx-5,cy-6,cx+5,cy+6,50)
    BOX(cx-4,cy-5,cx+4,cy+5,WOOD); bx=(cx-6 if cx<250 else cx+4); BOX(bx,cy-6,bx+2,cy+6,WOOD_D)
BOX(245,118,255,126,WOOD) if False else None
shadow_ell(250,106,16,9,70)
d.ellipse([236,88,264,112],fill=WOOD_L,outline=OUT)
d.ellipse([238,90,262,109],fill=CREAM)
d.ellipse([240,92,260,106],outline=PINK_L)
R(247,95,253,99,C('#ffffff')); R(246,96,247,97,OUT) if False else None            # ấm trà
BOX(244,93,249,98,C('#ffffff')); R(250,95,251,96,OUT)
BOX(253,96,258,100,C('#e8c28a')); R(254,97,257,97,C('#f6dca8'))                    # bánh mì
R(249,101,250,103,GREEN); R(248,100,251,100,PINK)                                  # hoa nhỏ

# ================= ĐỒ TRANG TRÍ THÊM =================
# đèn cây bên trái sofa
R(34,46,35,58,OUT); BOX(30,38,40,46,C('#ffe39a')); shadow_ell(35,59,6,2,60); R(31,39,39,40,C('#fff2c4'))

# ================= ÁNH SÁNG ẤM + VIGNETTE =================
blend('rect',[0,0,W-1,H-1],C('#ffd9a0'),20)
# ánh lửa trên sàn trước lò sưởi
blend('ell',[110,38,190,80],C('#ffb060'),32)
for i in range(6):
    a=int(10+i*4)
    blend('rect',[i,i,W-1-i,i+1],OUT,40-i*6); blend('rect',[i,H-2-i,W-1-i,H-1-i],OUT,40-i*6)
    blend('rect',[i,i,i+1,H-1-i],OUT,40-i*6); blend('rect',[W-2-i,i,W-1-i,H-1-i],OUT,40-i*6)

im.save('house_room.png')
bg=Image.new('RGBA',im.size,(0,0,0,255)); bg.alpha_composite(im)
bg.resize((W*3,H*3),Image.NEAREST).save('/tmp/room_preview.png')
print('ok')
