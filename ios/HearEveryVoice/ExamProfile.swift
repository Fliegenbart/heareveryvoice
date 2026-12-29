import SwiftUI

struct ExamProfile: View {
    let history: ExamHistory
    private var baseline: EarCount { history.freezes(0) }
    private var recent: Int? { (1..<4).last { history.freezes($0).count > 0 } }
    private var comparison: String {
        guard let i = recent, let a = baseline.percent, let b = history.freezes(i).percent else {
            return "Ab zwei Runden mit gültigen Freeze-Antworten kannst du deinen Verlauf vergleichen."
        }
        let delta = b-a
        return ExamHistory.labels[i]+" gegenüber Start · "+(delta > 0 ? "+" : "")+"\(delta) Prozentpunkte"
    }
    private func bar(_ label: String, _ points: EarCount, _ color: Color) -> some View {
        HStack(spacing:10) {
            Text(label).font(.subheadline).frame(width:84,alignment:.leading)
            GeometryReader { geo in
                Capsule().fill(Color.mist)
                Capsule().fill(color).frame(width:geo.size.width*CGFloat(points.percent ?? 0)/100)
            }.frame(height:9)
            Text(points.label).font(.headline.monospacedDigit()).frame(width:40,alignment:.trailing)
        }.accessibilityElement(children:.combine)
    }
    @ViewBuilder private func detail(_ i: Int) -> some View {
        let entries = history.entries.filter { $0.wave == i }
        let valid = history.scored(i)
        VStack(alignment:.leading,spacing:10) {
            HStack {
                Text(ExamHistory.labels[i]).font(.book(22,.semibold))
                Spacer()
                if let date = entries.first?.date ?? history.unlock(i) {
                    Text((entries.isEmpty ? "ab " : "")+date.formatted(date:.abbreviated,time:.omitted)).font(.footnote).foregroundStyle(Color.muted)
                }
            }
            if entries.isEmpty {
                Text(i == 0 ? "Noch keine Messung" : "Neue Fugen · noch offen").font(.subheadline).foregroundStyle(Color.muted)
            } else {
                Text("\(valid.count) gewertet · \(entries.filter { $0.status == .familiar }.count) bekannt · \(entries.filter { $0.status == .interrupted }.count) abgebrochen")
                    .font(.footnote).foregroundStyle(Color.muted)
                Divider()
                ForEach(0..<3,id:\.self) { lane in
                    bar(ExamQuestion.names[lane],history.freezes(i,lane:lane),Voice.allCases[lane].dark)
                }
                Text("Einzelstimmen bei Freeze").font(.footnote).foregroundStyle(Color.muted)
                Divider()
                let gap = valid.filter { $0.mode == .missing }
                let surprise = valid.filter { $0.mode == .surprise }
                let conduct = valid.filter { $0.mode == .conduct }
                row("Missing Voice · Stimme und Schluss",gap.compactMap { $0.grade?.passed })
                row("Surprise · Verlauf",surprise.compactMap { $0.grade?.passed })
                row("Surprise · Gesang",surprise.compactMap { $0.grade?.singing })
                row("Conduct · beide Finger",conduct.compactMap { $0.grade?.hands })
                row("Conduct · Mittelstimme",conduct.compactMap { $0.grade?.hit[1] })
                row("Conduct · beides",conduct.compactMap { $0.grade?.passed })
            }
        }.earCard()
    }
    private func row(_ title: String, _ values: [Bool]) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(EarCount(values).label).bold().monospacedDigit()
        }.font(.subheadline)
    }
    var body: some View {
        ExamTag("Freeze · beim ersten Hören")
        Text("Alle drei im selben Durchgang").font(.book(31,.semibold))
        VStack(alignment:.leading,spacing:16) {
            ForEach(0..<4,id:\.self) { i in bar(ExamHistory.labels[i],history.freezes(i),.testTeal) }
            Text(comparison).font(.callout.weight(.medium)).fixedSize(horizontal:false,vertical:true)
        }.earCard()
        Text("Treffer pro Versuch. Ein Strich bedeutet, dass es noch keinen Messwert gibt. Wenige Stellen erlauben nur eine erste Einschätzung. Auch Gedächtnis und schnelles Umschalten helfen bei diesen Aufgaben.")
            .font(.subheadline).foregroundStyle(Color.muted)
        ForEach(0..<4,id:\.self) { i in detail(i) }
        Text("Die vier Runden beginnen mit deinem ersten gewerteten Versuch. Die Ausschnitte dauern etwa vier bis sechs Sekunden. Sie sind musikalisch verschieden und nicht auf exakt gleiche Schwierigkeit getestet.")
            .font(.subheadline).foregroundStyle(Color.muted)
        Text("J. S. Bach · Das Wohltemperierte Klavier I und II. Bach-Gesellschaft, Band XIV, Leipzig 1866, herausgegeben von Franz Kroll. Übefassung ohne Verzierungen.")
            .font(.footnote).foregroundStyle(Color.muted)
    }
}
