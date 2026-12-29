import SwiftUI

enum Room: String, CaseIterable {
    case bach = "Bach", train = "Train", explore = "Explore", sing = "Sing"
    var symbol: String {
        switch self {
        case .bach: "music.note.list"
        case .train: "ear"
        case .explore: "books.vertical"
        case .sing: "music.mic"
        }
    }
}

struct RoomBar: View {
    @Binding var current: Room
    var body: some View {
        HStack(spacing:0) {
            ForEach(Room.allCases,id:\.self) { room in
                let selected = room == current
                Button { current = room } label: {
                    VStack(spacing:4) {
                        Image(systemName:room.symbol).font(.system(size:21,weight:selected ? .semibold : .regular))
                            .frame(height:24)
                        Text(room.rawValue).font(.system(size:12,weight:selected ? .bold : .medium))
                    }
                    .foregroundStyle(selected ? Color.wine : Color.muted)
                    .frame(maxWidth:.infinity,minHeight:60).contentShape(Rectangle())
                }.buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }.frame(maxWidth:620).frame(maxWidth:.infinity)
            .overlay(alignment:.top) { Color.line.frame(height:1) }
            .background(Color.paper.ignoresSafeArea(edges:.bottom))
    }
}

struct ListeningPage<Stage: View, Surface: View>: View {
    let height: CGFloat
    @ViewBuilder var stage: () -> Stage
    @ViewBuilder var surface: () -> Surface
    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing:0) {
                    stage().foregroundStyle(Color.ivory).frame(maxWidth:620).frame(height:height)
                    surface().padding(.horizontal,22).padding(.top,22).padding(.bottom,18)
                        .frame(maxWidth:620)
                        .frame(maxWidth:.infinity,minHeight:max(0,geo.size.height-height),alignment:.top)
                        .background(Color.paper,in:UnevenRoundedRectangle(topLeadingRadius:27,topTrailingRadius:27))
                }
            }.scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
                .background(alignment:.top) {
                    VStack(spacing:0) {
                        Velvet().frame(height:height+geo.safeAreaInsets.top+65)
                        Color.paper
                    }.ignoresSafeArea(edges:.top)
                }
        }
        .background(Color.paper.ignoresSafeArea(edges:.bottom))
    }
}

struct BadgeTitle: View {
    var body: some View {
        HStack(spacing:12) {
            Mark()
            Text("Hear Every Voice").font(.book(22,.semibold)).tracking(-0.65)
        }
    }
}

