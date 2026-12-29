import Foundation
import Observation

struct TrioAttempt: Codable {
    let step:TrioStep
    let heard:[Bool]
    let movement:Bool?
    let firstListen:Bool
    let date:Date
    var accurate:Bool { heard.allSatisfy { $0 } && movement != false }
}

struct TrioBook: Codable {
    var position:TrioStep?
    var visited = Set<TrioStep>()
    var attempts = [TrioAttempt]()
    var note = ""
    var concertTick = 0
    var firstImpression:Set<Int>?
    var lastImpression:Set<Int>?
    var comparison:String? {
        guard let a=firstImpression,let b=lastImpression,!a.isEmpty,!b.isEmpty else { return nil }
        func list(_ mask:Set<Int>)->String {
            TrioStep.names.indices.filter(mask.contains).map { TrioStep.names[$0] }.joined(separator:" · ")
        }
        return "Beim ersten Hören\n"+list(a)+"\n\nBeim Wiederhören\n"+list(b)
    }

    var pending:TrioStep? { TrioStep.allCases.first { !visited.contains($0) } }
    var suggested:TrioStep {
        position ?? pending ?? .arrival
    }
    func latest(_ step:TrioStep) -> TrioAttempt? { attempts.last { $0.step == step } }
    var revisit:TrioStep? {
        TrioStep.allCases.first { latest($0)?.accurate == false }
    }
}

@Observable @MainActor
final class TrioStudy {
    enum Sound:Equatable { case passage, gap, solo(Int), compare, slow, together }
    enum Phase { case prepare, playHands, answer, review }
    static let key = "bach.trio.528.v1"
    let player:ListeningPlayer
    let work:Work
    let prefs:UserDefaults
    private(set) var book:TrioBook
    private(set) var active = false
    private(set) var step:TrioStep = .arrival
    private(set) var phase:Phase = .prepare
    private(set) var sound:Sound?
    private(set) var completedListen = false
    private(set) var completedGap = false
    private(set) var replies:[Int:Int] = [:]
    private(set) var order = [[Int]]()
    private(set) var result:TrioAttempt?
    private(set) var report:ConductReport?
    private(set) var plays = 0
    private(set) var paused = 0
    var pace = 1.0
    var note:String {
        get { book.note }
        set { book.note=String(newValue.prefix(600)); save() }
    }
    var showsPlan = false
    var interrupted = false
    var previousRate = 0.8
    var span:Range<Int> { step.span }
    var isBoard:Bool { active && phase == .playHands }
    var positionText:String { "\(step.id+1) / \(TrioStep.allCases.count)" }
    var inReview:Bool { phase == .review }
    var ready:Bool {
        if inReview || step == .journal { return true }
        return step.questions.isEmpty && completedListen
    }
    var canSubmit:Bool { phase == .answer && !step.questions.isEmpty && replies.count == step.questions.count }
    var fullLength:Bool { step == .concert }
    var tempo:Double { fullLength || step.challenge || step == .three ? 1 : pace }
    var audibleRange:Range<Int> { sound == .compare ? 2112..<2304 : span }
    var time:Int { sound == nil ? paused : Int(player.tick) }
    var bars:String {
        let a=work.barNumber(span.lowerBound), b=work.barNumber(span.upperBound-1)
        return a == b ? "Takt \(a)" : "Takte \(a)–\(b)"
    }
    var gapNote:Note? { work.parts[0].first { $0.s == 2112 && $0.m == 79 && $0.d == 108 } }

    init(_ score:Work, player:ListeningPlayer, prefs:UserDefaults) {
        self.work=score; self.player=player; self.prefs=prefs
        book=prefs.data(forKey:Self.key).flatMap { try? JSONDecoder().decode(TrioBook.self,from:$0) } ?? TrioBook()
        if !(0..<work.end).contains(book.concertTick) { book.concertTick=0 }
    }
    private func save() { prefs.set(try? JSONEncoder().encode(book),forKey:Self.key) }

