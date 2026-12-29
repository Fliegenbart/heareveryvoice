import AVFoundation
import Observation

enum SungEnding {
    // At 35 ms per frame, require at least 140 ms per stable pitch.
    // Compare the intervals rather than absolute register. With ambiguity abstain.
    static func judge(_ readings: [Reading], target: [Int]) -> Bool? {
        var groups = [[Double]]()
        for reading in readings {
            guard let m = reading.midi, m.isFinite else { continue }
            if let last = groups.last, abs(last.reduce(0,+)/Double(last.count)-m) < 0.72 {
                groups[groups.count-1].append(m)
            } else { groups.append([m]) }
        }
        var stable = [Double]()
        for group in groups where group.count >= 4 {
            let pitch = group.sorted()[group.count/2]
            if let prior = stable.last, abs(prior-pitch) < 0.72 { continue }
            stable.append(pitch)
        }
        guard stable.count == 3, target.count == 3 else { return nil }
        return (1...2).allSatisfy { i in
            let observed = stable[i]-stable[i-1]
            let expected = Double(target[i]-target[i-1])
            return observed*expected > 0 && abs(observed-expected) <= 1.15
        }
    }
}

@Observable @MainActor
final class ExamSession: Identifiable {
    enum Phase { case home, intro, pad, listening, gap, answering, result, profile }
    static let key = "bach.transfer.v6.1"
    private let settings: UserDefaults
    private let bank: ExamBank
    private let andante: Work
    let player = ListeningPlayer()
    private(set) var history: ExamHistory
    var phase = Phase.home
    private(set) var question: ExamQuestion?
    private(set) var practice = false
    var notice: String?
    var choices = [Int:EarShape]()
    var missing: Int?
    var grade: EarGrade?
    var report: ConductReport?
    var hands: [Int:Double] = [:]
    var recorded = false
    var recording = false
    var requesting = false
    var level: Float = 0
    var singing: Bool?
    private var activeID: String?
    @ObservationIgnored private var traces = [BachTrace(),BachTrace()]
    @ObservationIgnored private var task: Task<Void,Never>?
    @ObservationIgnored private var recorder: AVAudioEngine?
    @ObservationIgnored private var mic: VoiceInput?

    init(course: BachCourse) throws {
        settings = course.settings
        bank = try ExamBank()
        guard let known = course.scores["bwv528ii"] else { throw PracticeError.data }
        andante = known
        if let data = settings.data(forKey:Self.key) {
            history = try JSONDecoder().decode(ExamHistory.self,from:data)
        } else { history = ExamHistory() }
    }

    private func persist(_ copy: ExamHistory) -> Bool {
        guard let data = try? JSONEncoder().encode(copy) else { return false }
        settings.set(data,forKey:Self.key)
        guard settings.data(forKey:Self.key) == data else { return false }
        history = copy
        return true
    }

    func prepare(_ exercise: EarTest? = nil, now: Date = Date()) {
        guard activeID == nil else { return }
        stop()
        notice = nil
        choices.removeAll()
        missing = nil
        grade = nil
        report = nil
        hands.removeAll()
        traces = [BachTrace(),BachTrace()]
        singing = nil
        recorded = false
        practice = exercise != nil
        do {
            if let exercise {
                question = try .make(andante,mode:exercise,practice:true)
            } else {
                guard history.available(now), let id = history.nextID, let score = bank.works[id] else {
                    phase = .home
                    return
                }
                question = try .make(score,mode:history.nextMode,practice:false)
            }
            phase = .intro
        } catch {
            phase = .home
            notice = "Die Hörstelle konnte nicht geladen werden."
        }
    }

    func begin() {
        guard phase == .intro, let q = question else { return }
        if q.mode == .conduct { phase = .pad }
        else { playQuestion() }
    }

    func fingers(_ positions: [Int:Double]) {
        let alreadyTogether = hands.count == 2
        hands = positions
        if phase == .pad {
            guard hands.count == 2 else { task?.cancel(); return }
            // Measure contact time, independent of movement. Moving fingers must
            // not restart the lead-in or postpone the music indefinitely.
            guard !alreadyTogether else { return }
            task?.cancel()
            task = Task { [weak self] in
                do { try await Task.sleep(for:.milliseconds(420)) } catch { return }
                guard let self, self.phase == .pad, self.hands.count == 2 else { return }
                self.playQuestion()
            }
        }
        sample()
    }
    func sample() {
        guard let q = question, q.mode == .conduct, phase == .listening else { return }
        for (i,y) in hands where traces.indices.contains(i) {
            traces[i].add(Double(q.span.lowerBound)+player.tick,y)
        }
    }

