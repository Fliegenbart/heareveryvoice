"""Reads the notes that extract.sh logged from LilyPond and writes build/raw.json.
Each piece names the staves or voices to use, from top to bottom."""
import re,json,os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),"build"))
from fractions import Fraction as F
Q=48; NAT=[0,2,4,5,7,9,11]
def tk(x):
    v=F(x)*4*Q
    if v.denominator!=1: raise ValueError((x,v))
    return int(v)
sgn={-7:'C-flat',-6:'G-flat',-5:'D-flat',-4:'A-flat',-3:'E-flat',-2:'B-flat',-1:'F',0:'C',1:'G',2:'D',3:'A',4:'E',5:'B',6:'F-sharp'}
IK={2:'C minor',3:'D major',4:'D minor',5:'E-flat major',7:'E minor',8:'F major',10:'G major',11:'G minor',13:'A minor',14:'B-flat major',15:'B minor'}
SK=['C major','C minor','D major','D minor','E-flat major','E major','E minor','F major','F minor','G major','G minor','A major','A minor','B-flat major','B minor']
IB={2:60,3:84,4:92,5:66,7:60,8:96,10:116,11:60,13:69,14:60,15:69}; SB=[72,92,72,60,58,96,72,76,54,88,80,76,80,66,84]
B='J. S. Bach'
P=[]
def add(f,i,t,sub,comp,grp,bpm,sel): P.append(dict(f=f,id=i,title=t,sub=sub,comp=comp,group=grp,bpm=bpm,sel=sel))
for n in IK: add(f'bach-invention-{n:02d}',f'inv{n}',f'Invention No. {n} in {IK[n]}',f'BWV {771+n}',B,'Inventions',IB[n],['=one','=two'])
add('bwv855b','wtk10','Fugue in E minor','BWV 855, The Well-Tempered Clavier I',B,'Fugues',84,['=one','=two'])
for n in range(1,16): add(f'bwv{786+n}',f'sin{n}',f'Sinfonia No. {n} in {SK[n-1]}',f'BWV {786+n}',B,'Sinfonias',SB[n-1],['v=VA','v=VB','v='])
add('bwv529','trio5','Trio Sonata No. 5 in C major','BWV 529, first movement',B,'Organ',88,['v=rightOne','v=leftOne','v=pedalOne'])
for r,n,b in [('II',2,112),('III',3,112),('IV',4,132),('IX',9,152),('X',10,120)]: add('contrapunctus'+r,f'kdf{n}','Contrapunctus '+r,'BWV 1080, The Art of Fugue',B,'Fugues',b,'staff')
add('contrapunctusI','kdf1','Contrapunctus I','BWV 1080, The Art of Fugue',B,'Fugues',112,['#8','#2','#7','#6'])
add('contrapunctusVIII','kdf8','Contrapunctus VIII','BWV 1080, The Art of Fugue',B,'Fugues',100,'staff')
add('wtk1-fugue1','wtk1','Fugue in C major','BWV 846, The Well-Tempered Clavier I',B,'Fugues',60,['v=soprane','v=alt','v=tenor','v=bass'])
add('bach_BWV_230_Lobet_den_Herrn_alle_Heiden','lobet','Lobet den Herrn, alle Heiden','BWV 230, motet',B,'Choral',126,['=tracka','=trackb','=trackc','=trackd'])
add('Nunc-dimittis','nunc','Nunc dimittis','Op. 69 No. 1','Felix Mendelssohn','Choral',76,['v=sopVoice','v=alt','v=tenVoice','v=basVoice'])
add('Oyseaux-Endfassung','oyseaux','Le Chant des oiseaux','1529','Clément Janequin','Choral',200,['v=discantus*','v=altusNote*','v=tenorNote*','v=bassusNot*'])
add('Ave_Maris_Stella-2e_verset','avemaris','Ave maris stella, second verse','Hymns for organ, 1623','Jean Titelouze','Organ',100,['v=soprano','v=alto','v=tenor','v=basse'])
add('Pange_Lingua-2e_verset','pange','Pange lingua, second verse','Hymns for organ, 1623','Jean Titelouze','Organ',100,['v=soprano','v=alto','v=tenor','v=basse'])
V=['v=Soprane','v=Alto','v=Tenor','v=Basse']; H=['v=sop','v=alto','v=tenor','v=bass']; C='chord'
for a in [('bwv_269','c269','Aus meines Herzens Grunde','BWV 269',B,80,V),('bwv347','c347','Ich dank dir, lieber Herre','BWV 347',B,76,V),
 ('O_Haupt_voll_Blut','haupt','O Haupt voll Blut und Wunden','St Matthew Passion',B,66,['v=one','v=two','v=tenore','v=basso']),
 ('paulus_3','paulus3','Allein Gott in der Höh sei Ehr','St Paul, Op. 36','Felix Mendelssohn',76,['=soprano','=alto','=tenor','=bass']),
 ('paulus_9','paulus9','Dir, Herr, dir will ich mich ergeben','St Paul, Op. 36','Felix Mendelssohn',72,['=soprano','=alto','=tenor','=bass']),
 ('Old100','old100','Old Hundredth','harmonised by John Dowland','Genevan Psalter',116,H),('st_anne','stanne','St Anne','O God, our help in ages past','William Croft',84,C),
 ('es_ist_ein_ros','ros',"Es ist ein Ros entsprungen",'Lo, how a rose e’er blooming','Michael Praetorius',88,C),('eventide','eventide','Eventide','Abide with me','W. H. Monk',76,C),
 ('nicaea','nicaea','Nicaea','Holy, holy, holy','J. B. Dykes',92,C),('melita','melita','Melita','Eternal Father, strong to save','J. B. Dykes',88,C),
 ('lauda_anima','lauda','Lauda anima','Praise, my soul, the King of heaven','John Goss',96,C),('dix','dix','Dix','As with gladness men of old','Conrad Kocher',92,C),
 ('regent_square','regent','Regent Square','Angels from the realms of glory','Henry Smart',100,C),('Leoni','leoni','Leoni','The God of Abraham praise','Traditional',92,H),
 ('WinchesterNew','winchester','Winchester New','harmonised by W. H. Monk','Hamburg, 1690',88,['v=sop','v=alt','v=tenor','v=bass']),('LoveDivine','stainer','Love Divine','Love divine, all loves excelling','John Stainer',92,H),
 ('Diademata','diademata','Diademata','Crown him with many crowns','George Elvey',160,H),('CwmRhondda','cwm','Cwm Rhondda','Guide me, O thou great Redeemer','John Hughes',100,H),
 ('adeste_fideles','adeste','Adeste fideles','O come, all ye faithful','J. F. Wade',100,C),('first_noel','noel','The First Noel','English carol','Traditional',96,C),
 ('st_denio','denio','St Denio','Immortal, invisible, God only wise','Welsh traditional',104,C),('stille_nacht','stille','Stille Nacht','Silent night','Franz Xaver Gruber',72,C)]:
    add(*a[:5],'Chorales & hymns',a[5],a[6])
