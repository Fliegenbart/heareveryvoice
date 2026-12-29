import AVFoundation
import Foundation

@MainActor
final class Playback {
    private var engine: AVAudioEngine?
    private var node: AVAudioPlayerNode?
    private var input: VoiceInput?
    private var clockStart = 0.0
    private var audioActive = false
    private var hasTap = false
    private var session: AVAudioSession { .sharedInstance() }
    private var now: Double { AVAudioTime.seconds(forHostTime: mach_absolute_time()) }
    var elapsed: Double { now - clockStart }
    var monitor: (Float, Double?) { input?.latest() ?? (0, nil) }
    var connected: Bool {
        let headphones: [AVAudioSession.Port] = [.headphones, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .usbAudio]
        return session.currentRoute.outputs.contains { headphones.contains($0.portType) }
    }
    func start(_ sound: AVAudioPCMBuffer, microphone: Bool) throws {
        stop()
        do {
            if microphone {
                try session.setCategory(.playAndRecord, mode: .measurement, options: [.allowBluetoothA2DP])
            } else {
                try session.setCategory(.playback, mode: .default)
            }
            try session.setActive(true)
            audioActive = true
            if microphone && session.currentRoute.outputs.first?.portType == .builtInReceiver {
                try session.overrideOutputAudioPort(.speaker)
            }
            let engine = AVAudioEngine(), player = AVAudioPlayerNode()
            self.engine = engine
            node = player
            guard engine.outputNode.outputFormat(forBus: 0).sampleRate > 0 else { throw PracticeError.output }
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: sound.format)
            if microphone {
                let mic = engine.inputNode
                let fmt = mic.outputFormat(forBus: 0)
                guard fmt.sampleRate > 0 && fmt.channelCount > 0 else { throw PracticeError.mic }
                let sink = VoiceInput()
                input = sink
                mic.installTap(onBus: 0, bufferSize: 1024, format: nil) { buffer, time in
                    sink.receive(buffer, at: time)
                }
                hasTap = true
            }
            engine.prepare()
            try engine.start()
            player.scheduleBuffer(sound, at: nil, options: [], completionHandler: nil)
            let anchor = mach_absolute_time() + AVAudioTime.hostTime(forSeconds: 0.12)
            clockStart = AVAudioTime.seconds(forHostTime: anchor)
            player.play(at: AVAudioTime(hostTime: anchor))
        } catch {
            stop()
            throw error
        }
    }

    func finish(plan: Performance, correction: Double) -> [Reading] {
        let sink = input
        stop()
        // The input tap is time-stamped in the same host clock as scheduled playback.
        // Adjust only a remaining route-specific lag. Never infer lag from the desired answer.
        return sink?.readings(since: clockStart + plan.lead + correction,
                              ticksPerSecond: plan.ticksPerSecond) ?? []
    }

    func stop() {
        if hasTap { engine?.inputNode.removeTap(onBus: 0); hasTap = false }
        node?.stop()
        engine?.stop()
        engine = nil
        node = nil
        input = nil
        if audioActive {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            audioActive = false
        }
    }
}
