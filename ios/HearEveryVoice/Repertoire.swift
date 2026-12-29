import Foundation

struct Work: Identifiable {
    let id, title, sub, group: String
    let bpm, bar, up, end: Int
    let parts: [[Note]]
    let theme: Theme?

    struct Theme: Decodable {
        let v, s, e: Int
        let hits: [[Int]]
    }
    struct Record: Decodable {
        let id, title, sub, group: String
        let bpm, bar, up, end: Int
        let voices: [[Int]]
        let theme: Theme?
    }
    init(_ r: Record) throws {
        id = r.id; title = r.title; sub = r.sub; group = r.group
        bpm = r.bpm; bar = r.bar; up = r.up; end = r.end; theme = r.theme
        guard (2...4).contains(r.voices.count), r.bar > 0, r.bpm > 0, r.end > 0 else { throw PracticeError.data }
        parts = try r.voices.map { flat in
            guard flat.count.isMultiple(of: 4), !flat.isEmpty else { throw PracticeError.data }
            return stride(from: 0, to: flat.count, by: 4).map { i in
                Note(s: flat[i], d: flat[i+1], m: flat[i+2], p: flat[i+3])
            }
        }
    }
    var number: String { sub.components(separatedBy: ",").first ?? sub }
    var category: String { group.hasPrefix("Chorales") ? "Chorales" : group }
    var entries: [[Int]] { (theme?.hits ?? []).sorted { $0[1] < $1[1] } }
    var length: String {
        let seconds = Int((Double(end) * 60 / Double(48*bpm)).rounded())
        return String(format: "%d:%02d", seconds/60, seconds%60)
    }
    func barNumber(_ t: Int) -> Int { max(1,1 + (min(end-1,t)-up)/bar) }
    var nBars: Int { barNumber(end-1) }
    func barStart(_ n: Int) -> Int { n <= 1 ? 0 : min(end, up+(n-1)*bar) }
    func cut(_ indices: [Int], _ start: Int, _ finish: Int) -> [[Note]] {
        indices.map { i in
            parts[i].compactMap { note -> Note? in
                guard note.end > start && note.s < finish else { return nil }
                let s = max(start, note.s)
                return Note(s: s-start, d: min(note.end, finish)-s, m: note.m, p: note.p)
            }
        }
    }
    static func names(_ count: Int) -> [String] {
        switch count {
        case 4: return ["Soprano","Alto","Tenor","Bass"]
        case 3: return ["Upper","Middle","Lower"]
        case 2: return ["Upper","Lower"]
        default: return ["Line"]
        }
    }
    static func colourIndex(_ i: Int, _ count: Int) -> Int {
        count == 2 ? [0,2][i] : i
    }
}

struct Repertoire {
    let works: [Work]
    let byID: [String: Work]
    let questions: [Exercise]
    init(bundle: Bundle = .main) throws {
        func load<T: Decodable>(_ resource: String) throws -> T {
            guard let url = bundle.url(forResource: resource, withExtension: "json") else { throw PracticeError.data }
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        }
        let source: [Work.Record] = try load("Library")
        let order = ["bwv528ii","c269","inv8","sin1","kdf1","wtk1","c347"]
        let sorted = source.sorted {
            let a = order.firstIndex(of: $0.id) ?? 100
            let b = order.firstIndex(of: $1.id) ?? 100
            return a == b ? $0.title.localizedStandardCompare($1.title) == .orderedAscending : a < b
        }
        let catalog = try sorted.map(Work.init)
        works = catalog
        let table = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
        byID = table
        let bank: [Exercise] = try load("Questions")
        guard !catalog.isEmpty, bank.allSatisfy({ $0.valid(in: table) }),
              Skill.allCases.allSatisfy({ s in (1...5).allSatisfy { l in bank.contains { $0.skill == s && $0.level == l } } })
        else { throw PracticeError.data }
        questions = bank
    }
}

