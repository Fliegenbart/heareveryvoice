import SwiftUI
import UIKit

private final class BlindPadView: UIView {
    var report: (([Int:Double]) -> Void)?
    private var owners = [ObjectIdentifier:Int]()
    private var positions = [Int:Double]()

    override init(frame: CGRect) {
        super.init(frame:frame)
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityIdentifier = "exam.pad"
        accessibilityLabel = "Zwei Finger. Links Bass, rechts Oberstimme"
        accessibilityTraits = [.allowsDirectInteraction]
    }
    required init?(coder: NSCoder) { nil }

    private func read(_ touches: Set<UITouch>, begin: Bool = false, finish: Bool = false) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            let p = touch.location(in:self)
            if begin {
                let lane = p.x < bounds.midX ? 0 : 1
                if !owners.values.contains(lane) { owners[id] = lane }
            }
            guard let lane = owners[id] else { continue }
            if finish {
                owners[id] = nil
                positions[lane] = nil
            } else {
                positions[lane] = min(1,max(0,1-p.y/max(bounds.height,1)))
            }
        }
        report?(positions)
    }
    override func touchesBegan(_ t: Set<UITouch>,with event: UIEvent?) { read(t,begin:true) }
    override func touchesMoved(_ t: Set<UITouch>,with event: UIEvent?) { read(t) }
    override func touchesEnded(_ t: Set<UITouch>,with event: UIEvent?) { read(t,finish:true) }
    override func touchesCancelled(_ t: Set<UITouch>,with event: UIEvent?) { read(t,finish:true) }
}

private struct TouchField: UIViewRepresentable {
    let report: ([Int:Double]) -> Void
    func makeUIView(context: Context) -> BlindPadView {
        let v = BlindPadView(frame:.zero)
        v.report = report
        return v
    }
    func updateUIView(_ uiView: BlindPadView, context: Context) { uiView.report = report }
}

struct ExamPad: View {
    let s: ExamSession
    var body: some View {
        VStack(spacing:16) {
            ExamTag("Conduct Blind")
            Text(s.phase == .pad ? "Beide Finger auflegen" : "Hör die Mitte mit")
                .font(.book(26,.semibold)).multilineTextAlignment(.center)
            Text("Links Bass, rechts oben. Bis zum Ende mitgehen.")
                .font(.subheadline).foregroundStyle(Color.muted).multilineTextAlignment(.center)
            GeometryReader { geo in
                HStack(spacing:2) {
                    ForEach(0..<2,id:\.self) { i in
                        ZStack {
                            Color.testTeal
                            VStack {
                                Text(i == 0 ? "BASS" : "OBEN").font(.caption.bold()).tracking(2).padding(.top,22)
                                Spacer()
                                Image(systemName:"arrow.up.and.down").font(.title2).opacity(0.5).padding(.bottom,19)
                            }
                            Circle().strokeBorder(lineWidth:2).frame(width:58,height:58)
                                .background(Circle().fill(.white.opacity(s.hands[i] == nil ? 0 : 0.18)))
                                .offset(y:geo.size.height * (0.5-(s.hands[i] ?? 0.5)))
                        }.foregroundStyle(i == 0 ? Voice.tenor.light : Voice.soprano.light)
                    }
                }.accessibilityHidden(true)
                TouchField(report:s.fingers)
            }.clipShape(RoundedRectangle(cornerRadius:26))
        }.padding(20)
    }
}
