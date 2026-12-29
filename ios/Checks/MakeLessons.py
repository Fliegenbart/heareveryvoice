"""Rebuild the CC0 exercises and append the dedicated public-domain Andante tasks."""
from itertools import combinations
from pathlib import Path
from collections import Counter
import bisect, json, random
R = random.Random(269347)
folder = Path(__file__).resolve().parents[1] / "HearEveryVoice/Resources"
catalog = json.loads((folder/"Library.json").read_text())
# Keep the existing question bank and the identifiers of saved sessions stable.
data = [p for p in catalog if p["id"]!="bwv528ii"]
pieces = {p["id"]:p for p in data}
for p in data:
    p["lines"] = [list(zip(*[iter(v)]*4)) for v in p["voices"]]
    p["starts"] = [[n[0] for n in v] for v in p["lines"]]
    p["pitches"] = {m%12 for v in p["lines"] for _,_,m,_ in v}

def cut(p, a, b):
    parts = []
    for line, times in zip(p["lines"],p["starts"]):
        i = max(0,bisect.bisect_right(times,a)-1)
        result = []
        for j in range(i,len(line)):
            s,d,m,_ = line[j]
            if s>=b: break
            if s+d>a: result.append((max(a,s)-a,min(b,s+d)-max(a,s),m))
        parts.append(result)
    return parts

def entry(kind,level,p,a,b,voices,first=0,second=-1,split=0,event=-1,shift=0,flag=False):
    return dict(skill=kind,level=level,piece=p["id"],start=a,end=b,voices=voices,
                first=first,second=second,split=split,event=event,shift=shift,flag=flag)

