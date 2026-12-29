import SwiftUI
import UIKit

private final class BachTouchView: UIView {
    weak var course: BachCourse?
    private var owners = HandOwners<ObjectIdentifier>()
    override init(frame: CGRect) {
        super.init(frame:frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityIdentifier = "bach.board"
        accessibilityTraits = [.allowsDirectInteraction]
    }
    required init?(coder: NSCoder) { nil }
    private func height(_ t:UITouch) -> Double {
        max(0,min(1,1-t.location(in:self).y/max(1,bounds.height)))
    }
    override func touchesBegan(_ touches:Set<UITouch>, with event:UIEvent?) {
        guard let course else { return }
        for t in touches {
            let first = course.mode == .follow || t.location(in:self).x < bounds.midX
            if let slot = owners.begin(ObjectIdentifier(t),right:first) { course.down(slot,height(t)) }
        }
    }
    override func touchesMoved(_ touches:Set<UITouch>, with event:UIEvent?) {
        for t in touches {
            if let slot = owners.lane(ObjectIdentifier(t)) { course?.move(slot,height(t)) }
        }
    }
    override func touchesEnded(_ touches:Set<UITouch>, with event:UIEvent?) {
        for t in touches {
            if let slot = owners.end(ObjectIdentifier(t)) { course?.lift(slot) }
        }
    }
    override func touchesCancelled(_ touches:Set<UITouch>, with event:UIEvent?) { course?.interrupt() }
}

private struct BachTouchSurface: UIViewRepresentable {
    let c: BachCourse
    func makeUIView(context:Context) -> BachTouchView {
        let v = BachTouchView(frame:.zero)
        v.course = c
        v.accessibilityLabel = c.mode == .follow ? "Mit einem Finger der Stimme folgen" : "In jede Hälfte einen Finger legen"
        return v
    }
    func updateUIView(_ uiView:BachTouchView,context:Context) { uiView.course = c }
}

struct BachBoard: View {
    let c: BachCourse
    @State private var choosing = false
    private var demo: Bool { c.audio == .demo }
    private var active: Bool { demo || c.audio == .motion }
    private var single: Bool { c.mode == .follow }
    private var status: String {
        if c.ready { return "Gleich geht’s los …" }
        if c.stage == .model && !demo { return "Die beiden Linien beobachten" }
        if !active && c.aid.independent && c.notice.isEmpty && !c.engaged { return single ? "Zum Start das Feld halten" : "In jedes Feld einen Finger legen" }
        if active { return (demo ? "Vorführung  ·  " : "") + "Takt \(c.score.barNumber(Int(c.time)))" }
        if !c.notice.isEmpty { return c.notice }
        if c.engaged { return "Zweiten Finger dazunehmen" }
        return single ? "Zum Start den Kreis halten" : "Zum Start beide Kreise halten"
    }
    var body: some View {
        GeometryReader { geo in
            let small = geo.size.height < 705
            VStack(spacing:small ? 6 : 12) {
                if c.trio.active { TrioNav(c:c) } else { BachNav(c:c) }
                VStack(spacing:5) {
                    Text(c.trio.active ? c.trio.step.title : (c.stage?.name ?? c.row.name)).font(.book(small ? 21 : 25,.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(status).font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.7).frame(height:small ? 30 : 36)
                }
                GeometryReader { bar in
                    Capsule().fill(.white.opacity(0.17)).overlay(alignment:.leading) {
                        Capsule().fill(Color.ivory).frame(width:bar.size.width*(active ? min(1,c.player.tick/Double(c.range.count)) : 0))
                    }
                }.frame(height:4).padding(.horizontal,18)
                HStack(spacing:10) {
                    ForEach(c.lanes.indices,id:\.self) { i in
                        let lane = c.lanes[i]
                        Text((single ? "" : i == 0 ? "Links · " : "Rechts · ") + c.row.voices[lane])
                            .font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.72)
                            .foregroundStyle(c.colour(lane).light).frame(maxWidth:.infinity)
                    }
                }.padding(.horizontal,16)
                ZStack {
                    HStack(spacing:10) {
                        ForEach(c.lanes.indices,id:\.self) { i in
                            BachLane(c:c,slot:i,scale:c.scale)
                        }
                    }.allowsHitTesting(false)
                    BachTouchSurface(c:c).id(c.boardID).allowsHitTesting(!demo)
                }.padding(.horizontal,16).frame(maxHeight:.infinity)
                    .sensoryFeedback(.selection,trigger:c.ready) { _, value in value }
                Text(c.boardAdvice)
                    .font(.system(size:small ? 13:15)).lineSpacing(2).multilineTextAlignment(.center)
                    .lineLimit(4).minimumScaleFactor(0.75).padding(.horizontal,20)
                HStack(spacing:9) {
                    if c.stage == .model && c.modelPlayed && !demo {
                        Button { c.next() } label: {
                            Label("Selbst führen",systemImage:"arrow.right").frame(maxWidth:.infinity,minHeight:44).background(.white.opacity(0.17),in:Capsule())
                        }.accessibilityIdentifier("bach.next")
                    }
                    if c.stage == .transfer || (c.aid == .transfer && !demo) {
                        Text(c.trio.active ? "Nach Gehör" : (c.isRepeat ? "Wiederholung" : "Neue Hörstelle")).font(.subheadline)
                    } else {
                    Button { c.play(.demo) } label: {
                        Label(demo ? "Stopp" : "Vormachen",systemImage:demo ? "stop.fill":"play.fill")
                            .frame(maxWidth:.infinity,minHeight:44).background(.white.opacity(0.13),in:Capsule())
                    }.disabled(c.engaged).accessibilityIdentifier("bach.demo")
                    }
                    if !c.trio.active && c.stage == nil && c.daily.isEmpty {
                    Button { choosing = true } label: {
                        Label(c.barText(c.range),systemImage:"slider.horizontal.3")
                            .frame(maxWidth:.infinity,minHeight:44).background(.white.opacity(0.13),in:Capsule())
                    }.disabled(active || c.engaged).accessibilityIdentifier("bach.passage")
                    } else if c.stage != .model {
                        Text(c.trio.active ? c.trio.bars:c.lessonPosition).font(.caption).frame(maxWidth:.infinity,minHeight:44)
                    }
                }.font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.72).padding(.horizontal,16)
                HStack {
                    if c.trio.active { Label(c.aid.rawValue,systemImage:c.aid.symbol).frame(maxWidth:.infinity,minHeight:44) }
                    else if c.stage == .model {
                        Text("1 · Vormachen").frame(maxWidth:.infinity)
                    } else if c.stage != nil {
                        Label("\(c.aid.number) · "+c.aid.rawValue,systemImage:c.aid.symbol).frame(maxWidth:.infinity,minHeight:38)
                    } else {
                        Menu {
                            ForEach(Aid.allCases,id:\.self) { a in
                                Button { c.switchAid(a) } label: {
                                    Label("\(a.number) · "+a.rawValue,systemImage:c.aid == a ? "checkmark":a.symbol)
                                }.disabled(a == .transfer && c.transferSpan == nil)
                            }
                        } label: {
                            Label(c.aid.rawValue,systemImage:c.aid.symbol).frame(maxWidth:.infinity,minHeight:38)
                        }.disabled(c.engaged || demo).accessibilityIdentifier("bach.aid")
                    }
                    if c.trio.active {
                        Menu {
                            ForEach([0.65,0.8,1.0],id:\.self) { rate in
                                Button("\(Int(rate*100)) %") { c.rate=rate }
                            }
                        } label: {
                            Label("\(Int(c.rate*100)) %",systemImage:"metronome").frame(maxWidth:.infinity,minHeight:44)
                        }.disabled(c.engaged || demo)
                    } else if c.aid.independent || c.stage == .model {
                        SoundChoice(c:c,blind:c.aid.independent).frame(maxWidth:.infinity)
                    } else {
                    Menu {
                        Button("Alle gleich laut") { c.emphasis = nil }
                        ForEach(c.lanes,id:\.self) { i in
                            Button(c.row.voices[i]) { c.emphasis = i }
                        }
                    } label: {
                        Label(c.emphasis.map { c.row.voices[$0] } ?? "Alle gleich laut",systemImage:"speaker.wave.2")
                            .frame(maxWidth:.infinity,minHeight:38)
                    }.disabled(c.engaged)
                    }
                }.font(.subheadline).lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal,16)
            }.buttonStyle(.plain).padding(.bottom,5).frame(width:geo.size.width,height:geo.size.height)
        }.foregroundStyle(Color.ivory).background { if c.trio.active { TrioBackdrop().ignoresSafeArea() } else { Velvet().ignoresSafeArea() } }
        .sheet(isPresented:$choosing) { BachPassage(c:c).preferredColorScheme(.light) }
    }
}

