import Foundation

/// A broad movement is more useful here than following every sixteenth.
/// All timestamps are score ticks (48 per quarter note), shared by both hands.
struct ConductReport {
    struct Line {
        let voice: Int
        let hits, count: Int
        let moved: Bool
        let quiet: Bool
        let holdMiss: Int?
        let firstMiss: Int?
        var accuracy: Double { Double(hits)/Double(max(count,1)) }
        var passed: Bool { count >= 2 && moved && accuracy >= 0.58 && holdMiss == nil }
    }
    let lines: [Line]
    let contrary, contraryHits: Int
    let encounter: Int?
    let met: Bool
    let mirrored: Bool
    let spot: Int
    let title, advice: String
    let accepted: Bool
    let delay: Int

    private struct Sample {
        let t: Int
        let note: [Double?]
        let hand: [Double?]
    }
    private static func sign(_ value:Double,_ limit:Double) -> Int {
        abs(value) < limit ? 0 : (value > 0 ? 1 : -1)
    }
    static func assess(score:Work, voices:[Int], span:Range<Int>, traces:[BachTrace],
                       names:[String], ticksPerSecond:Double) -> Self {
        let lines = voices.map { v in score.parts[v].filter { $0.s < span.upperBound && $0.end > span.lowerBound } }
        let count = voices.count
        let notes = lines.flatMap{$0.map(\.m)}
        let scale = Double(max(6,(notes.max() ?? 60)-(notes.min() ?? 60)+4))
        let step = span.count >= 126 ? 24 : 12
        let ticks = Array(stride(from:span.lowerBound, to:span.upperBound-3, by:step))
        let targets:[[Double?]] = ticks.map { t in
            lines.map { voice in
                let region = t..<min(span.upperBound,t+step)
                var sum = 0, length = 0
                for n in voice where n.s < region.upperBound && n.end > t {
                    let overlap = min(n.end,region.upperBound)-max(n.s,t)
                    sum += overlap*n.m; length += overlap
                }
                return length > 0 ? Double(sum)/Double(length) : nil
            }
        }
        let fingers = voices.indices.map { $0<traces.count ? traces[$0].marks : [] }
        func position(_ i:Int, _ tick:Int) -> Double? {
            let points = fingers[i]
            guard !points.isEmpty else { return nil }
            let t = Double(min(tick,span.upperBound-1))
            var left = 0, right = points.count
            while left < right {
                let half = (left+right)/2
                if points[half].tick < t { left = half+1 } else { right = half }
            }
            let a = points[max(0,left-1)], b = points[min(left,points.count-1)]
            let closer = abs(a.tick-t)<abs(b.tick-t) ? a : b
            return abs(closer.tick-t) <= 12 ? closer.height : nil
        }
        // Only simultaneous notes from the two selected parts qualify.
        let meeting: Int? = count == 2 ? lines[0].compactMap { n -> Int? in
            guard let m = lines[1].first(where: { $0.s<n.end && $0.end>n.s && $0.m == n.m }) else { return nil }
            let t = max(n.s,m.s)
            return (t >= span.lowerBound+step && t+step < span.upperBound) ? t : nil
        }.first : nil
        func measure(_ lag:Int) -> Self {
            var samples = [Sample]()
            for k in ticks.indices {
                let t = ticks[k]
                let hand = voices.indices.map { i -> Double? in
                    var sum = 0.0, duration = 0
                    let end = min(t+step,span.upperBound)
                    for n in lines[i] where n.s < end && n.end > t {
                        let u = max(t,n.s), v = min(end,n.end)
                        guard let y = position(i,(u+v)/2+lag) else { continue }
                        sum += y*Double(v-u)
                        duration += v-u
                    }
                    return duration == 0 ? nil : sum/Double(duration)
                }
                samples.append(Sample(t:t,note:targets[k],hand:hand))
            }
            var total = Array(repeating:0,count:count), hits = total, expectedMotions = total, actualMotions = total
            var firstMiss = Array<Int?>(repeating:nil,count:count)
            var counter = 0, counterHits = 0, parallels = 0
            var contraryMiss:Int?
            for (a,b) in zip(samples,samples.dropFirst()) {
                var wanted = Array(repeating:0,count:count), observed = wanted
                for i in voices.indices {
                    guard let n=a.note[i],let m=b.note[i] else { continue }
                    let correct = sign(m-n,0.82)
                    let moving = correct != 0
                    wanted[i] = correct
                    total[i] += 1
                    if moving { expectedMotions[i] += 1 }
                    if let x=a.hand[i],let y=b.hand[i] {
                        let actual = sign(y-x,moving ? max(0.018,0.42/scale) : 0.068)
                        observed[i] = actual
                        if moving && actual != 0 { actualMotions[i] += 1 }
                        if actual == correct { hits[i] += 1; continue }
                    }
                    if firstMiss[i] == nil { firstMiss[i] = b.t }
                }
                if count == 2 && wanted[0]*wanted[1] == -1 {
                    counter += 1
                    if wanted == observed { counterHits += 1 }
                    else {
                        if contraryMiss == nil { contraryMiss = b.t }
                        if observed[0] != 0 && observed[0] == observed[1] { parallels += 1 }
                    }
                }
            }
            var result = [Line]()
            for i in voices.indices {
                let positions = samples.compactMap { s in s.note[i] == nil ? nil : s.hand[i] }
                let extent = (positions.max() ?? 0)-(positions.min() ?? 0)
                let still = extent < 0.058
                let enough = positions.count >= max(2,samples.filter { $0.note[i] != nil }.count*4/5)
                let moved = enough && (expectedMotions[i] == 0 ? still :
                    (!still && actualMotions[i]*2 >= expectedMotions[i]))
                var holdMiss: Int?
                for n in lines[i] where n.d >= 96 {
                    let u = max(n.s,span.lowerBound), v = min(n.end,span.upperBound)
                    guard v-u >= 96 else { continue }
                    let ys = samples.filter { $0.t >= u+12 && $0.t < v-12 }.compactMap { $0.hand[i] }
                    if ys.count>=2 && (ys.max() ?? 0)-(ys.min() ?? 0) > 0.12 { holdMiss = u; break }
                }
                result.append(Line(voice:voices[i],hits:hits[i],count:total[i],moved:moved,quiet:still,
                                   holdMiss:holdMiss,firstMiss:firstMiss[i]))
            }
            var met = true
            if let t = meeting {
                met = stride(from:t-6,through:t+24,by:3).contains { at in
                    guard let left=position(0,at+lag),let right=position(1,at+lag) else { return false }
                    return abs(left-right) <= 0.115
                }
            }
            let mirrored = parallels > 0 && parallels*2 >= counter
            var spot = span.lowerBound, title = "Die Bögen passen zusammen"
            var advice = "Hör dieselbe Stelle ein zweites Mal. Bleibt die andere Stimme im Ohr, wenn du deine Linie innerlich singst?"
            var accepted = false
            if let hold = result.first(where:{ $0.holdMiss != nil }), let t=hold.holdMiss {
                spot=t; title="Ein Ton bleibt liegen"
                advice="Halte den Finger für \(names[hold.voice]) ruhig, auch wenn daneben schnelle Töne vorbeiziehen."
            } else if let fixed = result.first(where:{ !$0.moved && $0.quiet && $0.count>=2 }) {
                title="Die Bewegung fehlt"
                spot=fixed.firstMiss ?? span.lowerBound
                advice="Bei „\(names[fixed.voice])“ blieb dein Finger fast still. Sing den Bogen mit und zeige nur die großen Richtungswechsel."
            } else if let t = meeting, !met {
                spot=t; title="Die Stimmen treffen sich"
                advice="Hier spielen beide denselben Ton. Bring die Finger auf dieselbe Höhe und hör, wohin jede Stimme danach geht."
            } else if mirrored || (counter >= 2 && counterHits*2 < counter) {
                spot=contraryMiss ?? span.lowerBound
                title=mirrored ? "Beide Hände gingen mit" : "Die Stimmen gehen auseinander"
                advice=mirrored ? "Deine Finger gingen gleichsinnig, während eine Stimme stieg und die andere fiel. Summ eine Linie und führe die andere." : "Hör zuerst auf den Bass. Lass dann beide Hände die entgegengesetzten Richtungen zeigen."
            } else if let weak = result.filter({ !$0.passed }).min(by:{$0.accuracy<$1.accuracy}) {
                spot=weak.firstMiss ?? span.lowerBound
                title=weak.count<2 ? "Zu wenig Bewegung im Ausschnitt" : "Bleib bei „\(names[weak.voice])“"
                advice=weak.count<2 ? "Wähle für den Vergleich einen längeren Abschnitt." : "Hier weicht die Geste vom Verlauf ab. Hör den Takt langsamer. Hebe diese Stimme kurz hervor und nimm die Hilfe danach zurück."
            } else {
                accepted = !result.isEmpty
                if count==1 { title="Du hast den Bogen mitgeführt" }
                if let t=meeting {
                    spot=t; title="Am selben Ton angekommen"
                    advice="Beide Finger finden die gemeinsame Höhe. Kannst du den Moment auch mit geschlossenen Augen voraushören?"
                } else if counterHits>0 {
                    spot=contraryMiss ?? span.lowerBound
                    title="Gegenbewegung getroffen"
                    advice="Du hast gegenläufige Bewegungen gezeigt. Versuch, eine Stimme leise mitzusingen und die andere weiter zu hören."
                }
            }
            return Self(lines:result,contrary:counter,contraryHits:counterHits,encounter:meeting,met:met,
                        mirrored:mirrored,spot:spot,title:title,advice:advice,accepted:accepted,delay:lag)
        }
        func rank(_ r:Self) -> Int {
            r.lines.reduce(0){ $0+$1.hits } + r.contraryHits + (r.met ? 2 : 0) + (r.accepted ? 2 : 0)
        }
        var best = measure(0)
        for t in [0.09,0.18,0.27,0.36] {
            let candidate=measure(Int((ticksPerSecond*t).rounded()))
            if rank(candidate)>rank(best) { best=candidate }
        }
        return best
    }
}
