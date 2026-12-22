"""Original pixel art for the cabin and Pebblet. Run with Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets/art/day'
OUT.mkdir(exist_ok=True)


def cabin():
    image = Image.new('RGB', (480, 270), '#192d44')
    d = ImageDraw.Draw(image)
    ink, wood, honey, cream = '#442f40', '#884341', '#df9458', '#fff2be'
    box = d.rectangle
    box((81, 33, 399, 224), ink)
    for i in range(13):
        y = 44 + i * 13
        for x in range(91 + (i % 2) * -37, 390, 74):
            x0, x1 = max(x, 91), min(x+72, 389)
            color = ['#9c5044', '#ab5842', '#b16644'] if y < 100 else ['#df925d', '#d17b52', '#d88550']
            box((x0,y,x1,y+11),color[(i+x)%3])
            box((x0+3,y+2,x0+14,y+2),honey)
            box((x1-6,y+6,x1-3,y+7),wood)
    for x in (85, 387):
        box((x,38,x+8,215),wood)
        box((x,38,x+2,215),honey)
    for y in (38,95,211):
        box((88,y,392,y+6),wood,ink)
        box((89,y+1,390,y+2),honey)
    for x in (188,286):
        box((x,48,x+37,92),wood,ink)
        for a in (4,20):
            for b in (4,21):
                box((x+a,48+b,x+a+13,48+b+15),'#74d6dc',cream)
                box((x+a+1,48+b+9,x+a+12,48+b+14),'#51afa9')
        box((x-3,88,x+40,92),honey,ink)
    # Quilted bed, rug, door sill and a pair of bedside books.
    box((108,80,169,149),wood,ink,3)
    box((112,88,165,139),cream)
    box((119,90,158,102),'#fff8e1','#ebac75',2)
    box((112,104,165,139),'#20819a')
    for y in (105,112,132):
        box((112,y,165,y+3),'#70e1ca')
    for x in range(119,165,12):
        d.polygon([(x,118),(x+4,122),(x,126),(x-4,122)],cream)
    for x in (108,162):
        box((x,136,x+7,151),honey,ink)
    for i,c in enumerate([ink, '#c15c49', honey,'#b74844']):
        box((188+3*i,132+3*i,292-3*i,183-3*i),c)
    for x in range(203,288,12):
        d.polygon([(x,152),(x+4,157),(x,162),(x-4,157)],honey)
    box((213,204,267,225),honey,ink)
    box((216,210,264,212),wood)
    for x in (337,359):
        box((x,59,x+21,109),wood,ink,2)
        box((x+2,62,x+18,66),honey)
        box((x+6,78,x+9,82),cream)
    for x in (109,350):
        box((x,176,x+18,195),'#b8573f',ink,2)
        for dx,dy in [(0,0),(9,-6),(-9,-5),(1,-15)]:
            d.ellipse((x+dx,163+dy,x+dx+17,180+dy),'#67ae54','#255553',2)
            box((x+dx+5,167+dy,x+dx+10,169+dy),'#bbdb64')
    image.save(OUT/'home.png')


def pebblet():
    image = Image.new('RGBA', (160,80))
    for rear in (False, True):
        tile = Image.new('RGBA', (40,40))
        d = ImageDraw.Draw(tile)
        ink, shade, rock, light = '#242744','#494766','#837b92','#b9adad'
        for x in (9,24):
            d.ellipse((x,29,x+8,37),shade,ink)
        for x in (2,30):
            d.ellipse((x,22,x+8,32),rock,ink)
        d.polygon([(5,28),(6,17),(15,10),(25,10),(33,18),(35,29),(29,34),(11,34)],shade,ink)
        d.polygon([(7,24),(8,18),(15,12),(24,12),(31,19),(29,28),(22,31),(11,30)],rock)
        d.polygon([(8,18),(15,12),(24,12),(26,16),(17,20)],light)
        for x,y in [(20,3),(27,8),(12,9)]:
            d.polygon([(x,y),(x+4,y+5),(x+3,y+10),(x-2,y+11),(x-4,y+6)],'#278a99',ink)
            d.polygon([(x,y+2),(x,y+9),(x-3,y+6)],'#88edcf')
            d.point((x,y+3),'white')
        if rear:
            d.line([(12,15),(19,21),(17,25),(25,32)],shade)
            d.line([(18,24),(24,21)],shade)
        else:
            for x in (11,22):
                d.rectangle((x,21,x+3,25),ink)
                d.rectangle((x,21,x+1,22),'#fff1ca')
                d.line((x,27,x+3,27),'#f59782')
            d.line((17,26,19,26),ink)
        image.paste(tile.resize((80,80),Image.Resampling.NEAREST),(80*rear,0))
    image.save(OUT/'pebblet.png')


if __name__ == '__main__':
    cabin()
    pebblet()