private struct BachLane: View {
    let c: BachCourse
    let slot: Int
    let scale: ClosedRange<Int>
    var body: some View {
        let lane = c.lanes.indices.contains(slot) ? c.lanes[slot] : 0
        let color = c.colour(lane).light
        let now = Int(c.time)
        let active = c.audio == .demo || c.audio == .motion
        let notes = c.score.parts[lane]
        let note = active ? notes.first { $0.s <= now && $0.end > now } : notes.first { $0.end > c.range.lowerBound }
        let visible = c.releaseOpacity > 0
        let fingertip = c.fingers[slot]
        GeometryReader { geo in
            let h = geo.size.height
            let x = geo.size.width/2
            ZStack {
                RoundedRectangle(cornerRadius:23).fill(color.opacity(0.09))
                RoundedRectangle(cornerRadius:23).strokeBorder(color.opacity(0.35))
                ForEach(1...7,id:\.self) { n in
                    Capsule().fill(color.opacity(n == 4 ? 0.28 : 0.12)).frame(width:geo.size.width-30,height:1)
                        .position(x:x,y:h*Double(n)/8)
                }
                if let note, visible {
                    Group {
                    let y = h*Double(scale.upperBound-note.m)/Double(scale.upperBound-scale.lowerBound)
                    Capsule().fill(color.opacity(0.64)).frame(width:geo.size.width-24,height:2)
                        .position(x:x,y:y)
                    Circle().fill(color.opacity(0.18)).overlay(Circle().strokeBorder(color,lineWidth:2))
                        .frame(width:48,height:48).position(x:x,y:y)
                        .animation(.linear(duration:0.115),value:note.m)
                    }.opacity(c.releaseOpacity)
                } else if visible {
                    Text("Pause").font(.subheadline.bold()).foregroundStyle(color).opacity(c.releaseOpacity)
                }
                if let fingertip {
                    Circle().fill(color).frame(width:31,height:31).shadow(color:color.opacity(0.5),radius:12)
                        .position(x:x,y:h*(1-fingertip))
                }
            }.clipShape(RoundedRectangle(cornerRadius:23))
        }
    }
}

