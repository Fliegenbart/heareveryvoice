import SwiftUI

struct BachRoom: View {
    let course: BachCourse
    var body: some View {
        if course.trio.active { TrioRoom(c:course) }
        else if let practice=course.sustained { LongNoteRoom(c:course,study:practice) }
        else if let item=course.topic { AcademyListening(c:course,item:item).id(item.id) }
        else if let i = course.index {
            Group {
                if course.todayDone { SessionEnd(c:course) }
                else if course.transferPending { BachTransfer(c:course) }
                else if let stage=course.stage, course.mode == .concert { BachSession(c:course,stage:stage) }
                else if course.reviewed && course.mode != .concert { BachReview(c:course) }
                else if course.mode.gesture { BachBoard(c:course) }
                else { BachListening(c:course) }
            }
            .id("\(i)-\(course.mode.rawValue)-\(course.reviewed)-\(course.stage?.rawValue ?? -1)-\(course.transferPending)")
            .sheet(isPresented:Binding(get:{ course.stageList },set:{ course.stageList=$0 })) { BachSheet(c:course,panel:.overview) }
            .onChange(of:course.player.tick) { _,_ in course.sample() }
        } else { BachShelf(c:course) }
    }
}

extension BachCourse {
    func colour(_ lane:Int) -> Voice { Voice.allCases[Work.colourIndex(lane,row.voices.count)] }
}

private struct BachShelf: View {
    let c: BachCourse
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                BachInvitation(c:c)
                ForEach(Array(c.chapters.enumerated()),id:\.element) { n,i in
                    let row = c.lessons[i]
                    VStack(alignment:.leading,spacing:0) {
                        Button { c.open(i) } label: {
                            HStack(spacing:14) {
                                ZStack {
                                    Circle().fill(Color.mist)
                                    if c.finished(i) { Image(systemName:"checkmark") }
                                    else { Text(String(format:"%02d",n+1)).font(.book(18,.semibold)) }
                                }.frame(width:42,height:42).foregroundStyle(Color.wine)
                                VStack(alignment:.leading,spacing:4) {
                                    Text(row.title).font(.headline)
                                    Text(row.name + " · BWV \(row.bwv)").font(.subheadline).foregroundStyle(Color.muted)
                                }
                                Spacer(minLength:0)
                                Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(Color.wine)
                            }.contentShape(Rectangle()).padding(.vertical,8)
                        }.buttonStyle(.plain).accessibilityIdentifier("bach.open.\(row.work)")
                        let stops = c.lessons.indices.filter { c.lessons[$0].work == row.work }
                        if stops.count > 1 {
                            ForEach(stops,id:\.self) { j in
                                Button { c.open(j) } label: {
                                    HStack {
                                        Image(systemName:c.done(j,.theme) ? "checkmark.circle.fill":"circle")
                                        Text(c.lessons[j].tag).fontWeight(.medium)
                                        Spacer()
                                        Text(c.lessons[j].bars.replacingOccurrences(of:"Wohltemperiertes Klavier I · ",with:""))
                                            .foregroundStyle(Color.muted).font(.caption)
                                    }.font(.subheadline).frame(minHeight:40).contentShape(Rectangle())
                                }.buttonStyle(.plain).foregroundStyle(Color.wine).padding(.leading,15)
                                    .accessibilityIdentifier("bach.lesson.\(j)")
                            }
                        }
                    }.padding(.bottom,9).overlay(alignment:.bottom) { Color.line.frame(height:1) }
                }
                Text("Du kannst überall einsteigen und im Menü jeder Hörstelle zwischen den vier Übungen wechseln. Dein Fortschritt bleibt auf diesem iPhone.")
                    .font(.footnote).foregroundStyle(Color.muted)
            }.frame(maxWidth:600).padding(.horizontal,20).padding(.top,14).padding(.bottom,28)
        }.scrollIndicators(.hidden).background(Color.paper.ignoresSafeArea())
    }
}

