import AVFoundation
import Accelerate

enum Mode: Equatable {
    case preview, choir, solo, sing, guide, whole
    var singAlong: Bool { self == .sing || self == .guide }
}

struct Performance {
    let score: PracticeScore
    let voice: Voice
    let bpm: Int
    let mode: Mode
    var lead: Double { mode.singAlong ? beat * 4 : 0 }
    var beat: Double { 60 / Double(bpm) }
    var duration: Double { lead + score.span.seconds(bpm) }
    var ticksPerSecond: Double { 48 / beat }
}

// Soft pipe stops, rendered ahead of time. Every part shares one sample clock.
// No recorded samples, external sound bank or network service.
enum Organ {
    static let rate = 44_100.0
    static let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2)!
    private static let table = (0...4096).map { i -> Float in
        let a = Double(i) * 2 * .pi / 4096
        let body = sin(a) + 0.30 * sin(2 * a + 0.42) + 0.18 * sin(3 * a + 0.21)
        let colour = 0.077 * sin(4 * a) + 0.037 * sin(5 * a + 0.6) + 0.018 * sin(7 * a)
        return Float((body + colour) * 0.75)
    }
    static func render(_ plan: Performance) throws -> AVAudioPCMBuffer {
        let frames = Int((plan.duration + 0.38) * rate)
        guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)),
              let channels = out.floatChannelData else { throw PracticeError.output }
        out.frameLength = AVAudioFrameCount(frames)
        let left = channels[0], right = channels[1]
        left.update(repeating: 0, count: frames)
        right.update(repeating: 0, count: frames)
        let wave = table
        func pipe(_ m: Int, _ start: Double, _ dur: Double, _ power: Float, _ pan: Float) {
            let from = Int(start * rate), hold = Int(dur * 0.965 * rate)
            let release = min(6500, Int(dur * 0.28 * rate))
            let step = (440 * exp2((Double(m) - 69) / 12)) * 4096 / rate
            let l = power * (1 - pan), r = power * (1 + pan)
            var phase = 0.0, second = 0.0
            let len = min(frames - from, hold + release)
            for i in 0..<len {
                let a = min(1, Float(i) / 1200)
                let d = min(1, Float(len - i) / Float(release))
                let env = a * (2 - a) * d * d
                let sample = env * (wave[Int(phase) & 4095] + 0.24 * wave[Int(second) & 4095])
                left[from + i] += sample * l
                right[from + i] += sample * r
                phase += step
                second += step * 1.0018
            }
        }
        if plan.mode.singAlong, let first = plan.score[plan.voice].first {
            pipe(first.m, 0, plan.beat * 1.48, 0.33, 0)
            for count in 2...3 {
                let from = Int(Double(count) * plan.beat * rate)
                for j in 0..<3000 {
                    let t = Double(j) / rate
                    let click = Float(0.23 * sin(2 * .pi * (count == 2 ? 1040 : 780) * t) * exp(-86 * t))
                    left[from + j] += click
                    right[from + j] += click
                }
            }
        }
        for voice in Voice.allCases {
            let solo = plan.mode == .solo || plan.mode == .preview
            if (solo && voice != plan.voice) || (plan.mode.singAlong && voice == plan.voice) { continue }
            let pan: Float = solo ? 0 : [-0.29, -0.10, 0.10, 0.29][voice.rawValue]
            let gain: Float = solo ? 0.35 : [0.163, 0.176, 0.185, 0.205][voice.rawValue]
            for note in plan.score[voice] {
                try Task.checkCancellation()
                pipe(note.m, plan.lead + Double(note.s) / plan.ticksPerSecond,
                     Double(note.d) / plan.ticksPerSecond, gain, pan)
            }
        }
        // Short cross-channel reflections, kept quiet to preserve clear onsets.
        for i in 3900..<frames {
            left[i] += 0.095 * right[i - 2557] + 0.06 * left[i - 3823]
            right[i] += 0.09 * left[i - 2273] + 0.065 * right[i - 3797]
        }
        return out
    }
}

