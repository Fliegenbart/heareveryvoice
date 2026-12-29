import Foundation
import Observation

enum BachMode: String, CaseIterable, Codable {
    case whole = "Hear the Whole", follow = "Follow", conduct = "Conduct", theme = "Follow the Theme", concert = "Ganzes Stück"
    var symbol: String {
        switch self {
        case .whole: "ear"
        case .follow: "hand.point.up"
        case .conduct: "hand.raised.fingers.spread"
        case .theme: "arrow.triangle.swap"
        case .concert: "music.note"
        }
    }
    var number: Int { (Self.allCases.firstIndex(of:self) ?? 0)+1 }
    var gesture: Bool { self == .follow || self == .conduct }
}

struct BachEntry: Codable, Equatable {
    let lane, tick: Int

    // Pair each tap with one onset, irrespective of voice. A wrong voice or
    // extra tap stays visible. Neighbouring windows split close, overlapping entries.
    static func match(_ marks:[Self], to entries:[Self], speed:Double) -> [Int?] {
        let late = Int(speed * 1.15), early = Int(speed * 0.32)
        var used = Set<Int>()
        return entries.indices.map { i in
            let t = entries[i].tick
            let start = i == 0 ? t-early : max(t-early, t-(t-entries[i-1].tick)/5)
            let end = i+1 == entries.count ? t+late : min(t+late,entries[i+1].tick-(entries[i+1].tick-t)/5-1)
            let candidates = marks.indices.filter { !used.contains($0) && marks[$0].tick >= start && marks[$0].tick <= end }
            let best = candidates.min { abs(marks[$0].tick-t) < abs(marks[$1].tick-t) }
            if let best { used.insert(best) }
            return best
        }
    }
}

struct BachLesson: Decodable, Identifiable {
    let work, name, tag, bars, title, pre, ask, finding, why, tip, guide: String
    let bwv, lo, hi, from, to, yes, begin, end, example: Int
    let focus, hand: [Int]
    let voices, answers:[String]
    let entries:[BachEntry]
    var id: String { "\(work)-\(lo)" }
    var motion: Range<Int> { from..<to }
    var hearing: Range<Int> { lo..<hi }
    var theme: Range<Int> { begin..<end }
    var cue: Range<Int> { entries[0].tick..<(entries[0].tick+example) }

    func valid(_ score:Work) -> Bool {
        guard work == score.id, voices.count == score.parts.count, hand.count == 2,
              hand[0] > hand[1], hand.allSatisfy(voices.indices.contains),
              answers.count == 3, answers.indices.contains(yes), focus.count == 2,
              0 <= lo, lo <= from, from < to, to <= hi, hi <= score.end,
              focus[0] >= from, focus[0] < focus[1], focus[1] <= to,
              begin >= 0, begin < end, end <= score.end, entries.count >= 2,
              example > 0, cue.upperBound <= end,
              zip(entries,entries.dropFirst()).allSatisfy({ $0.tick < $1.tick }) else { return false }
        return entries.allSatisfy { entry in
            theme.contains(entry.tick) && voices.indices.contains(entry.lane) &&
            score.parts[entry.lane].contains { $0.s == entry.tick }
        }
    }
}

struct BachTrace {
    struct Point {
        let tick, height: Double
    }
    var marks = [Point]()
    mutating func add(_ tick:Double,_ height:Double) {
        if let last = marks.last, tick <= last.tick { return }
        marks.append(Point(tick:tick,height:min(1,max(0,height))))
    }

}

struct BachRecord: Codable {
    var completed = Set<String>()
    var page: String?
    var mode: BachMode = .whole
}

