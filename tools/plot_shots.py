import json, math, sys, colorsys
from PIL import Image, ImageDraw
d=json.load(open(sys.argv[1])); out=sys.argv[2]
S=34
def P(x,y): return ((x+6)*S,(23-y)*S)
feeds=[]
for r in d['runs']:
    if r['feed'] not in feeds: feeds.append(r['feed'])
W=int(12.6*S); H=int(24.5*S)
im=Image.new('RGB',(W*len(feeds),H),(12,10,18))
for fi,feed in enumerate(feeds):
    dr=ImageDraw.Draw(im)
    ox=fi*W
    def Q(x,y): a=P(x,y); return (a[0]+ox,a[1])
    for r in d['rails']:
        dr.line([Q(q[0],q[1]) for q in r],fill=(60,60,110),width=int(0.5*S))
    for p in d['prims']:
        c=[(150,150,170),(140,110,80),(200,90,90),(90,220,120),(255,120,60),(255,210,80),(230,120,255),(90,140,160)][p['mat']]
        if p['shape']==0: dr.line([Q(*p['a']),Q(*p['b'])],fill=c,width=max(1,int(2*p['r']*S)))
        elif p['shape']==3:
            x,y=Q(*p['a']); rr=p['r']*S; dr.ellipse([x-rr,y-rr,x+rr,y+rr],outline=c)
        else:
            pts=[Q(p['a'][0]+p['r']*math.cos(t),p['a'][1]+p['r']*math.sin(t)) for t in [p['a0']+(p['a1']-p['a0'])*k/48 for k in range(49)]]
            dr.line(pts,fill=c,width=1)
    runs=[r for r in d['runs'] if r['feed']==feed]
    for i,r in enumerate(runs):
        h=i/len(runs); c=tuple(int(255*v) for v in colorsys.hsv_to_rgb(h*0.85,0.8,1))
        pts=[Q(*q) for q in r['path'][:70]]
        dr.line(pts,fill=c,width=1)
    dr.text((ox+8,8),feed,fill=(255,255,255))
im.save(out)
for feed in feeds:
    print('==',feed)
    line=[]
    for r in d['runs']:
        if r['feed']==feed: line.append(f"{r['delay']*1000:.0f}ms:{r['hit']}({r['vmax']:.0f})")
    print('  '.join(line))
