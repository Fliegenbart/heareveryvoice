// Regenerate the Bach course with Node.js. The app already contains the result.
const fs = require('node:fs')
const path = require('node:path')
const original = (() => {
  const inv="Invention Nr. 8 in F-Dur", duo=["Oberstimme","Bass"], satb=["Sopran","Alt","Tenor","Bass"];
  const scenes=[
   {work:"inv8",name:inv,bwv:779,tag:"Das erste Hören",bars:"Anfang bis Takt 12",lo:0,hi:1607,focus:[0,432],from:0,to:432,voices:duo,hand:[1,0],
    pre:"Lass die Hände ruhen. Hör die ganze erste Phrase. Merke dir die kleine springende Figur vom Anfang. Wann hörst du sie zum zweiten Mal?",
    ask:"Was macht die Oberstimme, wenn der Bass die Sprünge übernimmt?",
    answers:["Sie wartet auf den Bass.","Sie geht in einen schnellen Lauf über.","Sie springt zusammen mit dem Bass."],yes:1,
    finding:"Unten die vertrauten Sprünge, oben ein neuer Lauf.",
    why:"In Takt 2 hörst du unten die Sprünge vom Anfang. Oben läuft schon eine neue Linie abwärts. Einen Takt später erinnert sich der Bass auch an diesen Lauf. Das ist der Beginn eines Kanons.",
    tip:"Summe den Lauf der Oberstimme leise mit. Hörst du gleichzeitig die Sprünge im Bass?",
    guide:"Zeige rechts die Sprünge und dann den fallenden Lauf als einen Bogen. Links beginnt dieselbe Bewegung einen Takt später."},
   {work:"inv8",name:inv,bwv:779,tag:"Zwei Hände",bars:"Takte 2–3",lo:144,hi:432,from:144,to:432,focus:[264,360],voices:duo,hand:[1,0],
    pre:"Hör besonders auf den Augenblick, in dem sich die beiden Stimmen berühren. Lass die rechte Hand oben und die linke unten mitgehen.",
    ask:"Was geschieht direkt nach der Begegnung?",
    answers:["Die Stimmen entfernen sich voneinander.","Beide sinken zusammen.","Die untere Stimme verstummt."],yes:0,
    finding:"Ein Ton gehört für einen Moment beiden.",
    why:"Auf der Eins von Takt 3 spielen beide dasselbe F. Für die Oberstimme ist es das Ziel ihres Laufs, für den Bass der Gipfel seiner Sprünge. Gleich darauf geht es oben aufwärts und unten abwärts.",
    tip:"Hör beide Linien noch einmal ohne Bild. Kannst du den gemeinsamen Ton schon erwarten, bevor er erklingt?",
    guide:"Beginne rechts hoch und links tief. Lass beide Finger beim gemeinsamen F auf derselben Höhe ankommen. Öffne sie wieder, wenn die Stimmen auseinandergehen."},
   {work:"inv8",name:inv,bwv:779,tag:"Eine neue Stelle",bars:"Takte 12–14",lo:1584,hi:2016,from:1584,to:2016,focus:[1608,1896],voices:duo,hand:[1,0],
    pre:"Die Anfangsfigur kommt in einer neuen Tonart wieder. Hör zuerst ohne Hilfe. Welche Stimme macht diesmal den Anfang mit den Sprüngen?",
    ask:"Wer gibt den Gedanken an wen weiter?",
    answers:["Die obere Stimme an den Bass.","Beide beginnen die Sprünge gemeinsam.","Der Bass an die obere Stimme."],yes:2,
    finding:"Diesmal gibt der Bass den Einsatz.",
    why:"Oben klingt zunächst noch das C des vorigen Abschlusses. Die vertraute Figur beginnt unten in Takt 12. Erst in Takt 13 antwortet die Oberstimme. Die Aufgabe der beiden Stimmen hat sich vertauscht.",
    tip:"Bleib beim Bass. Sobald oben die Sprünge einsetzen, hör unten die schnelle Fortsetzung. Dann höre die Passage als Ganzes.",
    guide:"Führe links die Sprünge und den anschließenden Lauf. Lass rechts den ersten Ton ausklingen und setze später mit den Sprüngen ein."},
   {work:"c269",name:"Aus meines Herzens Grunde",bwv:269,tag:"Spannung im Choral",bars:"Takte 5–7",lo:624,hi:1056,from:624,to:912,focus:[720,816],voices:satb,hand:[1,0],
    pre:"Vier Stimmen. Folge den beiden höchsten. Der Sopran hält zunächst einen Ton und sinkt dann stufenweise. Was hörst du direkt darunter?",
    ask:"In welche Richtung geht der Alt, während der Sopran vom C zum H sinkt?",
    answers:["Er sinkt mit ihm.","Er steigt zum G.","Er bleibt liegen."],yes:1,
    finding:"Zwei kleine Schritte verändern den ganzen Klang.",
    why:"Am Übergang zu Takt 6 fällt der Sopran von C nach H. Gleichzeitig steigt der Alt von Fis nach G. Hör zuerst den Reibungsklang dieser beiden Stimmen und dann die Entspannung im ganzen Satz.",
    tip:"Summe den Alt auf einem Vokal. Hör dabei auf den Sopran. Dann lass das Summen weg und spüre nach, wann sich der Klang entspannt.",
    guide:"Links führst du den Alt, rechts den Sopran. Die Finger kommen einander am Taktstrich näher. Hör weiter auf Bass und Tenor, die den Klang mitverändern."},
   {work:"sin1",name:"Sinfonia Nr. 1 in C-Dur",bwv:787,tag:"Die mittlere Stimme",bars:"Takte 1–3",lo:0,hi:576,from:0,to:576,focus:[192,384],voices:["Oben","Mitte","Bass"],hand:[1,0],
    pre:"Achte auf den schnellen Aufstieg am Anfang. In Takt 2 singt ihn die Mitte. Bleib mit einem Teil deiner Aufmerksamkeit bei der Stimme, die ihn gerade abgegeben hat.",
    ask:"Was hörst du jetzt ganz oben?",
    answers:["Eine lange gehaltene Note.","Den gleichen schnellen Aufstieg.","Eine Pause über den ganzen Takt."],yes:0,
    finding:"Auch ein langer Ton ist eine Stimme.",
    why:"Im zweiten Takt hält die Oberstimme ein E über drei Schläge. Darunter steigt die Mitte auf. Im dritten Takt kommt die Figur im Bass wieder. Versuche, den gehaltenen Ton durch das bewegte Innere hindurch zu hören.",
    tip:"Hebe die Mitte einmal hervor. Nimm die Hilfe zurück. Summe das lange E so leise wie möglich und höre, wann der Bass die Idee übernimmt.",
    guide:"Rechts bleibt die Oberstimme im zweiten Takt fast still. Links zeichnet die Mitte den Aufstieg. Lass beide Finger bei ihren Stimmen, wenn der Bass die Figur übernimmt."},
   {work:"wtk10",name:"Fuge in e-Moll",bwv:855,tag:"Die Gegenstimme",bars:"Wohltemperiertes Klavier I · Takte 1–4",lo:0,hi:576,from:144,to:576,focus:[288,384],voices:duo,hand:[1,0],
    pre:"Die Oberstimme stellt das Thema vor. Erkenne seinen Eintritt unten und bleibe zugleich bei der oberen Stimme. Wie verändert sich dort der Rhythmus?",
    ask:"Was macht die Oberstimme zu Beginn des Basseinsatzes?",
    answers:["Sie hält durchgehend denselben Ton.","Sie verdoppelt das Thema im gleichen Rhythmus.","Sie spielt zwei längere Töne und lässt kurz Luft."],yes:2,
    finding:"Über dem schnellen Einsatz entsteht Platz.",
    why:"In Takt 3 läuft unten das Thema an. Oben kommen zwei Achtel, dann eine kleine Pause und erst danach wieder schnelle Töne. Hör, wie die Bassstimme durch die kurze Lücke hindurchklingt.",
    tip:"Gib mit der linken Hand den Beginn des Themas an. Singe die beiden längeren Töne der Oberstimme innerlich mit. Nimm auch die Pause wahr.",
    guide:"Lass den linken Finger bis zum Basseinsatz ruhen. Gib oben mit rechts die beiden längeren Töne und die kleine Unterbrechung an."},
   {work:"wtk1",name:"Fuge in C-Dur",bwv:846,tag:"Das ganze Geflecht",bars:"Wohltemperiertes Klavier I · Takte 1–6",lo:0,hi:1152,from:576,to:1152,focus:[576,768],voices:satb,hand:[2,1],
    pre:"Der Alt beginnt allein. Bleib bei ihm, auch wenn der Sopran einsetzt. Hör dann, wo das Thema zum dritten Mal beginnt.",
    ask:"Was tut der Alt zu Beginn des dritten Themeneinsatzes im Tenor?",
    answers:["Er steigt mit dem Thema auf.","Er geht schrittweise abwärts.","Er schweigt."],yes:1,
    finding:"Im Inneren gehen zwei Wege auseinander.",
    why:"Zu Beginn von Takt 4 sinkt der Alt von G über F, E und D zum C. Darunter steigt das Thema im Tenor auf. Der Sopran spielt weiter, später kommt der Bass hinzu. Höre die Gegenbewegung inmitten der anderen Stimmen.",
    tip:"Gehe mit dem Alt durch alle sechs Takte. Sobald der Tenor einsetzt, singe innerlich den Alt weiter. Wo spürst du die Bewegung des ganzen Satzes?",
    guide:"Rechts führst du den Alt, links den Tenor. Höre zuerst auf ihre Gegenbewegung. Halte den Alt im Ohr, wenn der Bass eintritt."},
   {work:"inv8",name:inv,bwv:779,tag:"Zurück zum Ganzen",bars:"Die vollständige Invention",lo:0,hi:4800,from:0,to:4800,focus:[],voices:duo,hand:[1,0],last:true,
    pre:"Lass das Telefon liegen. Hör die Invention jetzt ganz. Nimm eine Stimme mit und lass dich davon überraschen, was dir die andere über sie erzählt.",
    finding:"Was hörst du jetzt, das vorher verborgen war?",
    why:"Vielleicht die Stelle, an der zwei Linien zu einem einzigen Ton werden. Vielleicht den Moment, in dem der Bass von sich aus beginnt. Hör noch einmal und wechsle dabei die Stimme.",
    tip:"Beim nächsten Hören kannst du die Frage zu einem anderen Stück mitnehmen. Was macht die erste Stimme, wenn die zweite ihren Gedanken aufgreift?"}
  ];
  return scenes.slice(0, -1)
})()
const [a,b,c,d,e,f,g]=original
const duo=['Oberstimme','Bass'],trio=['Oben','Mitte','Bass'],satb=['Sopran','Alt','Tenor','Bass']
const start={work:"inv4",name:"Invention Nr. 4 in d-Moll",bwv:775,tag:"Zwei Linien",bars:"Takte 1–6",lo:0,hi:432,from:144,to:432,focus:[144,288],voices:duo,hand:[1,0],
 pre:"Hör den ersten Bogen. Wenn die tiefe Stimme ihn aufgreift, bleib noch einen Moment bei der oberen. Wie viel Zeit hat sie jetzt für jeden Ton?",
 ask:"Was verändert sich oben, sobald der Bass die schnelle Figur spielt?",
 answers:["Oben ist eine Pause.","Oben erklingt derselbe Lauf im selben Tempo.","Oben dauern die Töne jetzt doppelt so lange."],yes:2,
 finding:"Die Bewegung wandert von Hand zu Hand.",
 why:"In Takt 3 übernimmt der Bass die Sechzehntel vom Anfang. Darüber hörst du nur noch drei Töne pro Takt. In Takt 5 wechselt die schnelle Bewegung zurück nach oben.",
 tip:"Singe die drei ruhigen Töne pro Takt innerlich mit. Wenn oben der Lauf wiederkehrt, versuche die ruhigen Schritte unten weiterzuhören.",
 guide:"Links führt der Bass den schnellen Bogen. Rechts hörst du größere Sprünge. Nach zwei Takten tauschen die Stimmen ihre Rollen."}