    private func playQuestion() {
        guard let q = question, phase == .intro || phase == .pad else { return }
        if !practice {
            var copy = history
            guard copy.begin(q,now:Date()),persist(copy) else {
                leave()
                notice = "Hörtest konnte nicht gespeichert werden."
                return
            }
            activeID = q.score.id
        }
        phase = .listening
        sample()
        play(q.original) { [weak self] in
            guard let self, self.phase == .listening else { return }
            if q.mode == .conduct { self.report = q.assess(self.traces) }
            if q.mode == .missing {
                self.phase = .gap
                self.task = Task { [weak self] in
                    do { try await Task.sleep(for:.milliseconds(650)) } catch { return }
                    guard let self, self.phase == .gap else { return }
                    self.play(q.withGap) { [weak self] in self?.phase = .answering }
                }
            } else { self.phase = .answering }
        }
    }

    private func play(_ track: Track, then: @escaping () -> Void = {}) {
        player.error = nil
        player.play(track,id:"test",stops:.blended,mix:Mix(width:0),onEnd:then)
        if player.error != nil {
            if phase != .result { leave() }
            notice = "Keine Audioausgabe. Prüfe die Verbindung. Der Hörtest bleibt ohne Wertung."
        }
    }

    var canSubmit: Bool {
        guard let q = question, phase == .answering, !requesting, !recording else { return false }
        if q.mode == .missing { return missing != nil && choices[3] != nil }
        return q.lanes.allSatisfy { choices[$0] != nil }
    }
    func submit() {
        guard let q = question, canSubmit else { return }
        if q.mode == .missing { choices[q.target] = choices[3] }
        guard let value = q.grade(choices,identified:missing,singing:singing,hands:report?.accepted) else { return }
        if let id = activeID {
            var copy = history
            guard copy.finish(id,grade:value),persist(copy) else {
                notice = "Ergebnis konnte nicht gesichert werden."
                return
            }
        }
        activeID = nil
        notice = nil
        grade = value
        phase = .result
    }

    func familiar() {
        guard let id = activeID, phase == .answering else { return }
        var copy = history
        guard copy.finish(id,grade:nil), persist(copy) else { return }
        activeID = nil
        leave()
        notice = "Bekannte Stelle ausgelassen. Sie zählt nicht zum Hörfortschritt."
    }

    func replay(_ lane: Int? = nil) {
        guard let q = question, phase == .result else { return }
        player.stop()
        play(lane.map { q.original.only([$0]) } ?? q.original)
    }

    func sing() {
        guard let q = question, q.mode == .surprise, phase == .answering,
              !requesting, !recorded, !recording else { return }
        requesting = true
        notice = nil
        task = Task { [weak self] in
            let granted = await AVAudioApplication.requestRecordPermission()
            guard let self, !Task.isCancelled, self.phase == .answering else { return }
            self.requesting = false
            guard granted else {
                self.notice = "Mikrofon aus. Sing für dich und wähle den Verlauf. Der Gesang bleibt unbewertet."
                return
            }
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.record,mode:.measurement)
                try session.setActive(true)
                let engine = AVAudioEngine(), input = VoiceInput()
                let node = engine.inputNode
                let fmt = node.outputFormat(forBus:0)
                guard fmt.sampleRate > 0, fmt.channelCount > 0 else { throw PracticeError.mic }
                node.installTap(onBus:0,bufferSize:1024,format:nil) { buffer,time in
                    input.receive(buffer,at:time)
                }
                self.mic = input
                self.recorder = engine
                try engine.start()
                self.recording = true
                for _ in 0..<90 {
                    try await Task.sleep(for:.milliseconds(60))
                    self.level = input.latest().0
                }
                self.endSinging()
            } catch is CancellationError {
                return
            } catch {
                self.releaseMic()
                self.notice = "Kein Mikrofonsignal. Du kannst den Verlauf ohne Gesangswertung wählen."
            }
        }
    }

    func endSinging() {
        guard recording, let q = question else { return }
        task?.cancel()
        let frames = mic?.readings(since:0,ticksPerSecond:1) ?? []
        releaseMic()
        singing = SungEnding.judge(frames,target:q.endings[q.target].map(\.m))
        recorded = singing != nil
        if !recorded { notice = "Keine drei stabilen Töne erkannt. Sing jeden Ton deutlich auf „la“ oder antworte ohne Gesangswertung." }
    }

    private func releaseMic() {
        recorder?.inputNode.removeTap(onBus:0)
        recorder?.stop()
        mic = nil
        recorder = nil
        recording = false
        level = 0
        try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
    }
    var runningTest: Bool { activeID != nil }
    func stop() {
        task?.cancel()
        task = nil
        requesting = false
        player.stop()
        if recorder != nil { releaseMic() }
    }
    func leave() {
        let lost = runningTest
        stop()
        activeID = nil
        phase = .home
        notice = lost ? "Unterbrochen. Der Ausschnitt bleibt ohne Wertung und kommt nicht erneut vor." : nil
    }
    func interrupt() {
        if [.listening,.gap,.pad,.answering].contains(phase) { leave() }
        else { stop() }
    }
}
