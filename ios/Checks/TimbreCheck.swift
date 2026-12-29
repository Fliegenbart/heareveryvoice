import AVFoundation
enum PracticeError: Error { case data, output }

@main struct TimbreCheck {
    static func main() throws {
        let w=try Repertoire().byID["inv8"]!
        let n=432
        let track=Track(parts:w.cut([0,1],0,n),ticks:n,bpm:Double(w.bpm)*0.8)
        let count=Int((track.duration*StemRenderer.rate).rounded())+5100
        for (i,s) in [Stops.piano,.plucked,.blended,.strings,.choir,.distinct].enumerated() {
            var data=[Float](repeating:0,count:count)
            for lane in 0...1 {
                let b=try StemRenderer.render(track,lane:lane,offset:0,count:count,stops:s,finish:count)
                let ptr=b.floatChannelData![0]
                for t in 0..<count { data[t] += ptr[t] }
            }
            let peak=data.map(abs).max()!
            let power=sqrt(data.reduce(0.0){ $0+Double($1*$1) }/Double(count))
            precondition(peak<1 && power>0.01)
            let path=Bundle.main.bundleURL.appendingPathComponent("stop\(i).f32")
            try data.withUnsafeBytes { try Data($0).write(to:path) }
            print(s.title,path.lastPathComponent,count,peak,power)
        }
    }
}