struct BachNav: View {
    let c: BachCourse
    var body: some View {
        HStack(spacing:5) {
            Button { c.leave() } label: { GlassCircle("chevron.left") }
                .accessibilityLabel("Zum Lehrgang").accessibilityIdentifier("bach.back")
            Spacer(minLength:0)
            Menu {
                if c.stage != nil {
                    Button("Alle Schritte") { c.stop(); c.stageList=true }
                }
                Section("Klang") {
                    ForEach(Stops.allCases,id:\.self) { s in
                        Button { c.stop(); c.currentSound=s } label: { Label(s.title,systemImage:s == c.currentSound ? "checkmark":"music.note") }
                    }
                }
                Section("Übung wählen") {
                    ForEach(BachMode.allCases,id:\.self) { m in
                        Button { c.open(c.index ?? 0,m) } label: {
                            Label(m.rawValue,systemImage:c.done(c.index ?? 0,m) ? "checkmark.circle.fill" : m.symbol)
                        }
                    }
                }
                let peers = c.lessons.indices.filter { c.lessons[$0].work == c.row.work }
                if peers.count > 1 {
                    Section("Hörstelle wählen") {
                        ForEach(peers,id:\.self) { i in Button(c.lessons[i].tag) { c.open(i) } }
                    }
                }
            } label: {
                HStack(spacing:6) {
                    Text(c.stage != nil && c.mode == .concert ? "Hörstunde" : c.mode.rawValue).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                    Image(systemName:"chevron.down").font(.caption.bold())
                }.padding(.horizontal,12).frame(height:38).background(.white.opacity(0.1),in:Capsule())
            }.accessibilityIdentifier("bach.menu")
            Spacer(minLength:0)
            if c.mode != .concert {
                Menu {
                    ForEach([0.55,0.65,0.8,1.0],id:\.self) { speed in
                        Button { c.stop(); c.rate = speed } label: {
                            Label("\(Int((100*speed).rounded())) %",systemImage:speed == c.rate ? "checkmark":"metronome")
                        }
                    }
                } label: {
                    Text("\(Int((c.rate*100).rounded()))%").font(.subheadline.bold()).frame(width:48,height:44)
                }.disabled(c.engaged || c.audio == .theme)
                .accessibilityLabel("Tempo")
            } else { Color.clear.frame(width:44,height:44) }
        }.buttonStyle(.plain).foregroundStyle(Color.ivory).padding(.horizontal,12)
    }
}

private struct BachListening: View {
    let c: BachCourse
    var theme: Bool { c.mode == .theme }
    var concert: Bool { c.mode == .concert }
    var body: some View {
        ListeningPage(height:concert ? 315 : 214) {
            VStack(spacing:8) {
                BachNav(c:c)
                Spacer(minLength:0)
                if concert { Tapestry().frame(height:86) }
                Text(c.lessonPosition.uppercased()).tracking(1.7).font(.caption.bold()).opacity(0.85)
                Text(c.row.name).font(.book(28,.semibold)).multilineTextAlignment(.center)
                    .padding(.horizontal,18).lineLimit(2).minimumScaleFactor(0.8)
                Text(concert ? "Das ganze Stück  ·  \(c.score.length)" :
                     (theme ? c.barText(c.row.theme) : c.row.bars))
                    .font(.subheadline).multilineTextAlignment(.center).padding(.horizontal)
                Spacer(minLength:14)
            }
        } surface: {
            VStack(alignment:.leading,spacing:17) {
                if concert { finale }
                else if theme { subject }
                else { question }
                if !c.notice.isEmpty { Text(c.notice).foregroundStyle(Color.wine).font(.subheadline) }
                if !concert && !theme && !c.heard && c.stage == nil && c.daily.isEmpty {
                    VStack(alignment:.leading,spacing:10) {
                        Text("An dieser Stelle üben").font(.book(21,.semibold))
                        ForEach([BachMode.follow,.conduct,.theme],id:\.self) { mode in
                            Button { c.open(c.index ?? 0,mode) } label: {
                                HStack(spacing:12) {
                                    Image(systemName:mode.symbol).frame(width:24).foregroundStyle(Color.wine)
                                    Text(mode.rawValue).font(.subheadline.bold())
                                    Spacer()
                                    if c.done(c.index ?? 0,mode) { Image(systemName:"checkmark.circle.fill").foregroundStyle(Color.wine) }
                                    Image(systemName:"chevron.right").font(.caption.bold())
                                }.padding(.horizontal,16).frame(minHeight:48)
                                    .background(Color.mist,in:RoundedRectangle(cornerRadius:14))
                            }.buttonStyle(.plain).accessibilityIdentifier("bach.mode.\(mode.number)")
                        }
                    }.padding(.top,8)
                }
            }
        }
    }
    @ViewBuilder private var question: some View {
        Text(c.heard ? c.row.ask : c.stage?.name ?? c.row.tag).font(.book(25,.semibold))
        if c.heard {
            ForEach(c.row.answers.indices,id:\.self) { i in
                Button { c.choose(i) } label: {
                    HStack(spacing:13) {
                        Text(["A","B","C"][i]).font(.headline).foregroundStyle(Color.wine)
                        Text(c.row.answers[i]).lineLimit(nil).multilineTextAlignment(.leading)
                            .fixedSize(horizontal:false,vertical:true)
                        Spacer(minLength:0)
                    }.padding(16).frame(maxWidth:.infinity,alignment:.leading)
                        .background(Color.mist,in:RoundedRectangle(cornerRadius:15))
                }.buttonStyle(.plain).accessibilityIdentifier("bach.answer.\(i)")
            }
        } else { Text(c.row.pre).lineSpacing(4) }
        let playing = c.audio == .question
        PrimaryAction(title:playing ? "Anhalten" : (c.heard ? "Noch einmal hören" : "Ausschnitt hören"),
                      symbol:playing ? "stop.fill" : "play.fill") { c.play(.question) }
            .accessibilityIdentifier("bach.listen")
    }
    @ViewBuilder private var subject: some View {
        let choral = c.row.work == "c269"
        let running = c.audio == .theme
        Text(choral ? "Die Choralmelodie" : "Wo beginnt die Figur?").font(.book(25,.semibold))
        Text(choral ? "Hier bleibt die Melodie in einer Stimme. Tippe bei jedem der beiden Anfänge der absteigenden Linie auf diese Stimme. Der Rhythmus verändert sich." :
                "Hör dir zuerst die Figur an. Tippe dann bei jedem Einsatz auf die Stimme, die sie beginnt. Auch der erste Einsatz zählt.")
            .font(.body).lineSpacing(2)
        HStack(spacing:10) {
            QuickButton(title:"Figur hören",active:c.audio == .cue) { c.play(.cue) }.disabled(running)
            QuickButton(title:running ? "Stopp" : "Start",active:running) { c.play(.theme) }.accessibilityIdentifier("bach.theme")
        }
        ForEach(c.row.voices.indices,id:\.self) { i in
            let v = c.colour(i)
            Button { c.tap(i) } label: {
                HStack {
                    Circle().fill(v.dark).frame(width:10,height:10)
                    Text(c.row.voices[i]).font(.headline)
                    Spacer()
                    if running, c.marks.last?.lane == i {
                        Image(systemName:"hand.tap.fill")
                    }
                }.padding(.horizontal,20).frame(minHeight:55)
                    .background(v.tint,in:RoundedRectangle(cornerRadius:15))
            }.buttonStyle(.plain).disabled(!running).accessibilityIdentifier("bach.tap.\(i)")
        }
        Text(running ? "\(c.marks.count) markiert" : "Achte auf \(c.row.entries.count) Einsätze.")
            .font(.subheadline).foregroundStyle(Color.muted)
    }
    @ViewBuilder private var finale: some View {
        let active = c.audio == .concert
        Text(c.reviewed ? "Was hörst du jetzt, das vorher verborgen war?" : "Zurück zum Ganzen").font(.book(27,.semibold))
        Text(c.reviewed ? c.row.tip : "Leg das iPhone vor dich und lass die Hände ruhen. Nimm eine Stimme mit und höre, was dir die anderen über sie erzählen.").lineSpacing(4)
        PrimaryAction(title:active ? "Anhalten" : (c.reviewed ? "Noch einmal hören" : "Ganzes Stück hören"),
                      symbol:active ? "stop.fill" : "play.fill") { c.play(.concert) }.accessibilityIdentifier("bach.concert")
        if c.reviewed {
            QuickButton(title:c.nextTitle,symbol:"arrow.right") { c.next() }.accessibilityIdentifier("bach.next")
        }
    }
}

