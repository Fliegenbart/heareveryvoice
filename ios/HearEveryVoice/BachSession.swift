import SwiftUI

struct BachSession:View {
    let c:BachCourse
    let stage:FirstStage
    @State private var note=""
    var body: some View {
        ListeningPage(height:248) {
            VStack(spacing:5) {
                BachNav(c:c)
                InventionMark().frame(height:77)
                Text(c.lessonPosition.uppercased()).font(.caption.bold()).tracking(1.3)
                Text("Invention Nr. 8 in F-Dur").font(.book(26,.semibold)).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal)
                Text("Johann Sebastian Bach   ·   BWV 779").font(.subheadline)
                Spacer(minLength:5)
            }
        } surface: {
            VStack(alignment:.leading,spacing:17) {
                Text(stage.name).font(.book(26,.semibold))
                switch stage {
                case .opening,.closing: concert
                case .sing: sing
                case .reflect: reflect
                default: EmptyView()
                }
                if !c.notice.isEmpty { Text(c.notice).foregroundStyle(Color.wine) }
            }
        }
    }
    @ViewBuilder private var concert:some View {
        let start=stage == .opening
        let live=c.audio == .concert
        Text(start ? "Leg die Hände in den Schoß. Wenn dich eine der Stimmen neugierig macht, geh ein Stück mit ihr. Was hörst du von der anderen, während du ihr folgst?" :
                "Hör die Invention wieder als Ganzes. Vielleicht erkennst du, wie die Stimmen einander antworten, sich berühren und dann ihre Rollen tauschen. Lass das Telefon liegen.").lineSpacing(4)
        HStack {
            SoundChoice(c:c).foregroundStyle(Color.wine)
            Spacer()
            Text(c.score.length+" Min.").foregroundStyle(Color.muted).font(.subheadline)
        }
        let done=start ? c.heard:c.reviewed
        PrimaryAction(title:live ? "Anhalten":done ? "Noch einmal hören":"Ganzes Stück hören",symbol:live ? "stop.fill":"play.fill") {
            c.play(.concert)
        }.accessibilityIdentifier("bach.concert")
        if done && !live { PrimaryAction(title:c.nextTitle,symbol:"arrow.right") { c.next() }.accessibilityIdentifier("bach.next") }
        else if !live { skip }
    }
    @ViewBuilder private var sing:some View {
        Text("Hör die Sprünge der oberen Stimme und sing sie leise auf „da“ nach. Der erste Ton kehrt zwischen den Sprüngen immer wieder.").lineSpacing(3)
        QuickButton(title:"Sprünge hören",active:c.audio == .echo) { c.play(.echo) }
        Text("Jetzt übernimmt der Bass die Sprünge. Hör den Lauf darüber und sing ihn beim zweiten Mal selbst. Die App lässt dafür oben eine Lücke.").lineSpacing(3)
        HStack {
            QuickButton(title:"Beide Stimmen",active:c.audio == .review) { c.play(.review) }
            QuickButton(title:"Mit Lücke",active:c.audio == .backing) { c.play(.backing) }
        }
        Text("Du kannst auch innerlich singen. Das Mikrofon bleibt aus.").font(.footnote).foregroundStyle(Color.muted)
        if c.sung { PrimaryAction(title:c.nextTitle,symbol:"arrow.right") { c.next() }.accessibilityIdentifier("bach.next") }
        else { skip }
    }
    private var skip:some View {
        Button("Diesen Schritt überspringen") { c.next() }.font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.wine).frame(maxWidth:.infinity,minHeight:44).accessibilityIdentifier("bach.skip")
    }
    @ViewBuilder private var reflect:some View {
        Text("Erinnere dich an den ersten Durchgang. Welcher Moment ist dir jetzt deutlicher? Halte eine Beobachtung in deinen eigenen Worten fest.").lineSpacing(3)
        TextField("Mir ist aufgefallen …",text:$note,axis:.vertical).lineLimit(3...6)
            .padding(15).background(Color.mist,in:RoundedRectangle(cornerRadius:15)).onAppear { note=c.journal.reflection }
        Text("Freiwillig · nur auf diesem iPhone").font(.caption).foregroundStyle(Color.muted)
        PrimaryAction(title:"Hörstunde abschließen",symbol:"checkmark") {
            c.journal.reflection=String(note.prefix(600)); c.next()
        }.accessibilityIdentifier("bach.finish")
    }
}

