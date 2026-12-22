"""Original pixel art for Tidal Town's P1 scene studies. Run with Pillow."""
from pathlib import Path
from math import sin, cos, pi
from random import Random
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets/art/studies'
OUT.mkdir(exist_ok=True, parents=True)
rng = Random(760)
ri, pick = rng.randint, rng.choice
ink, brown, gold, white = '#302c46', '#714045', '#ffbd53', '#fff3c9'


def canvas(w=480, h=270, color=None):
    global image, draw
    image = Image.new('RGBA', (w, h), color)
    draw = ImageDraw.Draw(image)


def save(name):
    image.save(OUT / (name+'.png'))


def box(x,y,w,h,c):
    draw.rectangle((x,y,x+w-1,y+h-1),c)


def oval(x,y,w,h,c):
    draw.ellipse((x-w,y-h,x+w,y+h),c)


def line(pts,c,w=1):
    draw.line(pts,c,w)


def poly(pts,c):
    draw.polygon(pts,c)


def gradient(y,h,a,b,step=2):
    for i in range(0,h,step):
        color=tuple(round(u+(v-u)*i/h) for u,v in zip(a,b))
        box(0,y+i,480,step,color)


def specks(count,bounds,palette,width=4):
    x,y,w,h=bounds
    for _ in range(count):
        box(ri(x,x+w),ri(y,y+h),ri(1,width),pick([1,1,2]),pick(palette))


def flowers(x,y):
    for _ in range(8):
        a,b=x+ri(-11,11),y+ri(-5,5)
        box(a,b,1,4,'#48815a')
        box(a+1,b+1,2,1,'#6a9b43')
        box(a-1,b-2,3,3,pick([white,white,'#ff8161',gold]))
        box(a,b-1,1,1,'#e59743')


def bush(x,y,night=False):
    for i in range(4):
        a,b=x+i*6,y+ri(-3,2)
        for j,c in enumerate(['#202242','#294561','#326276','#51948c'] if night else ['#366350','#54904b','#89bd50','#c7de61']):
            oval(a-j,b-j,8-j,7-j,c)
        box(a-3,b-6,3,1,'#88b5ad' if night else '#e4ed87')


def fence(x,y,n):
    for dy in [-10,-5]:
        box(x,y+dy,n*12,4,'#975447')
        box(x,y+dy,n*12,2,'#fabc72')
    for i in range(n+1):
        a=x+i*12
        box(a-2,y-14,6,16,brown)
        box(a-1,y-14,4,14,'#de9158')
        box(a-1,y-14,4,2,white)
        box(a-1,y-10,1,10,'#ffcf8c')


def waves(y,h):
    for _ in range(420):
        x,a=ri(0,479),ri(y,y+h)
        box(x,a,ri(2,13),1,pick(['#5dd6c5','#4dc5c5','#4bc4c3','#d7fae2']))


def canopy(night):
    canvas(80,92)
    oval(40,83,27,6,'#1d213955')
    for j,c in enumerate([ink,brown,'#9b604b','#eaa45f']):
        box(32+j*2,41,16-j*4,43-j,c)
    line([(24,57),(38,70),(58,53)],brown,5)
    shades=['#191b3d','#232c54','#294766','#39677a','#548a90'] if night else ['#224f4a','#327253','#4c9c55','#81ba4c','#bbd847']
    for x,y,r in [(37,43,28),(20,48,17),(58,48,18),(39,53,17),(17,33,13),(56,29,18),(34,28,21),(40,17,14)]:
        for j,c in enumerate(shades):
            oval(x-j,y-j*2,r-j*2,r-j*2,c)
        for _ in range(20):
            a,b=x+ri(-r+6,r-7),y+ri(-r+5,r-7)
            box(a,b,ri(1,4),2,pick(shades[2:]))
        if not night and r>15:
            oval(x+6,y+2,3,3,brown)
            oval(x+6,y+1,2,2,'#f46840')
            box(x+5,y,2,1,white)
    save('night_tree' if night else 'tree')