private struct BachReview: View {
    let c: BachCourse
    var body: some View {
        ListeningPage(height:260) {
            VStack(spacing:8) {
                BachNav(c:c)
                Text(c.row.name + "  ·  " + c.barText(c.chart)).font(.subheadline.weight(.medium))
                    .lineLimit(1).minimumScaleFactor(0.72).padding(.horizontal)
                BachPlot(c:c).frame(height:121).padding(.horizontal,21)
                HStack(spacing:14) {
                    ForEach(c.row.voices.indices,id:\.self) { v in
                        HStack(spacing:5) {
                            Circle().fill(c.colour(v).light).frame(width:7,height:7)
                            Text(c.row.voices[v]).font(.caption.weight(.medium))
                        }
                    }
                }.lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength:6)
            }
        } surface: {
            VStack(alignment:.leading,spacing:15) {
                if c.mode == .whole {
                    Text(c.choice == c.row.yes ? "Richtig gehört" : "Hör noch einmal hin")
                        .foregroundStyle(Color.wine).font(.subheadline.bold())
                    Text(c.row.finding).font(.book(24,.semibold))
                    Text(c.row.why).lineSpacing(3)
                } else if c.mode == .theme {
                    Text("Der Weg der Figur").font(.book(24,.semibold))
                    ForEach(c.entryResults) { result in
                        let event = result.event
                        let pressed = result.tapped
                        HStack {
                            Image(systemName:event.lane == pressed ? "checkmark.circle.fill" : "ear")
                                .foregroundStyle(Color.wine)
                            Text("T. \(c.score.barNumber(event.tick)) · \(c.row.voices[event.lane])").fontWeight(.semibold)
                            Spacer()
                            Text(pressed.map { "Du · " + c.row.voices[$0] } ?? "Offen").foregroundStyle(Color.muted)
                        }.font(.subheadline)
                    }
                    let extra = c.marks.count - c.matches.compactMap{$0}.count
                    if extra > 0 { Text("Weitere Tipps außerhalb der Einsätze · \(extra)").font(.footnote) }
                } else {
                    if let report=c.report {
                        GestureFeedback(c:c,result:report)
                    }
                }
                HStack(spacing:10) {
                    QuickButton(title:c.audio == .review ? "Stopp" : "Nachhören",active:c.audio == .review) { c.play(.review) }
                    Menu {
                        Button("Alle gleich laut") { c.emphasis = nil }
                        ForEach(c.row.voices.indices,id:\.self) { i in Button(c.row.voices[i]) { c.emphasis = i } }
                    } label: {
                        Label(c.emphasis.map { c.row.voices[$0] } ?? "Hervorheben",systemImage:"slider.horizontal.3")
                            .font(.subheadline.bold()).frame(maxWidth:.infinity,minHeight:46).foregroundStyle(Color.wine)
                            .background(Color.mist,in:RoundedRectangle(cornerRadius:14))
                    }
                }
                ReviewSteps(c:c)
                if !c.mode.gesture || c.range == c.row.motion { Text(c.row.tip).font(.subheadline).foregroundStyle(Color.muted) }
            }
        }
    }
}