enum Skill: String, CaseIterable, Codable, Identifiable {
    case count, follow, change, switching, gap, memory, pair, subject
    var id: String { rawValue }
    var title: String {
        switch self {
        case .count: "Count the voices"
        case .follow: "Follow one voice"
        case .change: "Find the change"
        case .switching: "Switch focus"
        case .gap: "The missing voice"
        case .memory: "Musical memory"
        case .pair: "Two at once"
        case .subject: "Find the subject"
        }
    }
    var detail: String {
        switch self {
        case .count: "Separate the lines you hear"
        case .follow: "Pick out a melody in the mix"
        case .change: "Catch one altered note"
        case .switching: "Move your attention mid-phrase"
        case .gap: "Carry a silent line in your head"
        case .memory: "Recall a voice after listening"
        case .pair: "Track how two lines move together"
        case .subject: "Trace the theme through a fugue"
        }
    }
    var symbol: String {
        switch self {
        case .count: "square.3.layers.3d"
        case .follow: "waveform.path"
        case .change: "ear"
        case .switching: "arrow.triangle.swap"
        case .gap: "ellipsis"
        case .memory: "brain.head.profile"
        case .pair: "arrow.up.arrow.down"
        case .subject: "music.quarternote.3"
        }
    }
}

struct Exercise: Decodable, Equatable {
    let skill: Skill
    let level: Int
    let piece: String
    let start, end: Int
    let voices: [Int]
    let first, second, split, event, shift: Int
    let flag: Bool
    var key: String { "\(piece).\(start)" }
    func valid(in works: [String: Work]) -> Bool {
        guard let p = works[piece], (1...5).contains(level), start >= 0, end <= p.end, start < end,
              (2...4).contains(voices.count), voices.indices.contains(first),
              voices.allSatisfy({ p.parts.indices.contains($0) }) else { return false }
        if skill == .pair || skill == .switching { return voices.indices.contains(second) && first != second }
        if skill == .subject { return p.theme != nil }
        return true
    }
}

struct Track {
    let parts: [[Note]]
    let ticks: Int
    let bpm: Double
    var perSecond: Double { bpm * 0.8 }
    var duration: Double { Double(ticks)/perSecond }
    func only(_ indices: [Int]) -> Track {
        Track(parts: parts.enumerated().map { indices.contains($0.offset) ? $0.element : [] }, ticks: ticks, bpm: bpm)
    }
}

struct Lesson {
    enum Listen: String {
        case prompt, cue, optionA, optionB, solo, focus, original, changed
    }
    let item: Exercise
    let work: Work
    let source, altered: Track
    let names: [String]
    let answers: [String]
    let correct: Int
    let question, explanation: String
    let reference: Track?
    let initial: String
    let targets: [Int]