const second={work:"sin12",name:"Sinfonia Nr. 12 in A-Dur",bwv:798,tag:"Die dritte Stimme",bars:"Takte 1–5",lo:0,hi:960,from:336,to:864,focus:[384,576],voices:trio,hand:[2,1],
 pre:"Merke dir die kleine Verzierung ganz am Anfang. Nimm nun den Bass dazu. Hör ihn weiter, wenn die Figur in der Mitte erscheint.",
 ask:"Was tut der Bass unter dem Einsatz der Mittelstimme in Takt 3?",
 answers:["Er spielt kurze, voneinander getrennte Töne.","Er hält einen Ton über den ganzen Takt.","Er spielt schon dieselbe Verzierung."],yes:0,
 finding:"Der Bass lässt zwischen den Tönen Platz.",
 why:"Auf jeden Schlag fällt ein kurzer Basston. Die Lücken dazwischen lassen die raschen Nachbartöne der Mitte hervortreten. In Takt 5 spielt der Bass die Figur selbst.",
 tip:"Klopfe leise den Puls. Hör durch die Lücken im Bass hindurch auf die Mitte. Spürst du, wann der Bass die Melodie übernimmt?",
 guide:"Links den Bass in ruhigen Schritten führen, rechts den Bogen der Mitte zeichnen. Hör zugleich die Oberstimme über beiden."}
