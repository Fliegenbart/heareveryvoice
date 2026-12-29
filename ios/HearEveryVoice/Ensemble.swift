import Foundation

enum Drill: String, CaseIterable, Identifiable {
    case conduct = "Conduct"
    case parallel = "Parallel Motion"
    case draw = "Draw the Voices"
    case freeze = "Freeze"
    case double = "Double Error"
    case inner = "Inner Hearing"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .conduct: "hand.raised.fingers.spread.fill"
        case .parallel: "point.topleft.down.to.point.bottomright.curvepath"
        case .draw: "pencil.and.scribble"
        case .freeze: "snowflake"
        case .double: "square.grid.3x3"
        case .inner: "ear"
        }
    }
    var detail: String {
        switch self {
        case .conduct: "Move two fingers with two voices"
        case .parallel: "Recognise every melodic shape"
        case .draw: "Draw each melody from memory"
        case .freeze: "Catch every line when the music stops"
        case .double: "Locate two altered notes"
        case .inner: "Carry two silent voices in your head"
        }
    }
    var guide: String {
        switch self {
        case .conduct: "Keep both fingers down. Move up as the pitch rises, down as it falls. A small motion is enough."
        case .parallel: "Each voice returns to its starting note. Listen for the route each one takes."
        case .draw: "Remember the shapes. After listening, draw each line from left to right. Only the direction of each step matters."
        case .freeze: "The music will stop without warning. Remember the very last step of every voice, including any repeated pitch."
        case .double: "Two voices change one note each in the repeat. Note 1 stays the same. Find the two changed notes."
        case .inner: "Remember the original. Two voices drop out in the repeat. Imagine both through the gap. Compare their first notes back with the original."
        }
    }
    var comparison: Bool { self == .inner || self == .double }
}

// Short independent counterpoint studies. The signed steps refer to a local scale,
// not absolute finger positions. Rows run from the highest voice to the lowest.
struct Study {
    let kind: Drill
    let lines: [[Int]]
    let original, variant, prompt: Track
    let keys: [Int]
    let choices: [[Int]]
    let targets: [Int]
    let gap: Range<Int>
    let tempo: Double
    var names: [String] { Work.names(lines.count) }
    var steps: Int { lines[0].count }
    var repeatAt: Int { original.ticks + 72 }
    static let moves = ["Down","Same","Up"]
    static let returns = ["Lower","Same","Higher"]
    static let outlines = [[0,1,0],[0,-1,0],[0,1,2,0],[0,1,-1,0],[0,-1,1,0],[0,-1,-2,0]]
    static func make(_ kind: Drill, voices: Int, longer: Bool, pace: Double, demo: Bool = false) -> Study {
        let n = kind == .conduct ? 2 : min(3,max(2,voices))
        let count: Int
        switch kind {
        case .conduct: count = longer ? 7 : 5
        case .parallel: count = longer ? 4 : 3
        case .draw: count = longer ? 5 : 4
        case .freeze: count = Int.random(in: longer ? 6...10 : 4...7)
        case .double: count = longer ? 7 : 5
        case .inner: count = longer ? 8 : 6
        }
        let options = Array(longer ? outlines.suffix(4) : outlines.prefix(2))
        var lines = [[Int]](), keys = Array(repeating:0,count:n)
        let gap = kind == .inner ? 2..<(count-2) : 0..<0
        var targets = Array(0..<n)
        if kind.comparison { targets = Array(targets.shuffled().prefix(2)).sorted() }
        for i in 0..<n {
            if kind == .parallel {
                keys[i] = Int.random(in:options.indices)
                lines.append(options[keys[i]])
                continue
            }
            var v = [0]
            for j in 1..<count {
                let last = v[j-1]
                var possible = [-2,-1,0,1,2].filter { $0 != last && abs($0-last) <= (longer ? 2 : 1) }
                if kind == .freeze && j == count-1 { possible.append(last) }
                let hold = longer && kind == .conduct && j == (i == 0 ? 2 : 4)
                v.append(hold ? last : possible.randomElement()!)
            }
            if kind == .conduct && i == 1 && v == lines[0] { v = v.map { -$0 } }
            if demo && kind == .conduct {
                v = i == 0 ? [0,1,2,1,0] : [0,-1,0,1,0]
            }
            lines.append(v)
            switch kind {
            case .freeze: keys[i] = (v[count-1]-v[count-2]).signum()+1
            case .double: keys[i] = targets.contains(i) ? Int.random(in:1..<count) : -1
            case .inner: keys[i] = targets.contains(i) ? Int.random(in:0...2) : -1
            default: break
            }
        }
        let shift = Int.random(in:-3...3)
        let ranges = [[76,77,79,81,83],[60,62,64,65,67],[45,47,48,50,52]]
        let beats = lines[0].count
        let tempo = max(40,min(112,pace))
        func makeTrack(_ edited: Bool) -> Track {
            var stems = [[Note]]()
            for i in lines.indices {
                let pitches = ranges[n == 2 ? i*2 : i]
                var stem = [Note]()
                for j in lines[i].indices {
                    if edited && kind == .inner && targets.contains(i) && gap.contains(j) { continue }
                    var m = pitches[lines[i][j]+2]+shift
                    if edited && kind == .double && keys[i] == j {
                        m += lines[i][j] > 0 ? -3 : 3
                    }
                    if edited && kind == .inner && targets.contains(i) && j == gap.upperBound {
                        m += (keys[i]-1)*2
                    }
                    if kind == .conduct, let prev = stem.last, prev.m == m {
                        stem[stem.count-1] = Note(s:prev.s,d:prev.d+48,m:m,p:0)
                    } else {
                        stem.append(Note(s:j*48,d:48,m:m,p:0))
                    }
                }
                stems.append(stem)
            }
            return Track(parts:stems,ticks:beats*48,bpm:tempo)
        }
        let a = makeTrack(false), b = kind.comparison ? makeTrack(true) : a
        var full = a
        if kind.comparison {
            let offset = a.ticks+72
            let combined = a.parts.indices.map { i in
                a.parts[i] + b.parts[i].map { Note(s:$0.s+offset,d:$0.d,m:$0.m,p:0) }
            }
            full = Track(parts:combined,ticks:offset+b.ticks,bpm:tempo)
        }
        return Study(kind:kind,lines:lines,original:a,variant:b,prompt:full,keys:keys,
                     choices:options,targets:targets,gap:gap,tempo:tempo)
    }
}

