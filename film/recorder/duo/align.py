import zlib, struct, json, sys
def png(p):
    d=open(p,'rb').read(); o=8; idat=b''
    while o<len(d):
        n=struct.unpack('>I',d[o:o+4])[0]; t=d[o+4:o+8]; c=d[o+8:o+8+n]
        if t==b'IHDR': w,h,bd,ct=struct.unpack('>IIBB',c[:10])
        if t==b'IDAT': idat+=c
        o+=12+n
    raw=zlib.decompress(idat); bpp={2:3,6:4}[ct]; stride=w*bpp+1
    out=bytearray(w*h*bpp); prev=bytearray(w*bpp)
    for y in range(h):
        f=raw[y*stride]; line=bytearray(raw[y*stride+1:(y+1)*stride])
        if f==1:
            for x in range(bpp,len(line)): line[x]=(line[x]+line[x-bpp])&255
        elif f==2:
            for x in range(len(line)): line[x]=(line[x]+prev[x])&255
        elif f==3:
            for x in range(len(line)): line[x]=(line[x]+((line[x-bpp] if x>=bpp else 0)+prev[x])//2)&255
        elif f==4:
            for x in range(len(line)):
                a=line[x-bpp] if x>=bpp else 0; b=prev[x]; c=prev[x-bpp] if x>=bpp else 0
                p=a+b-c; pa,pb,pc=abs(p-a),abs(p-b),abs(p-c)
                line[x]=(line[x]+(a if pa<=pb and pa<=pc else b if pb<=pc else c))&255
        out[y*w*bpp:(y+1)*w*bpp]=line; prev=line
    return w,h,bpp,out
img, info, x0,y0,x1,y1 = sys.argv[1], sys.argv[2], *map(int, sys.argv[3:7])
w,h,bpp,px=png(img)
cols=[(127,211,255),(182,169,255),(230,234,240)]
def hit(x,y):
    i=(y*w+x)*bpp; r,g,b=px[i],px[i+1],px[i+2]
    for k,c in enumerate(cols):
        if abs(r-c[0])<28 and abs(g-c[1])<28 and abs(b-c[2])<28: return k
    return -1
seen=set(); blobs=[]
for y in range(y0,y1):
    for x in range(x0,x1):
        if (x,y) in seen: continue
        k=hit(x,y)
        if k<0: continue
        st=[(x,y)]; seen.add((x,y)); pts=[]
        while st:
            a,b=st.pop(); pts.append((a,b))
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                q=(a+dx,b+dy)
                if q in seen or not(x0<=q[0]<x1 and y0<=q[1]<y1): continue
                if hit(*q)==k: seen.add(q); st.append(q)
        if len(pts)>=12:
            bw=max(p[0] for p in pts)-min(p[0] for p in pts)+1; bh=max(p[1] for p in pts)-min(p[1] for p in pts)+1
            if k==2 and len(pts)/(bw*bh)<0.6: continue   # a white ring (on your list), not a filled dot
            blobs.append((k,sum(p[0] for p in pts)/len(pts),sum(p[1] for p in pts)/len(pts),len(pts)))
print('blobs',len(blobs), 'white', [b for b in blobs if b[0]==2])
J=json.load(open(info)); dots=[d for d in J['dots'] if d['cls']=='d']
def kind(f): return 2 if '230' in f else (0 if '127' in f else 1)
# isolated dots only (no neighbour within 14 css px) to avoid merged blobs
iso=[d for d in dots if all((d is e) or (d['x']-e['x'])**2+(d['y']-e['y'])**2>14**2 for e in dots)]
# initial guess from the white dot and Puerto Rico (largest x among dots below 75% height)
wd=[d for d in dots if kind(d['fill'])==2][0]; wb=max([b for b in blobs if b[0]==2],key=lambda b:b[3])
pr=max([d for d in dots if d['y']>0.8*J['rect'][3]], key=lambda d:d['x'])
prb=max([b for b in blobs if b[2]>y0+0.8*(y1-y0)], key=lambda b:b[1])
s=(prb[1]-wb[1])/(pr['x']-wd['x']); bx=wb[1]-s*wd['x']; by=wb[2]-s*wd['y']
for it in range(3):
    pairs=[]
    for d in iso:
        px_,py_=s*d['x']+bx, s*d['y']+by
        cand=min(blobs,key=lambda b:(b[1]-px_)**2+(b[2]-py_)**2)
        if (cand[1]-px_)**2+(cand[2]-py_)**2<(3*s)**2 and cand[0]==kind(d['fill']): pairs.append((d['x'],d['y'],cand[1],cand[2]))
    n=len(pairs); mx=sum(p[0] for p in pairs)/n; my=sum(p[1] for p in pairs)/n; MX=sum(p[2] for p in pairs)/n; MY=sum(p[3] for p in pairs)/n
    s=sum((p[0]-mx)*(p[2]-MX)+(p[1]-my)*(p[3]-MY) for p in pairs)/sum((p[0]-mx)**2+(p[1]-my)**2 for p in pairs)
    bx=MX-s*mx; by=MY-s*my
    err=max(((s*p[0]+bx-p[2])**2+(s*p[1]+by-p[3])**2)**.5 for p in pairs)
    print('iter',it,'pairs',n,'scale',round(s,5),'offset',round(bx,2),round(by,2),'max err px',round(err,2))
print(json.dumps({'s':s,'bx':bx,'by':by,'cssW':J['rect'][2],'cssH':J['rect'][3]}))
