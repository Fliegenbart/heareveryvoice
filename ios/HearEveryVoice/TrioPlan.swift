import SwiftUI

struct TrioNav:View {
    let c:BachCourse
    var body:some View {
        HStack(spacing:8) {
            Button { c.leave() } label: { GlassCircle("chevron.left") }
                .accessibilityLabel("Zurück zu Bach").accessibilityIdentifier("trio.back")
            Spacer()
            Text("Andante").font(.system(.headline,design:.serif))
            Text("·  "+c.trio.positionText).font(.subheadline.monospacedDigit()).opacity(0.85)
            Spacer()
            Button {
                c.trio.stop(); c.stop(); c.trio.showsPlan=true
            } label: { GlassCircle("list.bullet") }
                .accessibilityIdentifier("trio.list").accessibilityLabel("Alle Schritte")
                .disabled(c.engaged)
        }.buttonStyle(.plain).padding(.horizontal,13).foregroundStyle(Color.parchment)
    }
}

struct TrioPlan:View {
    let c:BachCourse
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:22) {
                    Text("Triosonate Nr. 4  ·  BWV 528").font(.subheadline).foregroundStyle(Color.muted)
                    if c.trio.active,c.trio.step.next != nil {
                        Button { dismiss(); c.advanceTrio(skip:true) } label: {
                            Label("Aktuellen Schritt überspringen",systemImage:"forward.end").frame(minHeight:44)
                        }.accessibilityIdentifier("trio.skip")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.pine)
                    }
                    ForEach(TrioStep.headings.indices,id:\.self) { i in
                        VStack(alignment:.leading,spacing:4) {
                            Text(TrioStep.headings[i]).font(.system(.title3,design:.serif,weight:.semibold)).padding(.bottom,5)
                            ForEach(TrioStep.allCases.filter { $0.section==i }) { step in
                                Button { dismiss(); c.beginTrio(step) } label: { row(step) }
                                    .buttonStyle(.plain).accessibilityIdentifier("trio.step.\(step.id)")
                            }
                        }
                    }
                    Text("Ein Häkchen bedeutet, dass du den Schritt bearbeitet hast. Der Kreis mit Pfeil zeigt, wo sich ein zweiter Versuch lohnt.").font(.footnote).foregroundStyle(Color.muted)
                }.padding(.horizontal,21).padding(.bottom,24).frame(maxWidth:620)
            }.background(Color.paper.ignoresSafeArea()).navigationTitle("Andante")
                .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Fertig") { dismiss() } } }
        }.preferredColorScheme(.light).foregroundStyle(Color.ink).tint(Color.pine)
    }
    private func row(_ step:TrioStep) -> some View {
        let current = c.trio.book.position==step
        let attempted = c.trio.book.visited.contains(step)
        let retry = c.trio.book.latest(step)?.accurate == false
        return HStack(spacing:11) {
            Text(String(format:"%02d",step.id+1)).font(.system(.footnote,design:.rounded,weight:.semibold))
                .foregroundStyle(current ? Color.white:Color.pine).frame(width:32,height:32)
                .background(current ? Color.pine:Color.moss.opacity(0.75),in:Circle())
            Text(step.title).font(.body.weight(current ? .semibold:.regular)).multilineTextAlignment(.leading)
            Spacer(minLength:2)
            Image(systemName:retry ? "arrow.clockwise.circle" : attempted ? "checkmark.circle.fill":"chevron.right")
                .font(.subheadline).foregroundStyle(retry ? Color.wine:Color.pine)
                .accessibilityLabel(retry ? "Noch üben" : attempted ? "Bearbeitet":"Öffnen")
        }.padding(.horizontal,10).frame(minHeight:49).background(current ? Color.moss.opacity(0.56):Color.clear,in:RoundedRectangle(cornerRadius:14))
            .contentShape(Rectangle())
    }
}

struct TrioSummary:View {
    let c:BachCourse
    private var book:TrioBook { c.trio.book }
    var body:some View {
        VStack(alignment:.leading,spacing:13) {
            Label("\(book.visited.count) von 16 Schritten bearbeitet",systemImage:"book")
                .font(.headline).foregroundStyle(Color.pine)
            ForEach([TrioStep.firstCheck,.secondCheck],id:\.self) { check in
                let event=book.latest(check)
                HStack {
                    Text(check.title).font(.subheadline)
                    Spacer()
                    Text(event.map { "\($0.heard.filter { $0 }.count) von 3" } ?? "Offen")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.pine)
                }
            }
            if let event=book.latest(.transfer) {
                Divider()
                Text("Conduct ohne Bild").font(.subheadline.bold())
                Label(event.movement==true ? "Beide Bögen getroffen" : "Bögen noch üben",systemImage:"hand.raised")
                Label(event.heard.first==true ? "Bass erkannt" : "Bass noch einmal hören",systemImage:"ear")
            }
            if let comparison=book.comparison {
                Divider()
                Text("Dein Höreindruck").font(.subheadline.bold())
                Text(comparison).font(.subheadline).lineSpacing(2)
            }
            Text("Jeweils dein letzter Versuch. Die Bewegungen und deine Hörantworten zählen getrennt.").font(.footnote).foregroundStyle(Color.muted)
        }.font(.subheadline).padding(17).frame(maxWidth:.infinity,alignment:.leading)
            .background(Color.moss.opacity(0.6),in:RoundedRectangle(cornerRadius:20))
    }
}
