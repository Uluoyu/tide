"""Rebuild the original 480x270 harbor and four-way placeholder atlas."""
from pathlib import Path
import random
import json
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets/art/harbor'
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(42)
pick = rng.choice
rand = rng.randint
ink = '#35354a'
wood = '#ad6743'
cream = '#fff2cb'
art = Image.new('RGB', (480, 270), '#399aaa')
d = ImageDraw.Draw(art)


def rect(x, y, w, h, color):
    d.rectangle((x, y, x + w - 1, y + h - 1), color)


def oval(x, y, w, h, color):
    d.ellipse((x - w, y - h, x + w, y + h), color)


def tree(x, y):
    oval(x, y, 22, 6, '#6a994f')
    rect(x-5, y-24, 11, 24, '#573e37')
    rect(x-3, y-21, 4, 20, wood)
    for a,b,r in [(0,-27,21),(-13,-25,13),(13,-25,14),(-4,-40,16),(6,-36,13)]:
        for i,col in enumerate(['#235351','#317255','#569649','#87bc4e']):
            oval(x+a-i, y+b-2*i, r-2*i, r-2*i, col)
    for _ in range(32):
        a,b = rand(-16,15),rand(-46,-26)
        rect(x+a,y+b,rand(1,4),2,pick(['#bdd85c','#6eaa46','#9ac44a']))


# Shallows and small whitecaps.
for r,col in [(234,'#46bdb9'),(217,'#72d7c9'),(206,'#c2efce'),(202,cream),
              (198,'#daa060'),(195,'#edba71'),(190,'#ffdb91'),(182,'#ffe4a0')]:
    oval(218,131,r,int(r*.47),col)
for _ in range(1800):
    x,y = rand(0,479),rand(0,269)
    if ((x-218)/205)**2 + ((y-131)/96)**2 > 1:
        rect(x,y,rand(2,10),1,pick(['#83dcd1','#3199a5','#63c9c4']))
    else:
        rect(x,y,rand(1,3),1,pick(['#e9b873','#fff0b7']))
for r,col in [(167,'#c48252'),(166,'#e5a358'),(165,'#8cb856'),(161,'#a8ca5d')]:
    oval(196,111,r,int(r*.41),col)
for _ in range(540):
    x,y=rand(39,347),rand(50,173)
    if ((x-196)/160)**2 + ((y-111)/64)**2 < 1:
        rect(x,y,rand(2,4),2,pick(['#95be4f','#bad663','#cdda72']))
        if rand(1,9)==1:
            rect(x,y-1,2,3,'#64934d')
            rect(x-1,y-3,4,3,pick([cream,'#f47e62','#ffdb50']))
# Sandy footpath and docks.
for y in range(111,190):
    x=139+min(88,(y-111)*2)
    rect(x-rand(20,25),y,rand(49,56),1,'#f9d78d')
for x,y in [(58,124),(79,104),(107,93),(150,88),(188,81),(207,93),(319,102),(339,127),(305,127)]:
    tree(x,y)
for y in range(193,267,9):
    rect(206,y+4,68,10,'#236b76')
    rect(204,y,68,9,'#704143')
    rect(205,y,66,7,pick(['#c98450','#d99259']))
    rect(206,y,64,1,'#f6c477')
    for _ in range(3):
        rect(rand(209,250),y+rand(2,6),rand(3,13),1,'#b06a4f')
for x in [204,270]:
    for y in [195,222,250]:
        rect(x-4,y-6,9,13,'#693f39')
        rect(x-3,y-6,4,11,wood)
        oval(x,y-6,5,3,'#623e39')
        oval(x,y-7,4,2,'#ffcc84')
        rect(x-1,y-7,3,1,wood)
# Fishing cottage with a tiled roof and shuttered windows.
oval(139,127,54,9,'#8d9c4c')
rect(94,71,90,58,ink)
rect(96,73,86,51,'#ffdf9a')
for y in range(81,124,6):
    rect(96,y,86,1,'#edb57c')
for x in [96,178]:
    rect(x,73,4,52,'#ac5e42')