const minor={work:"wtk2",name:"Fuge in c-Moll",bwv:847,tag:"Antwort und Fortsetzung",bars:"Wohltemperiertes Klavier I · Takte 1–8",lo:0,hi:1536,from:384,to:768,focus:[384,504],voices:trio,hand:[1,0],
 pre:"Das Thema beginnt in der Mitte. Sobald es weiterwandert, bleib bei der ersten Stimme. Achte auf ihre Bewegung direkt unter der Antwort.",
 ask:"Was spielt die mittlere Stimme, wenn oben das Thema einsetzt?",
 answers:["Einen langen, ruhenden Ton.","Eine schnelle Folge, die stufenweise abwärts führt.","Sie verdoppelt die obere Stimme."],yes:1,
 finding:"Unter der Antwort fließt eine neue Linie.",
 why:"In Takt 3 beginnt die hohe Stimme ihre Antwort. Die Mitte läuft nach einem Sprung in kleinen Schritten abwärts. Erst in Takt 7 ist der Bass mit dem Thema an der Reihe.",
 tip:"Summe den abwärts gerichteten Lauf. Lass den Gesang verklingen und erkenne die Wendung wieder, wenn der Bass einsetzt.",
 guide:"Links der raschen Bewegung der Mitte folgen, rechts die kleinen Schleifen im Thema zeichnen. Hör die zwei unterschiedlichen Rhythmen."}