@Observable @MainActor
final class BachCourse {
    let player: ListeningPlayer
    let lessons: [BachLesson]
    let scores: [String:Work]
    let chapters: [Int]
    let settings: UserDefaults
    private let key = "bach.v5.course"
    var journal: PracticeJournal
    var stage: FirstStage?
    var sustained: LongNotes?
    let trio:TrioStudy
    var organStop: Stops = .blended
    var currentSound:Stops {
        get { index != nil && row.work == "bwv528ii" ? organStop : sound }
        set {
            if index != nil && row.work == "bwv528ii" { organStop=newValue }
            else { sound=newValue }
        }
    }
    var daily = [PracticeTask]()
    var dailyIndex = 0
    var todayDone = false
    var aid: Aid = .guided
    var report: ConductReport?
    var attempt: EarAttempt?
    var stageList = false
    var modelPlayed = false
    var sung = false
    var echoHeard = false
    var transferPending = false
    var transferAnswer: Int?
    var topic: AcademyTopic?
    var topicHeard = false
    var topicAnswer: Int?
    var topicReference = false
    var inFreePractice = false
    var sound: Stops = .piano {
        didSet { journal.sound = sound.rawValue; saveJournal() }
    }
    private(set) var progress: BachRecord
    private(set) var index: Int?
    // Outgoing SwiftUI views may still evaluate while the shelf is appearing.
    private var lastIndex = 0
    private(set) var mode: BachMode = .whole
    private(set) var choice: Int?
    private(set) var heard = false
    private(set) var reviewed = false
    private(set) var audio: Sound?
    private(set) var playing = 0..<1
    private(set) var marks = [BachEntry]()
    private(set) var matches = [Int?]()
    private(set) var pair = [1,0]
    private(set) var single = 0
    var range = 0..<1
    private(set) var traces = [BachTrace(),BachTrace()]
    private(set) var fingers: [Int:Double] = [:]
    private(set) var ready = false
    private(set) var boardID = UUID()
    private(set) var notice = ""
    var rate = 0.8
    var emphasis: Int? { didSet { if audio == .review || audio == .motion || audio == .demo { player.update(mix) } } }
    @ObservationIgnored private var startTask: Task<Void,Never>?
    enum Sound { case question, demo, motion, cue, theme, review, concert, focusBar, echo, backing, topic, comparison }

    init(library: Repertoire, player: ListeningPlayer, settings: UserDefaults = .standard, bundle: Bundle = .main) throws {
        func read<T:Decodable>(_ name:String) throws -> T {
            guard let url = bundle.url(forResource:name,withExtension:"json") else { throw PracticeError.data }
            return try JSONDecoder().decode(T.self,from:Data(contentsOf:url))
        }
        var all = library.byID
        let extra = try Work(read("BWV847"))
        all[extra.id] = extra
        let rows:[BachLesson] = try read("BachCourse")
        guard !rows.isEmpty, Set(rows.map(\.id)).count == rows.count,
              rows.allSatisfy({ row in all[row.work].map(row.valid) == true }) else { throw PracticeError.data }
        guard HeldPassage.all.allSatisfy({ p in
            guard let work=all[p.work], let note=p.target(work) else { return false }
            return work.parts.count==3 && note.d>=96 && p.span.lowerBound>=0 && p.span.upperBound<=work.end
        }) else { throw PracticeError.data }
        guard let andante=all["bwv528ii"], andante.parts.count==3, andante.end==8640 else { throw PracticeError.data }
        self.trio=TrioStudy(andante,player:player,prefs:settings)
        self.scores = all
        self.lessons = rows
        self.chapters = rows.indices.filter { $0 == 0 || rows[$0-1].work != rows[$0].work }
        self.player = player
        self.settings = settings
        var stored = settings.data(forKey:"bach.v5.journal").flatMap { try? JSONDecoder().decode(PracticeJournal.self,from:$0) } ?? PracticeJournal()
        var state = settings.data(forKey:"bach.v5.course").flatMap { try? JSONDecoder().decode(BachRecord.self,from:$0) }
        if state == nil, var legacy=settings.data(forKey:"bach.v4.course").flatMap({try? JSONDecoder().decode(BachRecord.self,from:$0)}) {
            stored.visited.formUnion(legacy.completed)
            stored.legacyCount = legacy.completed.count
            legacy.completed = []
            state = legacy
        }
        progress = state ?? BachRecord()
        journal = stored
        sound = Stops(rawValue:stored.sound ?? "") ?? .piano
    }