struct QuickButton: View {
    let title: String
    var symbol = "play.fill"
    var active = false
    var action: () -> Void
    var body: some View {
        Button(action:action) {
            HStack(spacing:7) {
                Image(systemName:active ? "stop.fill" : symbol).font(.system(size:12,weight:.semibold))
                Text(title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }.padding(.horizontal,7).frame(maxWidth:.infinity,minHeight:46)
                .foregroundStyle(active ? Color.white : .wine)
                .background(active ? .wine : Color.wine.opacity(0.055),in:RoundedRectangle(cornerRadius:14))
                .overlay(RoundedRectangle(cornerRadius:14).strokeBorder(Color.wine.opacity(0.20)))
        }.buttonStyle(.plain).accessibilityLabel((active ? "Stop " : "") + title)
    }
}

// One strip per voice. All strips share a time axis, pitches use the local range of each line.
struct LineMap: View {
    let parts: [[Note]]
    let range: Range<Int>
    let names: [String]
    var cursor: Double?
    var focus = Set<Int>()
    var muted = Set<Int>()
    var event: Int?
    var bars = [Int:Int]()
    var entries = [[Int]]()
    var body: some View {
        Canvas { context,size in
            let left: CGFloat = 66
            let width = size.width-left-3
            let row = (size.height-16)/CGFloat(parts.count)
            func x(_ t: Double) -> CGFloat { left+CGFloat((t-Double(range.lowerBound))/Double(max(1,range.count)))*width }
            for (s,bar) in bars where range.contains(s) && x(Double(s)) < size.width-16 {
                let xx=x(Double(s))
                context.fill(Path(CGRect(x:xx,y:16,width:0.65,height:max(0,size.height-16))),with:.color(.white.opacity(0.23)))
                context.draw(Text(String(bar)).font(.system(size:10,weight:.medium)).foregroundStyle(Color.ivory.opacity(0.8)),
                             at:CGPoint(x:xx+2,y:7),anchor:.leading)
            }
            for i in parts.indices {
                let v=Voice.allCases[Work.colourIndex(i,parts.count)]
                let centre=16+(Double(i)+0.5)*row
                let visible=parts[i].filter { $0.end > range.lowerBound && $0.s < range.upperBound }
                let high=visible.map(\.m).max() ?? 60
                let low=visible.map(\.m).min() ?? 60
                let scale=min(3.9,(row-13)/Double(max(high-low,1)))
                let alpha = muted.contains(i) ? 0.19 : (!focus.isEmpty && !focus.contains(i) ? 0.48 : 1)
                let colour=v.light.opacity(alpha)
                let label=Text(names[i]).font(.system(size:13,weight:.medium)).foregroundStyle(colour)
                context.draw(label,at:CGPoint(x:0,y:centre),anchor:.leading)
                let guide=CGRect(x:left,y:centre,width:width,height:0.6)
                context.fill(Path(guide),with:.color(.ivory.opacity(0.16)))
                for e in entries where e[0]==i && e[1]<range.upperBound && e[2]>range.lowerBound {
                    let a=x(Double(max(range.lowerBound,e[1]))), b=x(Double(min(range.upperBound,e[2])))
                    let box=CGRect(x:a,y:centre-row/2+1,width:max(1,b-a),height:row-2)
                    context.fill(Path(roundedRect:box,cornerRadius:5),with:.color(v.light.opacity(0.13)))
                }
                for n in visible {
                    let a=x(Double(max(range.lowerBound,n.s))), b=x(Double(min(n.end,range.upperBound)))
                    let y=centre-(Double(n.m)-Double(high+low)/2)*scale
                    let h: Double = focus.contains(i) ? 7.6 : 6
                    let note=Path(roundedRect:CGRect(x:a+0.6,y:y-h/2,width:max(1.6,b-a-1.6),height:h),cornerRadius:3)
                    if let cursor, Double(n.s)<=cursor, cursor<Double(n.end), !muted.contains(i) {
                        context.stroke(note,with:.color(Color.white),lineWidth:3)
                    }
                    context.fill(note,with:.color(colour))
                }
            }
            if let event, range.contains(event) {
                let mark=x(Double(event))
                var path=Path()
                path.move(to:.init(x:mark,y:13))
                path.addLine(to:.init(x:mark,y:size.height))
                context.stroke(path,with:.color(Color.ivory.opacity(0.9)),style:.init(lineWidth:1.6,dash:[3,3]))
                context.fill(Path(ellipseIn:CGRect(x:mark-3,y:7,width:6,height:6)),with:.color(Color.ivory))
            }
            if let cursor, cursor>=Double(range.lowerBound),cursor<=Double(range.upperBound) {
                context.fill(Path(CGRect(x:x(cursor)-0.75,y:12,width:1.5,height:size.height-12)),with:.color(Color.ivory))
            }
        }.accessibilityHidden(true)
    }
}

struct Landing: View {
    let trainer: Trainer
    var body: some View {
        ListeningPage(height:273) {
            VStack(alignment:.leading,spacing:0) {
                HStack {
                    BadgeTitle()
                    Spacer()
                    Button { trainer.profile = true } label: { GlassCircle("chart.bar.fill") }
                        .accessibilityLabel("Listening profile")
                }.padding(.horizontal,21).padding(.top,5)
                ZStack(alignment:.leading) {
                    Tapestry().frame(height:118).mask(LinearGradient(colors:[.clear,.white],startPoint:UnitPoint(x:0.34,y:0.5),endPoint:.trailing))
                    VStack(alignment:.leading,spacing:7) {
                        Text(trainer.round == nil ? "Daily practice" : "Keep listening")
                            .font(.book(35,.semibold)).tracking(-1.1).minimumScaleFactor(0.8).lineLimit(1)
                        if let r = trainer.round {
                            Text("\(r.focus?.title ?? "Daily practice")  ·  \(r.index + 1) of \(r.list.count)")
                                .font(.subheadline.weight(.medium))
                        } else {
                            Text("10 questions   ·   About 5 min").font(.subheadline.weight(.medium))
                        }
                    }.padding(.horizontal,23)
                }.frame(maxHeight:.infinity)
                Button { trainer.start(resume:trainer.round != nil) } label: {
                    HStack(spacing:10) {
                        Image(systemName:"play.fill").font(.system(size:14))
                        Text(trainer.round == nil ? "Start training" : "Resume session").font(.headline)
                    }.foregroundStyle(Color.wine).frame(maxWidth:.infinity,minHeight:52).background(Color.ivory,in:Capsule())
                }.buttonStyle(.plain).padding(.horizontal,22).padding(.bottom,24)
            }.buttonStyle(.plain)
        } surface: {
            VStack(alignment:.leading,spacing:0) {
                EnsembleMenu(studio:trainer.studio).padding(.bottom,22)
                HStack(alignment:.firstTextBaseline) {
                    Text("Listening skills").font(.book(27,.semibold)).tracking(-0.7)
                    Spacer()
                    Text("5 questions each").font(.caption).foregroundStyle(Color.muted)
                }.padding(.bottom,10)
                ForEach(Array(Skill.allCases.enumerated()),id:\.element) { index,skill in
                    let hue = Voice.allCases[index%4]
                    Button { trainer.start(skill) } label: {
                        HStack(spacing:12) {
                            Image(systemName:skill.symbol).font(.system(size:18,weight:.medium))
                                .foregroundStyle(hue.dark).frame(width:42,height:42).background(hue.tint,in:Circle())
                            VStack(alignment:.leading,spacing:3) {
                                Text(skill.title).font(.system(.body,weight:.semibold)).tracking(-0.3)
                                Text(skill.detail).foregroundStyle(Color.muted).font(.system(size:13))
                                    .fixedSize(horizontal:false,vertical:true)
                            }
                            Spacer(minLength:0)
                            let state = trainer.progress.state(skill)
                            if state.accuracy.tries>0 {
                                Text("L\(state.level)").font(.caption.bold()).foregroundStyle(Color.wine)
                                    .accessibilityLabel("Level \(state.level)")
                            }
                            Image(systemName:"chevron.right").font(.system(size:12,weight:.semibold)).foregroundStyle(Color.muted)
                        }.padding(.vertical,14).frame(minHeight:74).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel(skill.title).accessibilityHint(skill.detail)
                    if index < Skill.allCases.count-1 { Color.line.frame(height:1).padding(.leading,54) }
                }
                Button { trainer.profile = true } label: {
                    Label("Listening profile",systemImage:"chart.bar.fill")
                }.buttonStyle(Filled(secondary:true)).padding(.top,12)
            }
        }
    }
}

struct ListeningProfile: View {
    let trainer: Trainer
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            List {
                let record = trainer.progress
                Section {
                    HStack {
                        Text("\(record.today) today")
                        Spacer()
                        Text("\(record.count) in total")
                    }.font(.headline)
                    Text("These totals cover Listening skills and daily practice. Hear together is tracked separately.").font(.subheadline)
                }
                Section {
                    ForEach(Drill.allCases) { d in
                        VStack(alignment:.leading,spacing:4) {
                            Text(d.rawValue)
                            ProfileResult(accuracy:trainer.studio.history.outcomes[d.id] ?? Accuracy())
                        }
                    }
                    ForEach(["Left","Right"],id:\.self) { hand in
                        if let a = trainer.studio.history.hands[hand] {
                            VStack(alignment:.leading,spacing:4) {
                                Text("Conduct · "+hand.lowercased()+" hand steps")
                                ProfileResult(accuracy:a)
                            }
                        }
                    }
                } header: { Text("Hear together") } footer: {
                    Text("A complete hit means every target was correct on the first listen. Conduct also tracks each hand’s individual moves. Practice repeats are unscored.")
                }
                Section("By skill") {
                    ForEach(Skill.allCases) { skill in
                        let state = record.state(skill)
                        VStack(alignment:.leading,spacing:5) {
                            HStack {
                                Text(skill.title).font(.body.weight(.medium))
                                Spacer()
                                Text("Level \(state.level)").foregroundStyle(Color.wine)
                            }
                            ProfileResult(accuracy:state.accuracy)
                        }.padding(.vertical,3)
                    }
                }
                Section {
                    ForEach(["Upper","Inner","Lower"],id:\.self) { name in
                        VStack(alignment:.leading,spacing:5) {
                            Text(name+" voices")
                            ProfileResult(accuracy:record.regions[name] ?? Accuracy())
                        }
                    }
                } header: { Text("Which lines do you hear?") } footer: {
                    Text("Only tasks with one target voice count here. Percentages describe your answers across different levels.")
                }
                Section("How training adapts") {
                    Text("Three correct answers in four move you up a level. Two misses in three bring back support. The daily session revisits skills you find harder or haven’t practised recently.")
                    Text("At first, voices use contrasting sounds and stereo positions. At level five they share a single organ sound in the centre.")
                }
            }.scrollContentBackground(.hidden).background(Color.paper)
                .navigationTitle("Listening profile").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(Color.wine).preferredColorScheme(.light)
    }
}
private struct ProfileResult: View {
    let accuracy: Accuracy
    var body: some View {
        HStack {
            ProgressView(value:Double(accuracy.hits),total:Double(max(1,accuracy.tries)))
            if accuracy.tries == 0 { Text("New") }
            else { Text("\(accuracy.hits)/\(accuracy.tries)   \(accuracy.percent)%").monospacedDigit() }
        }.foregroundStyle(Color.muted).font(.caption)
    }
}
