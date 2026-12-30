"""Adds one blank pixel after every glyph that fills its whole square (mostly kanji), so neighbours no longer touch.
Usage: python3 scripts/space_pixel_font.py original.ttf out.ttf   (needs fontTools)"""
import sys
from fontTools.ttLib import TTFont
f=TTFont(sys.argv[1]); n=0
for name,(advance,left) in list(f['hmtx'].metrics.items()):
    g=f['glyf'][name]
    if advance==1000 and getattr(g,'numberOfContours',0) and g.xMin<=0 and g.xMax>=1000:
        f['hmtx'][name]=(1083,left); n+=1
f['OS/2'].panose.bProportion=0
f.save(sys.argv[2]); print(n,'glyphs')
