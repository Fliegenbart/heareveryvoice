import Foundation

// Quarter note = 48 ticks. All three lines keep the *same* time origin,
// including the rests before the two manual entries at 24 and 408.
struct TrioQuestion {
    let lane: Int?
    let prompt: String
    let options: [String]
    let answer: Int

    init(_ prompt:String, _ options:[String], _ answer:Int, lane:Int? = nil) {
        self.prompt = prompt
        self.options = options
        self.answer = answer
        self.lane = lane
    }
}

enum TrioStep: Int, CaseIterable, Codable, Identifiable {
    case arrival, pulse, reply, outside, exchange, foundation, silent, three
    case guide, release, transfer, firstCheck, secondCheck, returnHome, concert, journal
    var id:Int { rawValue }
    var next:Self? { Self(rawValue:id+1) }
    var section:Int {
        switch id {
        case 0...2: 0
        case 3...6: 1
        case 7...10: 2
        case 11...12: 3
        default: 4
        }
    }
    static let headings = ["Ankommen", "Zu zweit hören", "Drei Stimmen führen", "Ohne Hilfe hören", "Zurück zum Ganzen"]
    static let names = ["Oben", "Mitte", "Bass"]
    var title:String {
        switch self {
        case .arrival: "Ein erstes Hören"
        case .pulse: "Wer beginnt?"
        case .reply: "Die leise Antwort"
        case .outside: "Oben und unten"
        case .exchange: "Zwei lange Töne"
        case .foundation: "Unter dem D"
        case .silent: "Das G weitersingen"
        case .three: "Ein Moment im Trio"
        case .guide: "Zwei Hände, ein Bass"
        case .release: "Die Mitte im Ohr"
        case .transfer: "Der Wechsel kehrt zurück"
        case .firstCheck: "Drei Linien auf einmal"
        case .secondCheck: "Eine andere Bewegung"
        case .returnHome: "Dieselbe Stelle, neu gehört"
        case .concert: "Das ganze Andante"
        case .journal: "Was ist geblieben?"
        }
    }
    var span: Range<Int> {
        switch self {
        case .pulse: 0..<384
        case .reply: 0..<768
        case .foundation: 1968..<2112
        case .exchange,.outside,.silent: 2016..<2304
        case .three: 2112..<2208
        case .guide: 1920..<2304
        case .release: 2112..<2496
        case .transfer: 6720..<7104
        case .firstCheck: 4416..<4608
        case .secondCheck: 7296..<7488
        case .concert: 0..<8640
        default: 1920..<2496
        }
    }
    var voices:[Int] {
        switch self {
        case .pulse,.outside: [0,2]
        case .exchange: [0,1]
        case .foundation: [1,2]
        default: [0,1,2]
        }
    }
    var hands:[Int] {
        switch self {
        case .guide,.transfer: [1,0]
        case .release: [2,0]
        default: []
        }
    }
    var aid:Aid {
        switch self {
        case .guide: .guided
        case .release: .fade
        case .transfer: .transfer
        default: .blind
        }
    }
    var challenge:Bool { self == .firstCheck || self == .secondCheck }
    var instruction:String {
        switch self {
        case .arrival: "Schließ die Augen. Wenn ein Ton liegen bleibt, hör auf das Leben um ihn herum. Welche Stimme nimmst du am deutlichsten wahr?"
        case .pulse: "Zurück an den Anfang. Achte auf den allerersten Klang und darauf, wie sich die zweite Stimme dazugesellt."
        case .reply: "Präge dir die ersten Sprünge oben ein. Bleib beim Puls des Basses und höre, wo die Sprünge ein zweites Mal beginnen."
        case .outside: "Hör auf den langen hohen Ton. Was passiert ganz unten, während er klingt? Wenn du möchtest, hör dir zuerst den Bass allein an."
        case .exchange: "Jetzt schweigt der Bass. Summe den ersten langen Ton und wechsle beim zweiten mit. Achte auf die kleine Überlappung."
        case .foundation: "Nimm den Bass zur Mitte dazu. Hör auf die Bewegung unten, sobald die Mitte ihr langes D erreicht."
        case .silent: "Hör erst alle drei. Beim zweiten Mal klingt das hohe G nur kurz an. Sing es innerlich bis zum nächsten Ton der Oberstimme weiter und hör auf die Mitte."
        case .three: "Ein kurzer Ausschnitt. Welche Aufgabe hat jede der drei Stimmen in diesen zweieinhalb Sekunden? Lass die Hände ruhen."
        case .guide: "Führe links die Mitte und rechts die Oberstimme. Hör beim Wechsel zum hohen G weiter auf den Bass. Was macht er danach?"
        case .release: "Links der Bass, rechts die Höhe. Die Kreise verblassen. Hör zwischen den Händen auf die Mitte, wenn oben das G endet."
        case .transfer: "Links die Mitte, rechts die Höhe. Führe die großen Bögen ohne Kreise. Wie beginnt der Bass unter dem langen G diesmal?"
        case .firstCheck: "Hör einen neuen Takt mit allen drei Stimmen. Merke dir für jede, wie sie sich bewegt. Erst danach bekommst du die Fragen."
        case .secondCheck: "Noch einmal ohne Bild. Hör auf die schnellen und die langsamen Töne und auf den Weg des Basses. Was hörst du gleichzeitig?"
        case .returnHome: "Hier hat die Stunde begonnen. Kannst du das D in der Mitte noch hören, wenn oben schon das G klingt? Lass den Bass unter beiden weitergehen."
        case .concert: "Leg das iPhone zur Seite. Lass den Bass deinen Puls tragen. Wenn du eine Linie verlierst, warte auf einen langen Ton und steig dort wieder ein."
        case .journal: "Welche Stimme hörst du jetzt deutlicher? In welchem Moment konntest du alle drei zusammenhalten?"
        }
    }
    var questions:[TrioQuestion] {
        switch self {
        case .pulse: [TrioQuestion("Was hörst du ganz am Anfang?", ["Beide setzen zusammen ein.", "Erst den Bass, dann die Oberstimme.", "Erst die Oberstimme, dann den Bass."],1)]
        case .reply: [TrioQuestion("Wer greift die Sprünge in Takt 3 auf?",["Die Mitte", "Der Bass", "Noch einmal die Oberstimme"],0)]
        case .outside: [TrioQuestion("Wie beginnt der Bass unter dem hohen G?",["Er hält einen Ton.", "Er steigt in kleinen Schritten ab.", "Er springt nach oben und steigt weiter."],2)]
        case .exchange: [TrioQuestion("Wie wechseln die langen Töne?",["Erst oben, dann in der Mitte.", "Erst in der Mitte, dann oben.", "Beide beginnen zusammen."],1)]
        case .foundation: [TrioQuestion("Was spielt der Bass unter dem D bis zum Taktstrich?", ["Einen Sprung abwärts, dann Schritte aufwärts.", "Einen Sprung aufwärts, dann Schritte abwärts.", "Er bleibt auf derselben Höhe."],0)]
        case .silent: [TrioQuestion("Was hörst du in der Mitte, während du das G innerlich hältst?", ["Eine lange Pause", "Einen einzigen Liegeton", "Eine schnelle Figur"],2)]
        case .three: [
            TrioQuestion("Oben", ["Ein langer Ton", "Kurze Sprünge", "Eine Pause"],0,lane:0),
            TrioQuestion("Mitte", ["Gleichmäßige Achtel", "Eine Pause", "Eine schnelle Figur"],2,lane:1),
            TrioQuestion("Bass", ["Schritte abwärts", "Oktavsprung nach oben", "Ein langer Ton"],1,lane:2)]
        case .guide: [TrioQuestion("Kurz vor Schluss erreicht der Bass ein A. Wie geht es von dort weiter?",["Er wiederholt das A.", "Er springt tief und steigt wieder.", "Er steigt immer weiter."],1,lane:2)]
        case .release: [TrioQuestion("Was geschieht in der Mitte, wenn das hohe G endet?",["Ein langer Ton klingt schon.", "Die Mitte macht eine Pause.", "Die Mitte wiederholt einen kurzen Ton."],0,lane:1)]
        case .transfer: [TrioQuestion("Welche beiden Basstöne hörst du beim Einsatz des langen G?",["Wieder einen Oktavsprung nach oben.", "Zwei absteigende Töne.", "Zweimal denselben Ton."],2,lane:2)]
        case .firstCheck: [
            TrioQuestion("Oben", ["Ein langer Ton", "Gleichmäßige Sprünge", "Eine Tonleiter"],1,lane:0),
            TrioQuestion("Mitte", ["Gleiche lange Töne", "Nur zwei Töne", "Schnelle Figuren mit Haltepunkten"],2,lane:1),
            TrioQuestion("Bass", ["Vier kurze Impulse", "Acht gleiche Töne", "Ein langer Ton"],0,lane:2)]
        case .secondCheck: [
            TrioQuestion("Oben", ["Ein Liegeton", "Vier ruhige Schritte", "Schnelle Sprünge"],2,lane:0),
            TrioQuestion("Mitte", ["Vier Schritte abwärts", "Vier Schritte aufwärts", "Zwei große Sprünge"],0,lane:1),
            TrioQuestion("Bass", ["Ein Ton bleibt liegen", "Acht bewegte Töne", "Vier gleiche Töne"],1,lane:2)]
        default: []
        }
    }
    var insight:String {
        switch self {
        case .pulse: "Der Bass spielt zuerst. Eine Achtel später beginnt oben die Melodie. Klopfe beim Nachhören nur die vier Bassimpulse im ersten Takt."
        case .reply: "Ab Takt 3 spielt die Mitte denselben Anfang wie zuvor die Oberstimme. Oben läuft schon eine neue Figur. Unten hörst du den vertrauten Puls eine Oktave tiefer."
        case .outside: "Unter dem hohen G springt der Bass vom tiefen E zum höheren E. Danach steigt er über Fis und G zum A. Das G bleibt, aber der Klang um das G verändert sich."
        case .exchange: "Erst das D der Mitte, dann das G oben. Für eine Sechzehntel klingen beide noch zusammen. Sing beim Nachhören möglichst lange das D."
        case .foundation: "Unter dem D fällt der Bass vom H zum tiefen H. Dann geht es über Cis zum D. Halte die Mitte innerlich auf einer Höhe, auch wenn der Bass springt."
        case .silent,.three: "Über dem Oktavsprung im Bass hält die Oberstimme das G. Die Mitte löst sich vom D und spielt eine schnelle Figur. Sing das G einmal über beide Bewegungen."
        case .guide: "In der zweiten Hälfte von Takt 12 fällt der Bass vom A zum tiefen A. Dann steigt er über H zum Cis. Die Mitte hält währenddessen ihr Cis."
        case .release: "Noch bevor das G oben endet, beginnt in der Mitte das lange Cis. Dann laufen oben wieder schnelle Töne. Hör auf den kurzen Moment, in dem beide ruhen."
        case .transfer: "Beim langen G spielt der Bass jetzt zweimal dasselbe E. In Takt 12 lag zwischen den beiden E eine ganze Oktave. Vergleiche beide Stellen direkt."
        case .firstCheck: "Oben hörst du acht gleichmäßige Sprünge. Dazwischen bewegt sich die Mitte schneller und bleibt kurz liegen. Der Bass markiert jeden der vier Schläge."
        case .secondCheck: "Oben springen Sechzehntel, die Mitte sinkt in Vierteln von Fis über E und D zum C. Darunter hörst du acht Basstöne. Klopfe die Viertel zur Mitte mit."
        default: ""
        }
    }
}