private struct BachPlot: View {
    let c: BachCourse
    var body: some View {
        let span = c.chart
        let tick = c.audio == .review || c.audio == .focusBar ? c.time : nil
        let voices = c.score.cut(Array(c.score.parts.indices),span.lowerBound,span.upperBound)
        let pitches = voices.flatMap { $0.map(\.m) }
        let scale = c.mode.gesture ? c.scale : ((pitches.min() ?? 60)-2)...((pitches.max() ?? 60)+2)
        Canvas { ctx,size in
            func x(_ t:Double) -> CGFloat { (t-Double(span.lowerBound))/Double(span.count)*size.width }
            func y(_ m:Int) -> CGFloat { size.height*Double(scale.upperBound-m)/Double(scale.upperBound-scale.lowerBound) }
            if c.mode == .whole {
                let a = x(Double(c.row.focus[0])), b = x(Double(c.row.focus[1]))
                ctx.fill(Path(CGRect(x:a,y:0,width:b-a,height:size.height)),with:.color(.white.opacity(0.11)))
            }
            if let report=c.report, !report.accepted {
                let t=x(Double(report.spot))
                ctx.fill(Path(CGRect(x:t-8,y:0,width:16,height:size.height)),with:.color(.white.opacity(0.17)))
            }
            for i in voices.indices.reversed() {
                let v = c.colour(i).light
                let important = c.mode.gesture ? c.lanes.contains(i) : (c.mode == .theme || c.row.hand.contains(i))
                let alpha = (c.emphasis == nil ? important : c.emphasis == i) ? 0.94 : 0.28
                var path = Path()
                var end = -1
                for n in voices[i] {
                    let t = n.s+span.lowerBound
                    let a = CGPoint(x:x(Double(t)),y:y(n.m))
                    if end == n.s { path.addLine(to:a) } else { path.move(to:a) }
                    path.addLine(to:CGPoint(x:x(Double(t+n.d)),y:a.y))
                    end = n.end
                }
                ctx.stroke(path,with:.color(v.opacity(alpha)),style:StrokeStyle(lineWidth:2,lineJoin:.round))
                if c.mode.gesture, let j = c.lanes.firstIndex(of:i) {
                    var trail = Path()
                    for (k,point) in c.traces[j].marks.enumerated() {
                        let p = CGPoint(x:x(point.tick),y:(1-point.height)*size.height)
                        if k == 0 { trail.move(to:p) } else { trail.addLine(to:p) }
                    }
                    ctx.stroke(trail,with:.color(v),style:StrokeStyle(lineWidth:3,lineCap:.round,dash:[0.6,6]))
                }
            }
            if c.mode == .theme {
                for e in c.row.entries {
                    let pos = x(Double(e.tick))
                    ctx.fill(Path(CGRect(x:pos,y:0,width:2,height:size.height)),with:.color(c.colour(e.lane).light.opacity(0.8)))
                    ctx.fill(Path(ellipseIn:CGRect(x:pos-4,y:0,width:9,height:9)),with:.color(c.colour(e.lane).light))
                }
            }
            if let tick {
                ctx.fill(Path(CGRect(x:x(tick),y:0,width:2,height:size.height)),with:.color(.white))
            }
        }.clipped().accessibilityLabel("Stimmenverlauf · " + c.barText(span))
    }
}
