import SwiftUI

struct GestureFeedback:View {
    let c:BachCourse
    let result:ConductReport
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            let passed=c.attempt?.passed == true
            Text((c.inFreePractice ? "FREIES ÜBEN" : c.aid.rawValue.uppercased())+"  ·  "+(passed ? "GELUNGEN":"NOCH ÜBEN"))
                .font(.caption.bold()).tracking(1).foregroundStyle(Color.wine)
            Text(result.title).font(.book(24,.semibold))
            if c.stage == .transfer {
                Text(c.transferAnswer == 1 ? "Du hast die Begegnung erkannt. In Takt 18 treffen sich beide Stimmen auf G." :
                        "Zu Beginn von Takt 18 treffen sich die Stimmen auf G und gehen wieder auseinander. Im ersten Beispiel war es ein F.").lineSpacing(2)
            }
            Text(result.advice).lineSpacing(2)
            ForEach(result.lines,id:\.voice) { line in
                if c.row.voices.indices.contains(line.voice) {
                    HStack {
                        Text(c.row.voices[line.voice]).fontWeight(.semibold).foregroundStyle(c.colour(line.voice).dark)
                        Spacer()
                        Text("\(line.hits) von \(line.count) Abschnitten").foregroundStyle(Color.muted)
                    }.font(.subheadline)
                }
            }
            if result.contrary>0 {
                Text("Gegenbewegungen · \(result.contraryHits) von \(result.contrary)").font(.subheadline)
            }
            Text("Punkte zeigen deine Hände, Linien die Stimmen.").font(.caption).foregroundStyle(Color.muted)
        }
    }
}

struct ReviewSteps:View {
    let c:BachCourse
    var body: some View {
        let passed = c.attempt?.passed == true
        VStack(spacing:12) {
            if !passed {
                let t=c.report?.spot ?? (c.mode == .theme ? c.entryResults.first{ $0.tapped != $0.event.lane }?.event.tick : nil) ?? c.row.focus[0]
                QuickButton(title:"Takt \(c.score.barNumber(t)) langsam hören",symbol:"ear",active:c.audio == .focusBar) { c.play(.focusBar) }
                    .accessibilityIdentifier("bach.focus")
                PrimaryAction(title:c.mode.gesture ? "Langsamer versuchen":"Noch einmal versuchen",symbol:"arrow.counterclockwise") { c.retry() }
                    .accessibilityIdentifier("bach.retry")
                Button { c.next() } label: { Text("Weiter üben · "+c.nextTitle).multilineTextAlignment(.center).frame(maxWidth:.infinity,minHeight:44) }
                    .font(.subheadline.bold()).foregroundStyle(Color.wine).accessibilityIdentifier("bach.next")
            } else {
                if c.mode.gesture && c.attempt?.supported == true && c.stage == nil && c.daily.isEmpty {
                    PrimaryAction(title:c.aid.next.rawValue,symbol:"arrow.right") { c.switchAid(c.aid.next) }
                    Button(c.nextTitle) { c.next() }.accessibilityIdentifier("bach.next")
                } else {
                    PrimaryAction(title:c.nextTitle,symbol:"arrow.right") { c.next() }.accessibilityIdentifier("bach.next")
                }
                Button { c.retry() } label: { Label("Erneut üben",systemImage:"arrow.counterclockwise").frame(maxWidth:.infinity,minHeight:42) }
                    .font(.subheadline.bold()).foregroundStyle(Color.wine)
            }
        }
    }
}
