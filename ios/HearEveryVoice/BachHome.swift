import SwiftUI

enum BachPanel:String, Identifiable {
    case overview="Hörstunde", plan="Heute", academy="Akademie", history="Hörprofil"
    var id:String { rawValue }
    var icon:String {
        switch self {
        case .overview: "list.bullet"
        case .plan: "calendar"
        case .academy: "books.vertical"
        case .history: "chart.bar"
        }
    }
}

struct SoundChoice: View {
    let c:BachCourse
    var blind:Bool = false
    private var current:Stops { blind && c.currentSound == .distinct ? .piano : c.currentSound }
    var body: some View {
        Menu {
            ForEach([Stops.piano,.plucked,.blended,.strings,.choir,.distinct],id:\.self) { s in
                Button { c.stop(); c.currentSound=s } label: { Label(s.title,systemImage:current == s ? "checkmark":"music.note") }
                    .disabled(blind && s == .distinct)
            }
        } label: {
            HStack(spacing:6) {
                Image(systemName:"speaker.wave.2")
                Text(current.title).lineLimit(1).minimumScaleFactor(0.7)
                Image(systemName:"chevron.down").font(.caption2.weight(.bold))
            }.font(.subheadline.weight(.semibold)).frame(minHeight:40)
        }.disabled(c.engaged).accessibilityIdentifier("bach.sound")
    }
}

// The two curves follow the phrase in bars 2–3. The knot is the shared F.
struct InventionMark: View {
    var body: some View {
        Canvas { context,size in
            let w=size.width,h=size.height
            let gold=Voice.soprano.light, blue=Voice.tenor.light
            for index in 0...1 {
                let col=index == 0 ? gold:blue
                for j in -9...9 {
                    let k=CGFloat(j)/9
                    func p(_ x:CGFloat,_ y:CGFloat)->CGPoint {
                        .init(x:w*x,y:h*(index == 0 ? y:1-y))
                    }
                    var line=Path()
                    line.move(to:p(-0.02,0.40+0.12*k))
                    line.addCurve(to:p(0.30,0.24+0.11*k),control1:p(0.09,0.58-0.18*k),control2:p(0.17,-0.06+0.04*k))
                    line.addCurve(to:p(0.5,0.50),control1:p(0.36,0.38+0.06*k),control2:p(0.44,0.28+0.08*k))
                    line.addCurve(to:p(0.73,0.19+0.12*k),control1:p(0.59,0.24+0.13*k),control2:p(0.61,0.40+0.07*k))
                    line.addCurve(to:p(1.02,0.4+0.13*k),control1:p(0.83,0.04-0.06*k),control2:p(0.92,0.51-0.10*k))
                    context.stroke(line,with:.color(col.opacity(j == 0 ? 1:0.31)),lineWidth:j == 0 ? 1.8:0.65)
                }
            }
            for d in [26.0,12,7] {
                context.fill(Path(ellipseIn:CGRect(x:w/2-d/2,y:h/2-d/2,width:d,height:d)),with:.color(.ivory.opacity(d==7 ? 1:0.24)))
            }
        }.accessibilityHidden(true)
    }
}

