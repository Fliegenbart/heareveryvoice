import AVFoundation
import Observation
import UIKit

enum Panel: String, Identifiable {
    case information, sound, phrases
    var id: String { rawValue }
}

enum Notice: String, Identifiable {
    case permission, connection, quiet, error
    var id: String { rawValue }
}

@Observable @MainActor
final class Rehearsal {
    let music: Chorale
    let full: PracticeScore
    private(set) var score: PracticeScore
    private(set) var voice: Voice
    private(set) var phrase: Int
    var bpm: Int { didSet { settings.set(bpm, forKey: "bpm") } }
    var correctionMS: Int { didSet { settings.set(correctionMS, forKey: "correction") } }
    private(set) var best: [String: Int]
    var inside = false
    var panel: Panel? { willSet { if newValue != nil { stop() } } }
    var notice: Notice?
    var message = ""
    var report: Report?
    var example = false
    var selfCheck = false
    var finished = false
    private(set) var plan: Performance?
    private(set) var running = false
    private(set) var time: Double = 0
    private(set) var level: Float = 0
    private(set) var detected: Int?

    @ObservationIgnored private let settings: UserDefaults
    @ObservationIgnored private let audio = Playback()
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var request: UUID?

    init(music: Chorale, settings: UserDefaults = .standard) throws {
        self.music = music
        self.settings = settings
        full = try music.extract(.full)
        voice = Voice(rawValue: settings.object(forKey: "voice") as? Int ?? 1) ?? .alto
        let p = min(4, max(0, settings.integer(forKey: "phrase")))
        phrase = p
        score = try music.extract(Passage.phrases[p])
        bpm = min(100, max(48, settings.object(forKey: "bpm") as? Int ?? 80))
        correctionMS = min(350, max(-150, settings.integer(forKey: "correction")))
        best = settings.dictionary(forKey: "best") as? [String: Int] ?? [:]
    }
    var mode: Mode? { plan?.mode }
    var live: Bool { mode?.singAlong == true }
    var focus: Bool { score.span != Passage.phrases[phrase] }
    var whole: Bool { mode == .whole }
    var displayScore: PracticeScore {
        if let plan, plan.mode == .whole {
            let t = Int(max(0, (time - plan.lead) * plan.ticksPerSecond))
            let span = Passage.phrases.first(where: { t < $0.end }) ?? Passage.phrases[4]
            return allPhrases.first(where: { $0.span == span }) ?? score
        }
        return score
    }
    @ObservationIgnored private lazy var allPhrases = Passage.phrases.compactMap { try? music.extract($0) }
    var tick: Double? {
        guard let plan, running, time >= plan.lead else { return nil }
        return (time - plan.lead) * plan.ticksPerSecond + Double(plan.score.span.start - displayScore.span.start)
    }
    var cue: String {
        guard let plan, running else { return "Getting ready…" }
        if time < plan.beat * 2 { return "Your first note" }
        if time < plan.beat * 3 { return "2" }
        if time < plan.lead { return "1" }
        if time >= plan.duration { return plan.mode == .sing ? "Checking your line…" : "Finished" }
        return "Sing " + voice.name.lowercased()
    }
    var nextLabel: String { phrase == 4 ? "Finish practice" : "Next phrase" }
    func record(for n: Int) -> Int? { best["\(voice.rawValue).\(n)"] }

    func choose(_ part: Voice) {
        stop()
        voice = part
        settings.set(part.rawValue, forKey: "voice")
        clearFeedback()
    }
    func preview(_ part: Voice) {
        let already = mode == .preview && part == voice
        choose(part)
        if !already { play(.preview) }
    }
    func clearFeedback() {
        report = nil
        selfCheck = false
        example = false
        finished = false
    }
    func show(_ index: Int, bar: Int? = nil) {
        guard Passage.phrases.indices.contains(index) else { return }
        let section = Passage.phrases[index]
        let range = bar.flatMap { section.bars.contains($0) ? Passage.bar($0) : nil } ?? section
        stop()
        clearFeedback()
        do {
            score = try music.extract(range)
            phrase = index
            settings.set(index, forKey: "phrase")
        } catch { fail(error) }
    }
    func advance() {
        if focus { show(phrase) }
        else if phrase < 4 { show(phrase + 1) }
        else { stop(); clearFeedback(); finished = true }
    }
    func exampleReport() {
        stop()
        clearFeedback()
        let notes = score[voice]
        let misses = [notes.count / 2, min(notes.count - 1, notes.count / 2 + 1)]
        var readings = [Reading]()
        for (i, n) in notes.enumerated() {
            for t in stride(from: n.s, to: n.end, by: 3) {
                readings.append(Reading(t: Double(t), midi: Double(n.m) + (misses.contains(i) ? 1.5 : 0)))
            }
        }
        do {
            report = try music.report(readings, voice: voice, span: score.span)
            example = true
        } catch { fail(error) }
    }
    func play(_ mode: Mode, acceptSpeaker: Bool = false) {
        if self.mode == mode { stop(); return }
        stop()
        if mode == .sing && !acceptSpeaker && !audio.connected { notice = .connection; return }
        let requestID = UUID()
        request = requestID
        work = Task {
            if mode == .sing {
                let allowed = await AVAudioApplication.requestRecordPermission()
                guard request == requestID, !Task.isCancelled else { return }
                if !allowed { notice = .permission; return }
            }
            do {
                let playing: PracticeScore
                switch mode {
                case .whole: playing = full
                case .preview: playing = try music.extract(.preview)
                default: playing = score
                }
                if mode.singAlong || mode == .whole { clearFeedback() }
                let item = Performance(score: playing, voice: voice, bpm: mode == .preview ? 80 : bpm, mode: mode)
                plan = item
                let render = Task.detached(priority: .userInitiated) { try Organ.render(item) }
                let buffer = try await withTaskCancellationHandler(operation: { try await render.value },
                    onCancel: { render.cancel() })
                guard request == requestID, !Task.isCancelled else { return }
                try audio.start(buffer, microphone: mode == .sing)
                running = true
                let tail = mode == .sing ? 0.4 + max(0, Double(correctionMS) / 1000) : 0.32
                while !Task.isCancelled && request == requestID {
                    time = audio.elapsed
                    if time > item.duration + tail { break }
                    if mode == .sing {
                        let current = audio.monitor
                        level = current.0
                        detected = current.1.map { Int($0.rounded()) }
                    }
                    try await Task.sleep(for: .milliseconds(32))
                }
                guard request == requestID, !Task.isCancelled else { return }
                let frames = audio.finish(plan: item, correction: Double(correctionMS) / 1000)
                resetPlayback()
                if mode == .sing {
                    let result = try music.report(frames, voice: voice, span: score.span)
                    if !result.reliable { notice = .quiet; return }
                    report = result
                    if !focus {
                        best["\(voice.rawValue).\(phrase)"] = max(result.percentage, record(for: phrase) ?? 0)
                        settings.set(best, forKey: "best")
                    }
                } else if mode == .guide { selfCheck = true }
            } catch is CancellationError { return }
            catch { if !Task.isCancelled { stop(); fail(error) } }
        }
    }

    private func resetPlayback() {
        plan = nil
        running = false
        request = nil
        time = 0
        level = 0
        detected = nil
    }
    func stop() {
        work?.cancel()
        work = nil
        audio.stop()
        resetPlayback()
    }
    func interrupt() {
        guard plan != nil else { return }
        stop()
        fail(PracticeError.interruption)
    }
    func fail(_ error: Error) {
        message = error.localizedDescription
        notice = .error
    }
}