struct MotionReport {
    let expected: [Int]
    let heights: [Double]
    let matches: [Bool]
    var correct: Int { matches.filter { $0 }.count }
    var firstMiss: Int? { matches.firstIndex(of:false).map { $0+2 } }
    var perfect: Bool { firstMiss == nil }
    init(line: [Int], heights: [Double], tolerance: Double) {
        expected = line
        self.heights = heights
        matches = line.indices.dropFirst().map { j in
            guard heights.indices.contains(j) else { return false }
            let delta = heights[j]-heights[j-1]
            let movement = abs(delta)<tolerance ? 0 : (delta>0 ? 1 : -1)
            return movement == (line[j]-line[j-1]).signum()
        }
    }
}

// One left-to-right gesture per staff. Interpolate skipped columns and allow
// backtracking to rework a section. A tap never completes an entire line.
struct PencilLine {
    var points = [CGPoint]()
    mutating func add(x: Double, y: Double, first: Bool) {
        let p = CGPoint(x:min(1,max(0,x)),y:min(1,max(0,y)))
        if first { points = [] }
        while let last = points.last, last.x >= p.x { points.removeLast() }
        points.append(p)
    }
    func sample(_ count: Int) -> [Double]? {
        guard let start=points.first, let end=points.last, start.x<0.13, end.x>0.87, count>=2 else { return nil }
        return (0..<count).map { i in
            let x = Double(i)/Double(count-1)
            guard let j=points.firstIndex(where:{ $0.x >= x }) else { return end.y }
            if j==0 { return start.y }
            let a=points[j-1], b=points[j]
            return a.y+(b.y-a.y)*(x-a.x)/(b.x-a.x)
        }
    }
}

// Store only the point in time of a movement and its normalised height.
// A held finger retains its last position between UIKit events.
struct FingerTrace {
    struct Sample { let beat, height: Double }
    private(set) var samples = [Sample]()
    mutating func put(beat: Double, height: Double) {
        let t = max(0,beat)
        if let last = samples.last, last.beat>t { return }
        samples.append(Sample(beat:t,height:min(1,max(0,height))))
    }
    func height(at beat: Double) -> Double {
        samples.last(where:{ $0.beat<=beat })?.height ?? samples.first?.height ?? 0.5
    }
    func measure(_ line:[Int]) -> MotionReport {
        // Read late in each beat, so there is time to hear and respond.
        // Median suppresses a lone jitter sample without favouring one direction.
        let values = line.indices.map { index in
            [0.72,0.81,0.90].map { height(at:Double(index)+$0) }.sorted()[1]
        }
        return MotionReport(line:line,heights:values,tolerance:0.036)
    }
}