nm=lambda m:'C C# D Eb E F F# G Ab A Bb B'.split()[m%12]+str(m//12-1)
out=[]
def parse(p):
    T=open(p['f']+'.log',errors='ignore').read()
    N=[a.split('|') for a in re.findall(r'^@N (.*)$',T,re.M)]; assert all(len(a)==11 for a in N)
    ties=set(tuple(a.split('|')) for a in re.findall(r'^@T (.*)$',T,re.M))
    M=[a.split('|') for a in re.findall(r'^@M (.*)$',T,re.M)]
    K=[a.split('|') for a in re.findall(r'^@K (.*)$',T,re.M)]
    sc0=N[0][0]; N=[a for a in N if a[0]==sc0 and a[6]=='0']
    def ev(sel): return sorted([(tk(a[5]),tk(a[7]),int(a[8]),int(a[9]),float(F(a[10])),(a[3],a[5]) in ties) for a in sel],key=lambda e:(e[0],-e[2]))
    warn=[]
    if p['sel']=='staff': groups=[ev([a for a in N if a[1]==s]) for s in dict.fromkeys(a[1] for a in N)]
    elif p['sel']=='chord':
        st=list(dict.fromkeys(a[1] for a in N))[:2]; groups=[]
        for s in st:
            E=ev([a for a in N if a[1]==s]); by={}
            for e in E: by.setdefault(e[0],[]).append(e)
            hi=[];lo=[]
            en=lambda v:(v[-1][0]+v[-1][1]) if v else 0
            for t in sorted(by):
                c=by[t]; fh=en(hi)<=t; fl=en(lo)<=t
                if len(c)>=2 and fh and fl:
                    hi.append(c[0]);lo.append(c[-1])
                    if len(c)>2: warn.append('X')
                elif len(c)==1 and fh and fl: hi.append(c[0]);lo.append(c[0]);warn.append('unison')
                elif len(c)==1 and fh: hi.append(c[0])
                elif len(c)==1 and fl: lo.append(c[0])
                else: warn.append('CLASH')
            groups+=[hi,lo]
    else:
        groups=[]
        for s in p['sel']:
            if s[0]=='#': g=[a for a in N if a[1]==s[1:]]
            elif s.startswith('v='): g=[a for a in N if (a[4].startswith(s[2:-1]) if s.endswith('*') else a[4]==s[2:])]
            else: g=[a for a in N if a[2].lstrip('\\').replace('new:','')==s[1:] or a[2]==s[1:] or a[4]==s[1:]]
            groups.append(ev(g))
    vs=[]
    for g in groups:
        m=[]
        for s,d,pn,st,al,tie in g:
            if m and m[-1][0]==s: warn.append('same'); continue
            if m and m[-1][4] and m[-1][2]==pn and m[-1][0]+m[-1][1]==s: m[-1][1]+=d; m[-1][4]=tie; continue
            if m and m[-1][0]+m[-1][1]>s: warn.append('over'); m[-1][1]=s-m[-1][0]
            assert NAT[st%7]+12*(st//7)+60+int(2*al/2*2/1 if False else al*2)==pn,(pn,st,al)
            m.append([s,d,pn,st,tie])
        vs.append(m)
    vs.sort(key=lambda v:-sum(e[2]*e[1] for e in v)/max(1,sum(e[1] for e in v)))
    k0=[k for k in K if k[1]=='0']; al=re.findall(r'\((\d) \. (-?1/2)\)',k0[-1][2]) if k0 else []
    fifths=sum(1 if a=='1/2' else -1 for _,a in al)
    kch=sorted({(k[1],k[2]) for k in K if k[1]!='0'})
    bar=tk(M[0][1]); up=-tk(M[0][2]); mt=re.findall(r'(\d+) \. (\d+)',M[0][3])[0]
    end=max(e[0]+e[1] for v in vs for e in v)
    own=[]; last=-1
    for m in M:
        if tk(m[0])<=last: break
        last=tk(m[0]); own.append(m)
    ch=[tk(m[0]) for m in own if tk(m[0])>0 and (tk(m[0])<end) and m[1]!=M[0][1]]
    if ch and p['id'] not in('c269','c347','diademata'):
        warn+=['CUT%.1f'%((ch[0]-up)/bar)]; end=ch[0]
        vs=[[[e[0],min(e[1],end-e[0])]+e[2:] for e in v if e[0]<end] for v in vs]
    return vs,bar,up,mt,fifths,kch,len(M),end,warn
from collections import Counter
for p in P:
    try: vs,bar,up,mt,ff,kch,nm_,end,warn=parse(p)
    except Exception as e: print('FAIL',p['id'],repr(e)[:150]); continue
    gaps=[round(100*(1-sum(e[1] for e in v)/end)) for v in vs]
    cross=0;N=0
    print(f"{p['id']:10}{len(vs)}v {'/'.join(mt)} up{up/Q:g} bars{(end-up)/bar:.2f} fifths{ff}{' KEYCH%d'%len(kch) if kch else ''}{' METER%d'%nm_ if nm_>1 else ''} {[len(v) for v in vs]} rest{gaps} {[nm(min(e[2] for e in v))+'-'+nm(max(e[2] for e in v)) for v in vs]} {dict(Counter(warn))} | {' '.join(nm(e[2]) for e in vs[0][:8])}")
    p.update(voices=vs,bar=bar,up=up,meter=[int(x) for x in mt],fifths=ff,end=end); out.append(p)
json.dump(out,open('raw.json','w')); print(len(out))