    var impression:Set<Int> {
        (step == .arrival ? book.firstImpression : book.lastImpression) ?? []
    }
    func mark(_ lane:Int) {
        guard (step == .arrival || step == .returnHome),completedListen,TrioStep.names.indices.contains(lane) else { return }
        var values=impression
        if values.contains(lane) { values.remove(lane) } else { values.insert(lane) }
        if step == .arrival {
            book.firstImpression=values
            book.lastImpression=nil
        } else { book.lastImpression=values }
        save()
    }
    func begin(_ target:TrioStep) {
        stop()
        active=true; step=target; phase = target.hands.isEmpty ? .prepare : .playHands
        book.position=target
        completedListen=false; completedGap=false; replies=[:]; report=nil; result=nil
        interrupted=false; plays=0; showsPlan=false
        paused = fullLength ? book.concertTick : 0
        order=target.questions.map { Array($0.options.indices).shuffled() }
        save()
    }
    func close() { stop(); active=false; showsPlan=false }
    func stop() {
        guard let sound else { return }
        if fullLength && sound == .passage {
            paused=max(0,min(work.end-1,Int(player.tick)))
            book.concertTick=paused
            save()
        }
        player.stop(); self.sound=nil
    }
    func restartConcert() {
        guard fullLength else { return }
        stop(); paused=0; book.concertTick=0; save()
    }
    func build(_ kind:Sound) -> Track {
        let range = kind == .compare ? 2112..<2304 : span
        var parts = work.cut([0,1,2],range.lowerBound,range.upperBound)
        var lanes = step.voices
        switch kind {
        case .solo(let lane): lanes = [lane]
        case .together,.compare: lanes = [0,1,2]
        case .gap:
            if let n=gapNote,let i=parts[0].firstIndex(where:{ $0.s == n.s-range.lowerBound }) {
                parts[0][i]=Note(s:parts[0][i].s,d:16,m:n.m,p:n.p)
            }
        default: break
        }
        let rate=Double(work.bpm)*(kind == .slow ? 0.72 : tempo)
        return Track(parts:parts,ticks:range.count,bpm:rate).only(lanes)
    }
    func play(_ kind:Sound = .passage) {
        guard active, step != .journal, phase != .playHands else { return }
        if sound == kind { stop(); return }
        switch kind {
        case .gap: guard step == .silent && completedListen else { return }
        case .compare: guard step == .transfer && inReview else { return }
        case .solo(let lane):
            guard step.voices.contains(lane), inReview || (step.section < 2 && !fullLength) else { return }
        case .slow,.together: guard inReview else { return }
        case .passage:
            if phase == .answer && (step.challenge || !step.hands.isEmpty) { return }
        }
        stop(); interrupted=false
        sound=kind
        if !inReview && kind == .passage { plays += 1 }
        let track=build(kind)
        player.play(track,id:"trio-\(step.id)",stops:.blended,mix:Mix(width:0),
                    from:fullLength ? paused : 0) { [weak self] in
            guard let self, sound == kind else { return }
            self.sound=nil
            if fullLength { paused=0; book.concertTick=0; save() }
            guard !inReview && phase == .prepare else { return }
            if kind == .passage { completedListen=true }
            if kind == .gap { completedGap=true }
            if completedListen && (step != .silent || completedGap) {
                if step.questions.isEmpty { visit() } else { phase = .answer }
            }
        }
        if !player.running { sound=nil; interrupted=true }
    }
    func didConduct(_ motion:ConductReport) {
        guard isBoard else { return }
        report=motion; completedListen=true; plays=1; phase = .answer
    }
    func pick(_ question:Int,_ answer:Int) {
        guard phase == .answer, step.questions.indices.contains(question),
              step.questions[question].options.indices.contains(answer) else { return }
        stop(); replies[question]=answer
    }
    func submit() {
        guard canSubmit else { return }
        stop()
        let hits=step.questions.enumerated().map { replies[$0.offset] == $0.element.answer }
        let entry=TrioAttempt(step:step,heard:hits,movement:report?.accepted,firstListen:plays == 1,date:Date())
        result=entry; phase = .review
        book.attempts.append(entry)
        book.attempts=Array(book.attempts.suffix(180))
        visit()
    }
    private func visit() { book.visited.insert(step); save() }
    func finish() {
        guard active && step == .journal else { return }
        book.position=nil; visit()
    }
}

extension BachCourse {
    func beginTrio(_ target:TrioStep) {
        if !trio.active { trio.previousRate=rate }
        sustained?.stop(); sustained=nil
        stop(); stage=nil; daily=[]; topic=nil; stageList=false; todayDone=false
        prepareTrioPage()
        trio.begin(target)
        guard !target.hands.isEmpty,let i=lessons.firstIndex(where:{ $0.work == "bwv528ii" }) else { return }
        present(PracticeTask(lesson:i,mode:.conduct))
        select(span:target.span,voices:target.hands)
        aid=target.aid
        rate = target == .guide ? 0.8 : 1
        inFreePractice=true
    }
    func advanceTrio(skip:Bool=false) {
        guard trio.active,skip || trio.ready else { return }
        if let n=trio.step.next { beginTrio(n) }
        else { if !skip { trio.finish() }; leave() }
    }
}
