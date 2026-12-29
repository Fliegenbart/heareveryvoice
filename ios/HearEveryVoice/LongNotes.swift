import Foundation
import Observation

struct HeldPassage: Identifiable {
    let work, title, source: String
    let span: Range<Int>
    let lane, onset, midi: Int
    let tone, other, question: String
    let options: [String]
    let correct: Int
    let explanation: String
    var id:String { "\(work)_\(lane)_\(onset)" }
    var voice: String { ["Oberstimme","Mittelstimme","Bass"][lane] }
    func target(_ score:Work) -> Note? {
        guard score.id == work, score.parts.indices.contains(lane), score.end>=span.upperBound else { return nil }
        return score.parts[lane].first{ $0.s == onset && $0.m == midi && $0.end < span.upperBound && $0.s > span.lowerBound }
    }

    static let all: [HeldPassage] = [
        .init(work:"bwv528ii",title:"Das hohe G",source:"II. Andante · Takte 11–12",span:2016..<2304,
              lane:0,onset:2112,midi:79,tone:"G",other:"den Bass",
              question:"Was macht der Bass, sobald das hohe G einsetzt?",
              options:["Er bleibt auf einem Ton.","Er springt nach oben und steigt weiter.","Er fällt in kleinen Schritten."],correct:1,
              explanation:"Der Bass springt vom tiefen E eine Oktave hinauf. Über Fis geht er weiter zum G. Hör noch einmal, wie sich dein hoher Ton über jedem neuen Basston anders anfühlt."),
        .init(work:"bwv528ii",title:"Das D in der Mitte",source:"II. Andante · Takte 11–12",span:1920..<2208,
              lane:1,onset:2016,midi:74,tone:"D",other:"die Oberstimme",
              question:"Was hörst du oben, während die Mitte ihr D hält?",
              options:["Nach einer Pause setzt eine schnelle Figur ein.","Sie hält von Anfang an dasselbe D.","Sie schweigt bis zum Ende des D."],correct:0,
              explanation:"Oben hörst du erst die kurze Pause und dann die bewegte Figur. Auf der nächsten Eins beginnt das hohe G. Das D klingt noch einen Augenblick mit. Jetzt kannst du beide langen Töne zusammen hören."),
        .init(work:"bwv528ii",title:"Der Wechsel kommt wieder",source:"II. Andante · Takte 36–37",span:6720..<7104,
              lane:1,onset:6912,midi:73,tone:"Cis",other:"die schnellen Töne",
              question:"Welche Stimme spielt beim langen Cis die schnelle Figur?",
              options:["Nur der Bass.","Die Mitte selbst.","Die Oberstimme."],correct:2,
              explanation:"Das G oben klingt kurz in das Cis hinein. Dann löst sich die Oberstimme und spielt die schnelle Figur. Der Bass geht in gleichmäßigen Achteln weiter. Summe das Cis, während du diesen Wechsel hörst."),
        .init(work:"sin1",title:"Das E über der Tonleiter",source:"Sinfonia Nr. 1 · Takte 1–2",span:96..<384,
              lane:0,onset:192,midi:76,tone:"E",other:"die Mittelstimme",
              question:"Wohin führt die erste schnelle Bewegung der Mitte?",
              options:["Abwärts.","Schrittweise aufwärts.","Immer zum gleichen Ton zurück."],correct:1,
              explanation:"Die Mitte steigt vom C die Tonleiter hinauf. Darüber bleibt das E drei Schläge lang liegen. Sing es innerlich weiter und lass die Mitte an dir vorbeiziehen."),
        .init(work:"sin5",title:"Zwischen den Außenstimmen",source:"Sinfonia Nr. 5 · Takte 25–27",span:3528..<3888,
              lane:1,onset:3600,midi:73,tone:"Des",other:"den Bass",
              question:"Wie beginnt der Bass unter dem langen Des?",
              options:["Mit einem aufsteigenden gebrochenen Akkord.","Mit einem ebenso langen Ton.","Mit einem absteigenden Lauf."],correct:0,
              explanation:"Von B über Des und F geht es im Bass zum höheren B. Halte das Des im Ohr, wenn auch oben Bewegung einsetzt. Hörst du, wann die Mitte zum C weitergeht?"),
        .init(work:"sin11",title:"Fünf Takte auf einem A",source:"Sinfonia Nr. 11 · Takte 23–29",span:1584..<2088,
              lane:2,onset:1656,midi:57,tone:"A",other:"die Mittelstimme",
              question:"Welchen Bogen beschreibt die Mitte über dem A?",
              options:["Sie sinkt die ganze Zeit.","Sie bleibt ebenfalls liegen.","Sie steigt erst und fällt dann."],correct:2,
              explanation:"Die Mittelstimme steigt bis zum G und kehrt um. Unten bleibt das A fünf Takte lang stehen. Achte beim nächsten Hören darauf, dass der Bass es danach noch einmal anschlägt.")
    ]
}

