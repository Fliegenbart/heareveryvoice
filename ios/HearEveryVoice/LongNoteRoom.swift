import SwiftUI

struct LongNoteRoom:View {
    let c:BachCourse
    let study:LongNotes
    private var item:HeldPassage { study.item }
    private var colour:Voice { Voice.allCases[Work.colourIndex(item.lane,3)] }
    private var testing:Bool { study.active == .test }
    private var waiting:Bool { study.heard && study.answer == nil }
    private var workTitle:String { item.work=="bwv528ii" ? "Triosonate Nr. 4 in e-Moll" : String(item.source.split(separator:"·")[0]) }
    private var reference:String {
        let span=item.source.split(separator:"·").last.map(String.init) ?? ""
        return study.score.number+"  ·  "+(item.work=="bwv528ii" ? "Andante  ·  ":"")+span.trimmingCharacters(in:.whitespaces)
    }
    var body:some View {
        ListeningPage(height:222) {
            VStack(spacing:6) {
                HStack {
                    Button { c.leave() } label: { GlassCircle("chevron.left") }
                        .buttonStyle(.plain).accessibilityLabel("Zurück").accessibilityIdentifier("held.back")
                    Spacer()
                    Text("LANGE TÖNE   ·   \(study.position+1) / \(HeldPassage.all.count)").font(.caption.bold()).tracking(1.3)
                    Spacer()
                    Menu {
                        ForEach(Array(HeldPassage.all.enumerated()),id:\.element.id) { i,s in
                            Button { study.select(i) } label: {
                                Text("\(i+1) · "+s.title)
                                Text(s.work=="bwv528ii" ? "BWV 528 · "+s.source : s.source)
                            }.accessibilityIdentifier("held.pick.\(i)")
                        }
                    } label: { GlassCircle("list.bullet") }
                        .disabled(testing).accessibilityLabel("Hörstelle wählen").accessibilityIdentifier("held.menu")
                }.padding(.horizontal,15)
                LongNoteMark(lane:item.lane).frame(height:65).padding(.horizontal,8)
                Text(workTitle).font(.book(26,.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(reference).font(.subheadline)
                Spacer(minLength:6)
            }
        } surface: {
            VStack(alignment:.leading,spacing:15) {
                if testing { pad }
                else if waiting { quiz }
                else if let choice=study.answer { review(choice) }
                else { prepare }
            }
        }
        .id("\(study.position)-\(testing)-\(study.heard)-\(study.answer ?? -1)")
    }
    @ViewBuilder private var prepare:some View {
        Text(item.title).font(.book(26,.semibold))
        Text("Hör dir das \(item.tone) vor. Wenn es in der Stimme „\(item.voice)“ einsetzt, drück auf das Feld. Lass los, sobald der Ton endet. Achte währenddessen auch auf \(item.other).").lineSpacing(3)
        HStack(spacing:10) {
            soundButton(.pitch,item.tone+" vorspielen","held.pitch")
            soundButton(.context,"Im Trio hören","held.context")
        }
        PrimaryAction(title:"Nach Gehör halten",symbol:"hand.tap.fill") { study.play(.test) }
            .accessibilityIdentifier("held.start")
        Text("Drei Stimmen · Orgel · ohne Bildhilfe").font(.footnote).foregroundStyle(Color.muted)
        if item.work=="bwv528ii" {
            Divider()
            Text("Im ganzen Satz").font(.book(20,.semibold))
            HStack(spacing:10) {
                QuickButton(title:"Conduct",symbol:"hand.raised") { go(.conduct) }.accessibilityIdentifier("held.conduct")
                QuickButton(title:"Andante hören",symbol:"headphones") { go(.concert) }.accessibilityIdentifier("held.full")
            }
        }
        Divider()
        Text("Weitere Hörstellen").font(.book(21,.semibold))
        ForEach(Array(HeldPassage.all.enumerated()),id:\.element.id) { i,s in
            if i != study.position {
                Button { study.select(i) } label: {
                    HStack {
                        VStack(alignment:.leading,spacing:4) {
                            Text(s.title).font(.headline)
                            Text(s.work=="bwv528ii" ? "BWV 528 · "+s.source : s.source).font(.subheadline).foregroundStyle(Color.muted)
                        }
                        Spacer()
                        Image(systemName:"chevron.right").foregroundStyle(Color.wine)
                    }.frame(minHeight:49).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("held.lesson.\(i)")
            }
        }
    }
    private func go(_ mode:BachMode) {
        guard let i=c.lessons.firstIndex(where: { $0.work==item.work }) else { return }
        let transfer=study.position==2
        c.leave(); c.open(i,mode)
        if mode == .concert { c.play(.concert) }
        else if transfer { c.select(span:6720..<7296,voices:[1,0]) }
    }
    private func soundButton(_ sound:LongNotes.Playback,_ title:String,_ id:String)->some View {
        let playing=study.active == sound
        return QuickButton(title:playing ? "Stopp":title,active:playing) { study.play(sound) }.accessibilityIdentifier(id)
    }
    @ViewBuilder private var pad:some View {
        Text(item.voice+" · "+item.tone).font(.book(26,.semibold))
        Text("Hör zugleich auf "+item.other+".").lineSpacing(3)
        let done=study.released != nil
        let live=study.holding
        let label=done ? "Weiterhören" : live ? "Am Tonende loslassen" : "Beim \(item.tone) drücken"
        VStack(spacing:16) {
            Image(systemName:done ? "ear" : "hand.tap.fill").font(.system(size:43))
            Text(label).font(.title3.bold()).multilineTextAlignment(.center)
        }.foregroundStyle(live ? Color.white:colour.dark)
            .frame(maxWidth:.infinity,minHeight:205)
            .background(live ? Color.wine:colour.tint,in:RoundedRectangle(cornerRadius:24))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged { _ in study.touch(true) }.onEnded { _ in study.touch(false) })
            .sensoryFeedback(.selection,trigger:live)
            .accessibilityElement(children:.ignore).accessibilityLabel(label)
            .accessibilityAddTraits(.isButton).accessibilityIdentifier("held.pad")
            .accessibilityAction { study.touch(!live) }
        Text("Einmal drücken und halten. Die Musik läuft bis zum Ende der Stelle weiter.").font(.subheadline).foregroundStyle(Color.muted)
        Button("Abbrechen") { study.stop() }.font(.headline).frame(maxWidth:.infinity,minHeight:44)
    }
    @ViewBuilder private var quiz:some View {
        Text("Was hast du gleichzeitig gehört?").font(.book(25,.semibold))
        Text(item.question).lineSpacing(3)
        ForEach(item.options.indices,id:\.self) { i in
            Button { study.choose(i) } label: {
                Text(item.options[i]).lineLimit(nil).multilineTextAlignment(.leading).fixedSize(horizontal:false,vertical:true)
                    .frame(maxWidth:.infinity,alignment:.leading).padding(16).background(Color.mist,in:RoundedRectangle(cornerRadius:14))
            }.buttonStyle(.plain).accessibilityIdentifier("held.answer.\(i)")
        }
        Button("Noch einmal versuchen") { study.reset() }.font(.headline).frame(maxWidth:.infinity,minHeight:44)
    }
    @ViewBuilder private func review(_ i:Int)->some View {
        Text(item.title).font(.book(25,.semibold))
        timingRow(item.tone,study.begin,study.finish,colour.dark)
        timingRow("Finger",study.began,study.released,.wine)
        Text(study.advice).font(.subheadline)
        Label(i==item.correct ? "Zusammenspiel erkannt":"Hör noch einmal auf "+item.other,systemImage:i==item.correct ? "checkmark.circle.fill":"ear")
            .font(.headline).foregroundStyle(Color.wine)
        Text(item.explanation).lineSpacing(3)
        HStack {
            soundButton(.context,"Original","held.original")
            soundButton(.inside,"Mit Lücke","held.gap")
        }
        Text("Bei „Mit Lücke“ hörst du den Ton nur kurz. Sing ihn innerlich weiter, bis die Stimme wieder einsetzt.").font(.subheadline).foregroundStyle(Color.muted)
        PrimaryAction(title:"Noch einmal",symbol:"arrow.counterclockwise") { study.select(study.position) }
            .accessibilityIdentifier("held.retry")
        let next=study.position+1
        Button(next<HeldPassage.all.count ? "Weiter · "+HeldPassage.all[next].title:"Zurück zum Lehrgang") {
            if next<HeldPassage.all.count { study.select(next) } else { c.leave() }
        }.frame(maxWidth:.infinity,minHeight:44).font(.headline).accessibilityIdentifier("held.next")
    }
    private func timingRow(_ label:String,_ a:Double?,_ b:Double?,_ color:Color)->some View {
        HStack(spacing:8) {
            Text(label).font(.subheadline.bold()).frame(width:57,alignment:.leading)
            GeometryReader { geo in
                let unit=geo.size.width/Double(item.span.count)
                Capsule().fill(Color.line)
                if let a,let b,b>a {
                    Capsule().fill(color).frame(width:max(1,(b-a)*unit)).offset(x:a*unit)
                }
            }.frame(height:10)
            Text(a == nil ? "–" : String(format:"%.1f s",((b ?? 0)-(a ?? 0))/study.ticksPerSecond).replacingOccurrences(of:".",with:","))
                .monospacedDigit().font(.footnote).frame(width:52,alignment:.trailing)
        }
    }
}

private struct LongNoteMark:View {
    let lane:Int
    var body:some View {
        Canvas { ctx,size in
            for i in [0,1,2] {
                let tint=Voice.allCases[Work.colourIndex(i,3)].light
                let y=size.height*(0.2+0.3*Double(i))
                let a=CGPoint(x:size.width*0.06,y:y), b=CGPoint(x:size.width*0.94,y:y)
                var path=Path(); path.move(to:a)
                if lane==i { path.addLine(to:b) }
                else {
                    for k in 1...96 {
                        let t=Double(k)/96
                        let wave=sin(t*Double(i+2)*Double.pi*2)*8+cos(t*6*Double.pi)*4
                        path.addLine(to:CGPoint(x:a.x+(b.x-a.x)*t,y:y+wave))
                    }
                }
                ctx.stroke(path,with:.color(tint.opacity(i==lane ? 1:0.66)),style:StrokeStyle(lineWidth:i==lane ? 3:1.75,lineCap:.round))
                if i==lane {
                    for x in [a.x,b.x] { ctx.fill(Path(ellipseIn:CGRect(x:x-4,y:y-4,width:8,height:8)),with:.color(tint)) }
                }
            }
        }.accessibilityHidden(true)
    }
}