for x in [103,156]:
    rect(x,94,19,21,ink)
    rect(x+2,96,15,17,'#549799')
    rect(x+3,97,6,6,'#92ded1')
    rect(x+9,95,2,19,cream)
    rect(x+1,104,17,2,cream)
    rect(x-2,115,23,3,wood)
rect(127,91,24,38,ink)
rect(129,93,20,35,'#468880')
rect(131,95,16,12,'#286064')
rect(133,97,12,8,'#8fd8c5')
rect(144,113,3,3,'#ffcc70')
rect(124,128,30,4,'#bd7853')
rect(122,131,34,3,'#de9e62')
rect(156,43,12,21,'#85454a')
rect(154,41,16,5,'#ffca81')
for j in range(6):
    w=76+j*6
    x=139-w//2
    y=53+j*6
    rect(x-2,y-1,w+4,9,'#763747')
    rect(x,y,w,6,'#ce5041')
    for a in range(x,x+w-4,6):
        rect(a,y,5,5,pick(['#ec7444','#ed6a40','#fa8751']))
        rect(a,y,4,1,'#ffa756')
rect(82,89,114,3,'#6d4342')
# Tide board on two posts.
oval(254,147,19,4,'#c79d65')
for x in [243,262]:
    rect(x,129,4,19,'#794742')
rect(237,119,35,22,'#593b37')
rect(239,121,31,18,wood)
rect(241,122,27,15,cream)
rect(235,116,39,5,ink)
rect(236,115,37,4,'#df6445')
rect(238,115,33,1,'#ffa45a')
for x in [244,251,258]:
    for y in [126,131]:
        d.line([(x,y+2),(x+3,y),(x+6,y+2)],'#458c9b',2)
# Rocks and coastal shrubs.
for x,y in [(32,194),(58,210),(396,181),(420,173),(451,63),(440,73),(120,216),(364,66)]:
    oval(x,y,13,4,'#9de4cd')
    oval(x,y-3,10,6,'#48617a')
    oval(x-1,y-5,8,4,'#728698')
    rect(x-5,y-8,7,2,'#acc1b8')
for x,y in [(69,154),(80,161),(169,151),(182,156),(313,164),(354,151),(96,131),(291,107)]:
    for a in [-6,0,6]:
        oval(x+a,y,7,5,'#33725a')
        oval(x+a,y-3,6,5,'#709e43')
        rect(x+a-2,y-7,4,3,'#bad95e')
        rect(x+a,y-5,3,3,'#ff9360')
art.save(OUT/'harbor.png')

# Align each transparent sprite to the same foot anchor after trimming.
atlas=Image.new('RGBA',(96,128))
for row in range(4):
    for col in range(3):
        frame=Image.new('RGBA',(32,32))
        d=ImageDraw.Draw(frame)
        for x,step in [(10,col==1),(17,col==2)]:
            rect(x,21,5,7-int(step)*2,ink)
            rect(x+1,21,3,4,'#497699')
        rect(9,14,14,10,ink)
        rect(10,15,12,7,'#216d76')
        rect(11,15,4,7,'#4aa6a2')
        rect(8,10,16,8,ink)
        rect(9,11,14,5,'#743c36' if row==3 else '#f5b077')
        if row!=3:
            for x in [[12,19],[10,15],[16,21]][row]:
                rect(x,11,2,3,ink)
        rect(10,16,12,2,'#ee5942')
        rect(6,7,20,4,ink)
        rect(9,3,14,7,ink)
        rect(10,4,12,5,'#ffb940')
        rect(11,4,8,2,'#ffdf68')
        rect(7,8,18,2,'#ffdc63')
        bounds=frame.getbbox()
        atlas.alpha_composite(frame.crop(bounds),(32*col+bounds[0],32*row+bounds[1]))
atlas.save(OUT/'walker.png')
metadata={'frame_size':[32,32], 'anchor':[16,28], 'columns':3,
          'rows':['down','left','right','up'], 'idle':0, 'walk':[1,0,2,0]}
(OUT/'frames.json').write_text(json.dumps(metadata,indent=2)+'\n', encoding='utf-8')
