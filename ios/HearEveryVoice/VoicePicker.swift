import SwiftUI

struct VoicePicker: View {
    let model: Rehearsal
    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let top = min(320, max(165, h * 0.315))
            let row = max(68, min(91, (h - top - 205) / 4))
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Mark()
                            Text("Hear Every Voice").font(.book(23, .semibold)).tracking(-0.65)
                            Spacer()
                            Button { model.panel = .information } label: { GlassCircle("info") }
                                .accessibilityLabel("About Hear Every Voice")
                        }.foregroundStyle(Color.ivory).padding(.leading, 25).padding(.trailing, 17).padding(.top, 8)
                        Tapestry(highlighted: model.mode == .preview ? model.voice : nil)
                            .padding(.top, 2).padding(.bottom, 12)
                    }.frame(height: top)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Choose your voice").font(.book(34, .semibold)).tracking(-1.1)
                            .minimumScaleFactor(0.82).lineLimit(1).accessibilityAddTraits(.isHeader)
                        Text("Tap play to hear each part of the chorale.")
                            .foregroundStyle(Color.muted).font(.subheadline).padding(.top, 7)
                        VStack(spacing: 0) {
                            ForEach(Voice.allCases) { v in
                                VoiceRow(model: model, voice: v).frame(minHeight: row)
                                if v != .bass { Rectangle().fill(Color.line).frame(height: 1) }
                            }
                        }.padding(.top, 14)
                        Spacer(minLength: 18)
                        Button {
                            model.show(model.phrase)
                            withAnimation(.easeOut(duration: 0.22)) { model.inside = true }
                        } label: {
                            HStack(spacing: 12) { Text("Start practice"); Image(systemName: "arrow.right") }
                        }.buttonStyle(Filled()).accessibilityIdentifier("begin")
                    }
                    .padding(.horizontal, 24).padding(.top, 26).padding(.bottom, 14)
                    .frame(maxWidth: 570).frame(maxWidth: .infinity, minHeight: max(0, h - top))
                    .background(Color.paper, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
                }
            }.scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
                .background(alignment: .top) {
                    VStack(spacing: 0) {
                        Velvet().frame(height: top + geo.safeAreaInsets.top + 60)
                        Color.paper
                    }.ignoresSafeArea()
                }
        }
    }
}

private struct VoiceRow: View {
    let model: Rehearsal
    let voice: Voice
    var selected: Bool { voice == model.voice }
    var sounding: Bool { selected && model.mode == .preview }
    var range: String {
        let pitches = model.full[voice].map(\.m)
        return Note.name(pitches.min() ?? 60) + " – " + Note.name(pitches.max() ?? 60)
    }
    var body: some View {
        HStack(spacing: 14) {
            Button { model.preview(voice) } label: {
                Image(systemName: sounding ? "stop.fill" : "play.fill")
                    .font(.system(size: 16)).offset(x: sounding ? 0 : 1)
                    .frame(width: 46, height: 46)
                    .foregroundStyle(sounding ? .white : voice.dark)
                    .background(sounding ? voice.dark : voice.tint, in: Circle())
            }.accessibilityLabel((sounding ? "Stop " : "Preview ") + voice.name)
            Button { model.choose(voice) } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(voice.name).font(.book(22, .semibold)).tracking(-0.5)
                        Text(range).font(.system(.caption, weight: .medium)).foregroundStyle(Color.muted)
                    }
                    Spacer(minLength: 0)
                    MiniLine(notes: Array(model.full[voice].prefix(11)), voice: voice, active: sounding)
                        .frame(maxWidth: 98, minHeight: 34, maxHeight: 34).padding(.trailing, 8)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24, weight: selected ? .medium : .light))
                        .foregroundStyle(selected ? Color.wine : Color(hex: 0xCDBFB8))
                }.contentShape(Rectangle()).frame(minHeight: 60)
            }.accessibilityLabel(voice.name + ", " + range)
                .accessibilityAddTraits(selected ? .isSelected : [])
        }.buttonStyle(.plain)
    }
}

private struct MiniLine: View {
    let notes: [Note]
    let voice: Voice
    let active: Bool
    var body: some View {
        Canvas { context, size in
            let unit = size.width / Double(notes.last?.end ?? 1)
            let steps = notes.map(\.p)
            let centre = Double((steps.max() ?? 0) + (steps.min() ?? 0)) / 2
            let scale = min(4.5, (size.height - 4) / max(1, Double((steps.max() ?? 0) - (steps.min() ?? 0))))
            for n in notes {
                let x = Double(n.s) * unit, y = size.height / 2 - (Double(n.p) - centre) * scale
                let rect = CGRect(x: x, y: y - 1.65, width: max(2.4, Double(n.d) * unit - 1.5), height: 3.3)
                context.fill(Path(roundedRect: rect, cornerRadius: 1.65), with: .color(voice.dark.opacity(active ? 1 : 0.72)))
            }
        }.accessibilityHidden(true)
    }
}
