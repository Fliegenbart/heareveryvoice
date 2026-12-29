import Foundation
import Observation

struct EnsembleHistory: Codable {
    var outcomes = [String:Accuracy]()
    var hands = [String:Accuracy]()
    mutating func record(_ kind: Drill, hits:[Bool], reports:[MotionReport]) {
        outcomes[kind.id,default:Accuracy()].record(!hits.isEmpty && !hits.contains(false))
        if kind == .conduct && reports.count == 2 {
            for i in 0...1 {
                for ok in reports[i].matches { hands[i==0 ? "Right":"Left",default:Accuracy()].record(ok) }
            }
        }
    }
}

@Observable @MainActor
final class Studio {
    enum Audio: Equatable { case task, guide, conduct, mix, edit, solo(Int) }
    let player: ListeningPlayer
    private let settings: UserDefaults
    private(set) var history: EnsembleHistory
    private(set) var study = Study.make(.conduct,voices:2,longer:false,pace:56)
    private(set) var open = false
    private(set) var size = 2
    private(set) var longer = false
    private(set) var separated = true
    private(set) var audio: Audio?
    private(set) var heard = false
    private(set) var attempted = false
    private(set) var practice = false
    private(set) var finished = false
    private(set) var selected = [Int?]()
    private(set) var drawings = [PencilLine]()
    private(set) var reports = [MotionReport]()
    private(set) var hits = [Bool]()
    private(set) var contact = [Double?](repeating:nil,count:2)
    private(set) var traces = [FingerTrace(),FingerTrace()]
    private(set) var ready = false
    private(set) var notice = ""
    var showInfo = false
    @ObservationIgnored private var startTask: Task<Void,Never>?
    private let statsKey = "ear.v3.ensemble"
    var kind: Drill { study.kind }
    var beat: Double { player.tick/48 }
    var active: Bool { audio != nil || ready }
    var engaged: Bool { contact.contains { $0 != nil } }
    var resultCount: Int { hits.filter { $0 }.count }
    var allCorrect: Bool { !hits.isEmpty && resultCount==hits.count }
    var tempo: Double {
        kind == .conduct ? (longer ? 68 : 54) : (longer ? 90 : 74)
    }
    var canSubmit: Bool {
        guard heard && !active && !finished else { return false }
        switch kind {
        case .draw: return drawings.allSatisfy { $0.sample(study.steps) != nil }
        case .double: return selected.compactMap { $0 }.count == 2
        case .conduct: return false
        default: return study.targets.allSatisfy { selected[$0] != nil }
        }
    }
    var playbackText: String {
        if audio == .task {
            if kind == .freeze { return "Keep listening" }
            let t = Int(player.tick)
            if kind.comparison {
                if t < study.original.ticks { return "Original" }
                if t < study.repeatAt { return "Again…" }
                if kind == .inner && study.gap.contains((t-study.repeatAt)/48) { return "Hear them inside" }
                return "Repeat"
            }
            return "Listen together"
        }
        return heard ? "Your turn" : (kind.comparison ? "Two passes" : "One listen")
    }
    init(player: ListeningPlayer, settings: UserDefaults) {
        self.player = player
        self.settings = settings
        history = settings.data(forKey:statsKey).flatMap { try? JSONDecoder().decode(EnsembleHistory.self,from:$0) } ?? EnsembleHistory()
        separated = settings.object(forKey:"ear.v3.separation") as? Bool ?? true
    }
    func begin(_ kind: Drill) {
        open = true
        size = kind == .conduct ? 2 : (settings.integer(forKey:"ear.v3.voices")==3 ? 3 : 2)
        longer = settings.bool(forKey:"ear.v3.long."+kind.id)
        next(kind)
    }
    func changeSize(_ n: Int) {
        guard !active && !engaged && size != n && kind != .conduct else { return }
        size = n==3 ? 3 : 2
        settings.set(size,forKey:"ear.v3.voices")
        next()
    }
    func changeLength(_ advanced: Bool) {
        guard !active && !engaged && advanced != longer else { return }
        longer = advanced
        settings.set(longer,forKey:"ear.v3.long."+kind.id)
        next()
    }
    func toggleSound() {
        guard !active && !engaged else { return }
        separated.toggle()
        settings.set(separated,forKey:"ear.v3.separation")
    }
    func next(_ new: Drill? = nil) {
        let d = new ?? kind
        let rate: Double = d == .conduct ? (longer ? 68 : 54) : (longer ? 90 : 74)
        study = Study.make(d,voices:size,longer:longer,pace:rate)
        reset(false)
    }
    func retry() { reset(true) }
    private func reset(_ repeating: Bool) {
        stop()
        heard = false
        attempted = false
        practice = repeating
        finished = false
        selected = Array(repeating:nil,count:size)
        drawings = Array(repeating:PencilLine(),count:size)
        reports = []
        hits = []
        traces = [FingerTrace(),FingerTrace()]
        notice = ""
    }
    func close() { stop(); open = false; showInfo = false }
    func stop() {
        startTask?.cancel()
        startTask = nil
        ready = false
        contact = [nil,nil]
        player.stop()
        audio = nil
    }
    func interrupt() {
        guard open else { return }
        if active || engaged { notice = "Paused. Start again when you’re ready." }
        stop()
    }
    func choose(_ lane: Int,_ index: Int) {
        guard !finished && !active && heard && selected.indices.contains(lane) else { return }
        selected[lane] = selected[lane] == index ? nil : index
        if kind == .double && selected.compactMap({$0}).count>2 {
            selected[lane] = nil
            notice = "Deselect a note before choosing another voice."
        } else { notice = "" }
    }
    func draw(_ i: Int, x:Double, y:Double, first:Bool) {
        guard !finished && heard && kind == .draw && drawings.indices.contains(i) else { return }
        drawings[i].add(x:x,y:y,first:first)
    }
    func submit() {
        guard canSubmit else { return }
        if kind == .draw {
            reports = drawings.enumerated().map { i,d in
                MotionReport(line:study.lines[i],heights:d.sample(study.steps) ?? [],tolerance:0.045)
            }
            finish(reports.map(\.perfect))
        } else {
            let scored = kind == .double ? Array(study.lines.indices) : study.targets
            finish(scored.map { (selected[$0] ?? -1) == study.keys[$0] })
        }
    }
    private func finish(_ outcomes: [Bool]) {
        guard !finished else { return }
        stop()
        finished = true
        hits = outcomes
        if !practice {
            history.record(kind,hits:hits,reports:reports)
            settings.set(try? JSONEncoder().encode(history),forKey:statsKey)
        }
    }
    func play(_ action: Audio) {
        if audio == action { stop(); return }
        if action != .conduct { stop() }
        var mix = Mix()
        mix.width = separated ? -0.78 : 0
        let sound: Track
        switch action {
        case .guide: sound = Self.demo.original
        case .task, .conduct:
            if attempted { practice = true }
            attempted = true
            sound = study.prompt
        case .mix: sound = study.original
        case .edit: sound = study.variant
        case .solo(let i): sound = study.original; mix.solo = i
        }
        notice = ""
        audio = action
        player.play(sound,id:"ensemble",stops:separated ? .distinct : .blended,mix:mix) { [weak self] in
            guard let self, self.audio == action else { return }
            self.audio = nil
            if action == .task { self.heard = true }
            if action == .conduct { self.endConduct() }
        }
        if !player.running { stop() }
    }
    static let demo = Study.make(.conduct,voices:2,longer:false,pace:56,demo:true)
    // The drawing surface owns touch identity. Lane 0 is right / high, 1 left / low.
    func down(_ lane:Int,_ y:Double) {
        guard open && kind == .conduct && !finished && audio == nil && !ready,
              contact[lane]==nil else { return }
        contact[lane] = y
        notice = ""
        if !contact.contains(nil) {
            ready = true
            startTask = Task { [weak self] in
                do { try await Task.sleep(for:.milliseconds(850)) } catch { return }
                self?.startConduct()
            }
        }
    }
    func startConduct() {
        guard ready, let upper=contact[0],let lower=contact[1] else { return }
        ready = false
        traces = [FingerTrace(),FingerTrace()]
        traces[0].put(beat:0,height:upper)
        traces[1].put(beat:0,height:lower)
        play(.conduct)
    }
    func move(_ lane:Int,_ y:Double) {
        guard contact[lane] != nil else { return }
        contact[lane] = y
        if audio == .conduct { traces[lane].put(beat:beat,height:y) }
    }
    func lift(_ lane:Int) {
        guard contact[lane] != nil else { return }
        contact[lane] = nil
        if audio == .conduct {
            if beat>=Double(study.steps)-0.07 { endConduct(); return }
            stop()
            practice = true
            notice = "Finger lifted. Release both, then try again."
        } else if ready {
            startTask?.cancel()
            ready = false
        }
    }
    private func endConduct() {
        guard !finished && traces.allSatisfy({ !$0.samples.isEmpty }) else { return }
        reports = study.lines.indices.map { traces[$0].measure(study.lines[$0]) }
        finish(reports.map(\.perfect))
    }
}
