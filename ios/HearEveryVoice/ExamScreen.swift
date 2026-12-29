import SwiftUI
import AVFoundation

struct ExamInvitation: View {
    let course: BachCourse
    @State private var test: ExamSession?
    @State private var failed = false
    var body: some View {
        Button {
            course.stop()
            do {
                test = try ExamSession(course:course)
            } catch { failed = true }
        } label: {
            HStack(spacing:13) {
                Image(systemName:"ear").font(.title2).foregroundStyle(Color.ivory)
                    .frame(width:44,height:44).background(.white.opacity(0.13),in:Circle())
                VStack(alignment:.leading,spacing:4) {
                    Text("Hörtest").font(.book(22,.semibold))
                    Text("Unbekannter Bach · 3 Stimmen").font(.subheadline)
                }
                Spacer(minLength:0)
                Image(systemName:"arrow.up.right").font(.headline)
            }.foregroundStyle(Color.ivory).multilineTextAlignment(.leading).padding(15)
                .background(Color.testTeal,in:RoundedRectangle(cornerRadius:21))
        }.buttonStyle(.plain).accessibilityIdentifier("exam.open")
        .fullScreenCover(item:$test) { item in ExamScreen(s:item) }
        .alert("Hörtest nicht verfügbar",isPresented:$failed) {
            Button("OK") {}
        } message: { Text("Die Musik oder der Hörverlauf konnte nicht geladen werden. Deine Daten bleiben erhalten.") }
    }
}

extension Color {
    static let testTeal = Color(hex:0x154C4D)
}

struct ExamAction: View {
    let title: String, icon: String, id: String
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled
    init(_ title: String, _ icon: String, _ id: String, _ action: @escaping () -> Void) {
        self.title = title; self.icon = icon; self.id = id; self.action = action
    }
    var body: some View {
        Button(action:action) {
            Label(title,systemImage:icon).font(.headline)
                .frame(maxWidth:.infinity,minHeight:54)
                .foregroundStyle(.white).background(enabled ? Color.wine : Color.muted.opacity(0.45),in:Capsule())
        }.buttonStyle(.plain).accessibilityIdentifier("exam."+id)
    }
}

struct ExamTag: View {
    let value: String
    init(_ value: String) { self.value = value }
    var body: some View {
        Text(value.uppercased()).font(.caption2.weight(.bold)).tracking(1.35).foregroundStyle(Color.wine)
    }
}

extension View {
    func earCard() -> some View {
        padding(16).frame(maxWidth:.infinity,alignment:.leading)
            .background(.white.opacity(0.76),in:RoundedRectangle(cornerRadius:20))
            .overlay(RoundedRectangle(cornerRadius:20).strokeBorder(Color.line))
    }
}

// Decorative lines are independent of score, tempo, playhead and the correct answer.
private struct ExamSeal: View {
    var body: some View {
        Canvas { context,size in
            let w = size.width, h = size.height
            for lane in 0..<3 {
                let colour = Voice.allCases[lane].light
                for i in -5...5 {
                    var path = Path()
                    for k in 0...100 {
                        let u = CGFloat(k)/100
                        let phase = Double(lane)*2.094 + Double(i)*0.064
                        let h1 = sin(Double(u)*7.5+phase)
                        let y = h*(0.5+0.36*h1)
                        let p = CGPoint(x:w*u,y:y)
                        if k == 0 { path.move(to:p) } else { path.addLine(to:p) }
                    }
                    context.stroke(path,with:.color(colour.opacity(i == 0 ? 1 : 0.39)),lineWidth:i == 0 ? 1.8:0.65)
                }
            }
        }.accessibilityHidden(true)
    }
}

