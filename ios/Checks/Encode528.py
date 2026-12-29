"""J.S. Bach, Sonata IV, BWV 528, Andante (B minor).
Score used: Wilhelm Rust (ed.), Bach-Gesellschaft XV, Leipzig 1867, pp. 43–46.
IMSLP #01313 https://s9.imslp.org/files/imglnks/usimg/9/97/IMSLP01313-BWV0528.pdf
Scan SHA-256 f3175ab6f5286a163cce94ad638889d7f883131b12979d8bd5f0c551793548e3.
One measure per row, upper manual | lower manual | pedal. A duration is a count
of 32nds (default 1), ~ extends the preceding sound, r is silence. c = C4
(C3 for pedal), capitals raise and - lowers by an octave. F and C are sharp
unless cancelled (!). Other accidentals are repeated explicitly. The study
version keeps the principal notes of ornaments. No added fermata delays.
"""
from pathlib import Path
import re, json

music = """
r4 f4 b4 E4 C4 e4 a4 D4 | r32 | b4 r4 g4 r4 a4 r4 f4 r4
b4 d4 g4 C!4 a#2 E2 D2 C2 C6 b2 | r32 | g4 r4 e4 r4 f4 b-4 f4 f-4
b2 b C D2 b2 e2 b2 G4 ~2 a b C2 a2 d2 a2 F4 | r4 f4 b4 E4 C4 e4 a4 D4 | b-4 r4 g-4 r4 a-4 r4 f-4 r4
~2 g a b2 g2 c!2 g2 E4 ~2 a#2 b2 C2 a#6 b2 | b4 d4 g4 C!4 a#2 E2 D2 C2 C6 b2 | g-4 r4 e-4 r4 f-4 b-4 f4 f-4
b4 r4 r2 D C D2 B2 C4 r4 r2 C b C2 A2 | b2 b C D2 b2 e2 b2 G#4 ~2 a b C2 a2 d2 a2 F4 | b-4 b4 g#4 e4 a-4 a4 f4 d4
b2 b C D2 b2 g#2 D2 B4 ~2 A G# A2 F2 E#6 F2 | ~4 E#4 r2 G# F G#2 E#2 C6 D2 g#6 f2 | g-#4 g#4 e#4 c4 f4 b4 C4 c4
F4 C4 F4 B4 G#4 b4 E4 A4 | f2 f g# a2 f2 b-2 f2 D4 ~2 e f g#2 e2 a-2 e2 C4 | f4 r4 d4 r4 e!4 r4 c4 r4
F4 a4 D4 G!4 E#2 B2 A2 G#2 G#6 F2 | ~2 d e f2 d2 f-!2 d2 b4 ~2 e#2 f2 g#2 e#6 f2 | d4 r4 b-4 r4 c4 f4 C4 c4
F2 f g# a2 f2 b-2 f2 D4 ~2 e f g#2 e2 a-2 e2 C4 | f4 c4 f4 b4 g#4 b-4 e4 a4 | f4 r4 d4 r4 e!4 r4 c4 r4
~2 d e f2 d2 f-!2 d2 b4 ~2 e#2 f2 g#2 e#6 f2 | f4 a-4 d4 g!4 e#2 b2 a2 g#2 g#6 f2 | d4 r4 b-4 r4 c4 f-4 c4 c4
f4 r4 r8 r2 b C D2 b2 E!2 b2 F2 b2 | f2 f g# a#2 f2 b2 f2 C2 f2 D16 | e-4 f4 g#4 a#4 b4 b-4 c4 d4
G!16 ~2 a b C b a2 D2 a2 E2 a2 | ~2 e f g! f e2 a!2 e2 b2 e2 C16 | e-4 e4 f4 g!4 a4 a-4 b-4 c4
F16 ~2 g a b g f g C g f g D g f g | ~2 d e f d c d g d c d a d c d b8 r4 g4 | c-4 d4 e4 f4 g-4 g4 a4 b4
E g f e f2 D2 C6 D2 D8 r8 | ~2 a b a2 g f e6 d2 d2 a g f2 a2 e2 a2 d2 a2 | c4 d4 a4 a-4 c-4 d4 c4 b-4
r2 E D C2 E2 b2 E2 a2 E2 g2 e2 b4 r8 | c2 a-2 e4 r8 r2 b a g a b2 f2 b2 e2 b2 | a-4 a4 g4 f4 e4 e4 d4 c4
r2 F E D E F2 C2 F2 b2 F2 a2 f2 C4 r8 | d2 b-2 f4 r8 r2 C b a C D C g# C D C f C D C | b-4 b4 a4 g#4 f4 f4 e4 d4
r2 C b a C D C g# C D C f C D C e#4 F4 E#4 D#4 | e#4 F4 E#4 D#4 C E# F G# A F C A G# E# C G# F D# b# F | c4 r4 r8 c4 r4 r8
C E# F G# A F C A G# E# C G# F D# b# F E#2 C D# E#2 C2 F2 C2 G#2 C2 | E#4 f4 e#4 d#4 c4 r4 r8 | c4 r4 r8 r4 c4 d#4 e#4
A16 ~2 b C D! C b2 E2 b2 F2 b2 | r2 f g# a2 f2 b2 f2 C2 f2 D!16 | f4 f4 g#4 a4 b4 b-4 c4 d4
G#16 ~2 a b C a g# a D a g# a E a g# a | ~2 e f g# f e2 a2 e2 b2 e2 C16 | e4 e4 f4 g#4 a4 a-4 b-4 c4
F8 r4 D4 ~2 E F E2 D C b6 a2 | ~2 d e f d c d g# d c d a d c d b d c b- c2 a2 g#6 a2 | d4 d4 e4 f4 g-#4 a-4 e4 e-4
a2 a b C!2 a2 d#2 C!2 A4 ~2 b C D#2 b2 E2 a2 C!4 | a8 r2 D# E F2 C!2 b4 r4 r2 D# E F2 a2 | a-4 g!4 f4 e4 d#4 b-4 c4 d#4
~2 b2 G4 ~ F E D# C! b a g C!6 A2 E4 D#3 E | g2 g a b2 g2 e2 a2 E4 ~ D! C! b a g f e g4 f3 e | e4 d!4 c!4 b-4 a-4 e-4 b-4 b-4
E4 b4 E4 A4 F4 a4 D4 G4 | e2 e f g2 e2 a-2 e2 C!4 ~2 d e f2 d2 g-2 d2 b4 | e4 r4 c!4 r4 d!4 r4 b-4 r4
E4 g4 C!4 F!4 D#2 A2 G2 F2 F6 E2 | ~2 c! d e2 c!2 f-!2 c!2 a4 ~2 d#2 e2 f#2 d#6 e2 | c!4 r4 a-4 r4 b-4 e4 b4 b-4
E2 E F G2 E2 a2 E2 C^!4 ~2 D E F2 D2 g2 D2 B4 | e4 a-4 e4 a4 f4 a-4 d4 g4 | e4 r4 c!4 r4 d!4 r4 b-4 r4
~2 C! D E2 C!2 f!2 C!2 A4 ~2 D#2 E2 F2 D#6 E2 | e4 g-4 c!4 f!4 d#2 a2 g2 f2 f6 e2 | c!4 r4 a-4 r4 b-4 e4 b4 b-4
E4 r4 r8 r2 a b C!2 a2 D!2 a2 E2 a2 | e2 e f g2 e2 a2 e2 b2 e2 C!16 | e-4 e4 f4 g4 a4 a4 b4 C!4
F16 ~2 g a b a g2 C!2 g2 D2 g2 | ~2 d e f e d2 g2 d2 a2 d2 b16 | d4 d4 e4 f4 g4 g4 a4 b4
E16 ~2 D E F D C D G D C D A D C D | ~2 c! d e c! b- c! f c! b- c! g c! b- c! a8 r4 d4 | c!4 b4 a4 g4 f4 d4 e4 f4
B A G F G2 E2 F6 G2 G4 r4 r8 | ~2 g a b g C!2 b4 a2 g2 g2 D C! b2 D2 a2 D2 g2 D2 | g4 c!4 d4 c-4 g-4 g4 f4 e4
r2 A G F2 A2 E2 A2 D2 A2 C!2 a2 E4 r8 | f2 d2 a4 r8 r2 E D C! D E2 b2 E2 a2 E2 | d4 d4 c!4 b-4 a-4 a4 g4 f4
r2 B A G A B2 F2 B2 E2 B2 D2 b2 F4 r8 | g2 e2 b4 r8 r2 F E D F G F C# F G F b F G F | e4 e4 d4 c4 b-4 b4 a4 g4
r2 F E D F G F C F G F b F G F a#4 B4 A#4 G#4 | a#4 b4 a#4 g#4 f a# b C D b f D C a# f C b g# e# b | f4 r4 r8 f4 r4 r8
F E D C D b f D C a# f C b g# e# b a#4 r4 r8 | a#4 b4 a#4 g#4 f2 f g a!2 f2 b2 f2 C2 f2 | f4 r4 r8 r4 f4 g#4 a#4
r2 b C D2 b2 E!2 b2 F2 b2 G!16 | D16 ~2 e f g! f e2 a!2 e2 b2 e2 | b4 b4 C4 D4 e4 e4 f4 g!4
~2 a b C b a2 D2 a2 E2 a2 F16 | C16 ~2 d e f d c d g d c d a d c d | a4 a4 b4 C4 d4 d4 e4 f4
~2 g a b g f g C g f g D g f g E2 g2 f2 D2 e2 D2 C2 e2 | b8 r4 b4 a8 g8 | g4 g4 a4 b4 c4 d4 a4 a#4
C2 e2 d2 b2 c2 b2 a2 c!2 a2 c!2 b-2 g2 a-2 g2 f2 a-2 | f8 e8 d8 c!8 | b4 d4 e4 f4 g4 b-4 c!4 c-#4
f2 a-2 g-2 e2 f-2 e2 d2 b2 a#4 f4 b4 E4 | b-4 e4 ~2 f g f e d2 c#8 r4 b-4 | e-4 c4 a-#4 b-4 f-2 f2 e2 f2 d2 b2 g4
C4 e4 a4 D4 b4 d4 g4 C!4 | e4 a4 f4 a-4 d4 g4 e4 g-4 | ~2 a2 c2 a2 d2 a2 f4 ~2 g2 b-2 g2 c!2 g2 e4
a#2 G2 F2 E2 D4 C2 b2 b2 b C D2 b2 e2 b2 G4 | f-2 a-#2 b-2 c2 a-#6 b-2 b-4 f4 b4 E4 | ~2 c2 d2 b-2 f4 f-4 b-4 r4 g-4 r4
~2 a b C2 a2 d2 a2 F4 ~2 g a b2 g2 c!2 g2 E4 | C4 e4 a4 D4 b4 d4 g4 C!4 | a-4 r4 f-4 r4 g-4 r4 e-4 r4
~2 a#2 b2 C2 a#6 b2 e#8 r4 e!4 | a#2 E2 D2 C2 C6 b2 b8 r4 C2 D E | f-4 b-4 f4 f-4 g-#8 r4 g-!4
~4 d2 e2 c6 b-2 b-16 | a#4 b2 C2 a#6 b2 b16 | f-4 b-4 f4 f-4 b-16
"""
def encode():
    parts = [[],[],[]]
    for bar, row in enumerate(music.strip().splitlines()):
        lanes = row.split('|')
        assert len(lanes)==3
        for lane, (part,line) in enumerate(zip(parts,lanes)):
            pos=bar*192
            for symbol in line.split():
                name, duration = re.fullmatch(r'([^0-9]+)(\d*)',symbol).groups()
                length=int(duration or 1)*6
                if name=="~":
                    assert part and sum(part[-1][:2])==pos,(bar+1,lane)
                    part[-1][1]+=length
                elif name!="r":
                    assert re.fullmatch('[a-gA-G][-^]*[#!]?',name)
                    octave=int(name[0].isupper())-name.count('-')+name.count('^')-int(lane==2)
                    letter='cdefgab'.index(name[0].lower())
                    alter={'#':1,'!':0}.get(name[-1], int(letter in [0,3]))
                    part.append([pos,length,60+12*octave+[0,2,4,5,7,9,11][letter]+alter,7*octave+letter])
                pos+=length
            assert pos==(bar+1)*192,(bar+1,lane,pos%192)
    assert bar==44
    for part in parts:
        assert all(x[0]+x[1]<=y[0] for x,y in zip(part,part[1:]))
        assert sum(part[-1][:2])==8640
    return parts

def record():
    parts=encode()
    return dict(id='bwv528ii',title='Trio Sonata No. 4 in E minor · II. Andante',
                sub='BWV 528, Organ Sonata',comp='J. S. Bach',group='Organ',bpm=48,
                bar=192,up=0,end=8640,meter=[4,4],fifths=2,
                voices=[[n for note in voice for n in note] for voice in parts],
                theme=dict(v=0,s=24,e=384,hits=[[0,24,384],[1,408,768]]))
if __name__=="__main__":
    path=Path(__file__).resolve().parents[1]/"HearEveryVoice/Resources/Library.json"
    works=json.loads(path.read_text())
    piece=record()
    works=[w for w in works if w["id"]!=piece["id"]]+[piece]
    path.write_text(json.dumps(works,ensure_ascii=False,separators=(',',':'))+"\n")
    print("BWV 528/2",len(works),"works,",[len(v)//4 for v in piece["voices"]],"notes")