const close={work:"wtk1",name:g.name,bwv:846,tag:"Die Engführung",bars:"Wohltemperiertes Klavier I · Takte 7–8",lo:1152,hi:1536,from:1152,to:1536,focus:[1176,1344],voices:satb,hand:[2,0],
 pre:"Hör auf den Beginn des Themas und warte auf einen zweiten Anfang. Wie viel Zeit lässt Bach der ersten Stimme?",
 ask:"Wann greift der Tenor den Gedanken des Soprans auf?",
 answers:["Beide beginnen genau gleichzeitig.","Er wartet bis zum Ende des Themas.","Er folgt schon einen Schlag später."],yes:2,
 finding:"Zwei Anfänge in einem Atemzug.",
 why:"Der Sopran beginnt auf der zweiten Achtel von Takt 7. Nur eine Viertelnote später steigt auch der Tenor ins Thema ein. Die beiden Fassungen überlappen sich. Das nennt man Engführung.",
 tip:"Singe den Sopran innerlich weiter, während der Tenor ihn einholt. Hör darunter den Bass, der seinen eigenen Weg geht.",
 guide:"Zeige den Anstieg rechts zuerst. Einen Schlag darauf beginnt links derselbe Bogen. Versuche, den kleinen Abstand zu bewahren."}
const finale={work:"kdf1",name:"Contrapunctus I",bwv:1080,tag:"Vier eigene Wege",bars:"Die Kunst der Fuge · Takte 1–14",lo:0,hi:2688,from:2016,to:2688,focus:[2304,2496],voices:satb,hand:[3,2],
 pre:"Gib dem langen Thema Zeit. Es beginnt in der Mitte und wandert nach oben. Welcher Stimme begegnet es als Nächstes? Und wer fehlt jetzt noch?",
 ask:"Welche Stimme tritt als letzte mit dem Thema dazu?",
 answers:["Der Tenor.","Der Sopran.","Der Bass."],yes:0,
 finding:"Erst jetzt sind alle vier Stimmen da.",
 why:"Nach Alt und Sopran kommt in Takt 9 der Bass. In Takt 13 beginnt der Tenor. Der Bass lässt nach einem weiteren langen Ton Platz und setzt kurz darauf wieder ein.",
 tip:"Nimm die Ruhe des Themas mit. Sobald die vierte Stimme da ist, höre einmal auf die Linien darüber. Wo verdichtet sich der Klang?",
 guide:"Rechts den Tenor bei seinem Einsatz aufnehmen, links das Ende der Bassphrase zeigen. Wenn der Bass kurz schweigt, lass den Finger ruhen."}