def cottage(night):
    canvas(132,112)
    oval(66,103,62,7,'#2d254956')
    box(10,43,112,62,ink)
    box(12,45,108,56,'#865565' if night else '#ffd98c')
    for y in range(50,102,6):
        box(13,y,106,1,'#6d465f' if night else '#df9765')
    for x in [13,44,84,115]:
        box(x,46,4,55,'#57364b' if night else '#9d5140')
    for x in [20,90]:
        box(x-2,62,26,28,ink)
        box(x,64,22,23,gold if night else '#46979f')
        box(x+1,65,20,13,white if night else '#7bd2c6')
        box(x+10,64,2,24,brown if night else white)
        box(x,75,22,2,brown if night else white)
        box(x-4,88,30,4,brown)
        box(x-3,88,28,1,gold)
        if night:
            for j in range(4):
                box(x-j*2,92+j*3,23+j*4,3,['#ffb0408c','#ffb0406a','#ffb04047','#ffb04023'][j])
        else:
            bush(x+1,89)
            flowers(x+10,86)
    box(50,59,32,46,ink)
    box(52,61,28,42,'#337e7a' if not night else '#48334a')
    for x in range(53,79,5):
        box(x,63,1,39,'#236063' if not night else '#714451')
    box(56,65,20,16,ink)
    box(58,67,16,12,gold if night else '#9de5ce')
    box(66,66,2,14,brown)
    box(57,72,18,2,brown)
    box(74,88,3,3,gold)
    for j in range(2):
        box(48-3*j,102+4*j,36+6*j,4,brown)
        box(49-3*j,102+4*j,34+6*j,2,'#a06760' if night else '#f8b56c')
    box(89,9,17,27,ink)
    box(91,10,13,23,'#ad5d53')
    box(87,6,21,6,brown)
    box(87,6,21,2,'#f2ac6c')
    for j in range(7):
        x,y=22-3*j,15+6*j
        box(x-2,y-2,136-2*x,10,ink)
        box(x,y,132-2*x,6,'#482f52' if night else '#b74342')
        for a in range(x,128-x,6):
            box(a,y,5,5,pick(['#694464','#715073','#593e68'] if night else ['#e75d40','#e97244','#f27e4b']))
            box(a,y,5,1,'#ac686d' if night else '#ffad61')
    box(18,11,96,5,brown)
    box(19,11,94,2,'#ba7770' if night else '#ffc57e')
    for r,c in [(13,ink),(11,brown),(9,'#f3b771'),(7,gold if night else '#286d83')]:
        oval(66,36,r,r,c)
    for x in (60,66):
        line([(x,38),(x+3,35),(x+6,38)],white,2)
    save('inn' if night else 'house')


for dark in (False,True):
    canopy(dark)
    cottage(dark)

# Apple orchard. Hand-placed trees, buildings, crops and props live outside this layer.
canvas(color='#a6cc67')
specks(3900,(0,0,480,270),['#8abc5b','#b9d861','#bedf73','#91bd50'])
for y in range(270):
    x=int(386+sin(y/26)*11+sin(y/14)*5)
    for margin,c in [(0,'#65945b'),(3,'#a36047'),(6,'#d88b57'),(9,'#ffcd79'),(19,'#f5ae6b'),(23,'#fff5c7'),(26,'#98e8cf'),(30,'#46c6bd'),(44,'#329eae')]:
        box(x+margin,y,110,1,c)
    if y>103:
        box(125+int(sin(y/8)*3),y,42+int(sin(y/9)*4),1,'#f4ce7a')
for x in range(371):
    box(x,154+int(sin(x/12)*3),1,28,'#f4ce7a')
specks(180,(0,155,370,22),['#efb76b','#ffe69d'])
for _ in range(120):
    box(ri(441,479),ri(0,269),ri(2,11),1,pick(['#7be3cb','#5ccbc3','#ceffe3']))
for a,b,n in [(18,128,4),(13,207,8),(173,217,15),(214,90,11),(358,191,2)]:
    fence(a,b,n)
for a,b in [(28,146),(82,192),(98,145),(321,190),(351,105),(302,208),(259,70),(64,134),(190,202),(289,145),(110,228),(78,170)]:
    flowers(a,b)
for x in range(0,375,23):
    bush(x,38+ri(-4,3))
    bush(x,242+ri(-5,5))
for a,b in [(10,104),(36,100),(324,80),(350,81),(294,87),(349,205),(176,226),(65,215)]:
    bush(a,b)
save('farm')

