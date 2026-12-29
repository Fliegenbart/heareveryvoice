import Foundation

enum Aid: String, Codable, CaseIterable {
    case guided = "Mitführen", fade = "Loslassen", blind = "Blind hören", transfer = "Übertragen"
    var independent: Bool { self == .blind || self == .transfer }
    var number: Int { (Self.allCases.firstIndex(of:self) ?? 0)+2 }
    var symbol: String {
        switch self {
        case .guided: "eye"
        case .fade: "eye.trianglebadge.exclamationmark"
        case .blind: "eye.slash"
        case .transfer: "shuffle"
        }
    }
    var next: Aid {
        switch self { case .guided: .fade; case .fade: .blind; case .blind,.transfer: .transfer }
    }
}

struct PracticeTask: Codable, Equatable, Identifiable {
    let lesson: Int
    let mode: BachMode
    var aid: Aid = .guided
    var id: String { "\(lesson)-\(mode.number)" }
}
enum ListeningAbility: String, CaseIterable, Codable {
    case relations = "Zusammenspiel", top = "Oberstimme", inner = "Mittelstimme", bass = "Bass"
    case pair = "Zwei Stimmen führen", contrary = "Gegenbewegung", together = "Gemeinsamer Ton"
    case theme = "Themeneinsätze", transfer = "Andere Hörstelle"
}
struct EarAttempt: Codable, Identifiable {
    var id = UUID()
    let date: Date
    let task: PracticeTask
    let key: String
    let supported: Bool
    let passed: Bool
    let skills: [ListeningAbility:Bool]
    let from, to: Int
    let comment: String
    var assessed: Bool { !supported }
}
struct PracticeMemory: Codable {
    var due: Date
    var series: Int
    var passed: Bool
    var nextAid: Aid
    var attempts: Int
    var last: Date
}
struct PracticeJournal: Codable {
    var log: [EarAttempt] = []
    var memory = [String:PracticeMemory]()
    var visited = Set<String>()
    var independent = Set<String>()
    var played = Set<String>()
    var academy = Set<String>()
    var session: Int?
    var firstDone = false
    var reflection = ""
    var sound: String?
    var seenTransfers = Set<String>()
    var legacyCount = 0

    mutating func record(_ e:EarAttempt) {
        log.append(e)
        if log.count>500 { log.removeFirst(log.count-500) }
        visited.insert(e.key)
        guard e.task.mode != .concert else { played.insert(e.key); return }
        // A transfer is separate evidence. It does not replace the target exercise.
        if e.task.aid == .transfer && e.task.mode.gesture {
            seenTransfers.insert("\(e.task.lesson)-\(e.from)")
            return
        }
        let old=memory[e.task.id]
        let sameDay=old.map{ Calendar.current.isDate($0.last,inSameDayAs:e.date) } ?? false
        let success=e.passed && e.assessed
        if success { independent.insert(e.key) }
        let streak = success ? max(1,(old?.series ?? 0)+(sameDay ? 0:1)) : 0
        let days = [0,1,3,7,14][min(4,streak)]
        let next:Aid
        if !e.task.mode.gesture { next = .blind }
        else if success { next = .blind }
        else if e.passed { next = e.task.aid == .guided ? .fade : .blind }
        else { next = e.task.aid.independent ? .fade : .guided }
        let due = Calendar.current.date(byAdding:.day,value:days,to:e.date) ?? e.date
        memory[e.task.id]=PracticeMemory(due:due,series:streak,passed:success,nextAid:next,
            attempts:(old?.attempts ?? 0)+1,last:e.date)
    }
    func plan(_ lessons:[BachLesson], now:Date = Date()) -> [PracticeTask] {
        let order = lessons.indices.sorted {
            let a = lessons[$0].work == "inv8", b = lessons[$1].work == "inv8"
            return a == b ? $0<$1 : a
        }
        var tasks = [PracticeTask]()
        for i in order {
            for mode in [BachMode.whole,.follow,.conduct,.theme] {
                var job = PracticeTask(lesson:i,mode:mode)
                if let info = memory[job.id] { job.aid = info.nextAid }
                tasks.append(job)
            }
        }
        func priority(_ t:PracticeTask) -> Int {
            guard let m=memory[t.id] else { return 2 }
            if !m.passed { return 0 }
            return m.due<=now ? 1:3
        }
        let queue = tasks.enumerated().sorted { a,b in
            let x = priority(a.element), y = priority(b.element)
            if x != y { return x < y }
            if let m=memory[a.element.id], let n=memory[b.element.id],m.due != n.due { return m.due<n.due }
            return a.offset<b.offset
        }
        return queue.prefix(5).map(\.element)
    }
    func counts(_ skill:ListeningAbility) -> (Int,Int) {
        let results = log.filter(\.assessed).compactMap { $0.skills[skill] }.suffix(10)
        return (results.filter{$0}.count,results.count)
    }
}