struct BachTransfer:View {
    let c:BachCourse
    var body:some View {
        ListeningPage(height:200) {
            VStack {
                BachNav(c:c)
                Text("ÜBERTRAGEN").font(.caption.bold()).tracking(1.6)
                Text("Was hast du gehört?").font(.book(28,.semibold))
                Text("BWV 779  ·  Takte 17–18").font(.subheadline)
                Spacer(minLength:16)
            }
        } surface: {
            VStack(alignment:.leading,spacing:16) {
                Text("Was passiert beim Wechsel von Takt 17 zu 18?").font(.book(23,.semibold))
                ForEach(Array(["Der Bass pausiert einen Takt lang.","Sie treffen sich und trennen sich wieder.","Beide Linien steigen parallel weiter."].enumerated()),id:\.offset) { i,label in
                    Button { c.answerTransfer(i) } label: {
                        Text(label).lineLimit(nil).multilineTextAlignment(.leading).fixedSize(horizontal:false,vertical:true)
                            .frame(maxWidth:.infinity,alignment:.leading)
                            .padding(16).background(Color.mist,in:RoundedRectangle(cornerRadius:14))
                    }.buttonStyle(.plain).accessibilityIdentifier("bach.transfer.\(i)")
                }
                QuickButton(title:"Ohne Bild nachhören",active:c.audio == .review) { c.play(.review) }
            }
        }
    }
}

struct AcademyListening:View {
    let c:BachCourse
    let item:AcademyTopic
    var body:some View {
        ListeningPage(height:204) {
            VStack(spacing:10) {
                HStack {
                    Button { c.leave() } label: { GlassCircle("chevron.left") }.accessibilityLabel("Zurück").buttonStyle(.plain)
                    Spacer()
                    Text("AKADEMIE").font(.caption.bold()).tracking(1.4)
                    Spacer()
                    Color.clear.frame(width:44,height:44)
                }.padding(.horizontal,15)
                Text(item.title).font(.book(29,.semibold))
                Text(item.reference).font(.subheadline).multilineTextAlignment(.center)
                SoundChoice(c:c)
                Spacer()
            }
        } surface: {
            VStack(alignment:.leading,spacing:16) {
                Text(item.question).font(.book(23,.semibold))
                HStack {
                    if item.comparison != nil {
                        QuickButton(title:item.id == "mirror" ? "I hören":"Anfang",active:c.audio == .comparison) { c.play(.comparison) }
                    }
                    QuickButton(title:item.id == "mirror" ? "III hören" : "Ausschnitt",active:c.audio == .topic) { c.play(.topic) }
                        .accessibilityIdentifier("academy.listen")
                }
                if let answer=c.topicAnswer {
                    Text(answer == item.correct ? "Richtig gehört" : "Noch einmal hinhören").font(.headline).foregroundStyle(Color.wine)
                    Text(item.finding).lineSpacing(4)
                    PrimaryAction(title:"Am Stück üben",symbol:"hand.point.up") { c.practiceTopic(item) }
                    QuickButton(title:"Noch einmal",symbol:"arrow.counterclockwise") { c.startTopic(item) }
                } else if c.topicHeard && (item.comparison == nil || c.topicReference) {
                    ForEach(0..<2,id:\.self) { i in
                        Button { c.answerTopic(i) } label: {
                            Text(i == 0 ? item.first:item.second).lineLimit(nil).multilineTextAlignment(.leading)
                                .fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading).padding(16)
                                .background(Color.mist,in:RoundedRectangle(cornerRadius:14))
                        }.buttonStyle(.plain).accessibilityIdentifier("academy.answer.\(i)")
                    }
                } else {
                    Text(item.comparison == nil ? "Hör die Stelle einmal ganz. Danach kannst du antworten." : "Hör beide Beispiele. Danach kannst du antworten.").foregroundStyle(Color.muted)
                }
                if let pos=AcademyTopic.all.firstIndex(where: { $0.id == item.id }) {
                    Button(pos+1 < AcademyTopic.all.count ? "Nächster Begriff →":"Zurück zum Lehrgang") {
                        if pos+1 < AcademyTopic.all.count { c.startTopic(AcademyTopic.all[pos+1]) } else { c.leave() }
                    }.font(.headline).foregroundStyle(Color.wine).frame(maxWidth:.infinity,minHeight:42)
                }
            }
        }
    }
}

struct SessionEnd: View {
    let c:BachCourse
    var body:some View {
        ListeningPage(height:212) {
            VStack { InventionMark().frame(height:108); Text("Deine Tagesrunde").font(.book(26,.semibold)) }
        } surface: {
            VStack(alignment:.leading,spacing:15) {
                Text("Was bleibt im Ohr?").font(.book(25,.semibold))
                ForEach(c.daily) { task in
                    HStack {
                        Image(systemName:c.journal.memory[task.id]?.passed == true ? "checkmark.circle.fill":"arrow.clockwise.circle")
                        Text(c.lessons[task.lesson].tag+" · "+task.mode.rawValue).font(.subheadline)
                    }
                }
                Text("Deine nächste Runde berücksichtigt die Stellen, die du noch einmal hören möchtest.").foregroundStyle(Color.muted)
                PrimaryAction(title:"Zum Lehrgang",symbol:"arrow.left") { c.leave() }
            }
        }
    }
}
