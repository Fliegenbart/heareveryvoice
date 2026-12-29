import SwiftUI

struct StaffView: View {
    let model: Rehearsal

    var body: some View {
        let score = model.displayScore
        let tick = model.tick
        let focus = model.mode == .solo || model.live || model.report != nil
        let mistakes: Set<Int> = Set(model.report?.wrong.map { $0.n.s } ?? [])
        let names: String = score[model.voice].map { Note.name($0.m) }.joined(separator: ", ")
        let description: String = "Score. \(score.span.label). \(model.voice.name) notes. \(names)"
        return Canvas { (context: inout GraphicsContext, size: CGSize) in
            self.render(&context, size, score, tick, focus, mistakes)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(description))
    }

    private func render(_ context: inout GraphicsContext, _ size: CGSize, _ score: PracticeScore,
                        _ tick: Double?, _ focus: Bool, _ mistakes: Set<Int>) {
            let row: Double = min(7.7, Double(size.height) / 31)
            let left = row * 8 + 5, right = size.width - 3
            func x(_ t: Double) -> Double { left + t / Double(score.span.ticks) * (right - left) }
            func y(_ p: Int) -> Double { size.height * 0.53 - Double(p) * row }
            func stroke(_ a: CGPoint, _ b: CGPoint, _ colour: Color, _ weight: Double = 0.8) {
                var path = Path()
                path.move(to: a); path.addLine(to: b)
                context.stroke(path, with: .color(colour), lineWidth: weight)
            }
            func symbol(_ path: Path, _ x: Double, _ y: Double, _ factor: Double = 1) {
                let scale = row * 0.008 * factor
                let t = CGAffineTransform(a: scale, b: 0, c: 0, d: -scale, tx: x, ty: y)
                context.fill(path.applying(t), with: .color(.ivory))
            }
            let pale = Color.ivory.opacity(0.39)
            for p in [-10,-8,-6,-4,-2,2,4,6,8,10] {
                stroke(.init(x: 0, y: y(p)), .init(x: size.width, y: y(p)), pale)
            }
            for pos in [0, size.width] {
                stroke(.init(x: pos, y: y(10)), .init(x: pos, y: y(-10)), pale, 1)
            }
            symbol(Clefs.g, 3, y(4))
            symbol(Clefs.f, 3, y(-4))
            for p in [10,-4] { symbol(Clefs.s, row * 5.85, y(p), 0.83) }
            for no in score.span.bars {
                let origin = max(0, 48 + (no - 1) * 144 - score.span.start)
                let xpos = x(Double(origin))
                if origin > 0 {
                    stroke(.init(x: xpos, y: y(10)), .init(x: xpos, y: y(-10)), .ivory.opacity(0.3))
                }
                let font = Font.system(size: 12, weight: .semibold).monospacedDigit()
                let label = Text(String(no)).font(font).foregroundStyle(Color.ivory.opacity(0.80))
                context.draw(label, at: CGPoint(x: xpos + 3, y: y(13)), anchor: .leading)
            }
            let order = Voice.allCases.filter { $0 != model.voice } + [model.voice]
            for v in order {
                let own = v == model.voice
                let opacity = own ? 1 : (focus ? 0.28 : 0.84)
                let colour = v.light.opacity(opacity)
                let height = row * (own ? 1.65 : 1.30)
                var last: CGPoint?
                for note in score[v] {
                    let x1 = x(Double(note.s)) + 1.3, x2 = x(Double(note.end)) - 1.3, mid = y(note.p)
                    let width = max(2, x2 - x1)
                    if note.p == 0 { stroke(.init(x: x1 - 2, y: mid), .init(x: x2 + 2, y: mid), pale) }
                    if let last {
                        stroke(last, .init(x: x1 + min(3, width / 2), y: mid), colour, 1.4)
                    }
                    last = .init(x: x2 - min(3, width / 2), y: mid)
                    let rect = CGRect(x: x1, y: mid - height / 2, width: width, height: height)
                    let path = Path(roundedRect: rect, cornerRadius: min(height, width) / 2)
                    if let tick, tick >= Double(note.s), tick < Double(note.end), own || !focus {
                        context.stroke(path, with: .color(.ivory), lineWidth: 3.8)
                    }
                    if own && mistakes.contains(note.s) {
                        context.fill(path, with: .color(Color(hex: 0x580C21)))
                        context.stroke(path, with: .color(colour), lineWidth: 1.8)
                    } else {
                        context.fill(path, with: .color(colour))
                    }
                    if note.natural { symbol(Clefs.n, x1, mid - row * 2.45, 0.75) }
                }
            }
            if let tick {
                let pos = x(min(Double(score.span.ticks), max(0, tick)))
                stroke(.init(x: pos, y: y(11)), .init(x: pos, y: y(-12)), .ivory, 1.6)
                let head = CGRect(x: pos - 3.3, y: y(11) - 3.0, width: 6.6, height: 6.6)
                context.fill(Path(ellipseIn: head), with: .color(Color.ivory))
            }
    }
}

struct PracticeStage: View {
    let model: Rehearsal
    let height: Double
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    model.stop()
                    model.clearFeedback()
                    withAnimation(.easeOut(duration: 0.2)) { model.inside = false }
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: "chevron.left").font(.system(size: 16, weight: .medium))
                        Circle().fill(model.voice.light).frame(width: 9)
                        Text(model.voice.name).font(.system(.body, weight: .semibold))
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }.accessibilityLabel("Change voice, currently " + model.voice.name)
                Spacer()
                Button { model.panel = .sound } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "metronome")
                        Text("\(model.bpm) bpm").monospacedDigit()
                    }.font(.system(.subheadline, weight: .medium)).padding(.horizontal, 12).frame(height: 34)
                        .background(.white.opacity(0.11), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.16))).frame(height: 44)
                }.accessibilityLabel("Tempo and audio, \(model.bpm) beats per minute")
            }.padding(.top, 5).padding(.bottom, height > 360 ? 17 : 6)
            Text("J. S. BACH   ·   BWV 269").font(.system(size: 12, weight: .semibold)).tracking(1.7)
                .foregroundStyle(Color.ivory.opacity(0.8))
            Text("Aus meines Herzens Grunde").font(.book(27, .medium)).tracking(-0.9)
                .minimumScaleFactor(0.7).lineLimit(1).padding(.top, 5).accessibilityAddTraits(.isHeader)
            StaffView(model: model).padding(.top, 3)
            HStack {
                ForEach(Voice.allCases) { v in
                    if v != .soprano { Spacer(minLength: 4) }
                    HStack(spacing: 5) {
                        Circle().fill(v.light).frame(width: 8)
                        Text(v.name).font(.system(size: 13, weight: model.voice == v ? .bold : .regular))
                    }
                    .opacity(model.voice == v || model.mode == .choir || model.whole ? 1 : 0.76)
                }
            }.padding(.bottom, 25).padding(.top, 4)
        }.buttonStyle(.plain).foregroundStyle(Color.ivory)
            .padding(.horizontal, 22).frame(maxWidth: 620).frame(height: height)
    }
}
