import SwiftUI

struct ExamAnswer: View {
    let s: ExamSession
    let q: ExamQuestion
    private func select(_ lane: Int) -> some View {
        VStack(alignment:.leading,spacing:9) {
            if lane < 3 {
                Label(ExamQuestion.names[lane],systemImage:"circle.fill")
                    .font(.headline).foregroundStyle(Voice.allCases[lane].dark)
            } else { Text("Wie ging sie zu Ende?").font(.headline) }
            HStack(spacing:7) {
                ForEach(EarShape.allCases,id:\.rawValue) { shape in
                    let selected = s.choices[lane] == shape
                    Button { s.choices[lane] = shape } label: {
                        Text(shape.glyph).font(.system(size:22,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.65)
                            .frame(maxWidth:.infinity,minHeight:52)
                            .foregroundStyle(selected ? .white : Color.ink)
                            .background(selected ? Color.testTeal : .white,in:RoundedRectangle(cornerRadius:13))
                            .overlay(RoundedRectangle(cornerRadius:13).strokeBorder(Color.line))
                    }.buttonStyle(.plain)
                        .accessibilityLabel((lane < 3 ? ExamQuestion.names[lane] : "Lücke")+", "+shape.name)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("exam.shape.\(lane).\(shape.rawValue)")
                }
            }
        }
    }
    private var sing: some View {
        VStack(alignment:.leading,spacing:11) {
            Text("Sing die letzten drei Töne auf „la“. Lass Tonwiederholungen aus.").font(.body)
            if s.recording {
                ProgressView(value:s.level).tint(.testTeal).accessibilityLabel("Mikrofonpegel")
                ExamAction("Gesang beenden","stop.fill","stopMic") { s.endSinging() }
            } else if s.recorded {
                Label("Drei Töne erfasst",systemImage:"checkmark.circle").font(.headline).foregroundStyle(Color.testTeal)
            } else {
                Button { s.sing() } label: {
                    Label(s.requesting ? "Mikrofon wird vorbereitet" : "Jetzt nachsingen",systemImage:"mic.fill")
                        .font(.headline).frame(minHeight:44)
                }.disabled(s.requesting).accessibilityIdentifier("exam.mic")
            }
            Text("Optional · nur auf dem iPhone ausgewertet. Es wird keine Aufnahme gespeichert.")
                .font(.footnote).foregroundStyle(Color.muted)
        }.earCard()
    }
    var body: some View {
        ExamTag(q.mode.rawValue)
        switch q.mode {
        case .freeze:
            Text("Wie endeten die drei Linien?").font(.book(30,.semibold))
        case .missing:
            Text("Welche Stimme fehlte?").font(.book(30,.semibold))
            HStack {
                ForEach(0..<3,id:\.self) { i in
                    Button { s.missing = i } label: {
                        Text(ExamQuestion.names[i]).font(.headline).frame(maxWidth:.infinity,minHeight:48)
                            .foregroundStyle(s.missing == i ? .white : Color.testTeal)
                            .background(s.missing == i ? Color.testTeal : Color.mist,in:Capsule())
                    }.buttonStyle(.plain).accessibilityAddTraits(s.missing == i ? .isSelected : [])
                    .accessibilityIdentifier("exam.missing.\(i)")
                }
            }
        case .surprise:
            Text(["Die Oberstimme","Die Mittelstimme","Der Bass"][q.target]).font(.book(30,.semibold))
            sing
        case .conduct:
            Text("Was machte die Mitte?").font(.book(30,.semibold))
        }
        Text("Wähle die letzten zwei Richtungen. Gleiche Töne überspringen.").font(.subheadline).foregroundStyle(Color.muted)
        ForEach(q.mode == .missing ? [3] : q.lanes,id:\.self) { i in select(i) }
        ExamAction("Antwort prüfen","checkmark","submit") { s.submit() }.disabled(!s.canSubmit)
        if !s.practice {
            Button { s.familiar() } label: {
                Text("Kenne ich schon · ohne Wertung").font(.subheadline.weight(.semibold))
                    .frame(maxWidth:.infinity,minHeight:44)
            }.disabled(s.recording || s.requesting).accessibilityIdentifier("exam.familiar")
        }
    }
}

struct ExamResult: View {
    let s: ExamSession
    let q: ExamQuestion
    private func label(_ text: String, _ hit: Bool?) -> some View {
        Label(text,systemImage:hit == nil ? "minus.circle" : (hit == true ? "checkmark.circle.fill":"xmark.circle"))
            .font(.subheadline.weight(.semibold)).foregroundStyle(hit == false ? Color.wine : Color.testTeal)
    }
    private var headline: String {
        if q.mode == .freeze {
            let hits = s.grade?.hit.filter { $0 == true }.count ?? 0
            return hits == 3 ? "Alle drei getroffen" : "\(hits) von 3 Stimmen"
        }
        return s.grade?.passed == true ? "Höraufgabe gelöst" : "Noch einmal hinhören"
    }
    var body: some View {
        ExamTag(s.practice ? "Proberunde · ohne Wertung" : "Erstversuch · gespeichert")
        Text(headline).font(.book(31,.semibold)).accessibilityIdentifier("exam.result")
        VStack(alignment:.leading,spacing:10) {
            Text(q.score.title).font(.book(23,.semibold))
            Text(q.score.sub).font(.footnote).foregroundStyle(Color.muted)
            if let found = s.grade?.found {
                label("Ausgeblendet · "+ExamQuestion.names[q.target],found)
            }
            if q.mode == .surprise {
                label(s.singing.map { $0 ? "Gesang · beide Tonschritte getroffen" : "Gesang · Tonschritte weichen ab" } ?? "Gesang · ohne Wertung",s.singing)
            }
            if let r = s.report {
                label("Beide Finger · "+(r.accepted ? "gemeinsam geführt":"noch unsicher"),r.accepted)
                ForEach(r.lines,id:\.voice) { line in
                    Text(ExamQuestion.names[line.voice]+" · \(line.hits)/\(line.count) Bewegungen").font(.subheadline)
                }
                Text(r.advice).font(.footnote).foregroundStyle(Color.muted)
            }
            ForEach(q.lanes,id:\.self) { i in
                Divider()
                HStack {
                    VStack(alignment:.leading,spacing:4) {
                        label(ExamQuestion.names[i],s.grade?.hit[i])
                        Text("Du  "+(s.choices[i]?.glyph ?? "–")+"     Bach  "+q.shapes[i].glyph)
                            .font(.system(.body,design:.rounded,weight:.medium))
                    }
                    Spacer()
                    Button { s.replay(i) } label: {
                        Image(systemName:"speaker.wave.2").frame(width:44,height:44)
                            .background(Color.mist,in:Circle())
                    }.accessibilityLabel(ExamQuestion.names[i]+" einzeln hören")
                    .accessibilityIdentifier("exam.solo.\(i)")
                }
            }
            Button { if s.player.running { s.player.stop() } else { s.replay() } } label: {
                Label(s.player.running ? "Stopp" : "Alle drei noch einmal",systemImage:s.player.running ? "stop.fill":"play.fill")
                    .font(.headline).frame(maxWidth:.infinity,minHeight:46)
            }.accessibilityIdentifier("exam.replay")
        }.earCard()
        if q.mode == .freeze {
            Text("Nur wenn alle drei Verläufe stimmen, zählt dieser Durchgang als gemeinsamer Treffer.").font(.subheadline).foregroundStyle(Color.muted)
        }
        if s.practice {
            ExamAction("Zurück zum Hörtest","arrow.left","done") { s.leave() }
        } else if s.history.available(Date()) {
            ExamAction("Weiter · "+s.history.nextMode.rawValue,"arrow.right","continue") { s.prepare() }
        } else {
            ExamAction("Hörfortschritt ansehen","chart.bar","showHistory") { s.stop(); s.phase = .profile }
        }
    }
}
