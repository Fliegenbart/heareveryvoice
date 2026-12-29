import SwiftUI

struct PracticeView: View {
    let model: Rehearsal
    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let top = min(445, max(320, h * 0.483))
            ScrollView {
                VStack(spacing: 0) {
                    PracticeStage(model: model, height: top)
                    VStack(alignment: .leading, spacing: 0) {
                        if model.live {
                            SingingView(model: model)
                        } else if model.finished {
                            finish
                        } else if let result = model.report {
                            Feedback(model: model, result: result)
                        } else if model.selfCheck {
                            review
                        } else if model.whole {
                            wholePlayback
                        } else {
                            controls
                        }
                    }
                    .padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 12)
                    .frame(maxWidth: 570).frame(maxWidth: .infinity, minHeight: max(0, h - top), alignment: .top)
                    .background(Color.paper, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
                }
            }.scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
                .background(alignment: .top) {
                    VStack(spacing: 0) {
                        Velvet().frame(height: top + geo.safeAreaInsets.top + 60)
                        Color.paper
                    }.ignoresSafeArea()
                }
        }
    }

    private var controls: some View {
        Group {
            HStack {
                Button { model.panel = .phrases } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(model.focus ? model.score.span.label : "Phrase \(model.phrase + 1) of 5")
                                .font(.book(28, .semibold)).tracking(-0.9)
                            Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).padding(.top, 4)
                        }
                        let detail = model.focus ? "Phrase \(model.phrase + 1)" : model.score.span.label
                        Text("\(detail)   ·   \(Int(model.score.span.seconds(model.bpm).rounded())) sec")
                            .font(.subheadline).foregroundStyle(Color.muted)
                    }
                }.accessibilityHint("Choose a phrase or a single bar")
                Spacer()
                if model.focus {
                    Button("Full phrase") { model.show(model.phrase) }
                        .font(.subheadline.bold()).foregroundStyle(Color.wine).frame(minHeight: 44)
                } else {
                    HStack(spacing: 7) {
                        step(-1)
                        step(1)
                    }
                }
            }.buttonStyle(.plain)
            ListenPair(model: model).padding(.top, 20)
            Spacer(minLength: 20)
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: "headphones").font(.body.weight(.medium)).padding(.top, 2)
                Text("Use headphones. You’ll hear your first note and two beats, then sing with the other parts.")
                    .font(.subheadline).fixedSize(horizontal: false, vertical: true).lineSpacing(2)
            }.foregroundStyle(Color.muted)
            Spacer(minLength: 19)
            PrimaryAction(title: "Sing my part", symbol: "mic.fill") { model.play(.sing) }
                .accessibilityIdentifier("sing")
            Button("Practise without a microphone") { model.play(.guide) }
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.wine)
                .frame(maxWidth: .infinity, minHeight: 48).accessibilityIdentifier("guide")
        }
    }

    private func step(_ delta: Int) -> some View {
        let index = model.phrase + delta
        let valid = Passage.phrases.indices.contains(index)
        return Button { model.show(index) } label: {
            Image(systemName: delta == 1 ? "chevron.right" : "chevron.left")
                .font(.system(size: 16, weight: .medium)).frame(width: 42, height: 42)
                .background(Color.mist, in: Circle()).frame(width: 44, height: 44)
        }.accessibilityLabel(delta == 1 ? "Next phrase" : "Previous phrase").opacity(valid ? 1 : 0.36).disabled(!valid)
    }
    private var review: some View {
        Group {
            Text("How did that feel?").font(.book(29, .semibold))
            Text("You practised without a microphone. Listen again to check your part.")
                .font(.body).foregroundStyle(Color.muted).padding(.top, 7)
            ListenPair(model: model).padding(.top, 20)
            Spacer(minLength: 20)
            PrimaryAction(title: model.focus ? "Back to full phrase" : model.nextLabel, symbol: "checkmark") { model.advance() }
            Button("Try again") { model.stop(); model.clearFeedback() }
                .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
        }
    }
    private var wholePlayback: some View {
        Group {
            Text("Full chorale").font(.book(29, .semibold))
            Text(model.displayScore.span.label).foregroundStyle(Color.muted).padding(.top, 6)
            let duration = model.full.span.seconds(model.bpm)
            ProgressView(value: max(0, min(1, model.time / duration))).padding(.top, 24)
            HStack {
                Text(clock(model.time))
                Spacer()
                Text(clock(duration))
            }.font(.caption.monospacedDigit()).foregroundStyle(Color.muted).padding(.top, 8)
            Spacer(minLength: 30)
            PrimaryAction(title: "Return to practice", symbol: "stop.fill") { model.stop() }
        }
    }
    private func clock(_ t: Double) -> String {
        String(format: "%d:%02d", max(0, Int(t)) / 60, max(0, Int(t)) % 60)
    }
    private var finish: some View {
        Group {
            Text("End of the chorale").font(.book(29, .semibold))
            Text("Hear the four voices together, or revisit a phrase at your own pace.")
                .foregroundStyle(Color.muted).padding(.top, 10)
            Spacer(minLength: 30)
            PrimaryAction(title: "Listen to the full chorale", symbol: "play.fill") { model.play(.whole) }
            Button("Start again") { model.show(0) }.font(.headline).frame(maxWidth: .infinity, minHeight: 52)
        }
    }
}