    init(_ q: Exercise, in p: Work) {
        item = q; work = p
        let parts = p.cut(q.voices, q.start, q.end)
        let labels = Work.names(q.voices.count)
        names = labels
        let n = labels[q.first], n2 = q.second >= 0 ? labels[q.second] : ""
        let rate = Double(p.bpm) * [0.78,0.84,0.9,0.95,1][q.level-1]
        let ticks = q.end - q.start
        let base = Track(parts: parts, ticks: ticks, bpm: rate)
        source = base
        var edit = parts
        let changed = q.skill == .gap ? q.flag : true
        edit[q.first] = parts[q.first].compactMap { note in
            if q.skill == .gap && note.s < q.event && note.end > q.split {
                if note.s >= q.split { return nil }
                return Note(s: note.s,d: q.split-note.s,m: note.m,p: note.p)
            }
            if note.s == q.event && changed {
                return Note(s: note.s,d: note.d,m: note.m+q.shift,p: note.p)
            }
            return note
        }
        altered = Track(parts: edit,ticks: ticks,bpm: rate)
        var cue: Track?
        var primary = "Listen"
        var emphasis = [q.first]
        switch q.skill {
        case .count:
            question = "How many independent voices can you hear?"
            answers = ["2 voices","3 voices","4 voices"]; correct = parts.count-2
            explanation = "There are \(parts.count) voices. Listen to them one by one, then follow each in the mix."
            emphasis = []
        case .follow, .memory:
            question = q.skill == .memory ? "Listen to the whole passage. You’ll be asked about one voice afterwards." : "Follow the \(n.lowercased()) line. Which melody did it play?"
            if q.skill == .follow {
                let first = parts[q.first][0]
                cue = Track(parts: [[Note(s: 0,d: 36,m: first.m,p: first.p)]],ticks: 36,bpm: 68)
            }
            answers = ["Melody A","Melody B"]; correct = q.flag ? 1 : 0
            let count = parts[q.first].filter { $0.s < q.event }.count + 1
            explanation = "Listen to note \(count) of the \(n.lowercased()) line. The other example moves it \(q.shift > 0 ? "up" : "down")."
        case .change:
            question = "One note changes the second time. Which voice is different?"
            primary = "Compare both"
            answers = labels; correct = q.first
            explanation = "In bar \(p.barNumber(q.start+q.event)), one \(n.lowercased()) note moves \(q.shift > 0 ? "up" : "down"). Compare the two versions at the mark."
        case .switching:
            question = "Follow \(n.lowercased()), then \(n2.lowercased()) when the cue changes. What’s the last step of each half?"
            emphasis.append(q.second)
            let left = parts[q.first].filter { $0.s < q.split }
            let right = parts[q.second].filter { $0.end > q.split }
            func rises(_ v: [Note]) -> Bool { v.count >= 2 && v[v.count-1].m > v[v.count-2].m }
            let a = rises(left), b = rises(right)
            answers = ["Up, then up","Up, then down","Down, then up","Down, then down"]
            correct = (a ? 0 : 2) + (b ? 0 : 1)
            explanation = "Before the switch, the \(n.lowercased()) line steps \(a ? "up" : "down"). At the end, the \(n2.lowercased()) line steps \(b ? "up" : "down")."
        case .gap:
            question = "Remember the \(n.lowercased()) line. When it drops out in the repeat, keep it going mentally. Does it return on the same note as before?"
            primary = "Listen twice"
            answers = ["Same note","Different note"]; correct = q.flag ? 1 : 0
            explanation = q.flag ? "The first note after the gap is \(q.shift > 0 ? "higher" : "lower") than in the original. Hear the return at the mark." : "The line returns on the original note. Imagine it through the gap once more."
        case .pair:
            question = "Compare the first and last notes of \(n.lowercased()) and \(n2.lowercased()). Where do they end?"
            emphasis.append(q.second)
            let a = parts[q.first].last!.m > parts[q.first][0].m
            let b = parts[q.second].last!.m > parts[q.second][0].m
            answers = ["Both higher","\(n) higher, \(n2.lowercased()) lower","\(n) lower, \(n2.lowercased()) higher","Both lower"]
            correct = (a ? 0 : 2) + (b ? 0 : 1)
            explanation = "The \(n.lowercased()) line ends \(a ? "higher" : "lower") and the \(n2.lowercased()) line ends \(b ? "higher" : "lower"). Listen to their endpoints."
        case .subject:
            question = "Hear the fugue subject, then find its entry at the start of the passage. It may start on a different pitch."
            primary = "Theme & passage"
            let h = p.theme!
            let finish = min(h.e, h.s+ticks)
            cue = Track(parts:p.cut([h.v], h.s, finish),ticks:finish-h.s,bpm:rate)
            answers = labels; correct = q.first
            explanation = "The subject enters in the \(n.lowercased()) line. Follow its rhythm and shape as the other voices continue."
        }
        reference = cue; initial = primary; targets = emphasis
    }
    var isMelody: Bool { item.skill == .follow || item.skill == .memory }
    var comparison: Bool { item.skill == .change || item.skill == .gap }
    var bars: String {
        let a = work.barNumber(item.start), b = work.barNumber(item.end-1)
        return a == b ? "Bar \(a)" : "Bars \(a)–\(b)"
    }
    func sound(_ mode: Listen, selection: Int? = nil) -> Track {
        switch mode {
        case .original,.focus: return source
        case .changed: return altered
        case .cue: return reference ?? source
        case .solo: return source.only(selection.map { [$0] } ?? targets)
        case .optionA,.optionB:
            let part = (mode == .optionA) == (correct == 0) ? source : altered
            return part.only([item.first])
        case .prompt:
            if comparison { return join(source, altered) }
            if let ref = reference { return join(ref,source) }
            return source
        }
    }
    var offset: Int {
        if comparison { return source.ticks + 48 }
        if let ref = reference { return Int((ref.duration * source.perSecond).rounded()) + 48 }
        return 0
    }
    private func join(_ a: Track, _ b: Track) -> Track {
        let combined = b.parts.indices.map { index -> [Note] in
            let first = a.parts.count == 1 ? (index == item.first ? a.parts[0] : []) : a.parts[index]
            return first.map { Note(s:Int((Double($0.s)*b.bpm/a.bpm).rounded()),d:Int((Double($0.d)*b.bpm/a.bpm).rounded()),m:$0.m,p:$0.p) }
                + b.parts[index].map { Note(s: $0.s + offset, d: $0.d, m: $0.m, p: $0.p) }
        }
        return Track(parts:combined,ticks:offset+b.ticks,bpm:b.bpm)
    }
}
