"""Build the separate listening-test bank. Run with Python 3, no downloads.
Hand-entered from J.S. Bach, Das Wohltemperirte Clavier, Bach-Gesellschaft
Ausgabe XIV, Franz Kroll, Breitkopf & Härtel, Leipzig 1866, scans at
https://github.com/humdrum-tools/bach-wtc-fugues/tree/master/reference-edition
Key 1f06 references wtc1f06.pdf. Number after key is the opening measure.
Each line gives sounding MIDI pitches (0 = rest), colon + relative duration.
Tied notes combined, no ornaments or ossias, exercise tempo, excerpt boundaries.
"""
from pathlib import Path
import json

rows = []
keys = "C-Dur c-Moll Cis-Dur cis-Moll D-Dur d-Moll Es-Dur dis-Moll E-Dur e-Moll F-Dur f-Moll Fis-Dur fis-Moll G-Dur g-Moll As-Dur gis-Moll A-Dur a-Moll B-Dur b-Moll H-Dur h-Moll".split()

def add(key, measure, bar, *lines):
    book, number = map(int, key.split("f"))
    bwv = (845 if book == 1 else 869) + number
    raw = []
    for line in lines:
        t = 0
        part = []
        for n in line.split():
            pitch, _, count = n.partition(":")
            length = int(count or 1)
            if int(pitch):
                part.append((t, length, int(pitch), 0))
            t += length
        raw.append((t, part))
    assert len(raw) == 3 and len(set(t for t, _ in raw)) == 1, (key, [t for t, _ in raw])
    assert t % bar == 0
    unit = {12:24, 16:18, 18:16, 20:14, 24:12, 32:9, 36:8, 48:6}[t]
    voices = [[v for a,b,c,d in part for v in (a*unit,b*unit,c,d)] for _,part in raw]
    assert min(len(set(v[2::4])) for v in voices) >= 2
    rows.append(dict(id=key, title="Fuge in "+keys[number-1], sub=f"BWV {bwv}, WTK {'I'*book} · ab Takt {measure}",
                     group="Prüfung", bpm=60, bar=bar*unit, up=0, end=t*unit, voices=voices))

add("1f06",10,12,
    "74:4 74:4 71:4 72:4 72:4 69:4",
    "0 69 67 69 65:4 62:4 0 67 65 67 63:4 60:4",
    "55 53 52 53 57 55 53 55 55 53 52 53 53 52 50 52 55 53 51 53 53 51 50 51")
add("1f07",10,16,
    "79:5 72 74 75 77:6 75:2",
    "72:2 70:2 68:4 68 72 70 68 67:4",
    "52 60 55 52 53 60 56 53 50 58 53 50 51 58 55 51")
add("1f09",25,16,
    "69:4 68:2 76:2 78:4 0 71 73 75",
    "59 57 59 61 59 57 59 61 57 56 57 59 57 56 57 59",
    "52:2 47:2 54:8 52:4")
add("1f11",10,6,
    "65 64 62 64 65 67 69 72 70 69 67 65 64:6 65:2 69:2 65:2",
    "57:4 62:2 64:2 67:2 60:12 65:2",
    "50:2 48:2 46:2 48:2 41 43 45 46 46 48 46 45 43:2 45 43 41 43 45 46")
add("1f15",16,12,
    "74:2 74:2 72:2 71:2 69:2 67:2 72 74 76:5 74 72 71 69 72",
    "71:2 65:2 64:2 62:2 60:2 59:2 0:4 67:2 66:6",
    "43 45 47 43 48 43 50 43 52 43 53 43 52 50 48 52 47 52 45 52 43 52 42 52")
add("2f01",10,8,
    "72:3 69 70:3 67 69:4 71:2 72:4 72:4 71:2",
    "67 64 65:3 62 64:4 62:2 67:4 65 69 67 69 62:4",
    "57:4 55:4 0:2 53 52 53 55 52 53 50 53 52 53 55 57 53 55")
add("2f04",31,12,
    "70:3 72:3 73:3 69:6 68:6 66:3",
    "66 64 66 63 68 66 64 63 64 61 66 64 63 61 63 59 64 63 61 63 64 63 64 61",
    "51:3 56:3 49:3 54:3 47:3 52:3 45:6")