struct ListenPair: View {
    let model: Rehearsal
    var body: some View {
        HStack(spacing: 12) {
            playback(.choir, "All voices")
            playback(.solo, model.voice.name + " only")
        }
    }
    private func playback(_ mode: Mode, _ label: String) -> some View {
        let on = model.mode == mode
        return Button { model.play(mode) } label: {
            HStack(spacing: 9) {
                Image(systemName: on ? "stop.fill" : "play.fill").font(.system(size: 13))
                Text(on ? "Stop" : label).font(.system(.body, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(on ? Color.white : .wine)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(on ? Color.wine : Color.wine.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.wine.opacity(0.23)))
        }.buttonStyle(.plain).accessibilityLabel(on ? "Stop " + label : label)
    }
}

private struct SingingView: View {
    let model: Rehearsal
    var body: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            Text(model.mode == .sing ? "MICROPHONE" : "WITHOUT MICROPHONE")
                .font(.caption.bold()).tracking(1.7).foregroundStyle(Color.wine)
            Text(model.cue).font(.book(36, .semibold)).contentTransition(.numericText())
            if model.mode == .sing {
                HStack(spacing: 10) {
                    Image(systemName: "mic.fill").foregroundStyle(Color.wine)
                    ProgressView(value: max(0, min(1, model.level))).frame(width: 110)
                    Text(model.detected.map { Note.name($0) } ?? "–").monospacedDigit().frame(minWidth: 38)
                }.accessibilityLabel("Microphone level and current note")
            } else {
                Text("Keep going with the other three voices.").foregroundStyle(Color.muted).font(.subheadline)
            }
            Spacer(minLength: 18)
            PrimaryAction(title: "Stop", symbol: "stop.fill") { model.stop() }
        }.frame(maxWidth: .infinity)
    }
}

private struct Feedback: View {
    let model: Rehearsal
    let result: Report
    var detail: String {
        if result.hits == result.total { return "You held your line throughout. Try the next passage when you’re ready." }
        let hint: String
        if let n = result.drift, let v = Voice(rawValue: n) {
            hint = "Some notes matched the \(v.name.lowercased()) part. "
        } else if result.silent > 0 {
            hint = "We couldn’t hear every note clearly. "
        } else { hint = "" }
        return hint + "The hollow notes show where to practise."
    }
    var body: some View {
        Group {
            if model.example {
                Text("SAMPLE FEEDBACK  ·  NOT SAVED").font(.caption.bold()).tracking(1).foregroundStyle(Color.wine).padding(.bottom, 4)
            }
            Text("\(result.hits) of \(result.total) notes held").font(.book(29, .semibold)).tracking(-0.6)
            Text(detail).font(.subheadline).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            ListenPair(model: model).padding(.top, 16)
            Spacer(minLength: 16)
            if let bar = result.practiceBar(in: model.score.span), !model.focus {
                PrimaryAction(title: "Practise bar \(bar)", symbol: "repeat") { model.show(model.phrase, bar: bar) }
            } else if model.focus && result.hits != result.total {
                PrimaryAction(title: "Sing this bar again", symbol: "mic.fill") { model.play(.sing) }
            } else {
                PrimaryAction(title: model.focus ? "Back to full phrase" : model.nextLabel, symbol: "arrow.right") { model.advance() }
            }
            HStack {
                Button(model.example ? "End sample" : "Try again") { model.stop(); model.clearFeedback() }
                Spacer()
                if result.hits != result.total {
                    Button(model.focus ? "Full phrase" : model.nextLabel) { model.advance() }
                }
            }.font(.subheadline.weight(.semibold)).frame(minHeight: 48)
        }
    }
}