enum FirstStage:Int, CaseIterable {
    case opening, sing, listen, follow, theme, meeting, model, hands, release, blind, reversal, transfer, closing, reflect
    var name:String {
        switch self {
        case .opening: "Hör erst das ganze Stück"
        case .sing: "Gib der Figur deine Stimme"
        case .listen: "Die zweite Stimme kommt"
        case .follow: "Bleib bei der Oberstimme"
        case .theme: "Geh mit der Idee"
        case .meeting: "Wo werden zwei zu einem?"
        case .model: "Schau einmal zu"
        case .hands: "Führe beide Linien"
        case .release: "Lass die Führung los"
        case .blind: "Vertrau deinen Ohren"
        case .reversal: "Wer beginnt diesmal?"
        case .transfer: "An einer anderen Stelle"
        case .closing: "Noch einmal von vorn"
        case .reflect: "Was hörst du jetzt?"
        }
    }
    var task:PracticeTask {
        switch self {
        case .opening,.sing,.closing,.reflect: PracticeTask(lesson:1,mode:.concert)
        case .listen: PracticeTask(lesson:1,mode:.whole)
        case .follow: PracticeTask(lesson:1,mode:.follow,aid:.fade)
        case .theme: PracticeTask(lesson:1,mode:.theme)
        case .meeting: PracticeTask(lesson:2,mode:.whole)
        case .model,.hands: PracticeTask(lesson:2,mode:.conduct)
        case .release: PracticeTask(lesson:2,mode:.conduct,aid:.fade)
        case .blind: PracticeTask(lesson:2,mode:.conduct,aid:.blind)
        case .reversal: PracticeTask(lesson:3,mode:.whole)
        case .transfer: PracticeTask(lesson:2,mode:.conduct,aid:.transfer)
        }
    }
    var next: Self? { Self(rawValue:rawValue+1) }
}

struct AcademyTopic: Identifiable {
    let id: String
    let title, work, reference: String
    let span: Range<Int>
    let question, first, second: String
    let correct: Int
    let finding: String
    let task: PracticeTask
    var comparison: (String,Range<Int>)? {
        switch id {
        case "mirror": ("kdf1",0..<384)
        case "swap": ("inv8",0..<432)
        default: nil
        }
    }
    static let all: [Self] = [
        .init(id:"imitation",title:"Imitation",work:"inv8",reference:"BWV 779 · Takte 1–3",span:0..<432,
              question:"Wer übernimmt die Sprünge vom Anfang?",first:"Der Bass",second:"Die Oberstimme bleibt allein",correct:0,
              finding:"Der Bass antwortet einen Takt später. Oben entsteht gleichzeitig ein neuer Lauf. Summe die Sprünge über diesen Lauf hinweg.",task:.init(lesson:1,mode:.theme)),
        .init(id:"contrary",title:"Gegenbewegung",work:"c269",reference:"BWV 269 · Takte 5–6",span:624..<912,
              question:"Was tut der Alt, während der Sopran am Taktwechsel sinkt?",first:"Er sinkt mit.",second:"Er steigt.",correct:1,
              finding:"Die Stimmen nähern sich. Der Alt steigt zum G, der Sopran fällt zum H. Führe erst jede Richtung einzeln, dann beide zusammen.",task:.init(lesson:4,mode:.conduct)),
        .init(id:"suspension",title:"Vorhalt",work:"c269",reference:"BWV 269 · Takte 12–13",span:1632..<1920,
              question:"Wie löst sich die Spannung im Alt über dem Basston D?",first:"Der Alt steigt um einen Schritt.",second:"Das G sinkt zum Fis.",correct:1,
              finding:"Der Alt hält sein G in den neuen Basston D hinein. Erst danach löst sich die Quarte in die Terz. Summe das G ein wenig länger und spüre die Reibung.",task:.init(lesson:4,mode:.conduct)),
        .init(id:"swap",title:"Stimmtausch",work:"inv8",reference:"BWV 779 · Takte 12–14",span:1584..<2016,
              question:"Vergleiche den Beginn mit dieser Wiederkehr. Wer führt bei der Wiederkehr?",first:"Der Bass",second:"Die Oberstimme",correct:0,
              finding:"Hier nimmt der Bass die Rolle der ersten Stimme ein. Oben hörst du nun die Antwort. Die gleiche Idee hat die Seiten gewechselt.",task:.init(lesson:3,mode:.theme)),
        .init(id:"stretto",title:"Engführung",work:"wtk1",reference:"BWV 846 · Takte 7–8",span:1152..<1536,
              question:"Bleibt dem Sopran Zeit, sein Thema zu beenden?",first:"Ja, bis zum letzten Ton.",second:"Der Tenor beginnt schon vorher.",correct:1,
              finding:"Der Tenor setzt einen Viertelschlag später ein. Identifiziere den zweiten Anfang und folge trotzdem dem Sopran weiter.",task:.init(lesson:10,mode:.theme)),
        .init(id:"mirror",title:"Umkehrung",work:"kdf3",reference:"BWV 1080 · Contrapunctus I und III",span:0..<384,
              question:"Hör erst I und dann III. Wohin führt der erste Sprung in III?",first:"Abwärts",second:"Aufwärts",correct:0,
              finding:"In I steigt der erste Sprung vom D zum A. In III fällt er vom D zum tieferen A. Zeichne die beiden Richtungen in die Luft und höre auf die folgenden Schritte.",task:.init(lesson:11,mode:.theme)),
        .init(id:"pedal",title:"Orgelpunkt",work:"wtk1",reference:"BWV 846 · Takte 24–27",span:4416..<5184,
              question:"Was trägt die bewegten Oberstimmen bis zum Schluss?",first:"Ein ständiger Basslauf",second:"Ein langes C im Bass",correct:1,
              finding:"Das tiefe C bleibt über vier Takte liegen. Summe es mit und höre, wie die Klänge darüber ihre Farbe ändern.",task:.init(lesson:9,mode:.conduct)),
        .init(id:"counter",title:"Kontrasubjekt",work:"wtk2",reference:"BWV 847 · Takte 3–4",span:384..<768,
              question:"Was führt die Mitte gegen die Antwort der Oberstimme?",first:"Einen eigenen schnellen Abwärtsgang",second:"Genau dieselbe Melodie",correct:0,
              finding:"Die Mitte setzt dem Thema einen bewegten Gegengedanken entgegen. Ein solcher wiederkehrender Begleiter heißt Kontrasubjekt. Hör später auf die Antwort über dem Basseinsatz.",task:.init(lesson:8,mode:.conduct))
    ]
}