private struct BachPassage: View {
    let c: BachCourse
    @Environment(\.dismiss) var dismiss
    @State private var span: Range<Int>
    @State private var voices: [Int]
    init(c:BachCourse) {
        self.c = c
        _span = State(initialValue:c.range)
        _voices = State(initialValue:c.lanes)
    }
    var needed: Int { c.mode == .follow ? 1 : 2 }
    var first: Int { c.score.barNumber(span.lowerBound) }
    var last: Int { c.score.barNumber(span.upperBound-1) }
    var available: [Int] {
        c.score.parts.indices.filter { v in c.score.parts[v].contains { $0.end > span.lowerBound && $0.s < span.upperBound } }
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Ausschnitt") {
                    Button("Hörstelle der Lektion") { span = c.row.motion; voices = needed == 1 ? [c.row.hand[1]] : c.row.hand }
                    Button("Ganzes Stück · \(c.score.nBars) Takte") { span = 0..<c.score.end }
                    Picker("Von Takt",selection:Binding(get:{first},set:{ n in
                        span = c.score.barStart(n)..<c.score.barStart(max(n,last)+1)
                    })) { ForEach(1...c.score.nBars,id:\.self) { Text("\($0)") } }
                    Picker("Bis Takt",selection:Binding(get:{last},set:{ n in
                        span = c.score.barStart(first)..<c.score.barStart(n+1)
                    })) { ForEach(first...c.score.nBars,id:\.self) { Text("\($0)") } }
                }
                Section {
                    ForEach(c.row.voices.indices,id:\.self) { i in
                        Button {
                            if needed == 1 { voices = [i] }
                            else if voices.contains(i) { voices.removeAll { $0 == i } }
                            else { voices = Array((voices + [i]).suffix(needed)) }
                        } label: {
                            HStack {
                                Text(c.row.voices[i])
                                Spacer()
                                if !available.contains(i) { Text("Pause").font(.caption) }
                                else if voices.contains(i) { Image(systemName:"checkmark.circle.fill") }
                            }
                        }.disabled(!available.contains(i))
                    }
                } header: { Text(needed == 1 ? "Eine Stimme" : "Zwei Stimmen") }
                footer: { Text("Du hörst im Ausschnitt immer alle Stimmen. Bei Conduct gehört das linke Feld zur tieferen Stimme.") }
            }.navigationTitle("Takte und Stimmen").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Abbrechen") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Üben") { c.select(span:span,voices:voices); dismiss() }
                            .disabled(voices.count != needed || !voices.allSatisfy(available.contains))
                    }
                }
        }
        .onChange(of:span) { _,_ in voices = voices.filter(available.contains) }
    }
}