struct BachInvitation: View {
    let c:BachCourse
    @State private var panel:BachPanel?
    @State private var plan=false
    private func tool(_ title:String,_ symbol:String,_ id:String,_ action:@escaping ()->Void)->some View {
        Button(action:action) {
            VStack(spacing:8) {
                Image(systemName:symbol).font(.system(size:19,weight:.medium))
                Text(title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
            }.frame(maxWidth:.infinity,minHeight:72).foregroundStyle(Color.wine)
                .background(Color.mist,in:RoundedRectangle(cornerRadius:16))
        }.buttonStyle(.plain).accessibilityIdentifier(id)
    }
    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            HStack {
                VStack(alignment:.leading,spacing:4) {
                    Text("HEAR EVERY VOICE").font(.caption2.weight(.bold)).tracking(1.7).foregroundStyle(Color.wine)
                    Text("Bach hören").font(.system(.largeTitle,design:.serif,weight:.semibold)).tracking(-1)
                }
                Spacer()
                Button { panel = .history } label: {
                    Image(systemName:"chart.bar").font(.title3.weight(.medium)).frame(width:46,height:46)
                        .background(Color.mist,in:Circle())
                }.foregroundStyle(Color.wine).accessibilityLabel("Hörprofil").accessibilityIdentifier("bach.Hörprofil")
            }
            ExamInvitation(course:c)
            TrioHero(c:c,plan:$plan).sheet(isPresented:$plan) { TrioPlan(c:c) }
            VStack(spacing:4) {
                Button { c.beginStage(FirstStage(rawValue:c.journal.session ?? 0) ?? .opening) } label: {
                    HStack(spacing:13) {
                        LessonBadge()
                        VStack(alignment:.leading,spacing:5) {
                            Text("HÖRSTUNDE  I").font(.caption2.weight(.bold)).tracking(1.15).foregroundStyle(Color.wine)
                            Text("Invention in F-Dur").font(.system(.title3,design:.serif,weight:.semibold))
                            if let pos=c.journal.session, let step=FirstStage(rawValue:pos) {
                                Text("Weiter bei \(pos+1) · "+step.name).font(.footnote).foregroundStyle(Color.muted)
                            } else {
                                Text("BWV 779 · 2 Stimmen · 10 Min.").font(.footnote).lineLimit(1).minimumScaleFactor(0.82).foregroundStyle(Color.muted)
                            }
                        }
                        Spacer(minLength:0)
                        Image(systemName:"play.fill").font(.system(size:13)).foregroundStyle(Color.wine).frame(width:34,height:34).background(Color.wine.opacity(0.08),in:Circle())
                    }.multilineTextAlignment(.leading).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("bach.first")
                HStack {
                    SoundChoice(c:c)
                    Spacer()
                    Button { panel = .overview } label: {
                        Label("14 Schritte",systemImage:"list.bullet").frame(minHeight:44)
                    }.font(.subheadline.weight(.semibold)).accessibilityIdentifier("bach.steps")
                }.foregroundStyle(Color.wine).padding(.horizontal,4)
            }.padding(.horizontal,14).padding(.top,13).padding(.bottom,1)
                .background(.white.opacity(0.6),in:RoundedRectangle(cornerRadius:22))
                .overlay(RoundedRectangle(cornerRadius:22).strokeBorder(Color.line))
            HStack(spacing:9) {
                tool("Heute","calendar","bach.Heute") { panel = .plan }
                tool("Lange Töne","waveform.path","bach.held") { c.sustained=LongNotes(c) }
                tool("Akademie","books.vertical","bach.Akademie") { panel = .academy }
            }
            if c.progress.page != nil && c.journal.session == nil {
                Button { c.open(c.resumeIndex,c.progress.mode) } label: {
                    HStack {
                        VStack(alignment:.leading,spacing:4) {
                            Text("Weiter im Lehrgang").font(.subheadline.bold())
                            Text(c.lessons[c.resumeIndex].tag+" · "+c.progress.mode.rawValue).font(.caption)
                        }
                        Spacer(); Image(systemName:"arrow.right")
                    }.frame(minHeight:46)
                }.foregroundStyle(Color.wine).accessibilityIdentifier("bach.resume")
            }
            HStack(alignment:.firstTextBaseline) {
                Text("Alle Kapitel").font(.book(24,.semibold))
                Spacer()
                Text("\(c.chapters.filter { c.finished($0) }.count) von \(c.chapters.count) gelöst").font(.footnote.weight(.medium)).foregroundStyle(Color.muted)
            }.padding(.top,10)
        }.sheet(item:$panel) { item in BachSheet(c:c,panel:item) }
    }
}

