import Foundation
import JavaScriptCore

enum Voice: Int, CaseIterable, Identifiable {
    case soprano, alto, tenor, bass
    var id: Int { rawValue }
    var name: String { ["Soprano", "Alto", "Tenor", "Bass"][rawValue] }
}

struct Note: Codable, Equatable {
    let s, d, m, p: Int
    var end: Int { s + d }
    var natural: Bool { m == 65 } // BWV 269 has one F natural, against the key signature.
    static func name(_ midi: Int) -> String {
        ["C","C♯","D","D♯","E","F","F♯","G","G♯","A","A♯","B"][midi % 12] + String(midi / 12 - 1)
    }
}

struct Passage: Equatable {
    let start, end: Int
    static let boundaries = [0, 624, 1200, 1776, 2352, 3024]
    static let phrases = zip(boundaries, boundaries.dropFirst()).map { Passage(start: $0, end: $1) }
    static let full = Passage(start: 0, end: 3024)
    static let preview = Passage(start: 0, end: 192)
    static func number(at t: Int) -> Int { t < 48 ? 1 : 1 + (t - 48) / 144 }
    static func bar(_ n: Int) -> Passage {
        let t = (n - 1) * 144 + 48
        return Passage(start: n == 1 ? 0 : t, end: min(full.end, t + 144))
    }
    var bars: ClosedRange<Int> { Self.number(at: start)...Self.number(at: end - 1) }
    var label: String { bars.count == 1 ? "Bar \(bars.lowerBound)" : "Bars \(bars.lowerBound)–\(bars.upperBound)" }
    var ticks: Int { end - start }
    func seconds(_ bpm: Int) -> Double { Double(ticks) / 48 * 60 / Double(bpm) }
}

struct Reading: Codable {
    let t: Double
    let midi: Double?
    enum CodingKeys: CodingKey { case t, midi }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(t, forKey: .t)
        // The web scorer distinguishes explicit null (silence) from a missing key.
        try c.encode(midi, forKey: .midi)
    }
}

struct Report: Decodable {
    struct Mark: Decodable {
        let n: Note
        let state: String
        var hit: Bool { state == "hit" }
    }
    let res: [Mark]
    let hits, total, silent: Int
    let drift: Int?
    var reliable: Bool { total > 0 && Double(silent) <= 0.6 * Double(total) }
    var wrong: [Mark] { res.filter { !$0.hit } }
    var percentage: Int { Int((100 * Double(hits) / Double(max(1, total))).rounded()) }
    func practiceBar(in passage: Passage) -> Int? {
        let missed = wrong.map { Passage.number(at: passage.start + $0.n.s) }
        return missed.sorted().max { a, b in
            missed.filter { $0 == a }.count < missed.filter { $0 == b }.count
        }
    }
}

struct PracticeScore {
    let span: Passage
    let parts: [[Note]]
    subscript(_ v: Voice) -> [Note] { parts[v.rawValue] }
}

enum PracticeError: LocalizedError {
    case data, mic, permission, headphones, output, interruption
    var errorDescription: String? {
        switch self {
        case .data: "Couldn’t read the chorale. Please reinstall the app."
        case .mic: "No microphone input. Check your audio connection or practise without a mic."
        case .permission: "Allow microphone access in Settings for feedback, or practise without a mic."
        case .headphones: "Connect headphones so the microphone hears your voice instead of the other parts. You can also sing without feedback."
        case .output: "No audio output is available. Check your connection and try again."
        case .interruption: "Audio was interrupted. Check your headphones and start again."
        }
    }
}

// One JSContext, confined to the main actor. No real-time audio work crosses this bridge.
@MainActor
final class Chorale {
    private let js: JSContext
    init(bundle: Bundle = .main) throws {
        guard let context = JSContext() else { throw PracticeError.data }
        js = context
        for name in ["music", "pitch", "Practice"] {
            guard let url = bundle.url(forResource: name, withExtension: "js") else { throw PracticeError.data }
            context.evaluateScript(try String(contentsOf: url, encoding: .utf8))
            guard context.exception == nil else { throw PracticeError.data }
        }
        guard let url = bundle.url(forResource: "Chorale", withExtension: "json"),
              context.objectForKeyedSubscript("loadScore")?.call(withArguments: [try String(contentsOf: url, encoding: .utf8)])?.toBool() == true
        else { throw PracticeError.data }
    }
    private func call<T: Decodable>(_ name: String, _ args: [Any]) throws -> T {
        guard let result = js.objectForKeyedSubscript(name)?.call(withArguments: args),
              js.exception == nil, result.isString, let string = result.toString() else { throw PracticeError.data }
        return try JSONDecoder().decode(T.self, from: Data(string.utf8))
    }
    func extract(_ span: Passage) throws -> PracticeScore {
        let parts: [[Note]] = try call("extract", [span.start, span.end])
        guard parts.count == 4, parts.allSatisfy({ !$0.isEmpty }) else { throw PracticeError.data }
        return PracticeScore(span: span, parts: parts)
    }
    func report(_ frames: [Reading], voice: Voice, span: Passage) throws -> Report {
        let json = String(decoding: try JSONEncoder().encode(frames), as: UTF8.self)
        return try call("analyse", [json, voice.rawValue, span.start, span.end])
    }
}