// McLeod normalised square difference, based on the app's pitch.js detector.
// vDSP does the inner products off the audio callback.
enum PitchFinder {
    static func midi(_ x: [Float], rate: Double) -> Double? {
        let w = x.count / 2
        let lo = Int(rate / 1000), hi = min(w - 2, Int(rate / 58))
        guard hi > lo && lo > 0 else { return nil }
        return x.withUnsafeBufferPointer { buf -> Double? in
            guard let p = buf.baseAddress else { return nil }
            var energy: Float = 0
            vDSP_svesq(p, 1, &energy, vDSP_Length(w))
            guard energy > 0.004 * 0.004 * Float(w) else { return nil }
            var corr = [Float](repeating: 0, count: hi + 2)
            var shifted = energy
            for lag in 1...hi + 1 {
                shifted += p[w + lag - 1] * p[w + lag - 1] - p[lag - 1] * p[lag - 1]
                var dot: Float = 0
                vDSP_dotpr(p, 1, p + lag, 1, &dot, vDSP_Length(w))
                corr[lag] = 2 * dot / max(0.000001, energy + shifted)
            }
            var passedZero = false, peaks = [Int](), best: Float = 0
            for t in 1...hi {
                if corr[t] < 0 { passedZero = true }
                if passedZero && t >= lo && corr[t] > corr[t-1] && corr[t] >= corr[t+1] && corr[t] > 0 {
                    best = max(best, corr[t])
                    peaks.append(t)
                }
            }
            guard let t = peaks.first(where: { corr[$0] >= max(0.8, best * 0.9) }) else { return nil }
            let a = Double(corr[t-1]), b = Double(corr[t]), c = Double(corr[t+1])
            let delta = (a - c) / (2 * (a - 2 * b + c))
            return 69 + 12 * log2(rate / (Double(t) + delta) / 440)
        }
    }
}

final class VoiceInput: @unchecked Sendable {
    private let queue = DispatchQueue(label: "heareveryvoice.analysis", qos: .userInitiated)
    private var samples = [Float]()
    private var results = [Reading]()
    private var previousEnd: Double?
    private var level: Float = 0
    private var lastPitch: Double?
    // All mutable state belongs to queue. Only the current short PCM window is retained.
    func receive(_ buffer: AVAudioPCMBuffer, at stamp: AVAudioTime) {
        guard let data = buffer.floatChannelData?[0], stamp.isHostTimeValid else { return }
        let block = Array(UnsafeBufferPointer(start: data, count: Int(buffer.frameLength)))
        let start = AVAudioTime.seconds(forHostTime: stamp.hostTime)
        let rate = buffer.format.sampleRate
        queue.async { self.ingest(block, time: start, rate: rate) }
    }
    func ingest(_ block: [Float], time: Double, rate: Double) {
        if let end = previousEnd, abs(end - time) > 0.02 { samples.removeAll() }
        samples.append(contentsOf: block)
        let end = time + Double(block.count) / rate
        previousEnd = end
        let window = Int(rate * 0.085)
        let hop = Int(rate * 0.035)
        while samples.count >= window {
            let point = end - (Double(samples.count) - Double(window) * 0.5) / rate
            let frame = Array(samples.prefix(window))
            lastPitch = PitchFinder.midi(frame, rate: rate)
            level = min(1, vDSP.rootMeanSquare(frame) * 18)
            results.append(Reading(t: point, midi: lastPitch))
            samples.removeFirst(hop)
        }
    }
    func latest() -> (Float, Double?) { queue.sync { (level, lastPitch) } }
    func readings(since start: Double, ticksPerSecond: Double) -> [Reading] {
        queue.sync {
            results.map { Reading(t: ($0.t - start) * ticksPerSecond, midi: $0.midi) }
        }
    }
}
