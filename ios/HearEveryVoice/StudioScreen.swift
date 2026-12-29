import SwiftUI

struct EnsembleMenu: View {
    let studio: Studio
    var body: some View {
        VStack(spacing:0) {
            HStack(alignment:.firstTextBaseline) {
                Text("Hear together").font(.book(27,.semibold)).tracking(-0.7)
                Spacer()
                Text("2–3 voices").font(.caption).foregroundStyle(Color.muted)
            }.padding(.bottom,12)
            ForEach(Array(Drill.allCases.enumerated()),id:\.element) { index,d in
                let color = Voice.allCases[[2,0,1,2,3,0][index]]
                let featured = d == .conduct
                Button { studio.begin(d) } label: {
                    HStack(spacing:12) {
                        Group {
                            if featured {
                                HStack(spacing:3) {
                                    ForEach(0..<2,id:\.self) { i in
                                        Capsule().fill(color.dark.opacity(0.16)).frame(width:13,height:30)
                                            .overlay(Circle().fill(color.dark).frame(width:9,height:9).offset(y:i==0 ? 6:-6))
                                    }
                                }
                            } else { Image(systemName:d.icon).font(.system(size:18,weight:.medium)) }
                        }.frame(width:42,height:42).foregroundStyle(color.dark)
                            .background(featured ? Color.white.opacity(0.6):color.tint,in:Circle())
                        VStack(alignment:.leading,spacing:4) {
                            Text(d.rawValue).font(.system(.body,weight:.semibold))
                            Text(d.detail).font(.system(size:13)).foregroundStyle(featured ? color.dark:Color.muted)
                                .fixedSize(horizontal:false,vertical:true)
                        }
                        Spacer(minLength:0)
                        Image(systemName:"chevron.right").font(.caption.bold()).foregroundStyle(featured ? color.dark:Color.muted)
                    }.padding(.horizontal,featured ? 12:0).padding(.vertical,14).frame(minHeight:73)
                        .background(featured ? color.tint:.clear,in:RoundedRectangle(cornerRadius:20)).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(d.rawValue).accessibilityHint(d.detail)
                if !featured && index<Drill.allCases.count-1 { Color.line.frame(height:1).padding(.leading,54) }
            }
        }
    }
}

struct StudioScreen: View {
    @Bindable var studio: Studio
    var body: some View {
        Group {
            if studio.finished { StudioReview(studio:studio) }
            else if studio.kind == .conduct { ConductRoom(studio:studio) }
            else { StudyScreen(studio:studio) }
        }
        .sheet(isPresented:$studio.showInfo) {
            NavigationStack {
                ScrollView {
                    VStack(alignment:.leading,spacing:18) {
                        Text(studio.kind.guide).font(.headline)
                        Text(help)
                        Text("Split sound gives the voices different colours and stereo positions. The upper voice is on the right, the lower on the left. Headphones are helpful.")
                        Text("Only the first uninterrupted listen counts towards your profile. Repeats are for practice. A new phrase starts a fresh attempt.")
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(24)
                }.background(Color.paper).navigationTitle(studio.kind.rawValue).navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Done") { studio.showInfo=false } } }
            }.tint(Color.wine).preferredColorScheme(.light).presentationDetents([.medium,.large])
        }
    }
    private var help:String {
        switch studio.kind {
        case .conduct: "Rest the phone on a table. Watch the demo once. Place your left fingertip in the lower voice’s circle and your right in the upper one. Keep still for the first note. Move about one guide line on each change. Your positions are compared late in each beat. This measures hearing and hand coordination together. Try the speaker or wired headphones if audio seems delayed."
        case .draw: "Start at the left edge of each strip and finish at the right. Each dot marks a note in time. Draw again to replace that line."
        case .double: "Mark one note in each of two rows. If you hear three voices, one stays unchanged. Tap a selected note again to clear it."
        case .freeze: "Compare the last two notes in each voice. Same means the last two were identical in pitch."
        case .inner: "Only the first returning note is tested. Decide for each missing part whether it comes back lower, higher or on its original pitch."
        case .parallel: "The paths are independent. Two lines can take the same route. Try moving your hands with them before choosing."
        }
    }
}

struct StudioTop: View {
    let studio: Studio
    var body: some View {
        HStack {
            Button { studio.close() } label: { GlassCircle("xmark") }.accessibilityLabel("Back to training")
            Spacer()
            Text(studio.kind.rawValue).font(.book(22,.semibold)).lineLimit(1).minimumScaleFactor(0.75)
            Spacer()
            Button { studio.stop(); studio.showInfo=true } label: { GlassCircle("questionmark") }
                .accessibilityLabel("How to practise")
        }.buttonStyle(.plain).frame(height:44)
    }
}

private struct StudyScreen: View {
    let studio: Studio
    private var study: Study { studio.study }
    private var draw: Bool { studio.kind == .draw && studio.heard }
    var body: some View {
        ListeningPage(height:draw ? 124:213) {
            VStack(spacing:0) {
                StudioTop(studio:studio).padding(.horizontal,16)
                if !draw { Tapestry().frame(height:84).padding(.horizontal,16) }
                Text(studio.playbackText).font(.book(23,.medium))
                if studio.kind != .freeze {
                    BeatCount(studio:studio).padding(.horizontal,40).padding(.top,12)
                }
                Spacer(minLength:6)
            }.padding(.top,4)
        } surface: {
            VStack(alignment:.leading,spacing:14) {
                if !studio.heard {
                    settings
                    Text(studio.kind.guide).font(.body).fixedSize(horizontal:false,vertical:true)
                    if studio.kind == .inner {
                        Text("Missing voices · " + study.targets.map { study.names[$0] }.joined(separator:" & "))
                            .foregroundStyle(Color.wine).font(.subheadline.weight(.semibold))
                    }
                }
                if studio.heard && !studio.active {
                    AnswerPanel(studio:studio)
                    if !studio.notice.isEmpty { Text(studio.notice).foregroundStyle(Color.wine).font(.footnote) }
                    PrimaryAction(title:"Check all voices",symbol:"checkmark") { studio.submit() }
                        .disabled(!studio.canSubmit).opacity(studio.canSubmit ? 1:0.43)
                    HStack {
                        QuickButton(title:"Replay for practice") { studio.play(.task) }
                        QuickButton(title:"New phrase",symbol:"arrow.right") { studio.next() }
                    }
                } else {
                    PrimaryAction(title:studio.active ? "Stop" : (studio.kind.comparison ? "Compare both":"Listen"),
                                  symbol:studio.active ? "stop.fill":"play.fill") { studio.play(.task) }
                    Text(studio.practice || (studio.attempted && !studio.active) ? "Practice · No score" : "The first listen counts. You can practise again afterwards.")
                        .font(.footnote).foregroundStyle(Color.muted)
                }
            }
        }
    }
    private var settings: some View {
        VStack(spacing:9) {
            Picker("Number of voices",selection:Binding(get:{studio.size},set:{studio.changeSize($0)})) {
                Text("2 voices").tag(2); Text("3 voices").tag(3)
            }.pickerStyle(.segmented)
            Picker("Length",selection:Binding(get:{studio.longer},set:{studio.changeLength($0)})) {
                Text("Short").tag(false); Text("Extended").tag(true)
            }.pickerStyle(.segmented)
            Toggle("Split sound",isOn:Binding(get:{studio.separated},set:{_ in studio.toggleSound()}))
                .font(.subheadline.weight(.medium)).frame(minHeight:43)
        }.environment(\.colorScheme,.light).disabled(studio.active)
    }
}

private struct BeatCount: View {
    let studio: Studio
    private var active: Int {
        guard studio.audio == .task else { return -1 }
        let t=Int(studio.player.tick)
        return (t>=studio.study.repeatAt ? t-studio.study.repeatAt:t)/48
    }
    var body: some View {
        HStack(spacing:7) {
            ForEach(0..<studio.study.steps,id:\.self) { j in
                if studio.kind == .double {
                    Text("\(j+1)").font(.caption.bold()).frame(maxWidth:.infinity,minHeight:26)
                        .foregroundStyle(active==j ? Color.wine:Color.ivory)
                        .background(Color.ivory.opacity(active==j ? 1:0.14),in:Capsule())
                } else { Capsule().fill(Color.ivory.opacity(active==j ? 1:0.24)).frame(height:5) }
            }
        }
    }
}

struct Contour: View {
    let line: [Int]
    var body: some View {
        Canvas { ctx,s in
            var path = Path()
            for (j,v) in line.enumerated() {
                let p=CGPoint(x:6+Double(j)*(s.width-12)/Double(line.count-1),y:s.height*(0.5-Double(v)*0.18))
                if j==0 { path.move(to:p) } else { path.addLine(to:p) }
                ctx.fill(Path(ellipseIn:CGRect(x:p.x-3,y:p.y-3,width:6,height:6)),with:.foreground)
            }
            ctx.stroke(path,with:.foreground,lineWidth:2)
        }.accessibilityLabel(zip(line,line.dropFirst()).map { $1>$0 ? "up":"down" }.joined(separator:", "))
    }
}

private struct AnswerPanel: View {
    let studio: Studio
    private var study: Study { studio.study }
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            Text(title).font(.book(22,.semibold))
            if studio.kind == .draw {
                Text("Draw from the first dot to the last. Redraw any line to replace it.").font(.subheadline).foregroundStyle(Color.muted)
            }
            ForEach(Array(study.lines.indices),id:\.self) { i in
                if study.targets.contains(i) || studio.kind == .double {
                    VStack(alignment:.leading,spacing:5) {
                        Text(study.names[i]).font(.subheadline.weight(.semibold)).foregroundStyle(Color.muted)
                        if studio.kind == .draw { DrawingStrip(studio:studio,index:i) }
                        else {
                            HStack(spacing:5) {
                                ForEach(indices,id:\.self) { j in choice(i,j) }
                            }
                        }
                    }
                }
            }
        }
    }
    private var title: String {
        switch studio.kind {
        case .parallel: "Which path did each take?"
        case .draw: "Draw every line"
        case .freeze: "Last step of each voice?"
        case .double: "Mark the two changed notes"
        case .inner: "How did each return?"
        default: ""
        }
    }
    private var indices: [Int] {
        switch studio.kind {
        case .parallel: Array(study.choices.indices)
        case .double: Array(1..<study.steps)
        default: [0,1,2]
        }
    }
    private func choice(_ i:Int, _ j:Int) -> some View {
        let on = studio.selected[i] == j
        return Button { studio.choose(i,j) } label: {
            Group {
                switch studio.kind {
                case .parallel: Contour(line:study.choices[j]).frame(maxWidth:76).frame(height:38)
                case .double: Text("\(j+1)")
                case .inner: Text(Study.returns[j])
                default: Text(Study.moves[j])
                }
            }.font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth:.infinity,minHeight:48).foregroundStyle(on ? Color.white:Color.wine)
                .background(on ? Color.wine:Color.mist,in:RoundedRectangle(cornerRadius:12))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected:[])
            .accessibilityIdentifier("choice-\(i)-\(j)")
    }
}

