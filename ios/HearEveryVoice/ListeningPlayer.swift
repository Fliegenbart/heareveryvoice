import AVFoundation
import Observation

enum Stops: String, CaseIterable {
    case blended = "Organ", distinct = "Mixed stops"
    case piano = "Grand piano", plucked = "Harpsichord", strings = "Strings", choir = "Vocal ensemble"
    var title: String {
        switch self {
        case .blended: "Orgel"
        case .distinct: "Getrennte Register"
        case .piano: "Flügel"
        case .plucked: "Cembalo"
        case .strings: "Streicher"
        case .choir: "Vokalensemble"
        }
    }
    func timbre(_ lane:Int) -> Int32 {
        switch self {
        case .blended: 0
        case .distinct: Int32(lane+1)
        case .piano: 5
        case .plucked: 6
        case .strings: Int32(7+lane)
        case .choir: Int32(11+lane)
        }
    }
}

struct Mix {
    var focus = Set<Int>()
    var muted = Set<Int>()
    var solo: Int?
    var boost: Float = 0.30
    var width: Float = 0.5
    func gain(_ i: Int) -> Float {
        if let solo { return solo == i ? 1 : 0 }
        if muted.contains(i) { return 0 }
        return focus.isEmpty || focus.contains(i) ? 1 : boost
    }
    func pan(_ i: Int, count: Int) -> Float {
        count <= 1 || solo != nil ? 0 : (2 * Float(i) / Float(count-1) - 1) * width
    }
}

enum StemRenderer {
    static let rate = 44_100.0
    static let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
    static let block = 4 * 44100
    static func render(_ track: Track, lane: Int, offset: Int, count: Int,
                       stops: Stops, finish: Int) throws -> AVAudioPCMBuffer {
        guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)),
              let samples = pcm.floatChannelData?[0] else { throw PracticeError.output }
        pcm.frameLength = AVAudioFrameCount(count)
        samples.update(repeating: 0, count: count)
        let scale = rate / track.perSecond
        let strength: Float = 0.31 / sqrtf(Float(max(1,track.parts.filter { !$0.isEmpty }.count)))
        for note in track.parts[lane] {
            let frame = Int((Double(note.s)*scale).rounded())
            if frame >= offset+count { break }
            let length = Int((Double(note.d)*scale).rounded())
            let release = stops == .piano ? min(9900,max(3200,length/2)) :
                (stops == .choir || stops == .strings ? min(5400,max(1650,length/3)) : min(3900,max(120,length/4)))
            if frame + length + release < offset { continue }
            let hold = Int(Double(length)*(stops == .plucked ? 0.88 : 0.966))
            let accent:Float = stops == .piano || stops == .plucked ? (note.s % 48 == 0 ? 1.07 : (note.s % 24 == 0 ? 1 : 0.94)) : 1
            hev_add(samples, Int32(count), Int32(frame-offset), Int32(hold), Int32(release),
                    Int32(note.m), stops.timbre(lane), strength*accent)
        }
        // Short fades at a seek or loop boundary, independent of chunk boundaries.
        for i in 0..<min(count, max(0, 360-offset)) { samples[i] *= Float(i+offset)/360 }
        if finish-offset < count+720 {
            for i in max(0,finish-offset-720)..<count { samples[i] *= max(0, Float(finish-offset-i)/720) }
        }
        return pcm
    }
}

@Observable @MainActor
final class ListeningPlayer {
    private(set) var tick = 0.0
    private(set) var running = false
    private(set) var id = ""
    var error: String?
    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var nodes = [AVAudioPlayerNode]()
    @ObservationIgnored private var pulse: Task<Void,Never>?
    @ObservationIgnored private var generation = 0

    func update(_ mix: Mix) {
        for (i,node) in nodes.enumerated() {
            node.volume = mix.gain(i)
            node.pan = mix.pan(i,count:nodes.count)
        }
    }

    func play(_ track: Track, id: String, stops: Stops, mix: Mix = Mix(),
              from: Int = 0, loop: Bool = false, onEnd: @escaping () -> Void = {}) {
        stop()
        guard track.ticks > from, !track.parts.isEmpty else { return }
        let cut: Track
        if from > 0 {
            cut = Track(parts:track.parts.map { v in v.compactMap { n -> Note? in
                guard n.end > from else { return nil }
                let s = max(n.s,from)
                return Note(s:s-from,d:n.end-s,m:n.m,p:n.p)
            }},ticks:track.ticks-from,bpm:track.bpm)
        } else { cut = track }
        let frameCount = max(1,Int((cut.duration * StemRenderer.rate).rounded()) + (loop ? 0 : 5100))
        let session = AVAudioSession.sharedInstance()
        let current = generation
        do {
            let engine = AVAudioEngine()
            self.engine = engine
            try session.setCategory(.playback, mode:.default)
            try session.setActive(true)
            guard engine.outputNode.outputFormat(forBus:0).sampleRate > 0 else { throw PracticeError.output }
            for _ in cut.parts {
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node,to:engine.mainMixerNode,format:StemRenderer.format)
                nodes.append(node)
            }
            update(mix)
            let channels = nodes
            func schedule(_ position: Int) throws -> Int {
                let start = position % frameCount
                let count = min(StemRenderer.block, frameCount-start)
                for (i,n) in channels.enumerated() {
                    let block = try StemRenderer.render(cut,lane:i,offset:start,count:count,stops:stops,finish:frameCount)
                    n.scheduleBuffer(block,completionHandler:nil)
                }
                return position+count
            }
            var scheduled = try schedule(0)
            engine.prepare()
            try engine.start()
            let anchor = mach_absolute_time() + AVAudioTime.hostTime(forSeconds:0.085)
            let startTime = AVAudioTime.seconds(forHostTime:anchor)
            for node in channels { node.play(at:AVAudioTime(hostTime:anchor)) }
            self.id = id
            tick = Double(from)
            running = true
            pulse = Task { [weak self] in
                while !Task.isCancelled {
                    guard let self, self.generation == current else { return }
                    let seconds = max(0, AVAudioTime.seconds(forHostTime:mach_absolute_time()) - startTime)
                    let frame = Int(seconds*StemRenderer.rate)
                    if !loop && frame >= frameCount {
                        self.stop()
                        onEnd()
                        return
                    }
                    if scheduled-frame < 44100 && (loop || scheduled<frameCount) {
                        do { scheduled = try schedule(scheduled) }
                        catch { self.stop(); self.error = error.localizedDescription; return }
                    }
                    self.tick = min(Double(track.ticks),Double(from)+Double(frame%frameCount)*cut.perSecond/StemRenderer.rate)
                    try? await Task.sleep(for:.milliseconds(32))
                }
            }
        } catch { stop(); self.error = error.localizedDescription }
    }

    func stop() {
        pulse?.cancel()
        pulse = nil
        generation += 1
        if let engine {
            for node in nodes { node.stop() }
            engine.stop()
            try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
        }
        engine = nil
        nodes.removeAll()
        id = ""
        running = false
        tick = 0
    }
}