# Intertidal sand. Sea drawn at runtime against the same contour used for collision.
canvas(color='#ffda95')
specks(2200,(0,0,480,270),['#eeb877','#f7c889','#ffe7b1'])
for x in range(480):
    y=int(54+sin(x/30)*10+sin(x/9)*3)
    for offset,c in [(13,'#f5bd79'),(9,'#a56250'),(6,'#db8755'),(2,'#5c914f'),(0,'#a8c958')]:
        box(x,0,1,y+offset,c)
for x in range(0,480,24):
    bush(x,19+ri(-5,7))
for x in [15,84,190,294,355,420]:
    flowers(x,41)
for x,y in [(49,105),(347,139),(418,104)]:
    for r,c in [(35,'#eab272'),(33,'#fff3be'),(30,'#5acdb8'),(26,'#309aaa')]:
        oval(x,y,r,r//2,c)
    for i in range(8):
        box(x+ri(-17,17),y+ri(-7,7),ri(2,7),1,'#b4f5db')
    for a in [x-26,x+21]:
        oval(a,y+9,8,5,'#60637a')
        oval(a,y+7,6,3,'#a7938a')
for x,y in [(89,146),(272,89),(146,124),(221,165),(390,168),(15,180)]:
    for i in range(5):
        line([(x,y),(x+round(cos(i*1.257)*6),y+round(sin(i*1.257)*5))],'#df6848',3)
    box(x-1,y-1,3,3,gold)
fence(107,61,6)
fence(331,51,5)
# A skiff hauled above the high water mark, with shaded planks and a coil of rope.
oval(66,61,31,7,'#bc774f')
poly([(34,48),(92,42),(88,57),(74,64),(46,64)],ink)
poly([(36,48),(90,44),(86,56),(74,62),(46,62)],'#994e42')
poly([(39,49),(87,46),(81,55),(49,57)],'#5a3840')
line([(37,48),(48,58),(81,56),(91,43)],'#ffc783',2)
for x in (53,67,78):
    line([(x,47),(x+3,55)],'#cf8155',3)
line([(61,44),(93,68)],brown,2)
line([(86,63),(95,70)],'#d47842',4)
for x,y in [(241,46),(281,44),(422,44)]:
    bush(x,y)
for i in range(9):
    x,y=125+i*5,96+i*5
    oval(x+(i%2)*5,y,2,1,'#e7ad77')
save('beach')

# Lamplit harbor, with a walkable path behind the inn.
canvas()
gradient(0,76,(25,25,66),(99,94,152))
specks(118,(0,0,480,46),['#9088ba','#ffe0a2','#aaa6de'],1)
oval(327,26,14,14,'#ffe5a5')
oval(322,21,12,12,'#413f76')
for x in range(0,480,12):
    h=ri(8,20)
    box(x,65-h,13,h,'#26294e')
    poly([(x,65-h),(x+6,60-h),(x+12,65-h)],'#26294e')
    if ri(0,2):
        box(x+4,68-h,2,3,'#fea561')
box(0,64,480,158,'#464367')
for y in range(65,223,8):
    for x in range(-12+(y//8%2)*9,480,19):
        box(x,y,18,7,pick(['#555073','#515076','#54567f','#56577d']))
        box(x+2,y,9,1,'#655e85')
for x in [36,236,412]:
    for i in range(8):
        oval(x,178,55-5*i,28-2*i,['#5e5375','#6f5570','#805767','#925a62','#ae685e','#d98257','#f19c56','#f9bd64'][i])
for x in range(0,480,17):
    box(x,210,16,7,'#93829b')
    box(x,217,16,5,'#33344e')
box(0,222,480,48,'#263961')
specks(200,(0,222,480,48),['#465e91','#515989','#374677'],10)
for x in [36,236,412]:
    for i in range(14):
        box(x+ri(-8,6),222+i*3,ri(4,12),1,pick(['#ed9263','#b67a6a','#80759a']))
for x in [10,42,196,315,357,381,452]:
    bush(x,203,True)
for x in [36,236,412]:
    box(x-5,172,11,5,ink)
    box(x-2,130,5,44,ink)
    box(x,130,1,43,'#da8160')
    box(x-7,120,15,20,ink)
    box(x-5,122,11,14,gold)
    box(x-3,123,7,11,white)
    poly([(x-10,120),(x,110),(x+10,120)],ink)
    box(x-9,119,19,1,gold)
save('town')

# Cavern floor, basalt ledges, timbered shaft and crystal clusters.
canvas(color='#24253f')
for _ in range(850):
    x,y=ri(0,480),ri(28,270)
    oval(x,y,ri(3,15),ri(2,6),pick(['#3d3b57','#45415c','#343651']))
specks(1100,(0,0,480,270),['#555473','#272943','#4d4863'])
for x,y in [(90,155),(172,157),(284,146),(379,118)]:
    oval(x,y,64,32,'#58516a')
    specks(90,(x-45,y-19,90,34),['#695e77','#4c4a64','#70617b'])
for i in range(460):
    x,y=ri(45,436),ri(75,222)
    oval(x,y,ri(1,6),ri(1,3),pick(['#494561','#56506b','#504862']))
for x,y in [(78,105),(233,81),(379,192),(95,200)]:
    for a in range(10):
        u,v=x+ri(-23,18),y+ri(-6,6)
        oval(u,v,6,5,'#292b46')
        oval(u,v-2,5,3,'#575073')
        box(u-3,v-5,4,2,'#82738b')
for x in range(0,480,14):
    for y in [ri(10,46),ri(246,270)]:
        oval(x,y,23,29,'#16192d')
        oval(x,y-7,21,25,'#343250')
        oval(x-2,y-14,17,14,'#484569')
        box(x,y-17,2,22,'#25263e')
for x,y in [(38,88),(112,70),(287,84),(332,211),(425,185),(173,214),(70,211),(455,78)]:
    oval(x,y,24,9,'#1d253c')
    for a in [-13,2,11]:
        h=ri(16,34)
        u=x+a
        poly([(u-6,y),(u-6,y-h+7),(u,y-h),(u+6,y-h+8),(u+5,y)],'#1d899e')
        poly([(u-6,y),(u-6,y-h+7),(u,y-h),(u+1,y-5)],'#40d4c0')
        poly([(u-6,y-h+7),(u,y-h),(u+6,y-h+8),(u,y-h+12)],'#abfae4')
        box(u-4,y-h+9,1,9,white)
box(22,104,54,64,'#17182b')
for x in [21,69]:
    box(x,102,9,73,ink)
    box(x+1,102,6,69,'#a4614f')
    box(x+2,102,2,68,'#daa368')
box(15,98,67,11,brown)
box(15,98,67,3,'#d99851')
for y in range(114,172,9):
    box(41,y,17,3,'#bf8c65')
for x in [38,57]:
    box(x,110,4,63,'#eabb78')
for x in [32,58]:
    box(x,115,6,10,gold)
    box(x+1,117,4,6,white)
save('mine')

# Shoreline battle stage. Staggered island silhouettes, clouds and beacon.
canvas()
gradient(0,97,(72,91,166),(253,166,126))
oval(251,77,30,30,'#ffcb88')
oval(251,77,25,25,'#fff0b0')
for x,y in [(17,63),(183,56),(334,32),(435,50),(58,38)]:
    for i in range(6):
        oval(x+ri(-24,24),y,ri(12,34),ri(1,4),pick(['#f4a39c','#ffd4a2','#ffd3b0']))
for x,y in [(201,38),(218,33),(280,54)]:
    line([(x-4,y-2),(x,y),(x+4,y-2)],'#65507a')
for x,y,w in [(0,71,118),(142,82,75),(347,68,78),(456,59,88)]:
    poly([(x-w,100),(x-w//3,y+4),(x,y),(x+w//2,y+8),(x+w,100)],'#725483')
    for i in range(9):
        oval(x+ri(-w//3,w//3),y+4,ri(2,7),ri(3,8),'#725483')
poly([(391,80),(398,24),(408,24),(416,80)],'#ffe2ad')
for y in [34,52]:
    box(397-(y-34)//6,y,14+(y-34)//3,8,'#cb5d54')
box(393,20,20,5,ink)
box(396,11,14,9,ink)
box(399,12,8,8,gold)
poly([(393,12),(403,4),(413,12)],'#ba444c')
gradient(96,121,(247,151,130),(49,92,139))
for i in range(670):
    x,y=ri(0,480),ri(96,204)
    c=pick(['#f5af98','#cb8a9c','#fea88a']) if y<136 else '#8e81a4'
    box(x,y,ri(2,20),1,white if abs(x-247)<ri(10,48) else c)
for x,y,w,h in [(350,124,91,15),(123,193,122,23)]:
    for j,c in enumerate(['#96c4be','#ffdc9b','#ad6357','#683e56','#c88062','#edaa78','#ffca85']):
        oval(x,y-j*2,w-j*3,h,c)
    specks(85,(x-w+26,y-17,w*2-50,11),['#cb8869','#ffe399'])
save('battle')

# Column 0/1 = front/back. Each row has its own silhouette and color family.
def creature(kind, back, small):
    dark,body,light,accent=[('#22658d','#45bccb','#a3f8df','#ffb458'),
                            ('#904751','#d47849','#ffbc68','#68d6c8'),
                            ('#236756','#5cb757','#c3e565','#fd8874')][kind]
    if small:
        canvas(32,32)
        if kind==0:
            for x in (5,26):
                oval(x,15,4,6,ink)
                oval(x,14,3,5,light)
            poly([(8,11),(18,1),(22,2),(22,11)],ink)
            poly([(10,11),(18,3),(20,3),(20,11)],accent)
        if kind==1:
            for x in [6,16,26]:
                poly([(x-5,15),(x,3),(x+4,14)],ink)
                poly([(x-3,14),(x,6),(x+2,13)],light)
        if kind==2:
            oval(10,7,6,4,ink)
            oval(21,5,6,4,ink)
            oval(10,7,5,3,light)
            oval(21,5,5,3,body)
        for x in [9,22]:
            oval(x,25,5,3,ink)
            oval(x,25,4,2,dark)
        oval(16,17,12,10,ink)
        oval(16,17,11,9,dark)
        oval(15,15,10,7,body)
        oval(12,11,4,1,light)
        if back:
            for x in [12,16,20]:
                box(x,15,2,4,accent)
        else:
            for x in (9,20):
                box(x,14,3,5,ink)
                box(x,14,1,2,white)
            box(14,19,3,1,ink)
        return image
    canvas(80,80)
    def pad(x,y,w,h):
        oval(x,y,w,h,ink)
        oval(x,y,w-2,h-2,dark)
        oval(x-1,y-2,w-4,h-4,body)
        oval(x-3,y-h+4,max(2,w//3),2,light)
    for x in (24,55):
        pad(x,68,13,7)
    if kind==0:
        # Curling wave crest and fan fins.
        for side in [-1,1]:
            for j in range(3):
                x=40+side*(30-j)
                y=28+j*9
                pad(x,y,9+j,8)
                line([(x,y-4),(40+side*19,41)],light,2)
        pad(47,16,17,14)
        oval(53,15,10,7,ink)
        oval(53,15,8,5,accent)
        oval(56,13,5,3,white)
    if kind==1:
        for x,y in [(15,14),(41,4),(61,17)]:
            poly([(x-13,40),(x-10,y+10),(x,y),(x+8,y+3),(x+12,37)],ink)
            poly([(x-11,39),(x-8,y+10),(x,y+2),(x+7,y+5),(x+9,38)],dark)
            poly([(x-8,y+11),(x,y+2),(x+7,y+5),(x+4,20),(x-6,30)],light)
        for x in (11,69):
            pad(x,55,10,14)
    if kind==2:
        for x,y in [(21,17),(57,14)]:
            pad(x,y,17,11)
            line([(x-7,y-2),(40,26)],dark,2)
        for x in (16,62):
            pad(x,31,11,17)
            oval(x,29,5,9,accent)
    pad(40,44,30,27)
    if back:
        for x,y in [(28,41),(52,41),(40,51)]:
            poly([(x,y-7),(x+6,y),(x,y+6),(x-6,y)],dark)
            poly([(x,y-5),(x+4,y),(x,y+3),(x-4,y)],light)
        pad(20,60,14,10)
        oval(16,59,6,5,accent)
    else:
        oval(39,56,17,10,light)
        for x in (25,53):
            oval(x,41,5,7,ink)
            oval(x-1,38,2,2,white)
            box(x,44,3,2,dark)
            oval(x,51,4,2,accent)
        line([(35,49),(38,51),(42,51),(45,48)],ink,2)
        poly([(39,23),(44,28),(39,32),(34,28)],accent)
        box(38,24,3,3,white)
    return image


for small in (True,False):
    n=32 if small else 80
    sheet=Image.new('RGBA',(n*2,n*3))
    for species in range(3):
        for direction in range(2):
            sheet.alpha_composite(creature(species,direction,small),(direction*n,species*n))
    sheet.save(OUT/('field.png' if small else 'portraits.png'))