struct ExamScreen: View {
    let s: ExamSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @State private var confirm = false
    @State private var now = Date()
    private var title: String {
        if s.phase == .home { return "Hörtest" }
        if s.phase == .profile { return "Hörfortschritt" }
        return s.practice ? "Proberunde" : "Erstes Hören"
    }
    private func close() {
        if s.phase == .home { dismiss() }
        else if s.runningTest { confirm = true }
        else { s.leave() }
    }
    var body: some View {
        VStack(spacing:0) {
            HStack {
                Button(action:close) {
                    Image(systemName:s.phase == .home ? "xmark" : "chevron.left").font(.body.bold()).frame(width:44,height:44)
                }.accessibilityLabel("Zurück").accessibilityIdentifier("exam.back")
                Spacer()
                Text(title).font(.headline)
                Spacer()
                if s.phase == .home {
                    Button { s.notice = nil; s.phase = .profile } label: {
                        Image(systemName:"chart.bar").font(.headline).frame(width:44,height:44)
                    }.accessibilityLabel("Hörfortschritt").accessibilityIdentifier("exam.history")
                } else { Color.clear.frame(width:44,height:44) }
            }.foregroundStyle(Color.wine).padding(.horizontal,10).padding(.vertical,4)
            if let q = s.question, q.mode == .conduct, s.phase == .pad || s.phase == .listening {
                ExamPad(s:s)
            } else {
                ScrollView {
                    VStack(alignment:.leading,spacing:19) {
                        if let notice = s.notice {
                            Text(notice).font(.callout).foregroundStyle(Color.wine).earCard()
                        }
                        switch s.phase {
                        case .home: home
                        case .profile: ExamProfile(history:s.history)
                        default:
                            if let q = s.question {
                                switch s.phase {
                                case .intro: intro(q)
                                case .listening, .gap: listening(q)
                                case .answering: ExamAnswer(s:s,q:q)
                                case .result: ExamResult(s:s,q:q)
                                default: EmptyView()
                                }
                            }
                        }
                    }.frame(maxWidth:580,alignment:.leading).padding(.horizontal,20).padding(.vertical,14).padding(.bottom,24)
                }.id(s.phase)
            }
        }
        .background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink).tint(.wine)
        .preferredColorScheme(.light)
        .confirmationDialog("Wirklich abbrechen?",isPresented:$confirm,titleVisibility:.visible) {
            Button("Ohne Wertung beenden",role:.destructive) { s.leave() }
            Button("Zurück",role:.cancel) {}
        } message: { Text("Du hast die Stelle bereits gehört. Sie wird für die Messung nicht mehr verwendet.") }
        .onChange(of:s.player.tick) { _,_ in s.sample() }
        .onChange(of:s.phase) { _,_ in now = Date() }
        .onChange(of:scene) { _,p in
            now = Date()
            if p == .background || (p == .inactive && !s.requesting) { s.interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for:.NSCalendarDayChanged)) { _ in now = Date() }
        .onReceive(NotificationCenter.default.publisher(for:AVAudioSession.interruptionNotification)) { n in
            if (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue { s.interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for:AVAudioSession.routeChangeNotification)) { n in
            if (n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt) == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { s.interrupt() }
        }
        .onReceive(NotificationCenter.default.publisher(for:AVAudioSession.mediaServicesWereResetNotification)) { _ in s.interrupt() }
        .onDisappear { s.stop() }
    }

