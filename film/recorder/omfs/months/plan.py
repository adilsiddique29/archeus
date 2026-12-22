# The drum's place at every film frame: January up to December (12 months), quick off the mark, a long soft landing.
import json,sys
FPS,N=30,186; A,B=0.25,5.75      # seconds the move starts and ends
def place(t):
    u=max(0,min(1,(t-A)/(B-A)))
    return 11*(1-(6*u**2-8*u**3+3*u**4))
fr=[]; shown=11; vis=1.0; phase=None; t_in=0
# the app's own title swap: out 70 ms, the newest title in over 170 ms, at least 90 ms before the next
sub=10; dt=1/FPS/sub
for n in range(N):
    p=place(n/FPS); v=(place((n+.5)/FPS)-place((n-.5)/FPS))*FPS
    fr.append(dict(pos=p,speed=v,title=shown,vis=round(vis,3)))
    for k in range(sub):
        t=n/FPS+k*dt; want=round(place(t))
        if phase is None and want!=shown: phase='out'; t_in=0
        if phase=='out':
            t_in+=dt; vis=max(0,vis-dt/.07)
            if t_in>=.07: shown=want; phase='in'; t_in=0; vis=0
        elif phase=='in':
            t_in+=dt; vis=1-(1-min(1,t_in/.17))**2
            if t_in>=.09 and want!=shown: phase='out'; t_in=0
            elif t_in>=.17: vis=1; phase=None
json.dump(fr,open(sys.argv[1],'w')); print(len(fr),fr[0],fr[60],fr[-1],max(abs(f['speed']) for f in fr))