def generate(kind,level,k):
    n = (2,2,3,3,4)[level-1]
    if kind == "count": n = 2+k%3
    if kind in ["switching","pair"] and level==2: n=3
    # Favour a native texture. At other times take a genuine subset from a denser score.
    pool = [p for p in data if len(p["lines"])>=n]
    if R.random() < .72: pool=[p for p in pool if len(p["lines"])==n]
    for _ in range(12000):
        p = R.choice(pool)
        voices = sorted(R.sample(range(len(p["lines"])),n))
        beats = (3,4,4,5,6)[level-1]
        if kind in ["switching","gap"]: beats += 3
        if kind == "count": beats = 4
        if kind == "change": beats = 4 if level<=3 else 5
        length=48*beats
        a = R.randrange(0, p["end"]-length+1, 24)
        b = a + length
        allparts = cut(p,a,b)
        parts = [allparts[v] for v in voices]
        if not all(v and v[0][0]==0 and v[0][1]>=12 and v[-1][1]>=12 and
                   sum(d for s,d,m in v) >= .9*length for v in parts): continue
        def pitch(part,t): return next((m for s,d,m in part if s<=t<s+d),None)
        columns = [[pitch(v,t) for v in parts] for t in range(0,length,6)]
        if any(any(x is not None and y is not None and x<=y for x,y in zip(c,c[1:])) for c in columns): continue
        if sum(None not in col for col in columns) < .84*len(columns): continue
        if max(map(len,parts))>=(12,15,19,21,26)[level-1] + (10 if kind in ["switching","gap"] else 0): continue
        if level<=2 and any(len(v)<2 for v in parts): continue
        first = R.randrange(n) if kind in ["switching","pair"] else k%n
        if n>2 and kind in ["follow","memory"] and R.random()<.42: first=R.randrange(1,n-1)
        line = parts[first]
        second = R.choice([i for i in range(n) if i!=first])
        args = (kind,level,p,a,b,voices)
        if kind=="count":
            if min(map(len,parts))<2: continue
            return entry(*args)
        if kind=="pair":
            first,second = sorted([first,second])
            v,w=parts[first],parts[second]
            delta=[part[-1][2]-part[0][2] for part in (v,w)]
            if any(part[-1][0]+part[-1][1]<length for part in (v,w)): continue
            if min(map(abs,delta))<2: continue
            if (delta[0]>0,delta[1]>0)!=(bool(k%2),bool((k//2)%2)): continue
            return entry(*args,first,second)
        if kind=="switching":
            s=length//2
            left=[m for t,d,m in line if t<s and min(t+d,s)-t>=10]
            right=[m for t,d,m in parts[second] if t+d>s and t+d-max(s,t)>=10]
            if min(len(left),len(right))<2: continue
            if any(t<s and t+d>s and s-t<10 for t,d,m in line): continue
            if left[-1]==left[-2] or right[-1]==right[-2]: continue
            if (left[-1]>left[-2],right[-1]>right[-2])!=(bool(k%2),bool((k//2)%2)): continue
            return entry(*args,first,second,s)
        if len(line)<4 or len(line)>(16 if kind=="gap" else (10 if level<3 else 18)): continue
        # Distractors preserve the rhythm. Don't create voice crossings, doubled pitches or outlier leaps.
        changes=[]
        for i,(s,d,m) in enumerate(line[1:-1],1):
            if d<12 or s<length*.20 or s+d>length*.94: continue
            if kind=="gap" and not (.53*length<=s<.84*length and d>=24): continue
            if kind in ["change","memory","follow"] and d<(24 if level<3 else 12): continue
            shifts=[-5,5,-4,4,-3,3] if level<=2 else ([-3,3,2,-2] if level<=3 else [-2,2,-1,1])
            for shift in shifts:
                alt=m+shift
                if alt%12 not in p["pitches"]: continue
                if alt in (line[i-1][2],line[i+1][2]): continue
                if max(abs(alt-line[i-1][2]),abs(alt-line[i+1][2]))>10: continue
                if any(c[j]!=None and (alt-c[j])*(j-first)<=0 for c in columns[s//6:(s+d+5)//6] for j in range(n) if j!=first): continue
                changes.append((s,shift))
        if not changes: continue
        event,shift=R.choice(changes)
        split=event-(48 if level<=2 else 72) if kind=="gap" else 0
        if kind=="gap" and (split<36 or not any(s<event and s+d>split for s,d,m in line)):continue
        return entry(*args,first,split=split,event=event,shift=shift,flag=bool((k//n+k%n)%2))
    raise RuntimeError((kind,level,k))

def themes(level):
    found=[]
    for p in data:
        if not p.get('theme') or p["group"]!="Fugues":continue
        h=p['theme']
        for target,a,end in h["hits"]:
            if a==h["s"] and target==h["v"]: continue
            b=min(p["end"],end,a+round(p["bpm"]*48*8/60))
            if b-a<72: continue
            parts=cut(p,a,b)
            if any(t!=target and a-36<=s<a+(b-a)*.48 for t,s in h["loose"]): continue
            if not parts[target] or parts[target][0][0]!=0 or len(parts[target])<3:continue
            others=[i for i,line in enumerate(parts) if i!=target and sum(d for s,d,m in line)>(b-a)*.60]
            n=min(len(others)+1,(2,2,3,3,4)[level-1])
            if n<2 or (level>=4 and n<3):continue
            vs=sorted([target]+R.sample(others,n-1))
            if any(sum(m*d for _,d,m in parts[x])/sum(d for _,d,m in parts[x]) <=
                   sum(m*d for _,d,m in parts[y])/sum(d for _,d,m in parts[y]) for x,y in zip(vs,vs[1:])): continue
            found.append(entry("subject",level,p,a,b,vs,vs.index(target)))
    return found

tasks=[]
for kind in ['count','follow','change','switching','gap','memory','pair','subject']:
    for level in range(1,6):
        group=[]
        if kind=='subject':group=themes(level)
        else:
            for k in range(36):
                for _ in range(50):
                    row=generate(kind,level,k)
                    if all((t['piece'],t['start'])!=(row['piece'],row['start']) for t in group):break
                group.append(row)
        assert len(group)>=10
        tasks.extend(group)
    print(kind,Counter(t['level'] for t in tasks if t['skill']==kind))
andante=next(p for p in catalog if p["id"]=="bwv528ii")
tasks.extend([
    entry("count",3,andante,2112,2304,[0,1,2]),
    entry("pair",3,andante,1920,2112,[0,1,2],0,2),
    entry("follow",3,andante,2112,2352,[0,1,2],0,event=2256-2112,shift=2),
    entry("memory",4,andante,6720,6912,[0,1,2],1,event=6864-6720,shift=2,flag=True)
])
for task in tasks[-2:]:
    starts = andante["voices"][task["first"]][::4]
    assert 0 < task["event"] < task["end"]-task["start"]
    assert task["start"]+task["event"] in starts
print(len(tasks),'questions in',len(set(t['piece'] for t in tasks)),'works')
(folder/'Questions.json').write_text(json.dumps(tasks,separators=(',',':'))+'\n')