    @ViewBuilder private var home: some View {
        let h = s.history
        let available = h.available(now)
        let done = h.wave == 4
        VStack(alignment:.leading,spacing:12) {
            Text(done ? "VIER RUNDEN" : ExamHistory.labels[h.wave].uppercased()+"   ·   "+String(h.entries.count % 5)+"/5")
                .font(.caption.bold()).tracking(1.5).foregroundStyle(Voice.soprano.light)
            Text(done ? "Dein Rückblick" : (h.wave == 0 ? "Drei Stimmen.\nEinmal hören." : "Neuer Bach.\nGleiches Gehör?"))
                .font(.book(35,.semibold)).tracking(-0.9).fixedSize(horizontal:false,vertical:true)
            ExamSeal().frame(height:65).padding(.horizontal,-20)
            if available {
                Text("Als Nächstes · "+h.nextMode.rawValue).font(.subheadline.weight(.semibold))
            } else if let date = h.unlock(h.wave) {
                Text("Nächste Runde ab "+date.formatted(date:.long,time:.omitted)).font(.headline)
            } else {
                Text("Alle 20 Stellen wurden gehört. Du kannst im Andante weiterüben.").font(.callout)
            }
        }.foregroundStyle(Color.ivory).padding(20).frame(maxWidth:.infinity,alignment:.leading)
            .background(Color.testTeal,in:RoundedRectangle(cornerRadius:25)).clipShape(RoundedRectangle(cornerRadius:25))
        if available {
            ExamAction(h.entries.isEmpty ? "Ausgangsmessung" : "Runde fortsetzen","arrow.right","next") { s.prepare() }
            Text("Vier Aufgaben, dann eine zweite Freeze-Probe oder Ersatz für eine ausgelassene Aufgabe. Nur neue Stellen zählen. Die erste Wiedergabe verbraucht eine Stelle, auch bei Abbruch.")
                .font(.subheadline).foregroundStyle(Color.muted).fixedSize(horizontal:false,vertical:true)
        }
        Button { s.notice = nil; s.phase = .profile } label: {
            HStack {
                Image(systemName:"chart.bar").foregroundStyle(Color.wine)
                VStack(alignment:.leading,spacing:3) {
                    Text("Hörfortschritt").font(.headline)
                    Text("Start · nach 2, 4 und 8 Wochen").font(.footnote).foregroundStyle(Color.muted)
                }
                Spacer()
                Image(systemName:"chevron.right").font(.footnote)
            }.earCard()
        }.buttonStyle(.plain).accessibilityIdentifier("exam.profile")
        VStack(alignment:.leading,spacing:6) {
            ExamTag("Proberunden · ohne Wertung")
            Text("Am Andante ausprobieren").font(.book(24,.semibold))
            ForEach(EarTest.allCases) { mode in
                Button { s.prepare(mode) } label: {
                    HStack(spacing:12) {
                        Image(systemName:mode.icon).font(.title3).foregroundStyle(Color.testTeal).frame(width:30)
                        VStack(alignment:.leading,spacing:3) {
                            Text(mode.rawValue).font(.headline)
                            Text(mode.brief).font(.footnote).foregroundStyle(Color.muted)
                        }
                        Spacer()
                        Image(systemName:"play.circle").font(.title2).foregroundStyle(Color.wine)
                    }.multilineTextAlignment(.leading).padding(.vertical,10).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("exam.practice."+mode.rawValue)
                if mode != .conduct { Divider() }
            }
        }
    }

    @ViewBuilder private func intro(_ q: ExamQuestion) -> some View {
        ExamTag(s.practice ? "BWV 528 · Andante" : "Unbekannte Fuge · 3 Stimmen")
        Text(q.mode.rawValue).font(.book(34,.semibold))
        Text(q.mode.instruction).font(.title3).lineSpacing(3)
        VStack(alignment:.leading,spacing:10) {
            Text("So antwortest du").font(.headline)
            HStack(spacing:16) {
                Text("↗ ↘").font(.title.bold()).foregroundStyle(Color.testTeal)
                Text("Ein Schritt nach oben, dann einer nach unten.").font(.callout)
            }
            Text("Tonwiederholungen überspringen. Es zählt die Richtung, unabhängig von der Größe des Sprungs.").font(.subheadline).foregroundStyle(Color.muted)
        }.earCard()
        if !s.practice {
            Text("Nur der erste Versuch zählt. Falls du die Stelle schon kennst, kannst du sie vor der Abgabe ausschließen.").font(.subheadline).foregroundStyle(Color.muted)
        }
        ExamAction(q.mode == .conduct ? "Finger vorbereiten" : "Jetzt hören",q.mode.icon,"play") { s.begin() }
    }
    @ViewBuilder private func listening(_ q: ExamQuestion) -> some View {
        VStack(spacing:24) {
            Spacer().frame(height:45)
            Image(systemName:"ear").font(.system(size:44)).foregroundStyle(Voice.soprano.light)
            Text(s.phase == .gap ? "Sing innerlich weiter." : "Hör alle drei.").font(.book(31,.semibold))
            ExamSeal().frame(height:124)
            Text(q.mode == .missing ? (s.phase == .gap ? "2 / 2   ·   Mit Lücke" : "1 / 2   ·   Vollständig") : q.mode.rawValue).font(.headline)
            Spacer().frame(height:45)
        }.multilineTextAlignment(.center).foregroundStyle(Color.ivory)
            .frame(maxWidth:.infinity).background(Color.testTeal).clipShape(RoundedRectangle(cornerRadius:28))
    }
}