    var row: BachLesson { lessons[index ?? lastIndex] }
    var score: Work { scores[row.work]! }
    var resumeIndex: Int { lessons.firstIndex { $0.id == progress.page } ?? 0 }
    var step: Int { (chapters.lastIndex(where:{ $0 <= (index ?? 0) }) ?? 0)+1 }
    var nextInWork: Bool {
        guard let i = index, i+1 < lessons.count else { return false }
        return lessons[i+1].work == row.work
    }
    var lanes: [Int] { mode == .follow ? [single] : pair }
    struct EntryResult: Identifiable {
        let id: Int
        let event: BachEntry
        let tapped: Int?
    }
    var entryResults: [EntryResult] {
        // Build a snapshot only from paired entries. A mode change clears the
        // previous taps before the outgoing review disappears.
        zip(row.entries,matches).enumerated().map { i,pair in
            let lane = pair.1.flatMap { marks.indices.contains($0) ? marks[$0].lane : nil }
            return EntryResult(id:i,event:pair.0,tapped:lane)
        }
    }
    var engaged: Bool { !fingers.isEmpty || ready }
    var time: Double { Double(playing.lowerBound)+player.tick }
    var timing: Double { Double(score.bpm)*rate*0.8 }
    var mix: Mix {
        if mode.gesture && aid.independent && (audio == .motion || audio == nil || transferPending) { return Mix(width:0) }
        return Mix(focus:emphasis.map { [$0] } ?? [],boost:0.43,width:-0.38)
    }
    var explanation: String {
        guard range == row.motion && pair == row.hand else { return "Zeichne die großen Bögen. Bei einer Pause den Finger liegen lassen und der anderen Stimme zuhören." }
        return row.guide
    }
    var chart: Range<Int> { mode == .theme ? row.theme : (mode == .whole ? row.motion : range) }
    var available: [Int] {
        score.parts.indices.filter { v in score.parts[v].contains { $0.end > range.lowerBound && $0.s < range.upperBound } }
    }
    var scale: ClosedRange<Int> {
        let notes = score.cut(lanes,range.lowerBound,range.upperBound).flatMap { $0.map(\.m) }
        return ((notes.min() ?? 60)-2)...((notes.max() ?? 60)+2)
    }
    func barText(_ span: Range<Int>) -> String {
        let a = score.barNumber(span.lowerBound), b = score.barNumber(span.upperBound-1)
        return a == b ? "Takt \(a)" : "Takte \(a)–\(b)"
    }
    func keyFor(_ i:Int,_ m:BachMode) -> String {
        (m == .concert ? lessons[i].work : lessons[i].id) + "/" + m.rawValue
    }
    func done(_ i:Int,_ m:BachMode) -> Bool { progress.completed.contains(keyFor(i,m)) }
    func finished(_ i:Int) -> Bool {
        lessons.indices.filter { lessons[$0].work == lessons[i].work }.allSatisfy { id in
            BachMode.allCases.allSatisfy { done(id,$0) }
        }
    }
    var following: (Int,BachMode)? {
        guard let i = index else { return nil }
        switch mode {
        case .whole: return (i,.follow)
        case .follow: return (i,.conduct)
        case .conduct: return (i,.theme)
        case .theme: return nextInWork ? (i+1,.whole) : (i,.concert)
        case .concert:
            if let new = chapters.first(where: { $0 > i }) { return (new,.whole) }
            return nil
        }
    }
    var nextTitle: String {
        if let stage { return stage.next?.name ?? "Hörstunde abschließen" }
        if !daily.isEmpty { return dailyIndex+1<daily.count ? "Nächste Übung" : "Tagesrunde beenden" }
        guard let (i,m) = following else { return "Zum Lehrgang" }
        return index == i ? m.rawValue : lessons[i].tag
    }
    func persist() { settings.set(try? JSONEncoder().encode(progress),forKey:key); saveJournal() }
    func complete() {
        guard let i = index else { return }
        reviewed = true
        let e = evaluateAttempt()
        attempt = e
        if !inFreePractice { journal.record(e) }
        if e.passed && !e.supported && !inFreePractice && aid != .transfer {
            progress.completed.insert(keyFor(i,mode))
            if let (j,m) = following { progress.page = lessons[j].id; progress.mode = m }
            else { progress.page = nil; progress.mode = .whole }
        }
        persist()
    }
    func open(_ i: Int,_ m: BachMode = .whole) {
        stage = nil; daily = []; todayDone = false; topic = nil
        present(PracticeTask(lesson:i,mode:m))
    }
    func present(_ task:PracticeTask) {
        let i=task.lesson, m=task.mode
        guard lessons.indices.contains(i) else { return }
        stop()
        reviewed = false
        inFreePractice = false; aid = task.aid; report = nil; attempt = nil; transferPending = false; transferAnswer = nil
        echoHeard = false; sung = false; modelPlayed = false
        lastIndex = i
        index = i
        mode = m
        choice = nil; heard = false; reviewed = false; notice = ""; emphasis = nil
        range = row.motion; single = row.hand[1]; pair = row.hand
        if aid == .transfer, let alternative=transferSpan { range=alternative }
        else if aid == .transfer { aid = .blind }
        marks = []; matches = []; traces = [BachTrace(),BachTrace()]
        guard !trio.active else { return }
        progress.page = row.id; progress.mode = m
        persist()
    }
    func prepareTrioPage() { index=nil; reviewed=false; transferPending=false }
    func leave() {
        if trio.active { trio.close(); rate=trio.previousRate }
        sustained?.stop(); sustained=nil
        stop(); reviewed = false; stage = nil; daily = []; topic = nil; index = nil
        transferPending = false; stageList = false; emphasis = nil; todayDone = false
    }
    func repeatGesture() {
        stop(); reviewed = false; notice = ""; traces = [BachTrace(),BachTrace()]
        attempt = nil; report = nil; transferPending = false; transferAnswer = nil; emphasis = nil
    }
    func next() {
        if let stage {
            if let n=stage.next { beginStage(n) }
            else {
                journal.firstDone = journal.played.contains(keyFor(1,.concert))
                journal.session=nil; saveJournal(); leave()
            }
            return
        }
        if !daily.isEmpty {
            stop()
            if dailyIndex+1 < daily.count { dailyIndex += 1; presentDaily(daily[dailyIndex]) }
            else { todayDone=true }
            return
        }
        if let (i,m) = following { open(i,m) } else { leave() }
    }
    func choose(_ answer:Int) {
        guard mode == .whole, heard, choice == nil, row.answers.indices.contains(answer) else { return }
        stop(); choice = answer; complete()
    }
    func select(span:Range<Int>, voices:[Int]) {
        guard mode.gesture, !span.isEmpty, span.lowerBound >= 0, span.upperBound <= score.end,
              voices.count == (mode == .follow ? 1 : 2), Set(voices).count == voices.count,
              voices.allSatisfy({ v in score.parts.indices.contains(v) &&
                  score.parts[v].contains(where: { $0.s < span.upperBound && $0.end > span.lowerBound }) }) else { return }
        stop(); range = span
        if mode == .follow { single = voices[0] } else { pair = voices.sorted(by:>) }
        inFreePractice = span != row.motion || (mode == .conduct && pair != row.hand) || (mode == .follow && single != row.hand[1])
        if aid == .transfer { aid = .blind }
        report=nil; attempt=nil; transferPending=false
        notice = ""; reviewed = false; emphasis = nil; traces = [BachTrace(),BachTrace()]
    }
    func interrupt() {
        if trio.sound != nil { trio.stop(); trio.interrupted=true }
        sustained?.stop()
        guard engaged || audio != nil else { return }
        stop(); notice = "Pausiert. Du kannst neu beginnen."
    }
    func stop() {
        startTask?.cancel(); startTask = nil
        if audio != nil { player.stop() }
        audio = nil; fingers = [:]; ready = false; boardID = UUID()
    }