a.hi=1608
const rows=[
 [start,'Hören, wer sich bewegt',0,432,[[0,0],[1,144],[0,288]],144],
 [a,'Ein Gedanke wandert',0,432,[[0,24],[1,168]],144],
 [b,'Ein Gedanke wandert',0,432,[[0,24],[1,168]],144],
 [c,'Ein Gedanke wandert',1584,2016,[[1,1608],[0,1752]],144],
 [d,'Spannung und Auflösung',576,1488,[[0,624],[0,1200]],384],
 [e,'Hören, was bleibt',0,576,[[0,12],[1,204],[2,396]],144],
 [second,'Den Bass im Ohr behalten',0,1008,[[0,0],[1,384],[2,768]],192],
 [f,'Die Pause dazwischen',0,576,[[0,0],[1,288]],144],
 [minor,'Antwort und Gegenstimme',0,1536,[[1,24],[0,408],[2,1176]],192],
 [g,'Überlappende Themen',0,1152,[[1,24],[0,312],[2,600],[3,888]],168],
 [close,'Überlappende Themen',1152,1536,[[0,1176],[2,1224]],168],
 [finale,'Vier Stimmen verbinden',0,2688,[[1,0],[0,768],[3,1536],[2,2304]],384]]
let course=rows.map(([s,title,begin,end,entries,example])=>({...s,title,begin,end,entries:entries.map(([lane,tick])=>({lane,tick})),example}))
course.push({
  "work": "bwv528ii",
  "bwv": 528,
  "name": "Triosonate Nr. 4 · Andante",
  "tag": "Wenn der lange Ton wechselt",
  "title": "Ein Ton wandert weiter",
  "bars": "II. Andante · Takte 11–13",
  "lo": 1920,
  "hi": 2496,
  "from": 1920,
  "to": 2496,
  "focus": [
    2016,
    2232
  ],
  "hand": [
    1,
    0
  ],
  "voices": [
    "Oben",
    "Mitte",
    "Bass"
  ],
  "pre": "Hör auf die beiden hohen Stimmen. Wenn eine für einen Moment zur Ruhe kommt, bleib bei ihrem Ton. Was hörst du gleichzeitig ganz unten?",
  "ask": "Wer trägt den langen Ton zuerst, wer danach?",
  "answers": [
    "Der Bass hält ihn durchgehend.",
    "Zuerst die Mitte, dann die Oberstimme.",
    "Beide oberen Stimmen bleiben durchgehend liegen."
  ],
  "yes": 1,
  "finding": "Ein kurzer Moment, in dem beide ruhen.",
  "why": "Auf der dritten Zählzeit von Takt 11 beginnt in der Mitte ein langes D. Darüber setzt am Anfang von Takt 12 das hohe G ein. Das D klingt noch kurz mit. Dann bewegt sich die Mitte, während das G bleibt. Der Bass geht in Achteln weiter.",
  "tip": "Summe erst das D, dann das G. Höre beim Wechsel auf den Sprung im Bass. Er trägt die beiden ruhenden Stimmen weiter.",
  "guide": "Links führst du die Mitte, rechts die Oberstimme. Lass die eine Hand ruhen, während sich die andere bewegt. Höre dazu die Achtel im Bass.",
  "begin": 0,
  "end": 768,
  "example": 168,
  "entries": [
    {
      "lane": 0,
      "tick": 24
    },
    {
      "lane": 1,
      "tick": 408
    }
  ]
})

const file = path.resolve(__dirname, '../HearEveryVoice/Resources/BachCourse.json')
fs.writeFileSync(file, JSON.stringify(course, null, 2) + '\n')
