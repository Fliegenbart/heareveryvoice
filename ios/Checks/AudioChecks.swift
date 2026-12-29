import AVFoundation
import Foundation

@main struct AudioChecks {
 @MainActor static func main() throws {
    let music = try Chorale(bundle: Bundle(path: CommandLine.arguments[1])!)
    var successful = 0, trials = 0
    var dropped = 0, inspected = 0
    for span in Passage.phrases {
      let score = try music.extract(span)
      for v in Voice.allCases {
        let plan = Performance(score: score, voice: v, bpm: 80, mode: .solo)
        let pcm = try Organ.render(plan)
        let source = pcm.floatChannelData![0]
        for rate in [44100, 48000] {
          let input = VoiceInput()
          let samples: [Float]
          if rate == 44100 { samples = Array(UnsafeBufferPointer(start: source,count: Int(pcm.frameLength))) }
          else {
             samples = (0..<Int(plan.duration * 48000)).map { i in
                let t = Double(i)/48000
                let note = score[v].first(where: { Double($0.end) > t * plan.ticksPerSecond })!
                let f = 440 * exp2((Double(note.m)-69)/12)
                let phase = 2 * Double.pi * t * f + 0.0016 * f * sin(2 * Double.pi * 5*t)
                return Float(0.1 * (sin(phase)+0.4*sin(2*phase)+0.2*sin(3*phase)))
             }
          }
          for i in stride(from: 0, to: samples.count, by: 1024) {
            input.ingest(Array(samples[i..<min(i+1024, samples.count)]), time: Double(i)/Double(rate),rate: Double(rate))
          }
          let readings = input.readings(since: 0, ticksPerSecond: plan.ticksPerSecond)
          let r = try music.report(readings, voice: v, span: span)
          trials += 1
          if r.hits == r.total { successful += 1 } else { print(v.name,span.label,rate,r.hits,r.total) }
          inspected += r.total; dropped += r.total - r.hits
        }
      }
    }
    print("Successful audio cases \(successful)/\(trials); notes \(inspected - dropped)/\(inspected)")
 }
}
