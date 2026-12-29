import Foundation

enum EarTest: String, Codable, CaseIterable, Identifiable {
    case freeze = "Freeze", missing = "Missing Voice", surprise = "Surprise", conduct = "Conduct Blind"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .freeze: "pause.circle"
        case .missing: "waveform.badge.minus"
        case .surprise: "mic"
        case .conduct: "hand.raised.fingers.spread"
        }
    }
    var brief: String {
        switch self {
        case .freeze: "Alle drei beim Stopp"
        case .missing: "Die Lücke innerlich füllen"
        case .surprise: "Eine Stimme nachsingen"
        case .conduct: "Zwei führen, die dritte hören"
        }
    }
    var instruction: String {
        switch self {
        case .freeze: "Die Musik hält unvermittelt an. Merke dir für jede Stimme die letzten zwei Tonhöhenwechsel. Gib alle drei Antworten ab, bevor du die Auflösung hörst."
        case .missing: "Höre zuerst den vollständigen Ausschnitt. Beim zweiten Durchgang verstummt eine Stimme. Sing sie innerlich zu Ende. Welche fehlt und wie verlief ihr Schluss?"
        case .surprise: "Erst nach dem Hören erfährst du, welche Stimme du nachsingen sollst. Merke dir die letzten zwei Tonhöhenwechsel jeder Stimme. Die Oktave ist frei."
        case .conduct: "Führe links den Bass und rechts die Oberstimme. Bewege beide Finger mit den großen Bögen nach oben und unten. Höre dabei auf die Mitte. Danach fragen wir nach ihren letzten zwei Tonhöhenwechseln."
        }
    }
}

enum EarShape: Int, CaseIterable, Codable {
    case upUp, upDown, downUp, downDown
    var name: String { ["auf, auf","auf, ab","ab, auf","ab, ab"][rawValue] }
    var glyph: String { ["↗ ↗","↗ ↘","↘ ↗","↘ ↘"][rawValue] }
    init?(_ notes: [Int]) {
        guard notes.count >= 3 else { return nil }
        let a = Array(notes.suffix(3))
        guard a[0] != a[1], a[1] != a[2] else { return nil }
        self = a[0] < a[1] ? (a[1] < a[2] ? .upUp : .upDown) : (a[1] < a[2] ? .downUp : .downDown)
    }
}

struct ExamQuestion {
    static let names = ["Oben","Mitte","Bass"]
    let score: Work
    let mode: EarTest
    let span: Range<Int>
    let original: Track
    let endings: [[Note]]
    let shapes: [EarShape]
    let target: Int
    var lanes: [Int] { mode == .freeze ? [0,1,2] : [target] }

    // Ignore repeated notes. A tied or repeated note is one pitch, not a change.
    static func ending(_ line: [Note]) -> [Note] {
        var changed = [Note]()
        for n in line where changed.last?.m != n.m { changed.append(n) }
        return Array(changed.suffix(3))
    }

    init(_ score: Work, _ mode: EarTest, start: Int = 0, end: Int? = nil, lane: Int? = nil) throws {
        let stop = end ?? score.end
        guard score.parts.count == 3, start >= 0, stop <= score.end, stop > start else { throw PracticeError.data }
        let lines = score.cut([0,1,2],start,stop)
        let ends = lines.map(Self.ending)
        let options = ends.compactMap { EarShape($0.map(\.m)) }
        guard options.count == 3 else { throw PracticeError.data }
        let candidates = mode == .missing ? ends.indices.filter {
            ends[$0][1].s >= (stop-start)/3 && ends[$0][1].s < (stop-start)*9/10
        } : [0,1,2]
        guard let chosen = mode == .conduct ? 1 : (lane ?? candidates.randomElement()), candidates.contains(chosen)
        else { throw PracticeError.data }
        self.score = score
        self.mode = mode
        target = chosen
        span = start..<stop
        endings = ends
        shapes = options
        original = Track(parts:lines,ticks:stop-start,bpm:Double(score.bpm))
    }

    static func make(_ score: Work, mode: EarTest, practice: Bool) throws -> Self {
        let start = practice ? 576 : 0
        let end = practice ? 864 : score.end
        if mode == .freeze {
            // Different stopping points without a count-down or a visible time axis.
            for tick in stride(from:end,through:start+(end-start)*2/3,by:-12).shuffled() {
                if let clip = try? Self(score, mode,start:start,end:tick),
                   clip.original.parts.allSatisfy({ ($0.last?.end ?? 0) >= tick-start-12 }) {
                    return clip
                }
            }
        }
        return try Self(score,mode,start:start,end:end)
    }
    var withGap: Track {
        var parts = original.parts
        let stop = endings[target][1].s
        parts[target].removeAll { $0.s >= stop }
        return Track(parts:parts,ticks:original.ticks,bpm:original.bpm)
    }
    func assess(_ traces: [BachTrace]) -> ConductReport {
        ConductReport.assess(score:score,voices:[2,0],span:span,traces:traces,
                             names:Self.names,ticksPerSecond:original.perSecond)
    }

