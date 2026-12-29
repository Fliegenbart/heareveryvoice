import SwiftUI
import UIKit

// The first touch in each half keeps its lane for the entire gesture, even if
// the fingertips drift across the centre line. Extras never replace a finger.
struct HandOwners<ID:Hashable> {
    private var owners: [ID:Int] = [:]
    mutating func begin(_ id:ID, right:Bool) -> Int? {
        let lane = right ? 0 : 1
        guard owners[id] == nil, !owners.values.contains(lane) else { return nil }
        owners[id] = lane
        return lane
    }
    func lane(_ id:ID) -> Int? { owners[id] }
    mutating func end(_ id:ID) -> Int? { owners.removeValue(forKey:id) }
}

final class TouchBoard: UIView {
    weak var studio: Studio?
    private var ids = HandOwners<ObjectIdentifier>()
    override init(frame: CGRect) {
        super.init(frame:frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityLabel = "Conduct. Hold one finger in each half."
        accessibilityIdentifier = "conductor.board"
        accessibilityTraits = [.allowsDirectInteraction]
    }
    required init?(coder: NSCoder) { nil }
    private func height(_ t:UITouch) -> Double {
        max(0,min(1,1-t.location(in:self).y/max(1,bounds.height)))
    }
    override func touchesBegan(_ touches:Set<UITouch>, with event:UIEvent?) {
        for t in touches {
            if let lane = ids.begin(ObjectIdentifier(t),right:t.location(in:self).x>=bounds.midX) {
                studio?.down(lane,height(t))
            }
        }
    }
    override func touchesMoved(_ touches:Set<UITouch>, with event:UIEvent?) {
        for t in touches {
            if let lane = ids.lane(ObjectIdentifier(t)) { studio?.move(lane,height(t)) }
        }
    }
    override func touchesEnded(_ touches:Set<UITouch>, with event:UIEvent?) {
        for t in touches {
            if let lane = ids.end(ObjectIdentifier(t)) { studio?.lift(lane) }
        }
    }
    override func touchesCancelled(_ touches:Set<UITouch>, with event:UIEvent?) {
        for t in touches { _ = ids.end(ObjectIdentifier(t)) }
        studio?.interrupt()
    }
}

private struct TouchSurface: UIViewRepresentable {
    let model: Studio
    func makeUIView(context:Context) -> TouchBoard {
        let v = TouchBoard(frame:.zero)
        v.studio = model
        return v
    }
    func updateUIView(_ uiView:TouchBoard, context:Context) { uiView.studio = model }
}

struct ConductRoom: View {
    let studio: Studio
    private var demo: Bool { studio.audio == .guide }
    private var study: Study { demo ? Studio.demo : studio.study }
    private var playing: Bool { studio.audio == .conduct || demo }
    private var status: String {
        if demo { return "Watch the two voices" }
        if studio.ready { return "Hold steady…" }
        if playing { return "Beat \(min(study.steps,Int(studio.beat)+1)) of \(study.steps)" }
        if !studio.notice.isEmpty { return studio.notice }
        if studio.engaged { return "Add your other finger" }
        return "Hold both circles to start"
    }
    var body: some View {
        GeometryReader { geo in
            let small = geo.size.height<670
            VStack(spacing:small ? 7 : 12) {
                StudioTop(studio:studio)
                Text(status).font(.book(small ? 21 : 26,.semibold)).tracking(-0.4)
                    .lineLimit(2).minimumScaleFactor(0.64).multilineTextAlignment(.center)
                    .frame(height:small ? 34 : 51)
                HStack(spacing:7) {
                    ForEach(0..<study.steps,id:\.self) { i in
                        Capsule().fill(Color.ivory.opacity(playing && Double(i)<=studio.beat ? 1:0.21)).frame(height:4)
                    }
                }.padding(.horizontal,16)
                HStack(spacing:10) {
                    handTitle(1)
                    handTitle(0)
                }
                ZStack {
                    HStack(spacing:10) {
                        hand(1)
                        hand(0)
                    }.allowsHitTesting(false)
                    TouchSurface(model:studio).allowsHitTesting(!demo)
                }.frame(maxHeight:.infinity)
                .sensoryFeedback(.selection,trigger:studio.ready) { _, value in value }
                Text(demo ? "The circles show a sample. Your turn will have different notes." :
                        (studio.longer ? "Slide up or down with each voice. Stay still on a held note." :
                        "Slide up for higher notes and down for lower ones. Keep both fingers on the screen."))
                    .font(.system(size:small ? 13:15)).multilineTextAlignment(.center)
                    .lineLimit(3).minimumScaleFactor(0.78).padding(.horizontal,4)
                HStack(spacing:10) {
                    Button { studio.play(.guide) } label: {
                        Label(demo ? "Stop demo":"Watch demo",systemImage:demo ? "stop.fill":"play.fill")
                            .frame(maxWidth:.infinity,minHeight:44).background(.white.opacity(0.13),in:Capsule())
                    }.disabled(!demo && (studio.active || studio.engaged)).accessibilityLabel(demo ? "Stop demo":"Watch demo")
                    Menu {
                        Button("5 beats · Slow") { studio.changeLength(false) }
                        Button("7 beats · With holds") { studio.changeLength(true) }
                        Button(studio.separated ? "Use one central sound":"Separate the voices") { studio.toggleSound() }
                        Button("New phrase") { studio.next() }
                    } label: {
                        Label("\(study.steps) beats",systemImage:"slider.horizontal.3")
                            .frame(maxWidth:.infinity,minHeight:44).background(.white.opacity(0.13),in:Capsule())
                    }.disabled(studio.engaged || studio.active).accessibilityLabel("Conduct settings")
                }.font(.subheadline.weight(.semibold)).buttonStyle(.plain)
                Text((studio.practice ? "Practice · " : "") + (studio.separated ? "Split sound" : "Centred sound") + "   ·   \(Int(study.tempo)) bpm")
                    .font(.caption).opacity(0.85)
            }
            .padding(.horizontal,18).padding(.top,3).padding(.bottom,9)
            .frame(width:geo.size.width,height:geo.size.height)
        }.foregroundStyle(Color.ivory).background(Velvet().ignoresSafeArea())
    }
    private func handTitle(_ i: Int) -> some View {
        Text(i==1 ? "Left  ·  Lower":"Right  ·  Upper").font(.subheadline.weight(.semibold))
            .foregroundStyle(i==1 ? Voice.tenor.light : Voice.soprano.light)
            .frame(maxWidth:.infinity)
    }
    private func hand(_ i:Int) -> some View {
        let tone = i==1 ? Voice.tenor.light : Voice.soprano.light
        let live = studio.contact[i] != nil || demo
        let height = demo ? example(i) : (studio.contact[i] ?? 0.5)
        return GeometryReader { geo in
            let y = max(28,min(geo.size.height-28,geo.size.height*(1-height)))
            ZStack {
                RoundedRectangle(cornerRadius:27).fill(.black.opacity(0.16))
                    .overlay(RoundedRectangle(cornerRadius:27).stroke(tone.opacity(live ? 0.82:0.30),lineWidth:1.2))
                VStack {
                    Image(systemName:"chevron.up")
                    Spacer()
                    Image(systemName:"chevron.down")
                }.font(.headline.weight(.semibold)).foregroundStyle(tone.opacity(0.8)).padding(.vertical,14)
                Canvas { ctx,s in
                    for j in -2...2 {
                        let mid = s.height*(0.5+Double(j)*0.15)
                        var rule = Path()
                        rule.move(to:.init(x:13,y:mid));rule.addLine(to:.init(x:s.width-13,y:mid))
                        ctx.stroke(rule,with:.color(tone.opacity(j==0 ? 0.42:0.18)),style:StrokeStyle(lineWidth:1,dash:[3,5]))
                    }
                    if studio.audio == .conduct {
                        let now = studio.beat
                        var path = Path()
                        for k in 0...40 {
                            let t = now-Double(40-k)/40*1.6
                            let h = studio.traces[i].height(at:max(0,t))
                            let p = CGPoint(x:s.width*0.5-Double(40-k)*s.width/100,y:(1-h)*s.height)
                            if k==0 { path.move(to:p) } else { path.addLine(to:p) }
                        }
                        ctx.stroke(path,with:.color(tone.opacity(0.65)),lineWidth:2)
                    }
                }
                Circle().fill(tone.opacity(live ? 0.22:0.10)).frame(width:85,height:85)
                    .overlay(Circle().stroke(tone.opacity(0.38),lineWidth:1))
                    .overlay(Circle().fill(tone.opacity(live ? 1:0.15)).frame(width:54,height:54)
                        .overlay(Circle().stroke(tone,lineWidth:2)))
                    .overlay {
                        if !live { Image(systemName:"hand.point.up.left.fill").font(.title2).foregroundStyle(tone) }
                    }.position(x:geo.size.width/2,y:y)
            }
        }
    }
    private func example(_ i:Int) -> Double {
        let line = study.lines[i]
        let index = min(line.count-1,Int(studio.beat))
        let prev = line[max(0,index-1)]
        let blend = min(1,max(0,(studio.beat-Double(index))*2.5))
        return 0.5+(Double(prev)+blend*Double(line[index]-prev))*0.15
    }
}
