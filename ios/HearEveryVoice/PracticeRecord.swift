import Foundation
import Observation

struct Accuracy: Codable {
    var tries = 0, hits = 0
    var percent: Int { Int((100 * Double(hits)/Double(max(tries,1))).rounded()) }
    mutating func record(_ ok: Bool) { tries += 1; if ok { hits += 1 } }
}

struct SkillState: Codable {
    var accuracy = Accuracy()
    var level = 1
    var window = [Bool]()
    var last: Date?
    mutating func record(_ ok: Bool, now: Date) {
        last = now
        accuracy.record(ok)
        window.append(ok)
        window = Array(window.suffix(4))
        if window.count == 4 && window.filter({$0}).count >= 3 && level < 5 {
            level += 1
            window = []
        } else if window.suffix(3).count == 3 && window.suffix(3).filter({!$0}).count >= 2 && level > 1 {
            level -= 1
            window = []
        }
    }
}

struct ListeningRecord: Codable {
    var scores: [String:SkillState] = [:]
    var regions: [String:Accuracy] = [:]
    var recent: [String] = []
    var days: [String:Int] = [:]
    var count: Int { scores.values.reduce(0) { $0+$1.accuracy.tries } }
    var today: Int { days[Self.day(.now)] ?? 0 }
    static func day(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year,.month,.day], from:date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
    func state(_ s: Skill) -> SkillState { scores[s.id] ?? SkillState() }
    static func region(_ index: Int, of n: Int) -> String {
        index == 0 ? "Upper" : (index == n-1 ? "Lower" : "Inner")
    }
    mutating func record(_ lesson: Lesson, correct: Bool, now: Date = .now) {
        let q = lesson.item
        scores[q.skill.id, default:SkillState()].record(correct, now:now)
        if [.follow,.memory,.change,.gap,.subject].contains(q.skill) {
            regions[Self.region(q.first,of:q.voices.count),default:Accuracy()].record(correct)
        }
        days[Self.day(now),default:0] += 1
        recent = Array((recent + [q.key]).suffix(60))
    }
    func daily(now: Date = .now) -> [Skill] {
        let main: [Skill] = [.count,.follow,.change,.pair,.memory,.gap,.switching,.subject]
        if count == 0 { return [.count,.follow,.change,.pair,.follow,.memory,.gap,.switching,.change,.subject] }
        let sorted = main.sorted { priority($0,now:now) > priority($1,now:now) }
        return Array(sorted.prefix(4)) + Array(sorted.suffix(4)) + Array(sorted.prefix(2))
    }
    func priority(_ s: Skill, now: Date) -> Double {
        let m = state(s)
        let age = min(7, max(0, now.timeIntervalSince(m.last ?? .distantPast)/86400))
        let error = Double(m.accuracy.tries-m.accuracy.hits+1) / Double(m.accuracy.tries+2)
        return age + error*5 + Double(5-m.level)*0.4 + (m.last == nil ? 12 : 0)
    }
}

struct RoundLog: Codable {
    let list: [Skill]
    let focus: Skill?
    var previous: [Bool] = []
    var currentID: Int?
    var chosen: Int?
    var index: Int { previous.count }
}