private struct DrawingStrip: View {
    let studio: Studio
    let index: Int
    @GestureState private var tracking=false
    @State private var first=true
    var body: some View {
        let path=studio.drawings[index]
        let n=studio.study.steps
        let color = Voice.allCases[Work.colourIndex(index,studio.size)].dark
        return GeometryReader { geo in
            Canvas { ctx,s in
                let dx=(s.width-32)/Double(n-1)
                for j in 0..<n {
                    let x=16+Double(j)*dx
                    var wire=Path()
                    wire.move(to:.init(x:x,y:6));wire.addLine(to:.init(x:x,y:s.height-6))
                    ctx.stroke(wire,with:.color(color.opacity(0.22)),style:.init(lineWidth:1,dash:[3,3]))
                    ctx.fill(Path(ellipseIn:.init(x:x-3,y:s.height/2-3,width:6,height:6)),with:.color(color.opacity(0.55)))
                }
                var stroke=Path()
                for (j,p) in path.points.enumerated() {
                    let pos = CGPoint(x:16+p.x*(s.width-32),y:(1-p.y)*s.height)
                    if j==0 { stroke.move(to:pos) } else { stroke.addLine(to:pos) }
                }
                ctx.stroke(stroke,with:.color(color),style:StrokeStyle(lineWidth:3,lineCap:.round,lineJoin:.round))
                if let heights=path.sample(n) {
                    for (j,y) in heights.enumerated() {
                        ctx.fill(Path(ellipseIn:.init(x:12+dx*Double(j),y:(1-y)*s.height-4,width:8,height:8)),with:.color(color))
                    }
                }
            }.background(Color.mist,in:RoundedRectangle(cornerRadius:15)).clipShape(RoundedRectangle(cornerRadius:15))
                .contentShape(Rectangle())
                .highPriorityGesture(DragGesture(minimumDistance:0,coordinateSpace:.local)
                    .updating($tracking) { _,state,_ in state=true }
                    .onChanged { v in
                        studio.draw(index,x:(v.location.x-16)/max(1,geo.size.width-32),y:1-v.location.y/geo.size.height,first:first)
                        first=false
                    }.onEnded { _ in first=true })
                .onChange(of:tracking) { _,down in if !down { first=true } }
        }.frame(height:100)
        .accessibilityElement(children:.ignore).accessibilityLabel("Draw "+studio.study.names[index])
    }
}
