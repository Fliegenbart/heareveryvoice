"""J. S. Bach, Fugue II in C minor, BWV 847. Our transcription of BGA XIV,
Franz Kroll, Breitkopf & Härtel 1866, pp. 8–9, scan IMSLP #02207.
Each line is one measure, S | A | B. Units are sixteenths. c = middle C,
C = next octave, - lowers an octave. Key signature: E-flat, A-flat, B-flat.
! natural, # sharp, b flat, ~ tie continuation, + closing chord.
"""
import json, re
from pathlib import Path
music = """
r16 | r2 C b! C2 g2 a2 C b! C2 D2 | r16
r16 | g2 C b! C2 D2 f g a4 g f | r16
r2 G F# G2 C2 E2 G F# G2 A!2 | e C b! a! g f e d c2 E2 D2 C2 | r16
D2 G F# G2 A!2 C D E4 D C | b2 a!2 b2 C2 f#2 g2 a!2 f#2 | r16
b2 E D E2 g2 a2 F E F2 a!2 | g4 r c d e f g a2 ~1 d e f | r16
b2 G F G2 b!2 C2 D E F4 | g a! b2 ~1 e f g a g f e d2 C b! | r16
~2 E D C b a g f2 A2 G2 F2 | C4 r4 r2 F2 E2 D2 | r2 c b-! c2 g-2 a-2 c b-! c2 d2
E2 D2 E2 F2 b!2 C2 D2 b!2 | r2 a2 g2 f2 g2 f e f2 d2 | g-2 c b-! c2 d2 f- g- a-4 g- f-
C2 G F# G2 D2 E4 r2 E!2 | g4 r2 b!2 C2 C b! C2 g2 | e- c b-! a-! g- f- e- d- c- d- e- d- c- b--b a--b g--
F2 F E! F2 C2 D4 r2 D2 | a4 r2 a!2 b2 b a! b2 f2 | f-- b- a- g- f- e- d- c- b-- c- d- c- b-- a-- g-- f--
E2 E D E2 b2 C2 E D E2 F2 | g4 r2 g2 a2 a2 g2 f2 | e-- a- g- f- e- d-b c- b-- a--2 c2 b-2 a-2
b2 E D E2 F2 a b C4 b a | r2 a-2 b-2 c2 r2 a- g- a-2 f-2 | g-2 f-2 g-2 a-2 d-2 e-2 f-2 d-2
g e f g a b C D E D C D E F G A! | b-2 c2 b-2 a-2 b-2 g-2 f-2 e-2 | e-2 a-2 g-2 f-2 g-2 e-2 d-2 c-2
B f g a b C D E! F Eb D Eb F G A! B! | f-2 db2 c2 b-2 c2 a-2 g-2 f-2 | d-2 b-2 a-2 g-2 a-2 f-2 e-2 d-!2
C^2 B! A! G F! E D C2 E2 D2 C2 | g-2 g f# g2 c2 e2 g f# g2 a!2 | e-2 r8 c-2 b--2 a--!2
a2 a!2 b2 C2 f#2 g2 a!2 f#2 | c2 g f# g2 a!2 b- d e4 d c | r2 e-2 d-2 c-2 d-2 c- b-- c-2 d-2
g2 D C D2 r2 r2 E! D E!2 r2 | a-2 r2 r d e! f# g a! b2 ~1 e! f# g | g--2 c b-! c2 d-2 e-2 d c d2 e-!2
r2 F# E! F#2 r2 r2 a g! a2 r2 | a! b C2 ~1 f# g a! b2 e d e2 g-2 | f-2 e d e2 f-#2 g-4 r g-- a--! b--!
r2 a! g a!2 r2 r2 b! a! b!2 r2 | g-2 f e f2 g-!2 a-2 g f g2 b-!2 | c- d- e-2 ~1 a--! b-- c- d- e- f-2 ~1 b--! c- d-
r2 C b! C2 g2 a2 C b! C2 D2 | c f e d c b-b a- g- f-2 a2 g2 f2 | e-2 r4 e-!2 f-2 f--2 e--b2 d--2
g2 C b! C2 D2 f g a4 g f | e2 d2 e2 f2 b-!2 c2 d2 b-!2 | r2 a--2 g--2 f--2 g--2 f-- e-- f--2 g--2
e2 C b! C2 g2 a4 r2 a!2 | c4 r2 e!2 f2 f e! f2 c2 | c- d- e- d- c- b-- a-- g-- f-- b- a- g- f- e- d- c-
b2 b a! b2 f2 g4 r2 g2 | d4 r2 d2 e2 e d e2 b-2 | b-- c- d- c- b-- a-- g-- f-- e-- a- g- f- e- d- c- b--
~2 a b C b! C a f8 | c8 ~2 d e f e f d | a-- b-- c- b-- a-- g-- f-- e-- d-- g- f- e- d- c- b--! a--!
~2 D C D2 f2 e2 E D E2 g2 | b-!2 r4 b-!2 c2 r4 e2 | g--4 r4 r g-- a--! b--! c- d- e- f-
f2 F E F2 a2 g F E D C b! a! g | d2 r4 f2 ~2 r4 f2 | g- f- a- g- f- e- d- c- b--!2 c- b--! c-2 g--2
C2 F2 E2 D2 r2 a2 g2 f2 | e2 a2 g2 f2 e2 d2 e2 f2 | a--2 c- b--! c-2 d-2 g--2 c- b--! c-2 d-2
g2 f e f2 d2 a2 g2 r2 a!2 | b-!2 c2 d2 b-!2 b-!2 c2 r2 c2 | f-- g-- a--4 g-- f-- e--4 r2 e-2
b!2 C2 f e d c c2 C b! C2 g2 | f d e c ~2 b-!2 c4 r2 e!2 | d-2 c-2 g-2 g--2 c-+c--8
a2 C b! C2 D2 f2 C b! C2 D2 | f4 r2 f+a+b!2 e2 e d e2 f+a2 | ~16
f g a4 g f e!8 | b-!+d2 r2 b-!+d2 r2 c8 | ~8 g-8
"""
parts = [[],[],[]]
for bar, row in enumerate(music.strip().splitlines()):
    assert len(row.split("|")) == 3
    for part, line in zip(parts, row.split("|")):
        pos = bar * 192
        for atom in line.split():
            symbol, duration = re.fullmatch(r'([^0-9]+)(\d*)', atom).groups()
            ticks = int(duration or 1) * 12
            if symbol == "~":
                tied = [n for n in part if n[0]+n[1] == pos]
                assert tied
                for n in tied: n[1] += ticks
            elif symbol != "r":
                for tone in symbol.split("+"):
                    i = "cdefgab".index(tone[0].lower())
                    octave = int(tone[0].isupper()) - tone.count("-") + tone.count("^")
                    delta = {"#":1,"b":-1,"!":0}.get(tone[-1] if len(tone)>1 else "", -int(i in (2,5,6)))
                    pitch = 60 + octave*12 + [0,2,4,5,7,9,11][i] + delta
                    part.append([pos,ticks,pitch,octave*7+i])
            pos += ticks
        assert pos == (bar+1)*192, (bar+1,line,pos%192)
assert bar == 30
# The lowest C pedal lasts through the final G and major third.
for n in parts[2]:
    if n[0] == 28*192+96 and n[2] == 36: n[1] += 96
score = dict(id="wtk2",title="Fugue in C minor",sub="BWV 847",group="The Well-Tempered Clavier I",
    bpm=72,bar=192,up=0,end=5952,voices=[sum(v,[]) for v in parts],
    theme=dict(v=1,s=24,e=384,hits=[[1,24,384],[0,408,768],[2,1176,1536],[0,3672,4032]]))
path = Path(__file__).resolve().parents[1] / "HearEveryVoice/Resources/BWV847.json"
path.write_text(json.dumps(score,separators=(',',':'))+"\n")
print([len(v) for v in parts])
