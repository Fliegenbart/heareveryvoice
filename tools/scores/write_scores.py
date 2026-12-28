"""Finds the subject entries, applies corrections and writes app/data/scores.json."""
import json,os
HERE=os.path.dirname(os.path.abspath(__file__))
D=json.load(open(HERE+"/build/raw.json"))
TH=dict(inv4=(0,12),inv8=(0,12),inv10=(0,9),inv7=(0,8),inv13=(0,8),kdf1=(1,12),kdf2=(3,12),kdf3=(2,8),kdf4=(0,8),kdf9=(1,17),wtk1=(1,14),wtk10=(0,12),sin1=(0,11),sin3=(0,10),sin4=(0,9),sin6=(0,10),sin7=(0,10),sin8=(1,12),sin9=(0,12),sin14=(0,9),sin2=(0,8),sin12=(0,12),sin15=(0,10),kdf8=(0,12),trio5=(0,10))
def find(p,vi,n,tol=2):
    th=p['voices'][vi][:n]; hits=[]
    dt=[b[0]-a[0] for a,b in zip(th,th[1:])]; iv=[b[2]-a[2] for a,b in zip(th,th[1:])]
    for k,v in enumerate(p['voices']):
        for i in range(len(v)-n+1):
            w=v[i:i+n]
            if any(b[0]-a[0]!=d for a,b,d in zip(w,w[1:],dt)): continue
            jv=[b[2]-a[2] for a,b in zip(w,w[1:])]
            if all(abs(x-y)<=tol and (x==0)==(y==0) and x*y>=0 for x,y in zip(iv,jv)): hits.append([k,w[0][0],w[-1][0]+w[-1][1]])
    return hits
for p in D:
    if p['id']=='c269':
        n=[e for e in p['voices'][2] if e[0]==32*48][0]; assert n[2:4]==[57,-2]; n[2],n[3]=59,-1   # BWV 269, bar 11, tenor: the source has A, corrected to B
out=[]
for p in D:
    if p['id'] in TH:
        v,n=TH[p['id']]; h=find(p,v,n); l=find(p,v,max(5,min(n,7))); t=p['voices'][v][:n]
        per=[sum(x[0]==k for x in h) for k in range(len(p['voices']))]
        print(p['id'],n,len(h),per,'loose',len(l))
        if len(h)>=4: p['theme']=dict(v=v,s=t[0][0],e=t[-1][0]+t[-1][1],hits=h,loose=[x[:2] for x in l])
    q={k:p[k] for k in('id','title','sub','comp','group','bpm','bar','up','end','meter','fifths')}
    if 'theme' in p: q['theme']=p['theme']
    q['voices']=[[x for e in v for x in e[:4]] for v in p['voices']]; out.append(q)
s='[\n'+',\n'.join(json.dumps(p,ensure_ascii=False,separators=(',',':')) for p in out)+'\n]\n'
open(os.path.join(HERE,'..','..','app','data','scores.json'),'w').write(s); print(len(out),len(s)//1024,'KB'); from collections import Counter; print(Counter(p['group'] for p in out), Counter(len(p['voices']) for p in out))