    func track(_ span:Range<Int>, solo:Int? = nil, natural:Bool = false) -> Track {
        let parts = score.cut(Array(score.parts.indices),span.lowerBound,span.upperBound)
        let full = Track(parts:parts,ticks:span.count,bpm:Double(score.bpm)*(natural ? 1 : rate))
        return solo.map { full.only([$0]) } ?? full
    }
    func play(_ kind:Sound) {
        if audio == kind { stop(); return }
        if kind != .motion { stop() }
        notice = ""
        var solo: Int?
        var source = score
        switch kind {
        case .question: playing = row.hearing
        case .cue: playing = row.cue; solo = row.entries[0].lane
        case .theme: playing = row.theme; marks = []; matches = []; reviewed = false
        case .demo, .motion: playing = range
        case .review: playing = chart
        case .concert: playing = 0..<score.end
        case .focusBar: playing = focusSpan
        case .echo: playing = 24..<168; solo=0
        case .backing: playing = 0..<432
        case .topic,.comparison:
            guard let topic else { return }
            let item = kind == .comparison ? topic.comparison : (topic.work,topic.span)
            guard let (id,span)=item,let work=scores[id] else { return }
            playing = span; source = work
        }
        audio = kind
        let tempo = kind == .concert ? 1 : (kind == .focusBar ? min(rate,0.65) : rate)
        var parts = source.cut(Array(source.parts.indices),playing.lowerBound,playing.upperBound)
        if kind == .backing { parts[0].removeAll { $0.s >= 168 && $0.s < 288 } }
        var track = Track(parts:parts,ticks:playing.count,bpm:Double(source.bpm)*tempo)
        if let solo { track = track.only([solo]) }
        let balance:Mix = [.review,.motion,.demo,.focusBar].contains(kind) ? mix : Mix(width:0)
        let timbre:Stops = mode.gesture && aid.independent && (kind == .motion || transferPending) && currentSound == .distinct ? .piano : currentSound
        player.play(track,id:"bach-\(row.id)",stops:trio.active ? .blended : timbre,mix:balance) { [weak self] in
            self?.ended(kind)
        }
        if !player.running { stop() }
    }
    private func ended(_ kind:Sound) {
        guard audio == kind else { return }
        audio = nil
        switch kind {
        case .question: heard = true
        case .demo: modelPlayed = true
        case .backing: sung = true
        case .echo: echoHeard = true
        case .topic: topicHeard = true
        case .comparison: topicReference = true
        case .theme:
            matches = BachEntry.match(marks,to:row.entries,speed:timing)
            if marks.isEmpty { notice = "Tippe beim Hören auf die Stimme, die gerade mit der Figur beginnt." }
            else { complete() }
        case .motion:
            fingers = [:]; boardID = UUID()
            report = ConductReport.assess(score:score,voices:lanes,span:range,traces:traces,names:row.voices,ticksPerSecond:timing)
            if trio.isBoard, let report { trio.didConduct(report) }
            else if stage == .transfer { transferPending = true } else { complete() }
        case .concert: if stage == .opening { heard = true } else { complete() }
        default: break
        }
    }
    func tap(_ lane:Int) {
        guard audio == .theme, row.voices.indices.contains(lane) else { return }
        marks.append(BachEntry(lane:lane,tick:Int(time)))
    }
    func down(_ slot:Int,_ y:Double) {
        guard mode.gesture, !reviewed, !transferPending, stage != .model, audio == nil, lanes.indices.contains(slot), fingers[slot] == nil else { return }
        fingers[slot] = y; notice = ""
        guard fingers.count == lanes.count else { return }
        ready = true
        startTask = Task { [weak self] in
            do { try await Task.sleep(for:.milliseconds(650)) } catch { return }
            guard let self, self.ready, self.fingers.count == self.lanes.count else { return }
            self.ready = false
            self.traces = [BachTrace(),BachTrace()]
            self.play(.motion)
            self.sample()
        }
    }
    func move(_ slot:Int,_ y:Double) {
        if fingers[slot] != nil { fingers[slot] = y }
    }
    func sample() {
        guard audio == .motion else { return }
        let t = time
        for (i,y) in fingers { traces[i].add(t,y) }
    }
    func lift(_ slot:Int) {
        guard fingers[slot] != nil else { return }
        if audio == .motion || ready {
            stop(); notice = "Bleib bis zum Schluss auf dem Feld. Versuch es noch einmal."
        } else { fingers[slot] = nil }
    }
}
