import XCTest
import AVFoundation
@testable import HearEveryVoice

final class ChoraleTests: XCTestCase {
    @MainActor
    func testEveryPhraseAndBar() throws {
        let music = try Chorale()
        XCTAssertEqual(Passage.phrases.reduce(0) { $0 + $1.ticks }, Passage.full.ticks)
        var bars = [Int]()
        for span in Passage.phrases {
            bars += span.bars
            for cut in [span] + span.bars.map({ Passage.bar($0) }) {
                let score = try music.extract(cut)
                for v in Voice.allCases {
                    let notes = score[v]
                    XCTAssertEqual(notes.first?.s, 0)
                    XCTAssertEqual(notes.last?.end, cut.ticks)
                    XCTAssertEqual(notes.reduce(0) { $0 + $1.d }, cut.ticks)
                    let frames = notes.flatMap { note in
                        stride(from: note.s, to: note.end, by: 3).map { Reading(t: Double($0), midi: Double(note.m)) }
                    }
                    let right = try music.report(frames, voice: v, span: cut)
                    XCTAssertTrue(right.reliable)
                    XCTAssertEqual(right.percentage, 100)
                    XCTAssertNil(right.practiceBar(in: cut))
                    let silence = try music.report(frames.map { Reading(t: $0.t, midi: nil) }, voice: v, span: cut)
                    XCTAssertFalse(silence.reliable)
                    XCTAssertEqual(silence.hits, 0)
                }
            }
        }
        XCTAssertEqual(bars, Array(1...21))
    }

    func testPitchAndSilence() throws {
        for rate in [16_000.0, 44_100, 48_000] {
            for hz in [92.5, 147, 220, 392, 587.33] {
                let x = (0..<Int(rate * 0.085)).map { i in
                    let a = Double(i) * 2 * .pi * hz / rate
                    return Float(0.13 * sin(a) + 0.09 * sin(2 * a) + 0.045 * sin(3 * a))
                }
                let m = try XCTUnwrap(PitchFinder.midi(x, rate: rate))
                XCTAssertEqual(m, 69 + 12 * log2(hz / 440), accuracy: 0.04)
            }
            XCTAssertNil(PitchFinder.midi(Array(repeating: 0, count: 4096), rate: rate))
        }
    }

    @MainActor
    func testRenderedAudioThroughInputAndScorer() throws {
        let music = try Chorale()
        let score = try music.extract(Passage.phrases[0])
        for voice in Voice.allCases {
            let item = Performance(score: score, voice: voice, bpm: 80, mode: .solo)
            let pcm = try Organ.render(item)
            let input = VoiceInput()
            let source = try XCTUnwrap(pcm.floatChannelData?[0])
            for i in stride(from: 0, to: Int(pcm.frameLength), by: 1024) {
                let block = Array(UnsafeBufferPointer(start: source + i, count: min(1024, Int(pcm.frameLength) - i)))
                input.ingest(block, time: Double(i) / Organ.rate, rate: Organ.rate)
            }
            let frames = input.readings(since: 0, ticksPerSecond: item.ticksPerSecond)
            let report = try music.report(frames, voice: voice, span: score.span)
            XCTAssertEqual(report.hits, report.total, voice.name)
            XCTAssertTrue(report.reliable)
        }
    }

    @MainActor
    func testPracticeWithoutTargetAndCountIn() throws {
        let score = try Chorale().extract(.preview)
        let item = Performance(score: score, voice: .alto, bpm: 80, mode: .sing)
        XCTAssertEqual(item.lead, 3)
        let backing = try Organ.render(item)
        let solo = try Organ.render(Performance(score: score, voice: .alto, bpm: 80, mode: .solo))
        let all = try Organ.render(Performance(score: score, voice: .alto, bpm: 80, mode: .choir))
        let ch = try XCTUnwrap(backing.floatChannelData?[0])
        let first = Array(UnsafeBufferPointer(start: ch + 3000, count: 4096))
        XCTAssertEqual(try XCTUnwrap(PitchFinder.midi(first, rate: Organ.rate)), 62, accuracy: 0.1)
        let start = Int(item.lead * Organ.rate)
        let line = try XCTUnwrap(solo.floatChannelData?[0])
        let choir = try XCTUnwrap(all.floatChannelData?[0])
        var error: Double = 0, peak: Float = 0
        for i in 0..<Int(all.frameLength) {
            let residual = Double(choir[i] - ch[start + i])
            error += abs(residual - Double(line[i]) * 0.176 * 1.1 / 0.35)
            peak = max(peak, abs(choir[i]))
        }
        XCTAssertLessThan(error / Double(all.frameLength), 0.003)
        XCTAssertGreaterThan(peak, 0.1)
        XCTAssertLessThan(peak, 1)
    }

    @MainActor
    func testWrongVoiceAndAmbiguity() throws {
        let music = try Chorale()
        let span = Passage.phrases[0]
        let score = try music.extract(span)
        let bass = score[.bass].flatMap { n in
            stride(from: n.s, to: n.end, by: 3).map { Reading(t: Double($0), midi: Double(n.m)) }
        }
        let wrong = try music.report(bass, voice: .tenor, span: span)
        XCTAssertLessThan(wrong.hits, wrong.total)
        XCTAssertEqual(wrong.drift, Voice.bass.rawValue)
        let ambiguous = bass.map { f -> Reading in
            let count = score.parts.filter { part in
                part.contains { n in n.s <= Int(f.t) && Int(f.t) < n.end && n.m % 12 == Int(f.midi!) % 12 }
            }.count
            return Reading(t: f.t, midi: count >= 2 ? f.midi : nil)
        }
        XCTAssertNil(try music.report(ambiguous, voice: .tenor, span: span).drift)
    }

    @MainActor
    func testBarRetryAndNoExampleSaved() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "tests-" + UUID().uuidString))
        let model = try Rehearsal(music: Chorale(), settings: defaults)
        for part in Voice.allCases {
            model.choose(part)
            for i in 0..<5 {
                model.show(i)
                model.exampleReport()
                let result = try XCTUnwrap(model.report)
                let bar = try XCTUnwrap(result.practiceBar(in: model.score.span))
                XCTAssertTrue(model.score.span.bars.contains(bar))
                model.show(i, bar: bar)
                XCTAssertEqual(model.score.span, Passage.bar(bar))
                XCTAssertNil(model.report)
                model.advance()
                XCTAssertEqual(model.score.span, Passage.phrases[i])
                XCTAssertNil(model.record(for: i))
            }
        }
        let next = try Rehearsal(music: Chorale(), settings: defaults)
        XCTAssertEqual(next.voice, .bass)
        XCTAssertEqual(next.phrase, 4)
    }
}