    func grade(_ answers: [Int:EarShape], identified: Int?, singing: Bool?, hands: Bool?) -> EarGrade? {
        guard lanes.allSatisfy({ answers[$0] != nil }),
              mode != .missing || identified != nil, mode != .conduct || hands != nil else { return nil }
        var hit = [Bool?](repeating:nil,count:3)
        for i in lanes { hit[i] = answers[i] == shapes[i] }
        let found: Bool? = mode == .missing ? identified == target : nil
        return EarGrade(hit:hit,found:found,singing:mode == .surprise ? singing : nil,
                        hands:mode == .conduct ? hands : nil)
    }
}

struct EarGrade: Codable {
    let hit: [Bool?]
    let found, singing, hands: Bool?
    var passed: Bool {
        hit.compactMap { $0 }.allSatisfy { $0 } && found != false && hands != false
    }
}

struct ExamEntry: Codable, Identifiable {
    enum Status: String, Codable { case interrupted, familiar, scored }
    let id: String
    let wave, target, stop: Int
    let date: Date
    let mode: EarTest
    var status = Status.interrupted
    var grade: EarGrade?
}

struct EarCount {
    let hits, count: Int
    init(_ values: [Bool]) {
        hits = values.filter { $0 }.count
        count = values.count
    }
    var label: String { count == 0 ? "–" : "\(hits)/\(count)" }
    var percent: Int? { count == 0 ? nil : Int((100 * Double(hits)/Double(count)).rounded()) }
}

struct ExamHistory: Codable {
    // Each wave contains five different works. The last slot also covers one replacement.
    static let batches = [
        ["1f06","2f12","2f11","2f15","1f07"],
        ["2f01","2f14","2f13","1f15","2f19"],
        ["2f04","2f24","1f09","2f18","2f21"],
        ["1f19","2f10","2f20","1f11","2f03"]
    ]
    static let days = [0,14,28,56]
    static let labels = ["Start","Woche 2","Woche 4","Woche 8"]
    private(set) var entries = [ExamEntry]()
    var wave: Int { min(4,entries.count / 5) }
    var nextID: String? { wave < 4 ? Self.batches[wave][entries.count % 5] : nil }
    var nextMode: EarTest {
        let used = entries.count % 5
        if used < EarTest.allCases.count { return EarTest.allCases[used] }
        let done = scored(wave).map(\.mode)
        return EarTest.allCases.first { !done.contains($0) } ?? .freeze
    }
    func unlock(_ i: Int, calendar: Calendar = .current) -> Date? {
        guard let day = entries.first(where: { $0.grade != nil })?.date,
              Self.days.indices.contains(i) else { return nil }
        return calendar.date(byAdding:.day,value:Self.days[i],to:calendar.startOfDay(for:day))
    }
    func available(_ date: Date) -> Bool {
        wave < 4 && (wave == 0 || (unlock(wave) ?? .distantPast) <= date)
    }
    func scored(_ i: Int) -> [ExamEntry] { entries.filter { $0.wave == i && $0.grade != nil } }
    func freezes(_ i: Int, lane: Int? = nil) -> EarCount {
        EarCount(scored(i).filter { $0.mode == .freeze }.compactMap { e in
            if let lane { return e.grade?.hit[lane] }
            return e.grade?.passed
        })
    }

    // Persist an exclusion *before* audio. A process kill never releases the same work.
    mutating func begin(_ q: ExamQuestion, now: Date) -> Bool {
        guard available(now), q.score.id == nextID, q.mode == nextMode else { return false }
        let entry = ExamEntry(id:q.score.id,wave:wave,target:q.target,stop:q.span.upperBound,date:now,mode:q.mode)
        entries.append(entry)
        return true
    }
    mutating func finish(_ id: String, grade: EarGrade?) -> Bool {
        guard let last = entries.last, last.id == id, last.status == .interrupted else { return false }
        entries[entries.count-1].grade = grade
        entries[entries.count-1].status = grade == nil ? .familiar : .scored
        return true
    }
}

struct ExamBank {
    let works: [String:Work]
    init(bundle: Bundle = .main) throws {
        guard let url = bundle.url(forResource:"Exams",withExtension:"json") else { throw PracticeError.data }
        let records = try JSONDecoder().decode([Work.Record].self,from:Data(contentsOf:url))
        let all = try records.map(Work.init)
        let ids = Set(ExamHistory.batches.joined())
        guard ids.count == 20, all.count == 20, Set(all.map(\.id)) == ids else { throw PracticeError.data }
        for score in all {
            for mode in EarTest.allCases { _ = try ExamQuestion(score,mode) }
        }
        works = Dictionary(uniqueKeysWithValues:all.map { ($0.id,$0) })
    }
}