add("2f10",18,12,
    "71:8 64 63:2 64 72:8 66 67:2 69",
    "66:2 63 64:2 66 67:6 67:2 64 66:2 67 69:6",
    "55 57 59 57 55 54 52 62 60 59 57 55 57 59 60 59 57 55 54 64 62 60 59 57")
add("2f11",35,6,
    "72 70 69 70:4 72 70 69 70 67 66 64 62 67:3",
    "0:3 55 57 59 60:9 58 57 55",
    "50 52 54 55:2 53 52:3 51:3 50:6")
add("2f12",14,8,
    "67:2 73:2 72:6 73:2 72:6 73:2 72:4",
    "64:6 64:2 65:5 68 67 65 64 67 70:3 67 65 64",
    "58 56 55 56 58 61 60 58 56 55 53 55 56 60 58 56 55 53 52 53 55 58 56 55")
add("2f13",25,8,
    "70:2 68:2 77:2 68:2 68:2 66:2 71:2 71:2",
    "66:2 65:2 0:2 65:2 65:2 63:2 0:2 63:2",
    "59 58 59 56 62 61 62 58 63 58 47 46 47 42 39 42")
add("2f14",9,8,
    "66:2 0 71 68 64 0 69 66 63 0 68 65 61 66:2",
    "54:2 0:4 52:2 57:2 62:2 56:2 0 57",
    "45 42 50:3 49 47 49:2 54 47:3 44 45 42")
add("2f15",19,6,
    "79 72 74 78:5 76:6 74:6 73 71 73:2",
    "69:4 69:2 67:4 67:2 66:4 66:2 64:4 67:2",
    "60 57 54 57 50 54 59 57 55 57 59 61 62 61 59 57 55 54 55 52 57 55 54 52")
add("2f19",6,16,
    "74 78 76 74 76 71 73 74 73 74 76 78 76 81 80 78",
    "71:4 0:2 67:2 69:2 67:2 69:2 71:2",
    "68:4 0:2 64:2 57:2 59:2 61:2 63:2")
add("2f21",23,6,
    "77:10 75:3 75 74 72 74 70 67 74 72 70 72 69",
    "75 74 74 72 72 70 70 69 69 67 67 65 65:6 64:2 63:4",
    "41 46 46 45 45 43 43 48 48 46 46 45 45:2 46:6 45:4")
add("2f24",31,6,
    "62:2 61:8 66:2 62:2 64:2 66:2",
    "59:2 61 59 57 56 57:2 59:2 61:4 59:2 57:2",
    "44 54 53 56 49 52 42 54 44 54 45 54 47 54 49 54 50 54")

add("2f03",10,32,
    "72:4 75:4 68:4 73:4 70:4 0:4 72:4 0:4",
    "63:4 66:4 65:4 68:6 68:2 66:2 65:2 63:2 61:2 60 61 63:2",
    "56:2 44:2 46:2 48:2 49:2 51:2 53 51 49:2 54:4 51:4 0:4 56:4")
add("2f18",15,6,
    "80:2 79 80:2 83 73:2 75 76 75 73",
    "73 75 76 75 73 71:2 70 68 66:3",
    "57 59 61 59 64 56 57 61 59 61 59 57")
add("1f19",17,18,
    "81:2 80 78 80:4 78:2 76:4 75:2 78:2 71:8 69:2 69:2 68:6",
    "71:8 69:2 73:2 66:8 64:2 68:2 61:6 66:2 59:2 64:2",
    "63:2 59:2 64:2 57:8 59:2 54:2 56:8 49:2 54:2 51:2 52:4")
add("2f20",8,32,
    "72:4 69:4 66:4 74:4 71:4 67:4 64:4 72:4",
    "57:4 0 57 59 60 62:4 0 60 59 57 55:4 0 55 57 59 60:4 0 58 57 55",
    "45:4 0:8 54:4 55:4 0:8 52:4")

if __name__ == "__main__":
    path = Path(__file__).resolve().parents[1] / "HearEveryVoice/Resources/Exams.json"
    path.write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n")
