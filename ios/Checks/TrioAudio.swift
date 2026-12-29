import AVFoundation
enum PracticeError: Error { case data, output }

@main struct TrioAudio {
    static func render(_ track:Track) throws -> [Float] {
        let frames=Int((track.duration*StemRenderer.rate).rounded())+5100
        var data=[Float](repeating:0,count:frames)
        var heard=Set<Int>()
        for offset in stride(from:0,to:frames,by:StemRenderer.block) {
            let count=min(StemRenderer.block,frames-offset)
            for lane in 0..<3 {
                let b=try StemRenderer.render(track,lane:lane,offset:offset,count:count,stops:.blended,finish:frames)
                let ptr=b.floatChannelData![0]
                for t in 0..<count {
                    data[offset+t]+=ptr[t]
                    if abs(ptr[t])>0.001 { heard.insert(lane) }
                }
            }
        }
        precondition(heard==Set(track.parts.indices.filter { !track.parts[$0].isEmpty }))
        precondition(data.allSatisfy{ $0.isFinite && abs($0)<1 })
        return data
    }

    @MainActor static func main() throws {
        let prefs=UserDefaults(suiteName:UUID().uuidString)!
        defer { prefs.removeObject(forKey:TrioStudy.key) }
        let work=try Repertoire().byID["bwv528ii"]!
        let study=TrioStudy(work,player:ListeningPlayer(),prefs:prefs)
        var count=0, peak:Float=0
        for step in TrioStep.allCases where step != .journal {
            study.begin(step)
            var sounds:[TrioStudy.Sound]=[.passage]
            if step == .silent { sounds.append(.gap) }
            if !step.questions.isEmpty { sounds.append(.slow) }
            if step.voices.count==2 { sounds.append(.together) }
            if step != .concert { sounds += step.voices.map(TrioStudy.Sound.solo) }
            for sound in sounds {
                let a=try render(study.build(sound))
                let level=a.map(abs).max()!
                precondition(level>0.01)
                peak=max(level,peak)
                count+=1
            }
        }
        // Two beats from each appearance of the long G, first all voices,
        // then the bass alone, then all voices again.
        var out=[Float]()
        for voices in [[0,1,2],[2],[0,1,2]] {
            for start in [2112,6816] {
                let t=Track(parts:work.cut([0,1,2],start,start+96),ticks:96,bpm:Double(work.bpm)).only(voices)
                if !out.isEmpty { out += Array(repeating:0,count:32000) }
                out += try render(t)
            }
        }
        let file=Bundle.main.bundleURL.appendingPathComponent("Bass.f32")
        try out.withUnsafeBytes { try Data($0).write(to:file) }
        print("Checked",count,"renders, maximum peak",peak)
    }
}