struct HeldResult:Codable {
    let passage:String
    let timing, other:Bool
    let date:Date
}

@MainActor @Observable final class LongNotes {
    enum Playback { case pitch, context, inside, test }
    let player:ListeningPlayer
    let catalogue:[String:Work]
    let settings:UserDefaults
    private(set) var position=0
    private(set) var active:Playback?
    private(set) var began:Double?
    private(set) var released:Double?
    private(set) var heard=false
    private(set) var answer:Int?
    private(set) var results:[HeldResult]
    static let key="bach.held.v1"
    init(_ c:BachCourse) {
        player=c.player; catalogue=c.scores; settings=c.settings
        results=c.settings.data(forKey:Self.key).flatMap { try? JSONDecoder().decode([HeldResult].self,from:$0) } ?? []
    }
    var item:HeldPassage { HeldPassage.all[position] }
    var score:Work { catalogue[item.work]! }
    var target:Note { item.target(score)! }
    var ticksPerSecond:Double { 0.8*Double(score.bpm) }
    var begin:Double { Double(target.s-item.span.lowerBound) }
    var finish:Double { begin + Double(target.d) }
    var holding:Bool { began != nil && released == nil && active == .test }
    var timingOK:Bool {
        guard let a=began, let b=released else { return false }
        let overlap=max(0,min(b,finish)-max(a,begin))
        return abs(a-begin)<=0.55*ticksPerSecond && abs(b-finish)<=0.55*ticksPerSecond &&
            overlap >= Double(target.d)*0.68
    }
    var advice:String {
        guard let a=began,let b=released else { return "Versuche, Anfang und Ende mit einem einzigen Fingerdruck zu zeigen." }
        if timingOK { return "Dein Finger hat Beginn und Ende des Tons getroffen." }
        if abs(a-begin)>0.55*ticksPerSecond {
            return a<begin ? "Du hast vor dem Zielton gedrückt. Hör dir den Ton einmal allein an." :
                "Der Ton begann schon etwas früher. Achte auf den ersten Anschlag."
        }
        return b<finish ? "Du hast früh losgelassen. Der Ton klingt über die Bewegung der anderen hinweg." :
            "Du hast länger gehalten. Hör auf den ersten neuen Ton in derselben Stimme."
    }
    func reset() { began=nil; released=nil; answer=nil; heard=false }
    func stop() {
        if active != nil { player.stop() }
        if active == .test { reset() }
        active=nil
    }
    func select(_ i:Int) {
        guard HeldPassage.all.indices.contains(i) else { return }
        stop(); position=i; reset()
    }
    func track(_ mode:Playback) -> Track {
        let span=item.span
        var voices=score.cut([0,1,2],span.lowerBound,span.upperBound)
        let lane=item.lane
        if mode == .pitch {
            let duration=Int(ticksPerSecond*1.35)
            voices=[[],[],[]]
            voices[lane]=[Note(s:0,d:duration,m:target.m,p:target.p)]
            return Track(parts:voices,ticks:duration,bpm:Double(score.bpm))
        }
        if mode == .inside,let i=voices[lane].firstIndex(where:{ $0.s==Int(begin) }) {
            let n=voices[lane][i]
            voices[lane][i]=Note(s:n.s,d:min(n.d,Int(ticksPerSecond*0.42)),m:n.m,p:n.p)
        }
        return Track(parts:voices,ticks:span.count,bpm:Double(score.bpm))
    }
    func play(_ mode:Playback) {
        let was=active
        stop()
        if was == mode { return }
        if mode == .test { reset() }
        active=mode
        player.play(track(mode),id:"held-"+item.id,stops:.blended,mix:Mix(width:0)) { [weak self] in
            guard let self, active == mode else { return }
            if mode == .test {
                if began != nil && released == nil { released=Double(item.span.count) }
                heard=true
            }
            active=nil
        }
        if !player.running { stop() }
    }
    func touch(_ down:Bool) {
        guard active == .test else { return }
        if down && began == nil { began=player.tick }
        if !down && holding { released=player.tick }
    }
    func choose(_ i:Int) {
        guard heard, answer == nil, item.options.indices.contains(i) else { return }
        answer=i
        results.append(.init(passage:item.id,timing:timingOK,other:i==item.correct,date:Date()))
        results=Array(results.suffix(160))
        settings.set(try? JSONEncoder().encode(results),forKey:Self.key)
    }
}
