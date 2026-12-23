"""Draw the two three-stage spirit families on an 80-pixel grid."""
from math import cos, pi, sin
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

INK, SHADE, JADE, MINT, ICE = '#202039', '#284563', '#268597', '#56d2bf', '#bcffe4'
RED, RUBY, ORANGE, GOLD, SUN = '#ed4839', '#9c293e', '#ff8b39', '#ffca48', '#ffed91'
WHITE, IVORY, SAND, STONE, SLATE = '#fffced', '#ffe6b2', '#d59163', '#9dbabe', '#517589'


class Sprite:
    def __init__(self):
        self.image = Image.new('RGBA', (80, 80))
        self.d = ImageDraw.Draw(self.image)

    def oval(self, x, y, w, h, color, edge=None):
        self.d.ellipse((x-w, y-h, x+w, y+h), color, edge)

    def poly(self, color, *points, edge=None):
        self.d.polygon(points, color, edge)

    def stroke(self, color, width, *points):
        self.d.line(points, color, width, joint='curve')

    def coil(self, x, y, r, light=MINT, dark=JADE):
        self.oval(x, y, r, r, dark, INK)
        self.oval(x, y-1, r-1, r-2, light)
        self.stroke(dark, 2, (x-r+1,y+1),(x-1,y+2),(x+2,y),(x+1,y-2),(x-1,y-2),(x-1,y))
        self.stroke(WHITE, 1, (x-r+2,y-2),(x-1,y-r+1),(x+1,y-r+1))

    def eye(self, x, y, r=5):
        self.oval(x, y, r+1, r+1, WHITE, INK)
        self.oval(x-1, y, r-1, r, INK)
        self.oval(x-1, y+r-2, r-3, 1, JADE)
        self.oval(x-2, y-2, 1, 1, WHITE)

    def horn(self, x, y):
        self.poly(GOLD, (x,y),(x+3,y-9),(x+2,y-15),(x+6,y-12),(x+6,y-8),
                  (x+14,y-14),(x+12,y-8),(x+6,y-3),(x+5,y+1),edge=INK)
        self.stroke(SUN, 2, (x+2,y-1),(x+5,y-6),(x+11,y-11))

    def fin(self, x, y, w, h):
        self.poly(RED, (x,y),(x+w//2,y+h*4//5),(x+w,y+h),(x+w*4//5,y+h//3),
                  (x+w//2,y),(x,y+3),edge=INK)
        self.poly(ORANGE,(x+2,y+1),(x+w*3//4,y+h//2),(x+w//2,y+1))
        self.stroke(SUN, 2, (x+2,y+2),(x+w-3,y+h-3*(1 if h>0 else -1)))

    def koi(self, stage, back):
        y = 51-stage*7
        if stage:
            self.horn(18,y-12)
            self.fin(26,y-12,22,-17)
            self.fin(36,y-10,23,-12)
        else:
            self.fin(30,y-10,17,-14)
        self.fin(50,y+2,20,-22)
        self.fin(50,y,21,15)
        self.oval(39,y,18,14,RED,INK)
        self.oval(39,y-2,16,11,ORANGE)
        for i in range(3):
            self.stroke(GOLD,2,(41+i*4,y-6),(44+i*4,y-3),(42+i*4,y))
        self.oval(28,y,17+stage*3,16+stage*3,SAND,INK)
        self.oval(28,y-3,16+stage*3,13+stage*3,IVORY)
        self.oval(26,y-5,14+stage*3,10+stage*3,WHITE)
        self.oval(23,y-12-stage*3,7,4,RED)
        self.oval(21,y-13-stage*3,3,1,ORANGE)
        self.oval(38,y-7,5,7,RED)
        self.oval(41,y,4,3,ORANGE)
        if stage:
            self.horn(33,y-13)
            self.coil(45,y-5,6)
            self.stroke(INK,3,(12,y+6),(8,y+14),(10,y+21),(17,y+22),(20,y+19))
            self.stroke(GOLD,1,(12,y+6),(8,y+14),(10,y+21),(17,y+22),(20,y+19))
        self.eye(17 if back else 22,y,5+stage)
        self.oval(11-stage*3,y+6,3,2,ORANGE,INK)
        self.stroke(RUBY,1,(10-stage*3,y+6),(13-stage*3,y+6))
        self.oval(28,y+7,3,1,RED)
        self.fin(34,y+5,19+stage*5,13+stage*6)
        if back:
            self.fin(36,y+1,21,-8)
        for x0,y0,r in [(6,y-9,2),(11,y-18,3),(58,y+18,2)]:
            self.oval(x0,y0,r,r,JADE,ICE)

    def dragon(self, back):
        self.fin(62,51,15,-20)
        self.fin(63,52,14,6)
        for x,y in [(60,58),(54,52),(47,46),(40,40)]:
            self.fin(x,y,13,-12)
        body = [(63,49),(65,55),(62,62),(55,66),(38,66),(28,60),(28,55),(34,50),(43,47),(44,39),(35,30)]
        for width, color in [(17,INK),(15,JADE),(11,MINT)]:
            self.stroke(color,width,*body)
        self.stroke(IVORY,4,(62,53),(58,59),(48,61),(38,60),(34,56),(37,53),(45,50),(49,45),(48,37))
        for x,y in [(40,66),(48,66),(56,65),(31,51),(38,48)]:
            self.stroke(ICE,2,(x-2,y),(x,y+2),(x+2,y))
        self.horn(17,22)
        for x,y in [(34,21),(43,22),(49,29),(47,37),(37,39)]:
            self.fin(x-4,y,22,-11)
            self.coil(x,y,7,ORANGE,RED)
        self.horn(32,20)
        self.oval(26,28,17,13,IVORY,INK)
        self.oval(25,26,14,10,WHITE)
        self.poly(RED,(12,21),(20,17),(25,17),(20,23),(14,25))
        self.oval(16,36,12,6,IVORY,INK)
        self.oval(9,33,5,3,JADE,INK)
        self.stroke(INK,1,(7,38),(18,38),(23,36))
        self.eye(20 if back else 24,28,5)
        self.stroke(RED,3,(19,23),(26,21),(35,16))
        self.fin(32,28,18,-6)
        self.coil(40,32,6)
        if back:
            self.coil(34,34,7,ORANGE,RED)
        for line in [[(15,36),(23,40),(35,39),(52,29),(65,29),(70,23),(69,19),(65,18)],
                     [(10,37),(5,44),(7,51),(12,53),(15,51)]]:
            self.stroke(INK,3,*line)
            self.stroke(GOLD,1,*line)
        self.stroke(INK,7,(36,44),(25,46),(18,56))
        self.stroke(MINT,5,(36,44),(25,46),(18,56))
        for dx in [-4,0,4]:
            self.stroke(GOLD,2,(18,54),(17+dx,59))

    def lion(self, stage, back):
        x, y = 32, 47-8*stage
        fur, shadow = [(STONE,SLATE),(MINT,JADE),(GOLD,ORANGE)][stage]
        self.stroke(INK,8,(52,58),(65,56),(67,42-stage*4))
        self.stroke(SLATE,5,(52,58),(65,56),(67,42-stage*4))
        self.coil(67,42-stage*4,5+stage,fur,shadow)
        self.oval(46,55,15+stage*2,14,SLATE,INK)
        self.oval(48,52,12+stage*2,10,STONE)
        if stage == 2:
            self.poly(RED,(32,41),(55,44),(74,38),(66,46),(76,48),(56,53),(37,47),edge=INK)
            self.stroke(GOLD,2,(49,46),(60,48),(69,45))
        for px in [22,38,55]:
            self.oval(px,65,7+stage,6,SLATE,INK)
            self.oval(px-1,63,6+stage,4,STONE)
            for dx in [-4,0]:
                self.stroke(SHADE,1,(px+dx,66),(px+dx,69))
        self.oval(x,y+13,12,7,RED,INK)
        self.oval(x-1,y+18,4,4,GOLD,INK)
        self.stroke(RUBY,1,(x-3,y+19),(x+1,y+19))
        radius = 15+stage*3
        self.oval(x,y,radius+3,radius,shadow,INK)
        for sign in [-1,1]:
            ex = x+sign*(radius-2)
            self.oval(ex,y-11,7,7,fur,INK)
            self.oval(ex,y-11,4,4,RUBY)
        for i in range(12):
            a = pi*i/6
            if i in [2,3,4,7,11] or (not stage and i not in [8,9,10]):
                continue
            self.coil(x+round(radius*cos(a)),y+round((radius-2)*sin(a)),5+stage,fur,shadow)
        cx = x-(8 if back else 3)
        self.oval(cx,y+1,15+stage,13+stage,STONE,INK)
        self.oval(cx,y-1,13+stage,10+stage,ICE if stage else '#dbe5d8')
        for sign in [-1,1]:
            ex = cx+sign*(7+stage)
            self.eye(ex,y,5)
            self.stroke(INK,4,(ex-sign*4,y-5),(ex+sign*3,y-6-stage),(ex+sign*6,y-9-stage))
            self.stroke(IVORY,2,(ex-sign*4,y-6),(ex+sign*3,y-7-stage),(ex+sign*6,y-10-stage))
        self.oval(cx,y+9,8,5,INK)
        self.oval(cx,y+11,4,2,RED)
        for dx in [-4,4]:
            self.oval(cx+dx,y+7,5,3,IVORY,INK)
        self.oval(cx,y+4,4,2,INK)
        self.oval(cx-1,y+3,1,0,SLATE)
        self.coil(cx,y-12-stage,5+stage,fur,shadow)
        if stage:
            self.poly(RED,(cx,y-10),(cx-3,y-15),(cx,y-20),(cx+3,y-15),edge=INK)
            self.oval(cx,y-15,1,1,SUN)
        if back:
            for dx,dy in [(13,-8),(16,2),(11,10)]:
                self.coil(cx+dx,y+dy,6+stage,fur,shadow)
        if stage:
            self.stroke(INK,11,(30,49),(20,54))
            self.stroke(SLATE,8,(30,49),(20,54))
            self.oval(15,64,9,9,RUBY,INK)
            self.oval(14,62,7,7,RED)
            self.stroke(GOLD,2,(8,60),(14,64),(21,60))
            self.stroke(GOLD,2,(14,56),(14,71))
            self.oval(14,63,3,3,GOLD,RUBY)
            self.oval(19,54,7,4,STONE,INK)
            for dx in [-4,0]:
                self.stroke(SLATE,1,(19+dx,54),(19+dx,57))


    def marsh(self, stage, back):
        green = ['#87cf58', MINT, GOLD][stage]
        for x in [25, 51]:
            self.oval(x, 66, 7+stage, 5, JADE, INK)
        self.oval(43, 51, 20+stage*3, 16+stage, JADE, INK)
        for x in [29,42,55]:
            self.oval(x, 49, 7+stage, 11, green, SHADE)
        self.oval(42, 36, 24+stage*3, 7, JADE, INK)
        self.oval(42, 34, 23+stage*3, 6, green, INK)
        self.stroke(ICE, 2, (22,34), (43,33), (53,32))
        for x in ([44] if not stage else [33,52]):
            y = 31-stage*4
            for offset in [-9, 9, 0]:
                self.poly('#ff8ba8', (x,y+4),(x+offset-5,y-1),(x+offset,y-10),(x+offset+5,y-1),edge=RUBY)
            self.oval(x, y+2, 4, 3, GOLD)
            self.stroke(JADE, 2, (x,y+5),(x,34))
        if stage == 2:
            for x in [16,66]:
                self.coil(x,38,7,GOLD,ORANGE)
            self.horn(16,35)
        self.oval(20, 53, 13, 12, MINT, INK)
        self.oval(19, 59, 11, 5, IVORY)
        self.eye(14 if back else 18, 51)
        self.oval(25,56,3,1,RED)
        self.stroke(INK,1,(8,58),(14,59),(17,58))
        if back:
            self.oval(35,52,7,9,green,SHADE)

    def mountain(self, row, back):
        if row == 9:
            for side in [-1,1]:
                self.poly(RUBY,(39,46),(40+side*29,22),(40+side*37,44),(40+side*30,41),
                          (40+side*22,53),(40+side*14,50),edge=INK)
                self.stroke(ORANGE,2,(40+side*31,37),(40+side*28,28),(40+side*14,44))
                self.poly(RED,(40+side*8,30),(40+side*17,13),(40+side*16,35),edge=INK)
            self.oval(40,49,15,13,RED,INK)
            self.oval(40,50,9,11,ORANGE,GOLD)
            self.stroke(GOLD,3,(40,44),(40,71))
            self.stroke(INK,3,(33,62),(47,62))
            self.oval(40,36,17,12,SHADE,INK)
            for x in [31,46]:
                self.eye(x-(4 if back else 0),35,4)
            self.poly(IVORY,(36,41),(39,45),(42,41))
        elif row == 10:
            for y in [51,58]:
                self.stroke(RED,3,(45,y),(53,y+10),(46,y+13))
            self.oval(43,47,17,13,WHITE,INK)
            self.stroke(INK,12,(30,48),(22,36),(23,23))
            self.stroke(WHITE,8,(29,48),(22,36),(23,23))
            self.poly(GOLD,(17,26),(2,33),(19,31),edge=INK)
            self.oval(23,25,11,10,WHITE,INK)
            self.oval(24,17,7,4,RED,RUBY)
            self.eye(20 if back else 23,26,4)
            for j in range(3):
                self.poly(WHITE,(34,46),(68+j*3,12+j*13),(62,43+j*5),(47,54),edge=SHADE)
                self.stroke(INK,4,(61,30+j*10),(67+j*3,16+j*13))
        else:
            self.stroke(GOLD,5,(54,54),(72,41),(63,35),(72,23))
            for x in [26,50]:
                self.oval(x,65,7,5,SHADE,INK)
                self.horn(x-4,29)
            self.oval(39,48,22,20,SHADE,INK)
            self.oval(34,53,16,14,RED,INK)
            self.oval(34,53,12,11,IVORY,GOLD)
            self.coil(34,53,7,GOLD,ORANGE)
            self.oval(34,32,20,14,JADE,INK)
            for x in [24,41]:
                self.eye(x-(4 if back else 0),32)
                self.stroke(GOLD,3,(x-6,25),(x+6,27))
            self.coil(54,33,8)
            self.oval(33,39,4,3,INK)
            self.oval(54 if not back else 44,52,7,6,MINT,INK)


def players():
    root = Path(__file__).resolve().parents[1] / 'assets/art'
    base = Image.open(root/'harbor/walker.png').convert('RGBA')
    sheet = Image.new('RGBA', (384,128))
    sheet.paste(base)
    for i, colors in enumerate([(JADE,ICE,RED,RUBY),(RED,ORANGE,SHADE,JADE),(SLATE,STONE,JADE,MINT)], 1):
        from PIL import ImageColor
        lookup = dict(zip([(255,185,64),(255,220,99),(238,89,66),(33,109,118)], colors))
        img = base.copy()
        for x in range(96):
            for y in range(128):
                rgb = img.getpixel((x,y))[:3]
                if rgb in lookup:
                    img.putpixel((x,y),ImageColor.getrgb(lookup[rgb])+(255,))
        sheet.paste(img,(i*96,0))
    sheet.save(root/'day/players.png')


def render():
    players()
    sheet = Image.new('RGBA', (160, 960))
    for row in range(12):
        for back in (False, True):
            sprite = Sprite()
            if row < 2:
                sprite.koi(row, back)
            elif row == 2:
                sprite.dragon(back)
            elif row < 6:
                sprite.lion(row-3, back)
            elif row < 9:
                sprite.marsh(row-6, back)
            else:
                sprite.mountain(row, back)
            frame = ImageOps.mirror(sprite.image) if back else sprite.image
            sheet.paste(frame, (80*back, 80*row))
    sheet.save(Path(__file__).resolve().parents[1] / 'assets/art/day/spirits.png')


if __name__ == '__main__':
    render()