@Observable @MainActor
final class Trainer {
    let library: Repertoire
    let player: ListeningPlayer
    let studio: Studio
    private let settings: UserDefaults
    private(set) var progress: ListeningRecord
    private(set) var round: RoundLog?
    private(set) var lesson: Lesson?
    private(set) var complete = false
    private(set) var heard = Set<Lesson.Listen>()
    private(set) var mode: Lesson.Listen?
    private(set) var soloIndex: Int?
    private(set) var replays = 0
    private let recordKey = "ear.v2.record"
    private let roundKey = "ear.v2.session"
    var visible = false
    var profile = false
    var showHelp = false
    var selected: Int? { round?.chosen }
    var answered: Bool { selected != nil }
    var ready: Bool {
        guard let lesson, heard.contains(.prompt) else { return false }
        return !lesson.isMelody || (heard.contains(.optionA) && heard.contains(.optionB))
    }
    init(library: Repertoire, player: ListeningPlayer, settings: UserDefaults = .standard) {
        self.library = library
        self.player = player
        studio = Studio(player:player,settings:settings)
        self.settings = settings
        progress = settings.data(forKey: recordKey).flatMap { try? JSONDecoder().decode(ListeningRecord.self,from:$0) } ?? ListeningRecord()
        if let data = settings.data(forKey:roundKey), let log = try? JSONDecoder().decode(RoundLog.self,from:data),
           let index = log.currentID, library.questions.indices.contains(index), log.index < log.list.count,
           library.questions[index].skill == log.list[log.index] { round = log }
    }
    private func persist() {
        settings.set(try? JSONEncoder().encode(progress), forKey:recordKey)
        if let round, !complete {
            settings.set(try? JSONEncoder().encode(round), forKey:roundKey)
        } else { settings.removeObject(forKey:roundKey) }
    }
    func start(_ focus: Skill? = nil, resume: Bool = false) {
        stop()
        if !resume || round == nil {
            round = RoundLog(list:focus.map { Array(repeating:$0,count:5) } ?? progress.daily(),focus:focus)
        }
        complete = false
        visible = true
        prepare()
    }
    private func prepare() {
        guard var run = round, run.index < run.list.count else { return }
        let skill = run.list[run.index]
        let level = progress.state(skill).level
        if run.currentID == nil {
            let bank = library.questions
            let pool = bank.indices.filter { bank[$0].skill == skill && bank[$0].level == level }
            let recent = Set(progress.recent)
            let fresh = pool.filter { !recent.contains(bank[$0].key) }
            let options = fresh.isEmpty ? pool : fresh
            // Alternate works when possible. Give less familiar middle voices extra practice.
            let last = progress.recent.last?.components(separatedBy:".").first
            let variety = options.filter { bank[$0].piece != last }
            let choices = variety.isEmpty ? options : variety
            let inner = choices.filter { i in
                let t = bank[i]
                return t.first > 0 && t.first < t.voices.count-1
            }
            let needsMiddle = (progress.regions["Inner"]?.percent ?? 0) < 70
            let pickMiddle = needsMiddle && [.memory,.follow].contains(skill) && !inner.isEmpty && Bool.random()
            run.currentID = (pickMiddle ? inner : choices).randomElement()
        }
        guard let id = run.currentID, let p = library.byID[library.questions[id].piece] else { return }
        lesson = Lesson(library.questions[id], in:p)
        heard = []
        replays = 0
        round = run
        persist()
    }
    func answer(_ index: Int) {
        guard let l = lesson, !answered, ready, l.answers.indices.contains(index) else { return }
        stop()
        round?.chosen = index
        progress.record(l,correct:index == l.correct)
        persist()
    }
    func advance() {
        guard let l = lesson, let selected, var r = round else { return }
        stop()
        r.previous.append(selected == l.correct)
        r.chosen = nil
        r.currentID = nil
        round = r
        if r.index == r.list.count {
            complete = true
            lesson = nil
            persist()
        } else { prepare() }
    }
    func close() {
        stop()
        if complete { round = nil }
        lesson = nil
        visible = false
        complete = false
    }
    func stop() { player.stop(); mode = nil; soloIndex = nil }
    func play(_ action: Lesson.Listen, lane: Int? = nil) {
        guard let l = lesson else { return }
        if player.running && mode == action && soloIndex == lane { stop(); return }
        player.stop()
        mode = action
        soloIndex = lane
        if action == .prompt { replays += 1 }
        let sound = l.sound(action,selection:lane)
        var mix = Mix()
        let level = l.item.level
        let examples = action == .optionA || action == .optionB
        let separated = level <= 2 && !examples
        mix.width = examples ? 0 : [0.85,0.65,0.45,0.22,0][level-1]
        if action == .focus {
            mix.focus = Set(l.targets)
            mix.boost = 0.21
        } else if action == .prompt && [.follow,.gap].contains(l.item.skill) && level <= 3 {
            mix.focus = Set(l.targets)
            mix.boost = [0.38,0.55,0.77][level-1]
        }
        player.play(sound,id:action.rawValue,stops:separated ? .distinct : .blended,mix:mix) { [weak self] in
            self?.heard.insert(action)
            self?.mode = nil
            self?.soloIndex = nil
        }
    }
    var stageLabel: String {
        guard let l = lesson else { return "" }
        guard player.running, let mode else {
            if heard.contains(.prompt) { return l.isMelody ? "Compare the melodies" : "Choose your answer" }
            return "Listen first"
        }
        let t = Int(player.tick)
        if mode == .optionA { return "Melody A" }
        if mode == .optionB { return "Melody B" }
        if mode == .cue { return "Starting note" }
        let q = l.item
        if q.skill == .switching { return "Follow " + l.names[t < q.split ? q.first : q.second].lowercased() }
        if l.comparison {
            if t < l.source.ticks { return "Original" }
            if t < l.offset { return "Again…" }
            if q.skill == .gap && (q.split..<q.event).contains(t-l.offset) { return "Imagine the line" }
            return "Repeat"
        }
        if t < l.offset { return q.skill == .subject ? "Subject" : "Starting note" }
        return "Listening…"
    }
}