struct BachSheet: View {
    let c:BachCourse
    let panel:BachPanel
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:17) {
                    switch panel {
                    case .overview: stages
                    case .history: history
                    case .academy: academy
                    case .plan: daily
                    }
                }.frame(maxWidth:.infinity,alignment:.leading).padding(22)
            }
            .background(Color.paper.ignoresSafeArea()).navigationTitle(panel.rawValue)
            .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Fertig") { dismiss() } } }
        }.preferredColorScheme(.light).foregroundStyle(Color.ink).tint(Color.wine)
    }
    private func line(_ index:Int, _ title:String, _ detail:String, _ checked:Bool) -> some View {
        HStack(spacing:12) {
            ZStack {
                Circle().fill(Color.mist)
                if checked { Image(systemName:"checkmark") }
                else { Text(String(format:"%02d",index+1)).font(.book(16,.semibold)) }
            }.foregroundStyle(Color.wine).frame(width:38,height:38)
            VStack(alignment:.leading,spacing:4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Color.muted)
            }
            Spacer(minLength:0)
            Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(Color.wine)
        }.multilineTextAlignment(.leading).frame(minHeight:50).contentShape(Rectangle())
    }
    @ViewBuilder private var stages: some View {
        Text("Invention Nr. 8 in F-Dur").font(.book(25,.semibold))
        Text("Vom ersten Hören über das Mitsingen und Dirigieren zum zweiten Hören des ganzen Stücks. Du kannst jederzeit einsteigen.").lineSpacing(3)
        ForEach(FirstStage.allCases,id:\.rawValue) { s in
            Button { dismiss(); c.beginStage(s) } label: {
                line(s.rawValue,s.name,s.task.mode == .concert ? "BWV 779" : s.task.mode.rawValue,
                     false)
            }.buttonStyle(.plain).accessibilityIdentifier("bach.step.\(s.rawValue)")
        }
    }
    @ViewBuilder private var daily: some View {
        let plan=c.journal.plan(c.lessons)
        Text("Deine fünf Übungen").font(.book(24,.semibold))
        Text("Plane etwa zehn Minuten mit Wiederholungen ein. Schwierigkeiten kommen zuerst. Nach einem Erfolg ohne Hilfe kehrt die Aufgabe in wachsenden Abständen zurück.").lineSpacing(3)
        PrimaryAction(title:"Tagesrunde beginnen",symbol:"play.fill") { dismiss(); c.beginDaily() }.accessibilityIdentifier("bach.daily")
        ForEach(Array(plan.enumerated()),id:\.offset) { i,t in
            let state=c.journal.memory[t.id]
            let why=state == nil ? "Neu" : state?.passed == true ? "Wiederholen" : "Vertiefen"
            Button { dismiss(); c.leave(); c.present(t) } label: {
                line(i,c.lessons[t.lesson].tag,why+" · "+t.mode.rawValue+(t.mode.gesture ? " · "+t.aid.rawValue:""),false)
            }.buttonStyle(.plain)
        }
    }
    @ViewBuilder private var academy: some View {
        Text("Acht Arten, Bach zu hören").font(.book(24,.semibold))
        Text("Jeder Begriff beginnt mit Musik. Höre den Ausschnitt, entscheide nach Gehör und prüfe deine Vermutung an der Partitur.")
        ForEach(Array(AcademyTopic.all.enumerated()),id:\.element.id) { i,item in
            Button { dismiss(); c.startTopic(item) } label: {
                line(i,item.title,item.reference,c.journal.academy.contains(item.id))
            }.buttonStyle(.plain).accessibilityIdentifier("bach.topic."+item.id)
        }
    }
    @ViewBuilder private var history: some View {
        Text("Ohne Hilfe").font(.book(25,.semibold))
        Text("Gelungene Versuche unter den letzten zehn pro Bereich. Ein Strich bedeutet, dass noch keine Beobachtung vorliegt. Die Finger zeigen Bewegungen. Wie viel du dabei gehört hast, kannst nur du beurteilen.").font(.subheadline).lineSpacing(3)
        ForEach(ListeningAbility.allCases,id:\.self) { skill in
            let (n,d)=c.journal.counts(skill)
            VStack(alignment:.leading,spacing:7) {
                HStack { Text(skill.rawValue).font(.subheadline.bold()); Spacer(); Text(d==0 ? "—":"\(n) von \(d)").font(.subheadline) }
                HStack(spacing:4) {
                    ForEach(0..<10,id:\.self) { i in
                        Capsule().fill(i<n ? Color.wine : i<d ? Color(hex:0xC99687) : Color.line).frame(height:6)
                    }
                }
            }
        }
        if !c.trio.book.visited.isEmpty {
            Text("Andante").font(.book(22,.semibold))
            TrioSummary(c:c)
            if !c.trio.note.isEmpty { Text(c.trio.note).italic() }
        }
        let help=c.journal.log.filter(\.supported).count
        let held=LongNotes(c).results.suffix(10)
        if !held.isEmpty {
            Text("Lange Töne").font(.book(22,.semibold))
            Text("In den letzten \(held.count) Versuchen hast du \(held.filter(\.timing).count)-mal die Tondauer getroffen und \(held.filter(\.other).count)-mal die andere Stimme richtig beschrieben. Beides zusammen gelang dir \(held.filter { $0.timing && $0.other }.count)-mal.").font(.subheadline)
        }
        Text("\(help) geführte Versuche · \(c.journal.academy.count) von 8 Akademiefragen gelöst").font(.subheadline.bold())
        Text("Ein Kapitel ist gelöst, wenn jede Hörfrage, jeder Themeneinsatz und beide Bewegungsaufgaben ohne Führung gelungen sind und du das Stück ganz gehört hast.").font(.footnote).foregroundStyle(Color.muted)
        if c.journal.legacyCount>0 { Text("\(c.journal.legacyCount) frühere Schritte aus Version 4 sind als besucht gespeichert.").font(.footnote) }
        if !c.journal.reflection.isEmpty { Text("Deine Entdeckung").font(.headline); Text(c.journal.reflection).italic() }
        Text("Zuletzt geübt").font(.book(22,.semibold))
        if c.journal.log.isEmpty { Text("Beginne mit der F-Dur-Invention.").foregroundStyle(Color.muted) }
        ForEach(Array(c.journal.log.suffix(12).reversed())) { event in
            if c.lessons.indices.contains(event.task.lesson) {
                let lesson=c.lessons[event.task.lesson]
                Button { dismiss(); c.leave(); c.present(event.task) } label: {
                    VStack(alignment:.leading,spacing:5) {
                        Text(lesson.tag+" · "+event.task.mode.rawValue).font(.subheadline.bold())
                        Text(event.comment).font(.subheadline)
                        HStack {
                            Text(event.date,style:.date)
                            Text(event.supported ? "mit Hilfe" : event.passed ? "gelungen" : "noch üben")
                        }.font(.caption).foregroundStyle(Color.muted)
                    }.multilineTextAlignment(.leading).frame(maxWidth:.infinity,alignment:.leading)
                }.buttonStyle(.plain)
            }
        }
    }
}
