import SwiftUI
import UIKit

struct TrioRoom:View {
    let c:BachCourse
    private var t:TrioStudy { c.trio }
    var body:some View {
        @Bindable var study=t
        Group {
            if t.isBoard {
                BachBoard(c:c).onChange(of:c.player.tick) { _,_ in c.sample() }
            } else {
                VStack(spacing:0) {
                    TrioNav(c:c).padding(.bottom,5).background(Color(hex:0x123C3D).ignoresSafeArea(edges:.top))
                    ScrollView {
                        VStack(alignment:.leading,spacing:20) {
                            TrioHeader(t:t)
                            VStack(alignment:.leading,spacing:18) {
                                if t.step == .journal { reflection }
                                else if t.phase == .answer { TrioQuestions(t:t) }
                                else if t.inReview { TrioReview(c:c) }
                                else { TrioListen(t:t) }
                                if t.interrupted {
                                    Label("Wiedergabe pausiert. Du kannst wieder starten.",systemImage:"pause.circle")
                                        .font(.footnote.weight(.medium)).foregroundStyle(Color.wine)
                                }
                            }.padding(.horizontal,21).padding(.bottom,15)
                        }.frame(maxWidth:620)
                    }.scrollBounceBehavior(.basedOnSize).scrollDismissesKeyboard(.interactively)
                        .id("\(t.step.id)-\(t.phase)")
                    TrioTransport(c:c)
                }.background(Color.paper.ignoresSafeArea())
            }
        }
        .id(t.step.id)
        .sheet(isPresented:$study.showsPlan) { TrioPlan(c:c) }
        .environment(\.colorScheme,.light)
        .onChange(of:t.sound,initial:true) { _,sound in
            UIApplication.shared.isIdleTimerDisabled = sound != nil && t.fullLength
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
    private var reflection:some View {
        VStack(alignment:.leading,spacing:15) {
            TrioSummary(c:c)
            Text(t.step.instruction).lineSpacing(3)
            TextField("Mir ist aufgefallen …",text:Binding(get:{ t.note },set:{ t.note=$0 }),axis:.vertical)
                .lineLimit(3...6).padding(14).background(.white,in:RoundedRectangle(cornerRadius:16))
                .overlay(RoundedRectangle(cornerRadius:16).strokeBorder(Color.line))
                .accessibilityIdentifier("trio.note")
            Text("Freiwillig · nur auf diesem iPhone").font(.caption).foregroundStyle(Color.muted)
            if let again=t.book.revisit ?? t.book.pending,again != .journal {
                Button { c.beginTrio(again) } label: {
                    Label("Noch einmal üben · "+again.title,systemImage:"arrow.counterclockwise")
                        .frame(minHeight:44).multilineTextAlignment(.leading)
                }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.pine)
            }
        }
    }
}

private struct TrioHeader:View {
    let t:TrioStudy
    var body:some View {
        VStack(alignment:.leading,spacing:10) {
            HStack(spacing:3) {
                ForEach(TrioStep.allCases) { s in
                    Capsule().fill(s==t.step ? Color.amber : t.book.visited.contains(s) ? .parchment:.white.opacity(0.19)).frame(height:3)
                }
            }.accessibilityHidden(true).padding(.bottom,4)
            HStack {
                Text(TrioStep.headings[t.step.section].uppercased()).font(.caption2.weight(.bold)).tracking(1.15).foregroundStyle(Color.amber)
                Spacer()
                if t.step != .journal {
                    Text(t.bars).font(.footnote.weight(.medium))
                }
            }
            Text(title).font(.system(.title,design:.serif,weight:.semibold)).tracking(-0.4)
                .fixedSize(horizontal:false,vertical:true)
            if t.phase == .prepare && [.arrival,.returnHome,.concert].contains(t.step) {
                TrioEtching().frame(height:96).padding(.horizontal,-21)
            }
        }.padding(.horizontal,21).padding(.top,9).padding(.bottom,19).foregroundStyle(Color.parchment)
            .background(LinearGradient(colors:[Color(hex:0x123C3D),Color(hex:0x102F37)],startPoint:.top,endPoint:.bottom)).clipShape(UnevenRoundedRectangle(bottomLeadingRadius:26,bottomTrailingRadius:26))
    }
    private var title:String {
        if t.inReview { return t.result?.heard.allSatisfy({ $0 }) == true ? "Richtig gehört" : "Hör noch einmal hin" }
        if t.phase == .answer { return t.step.questions.count==3 ? "Was hast du gehört?" : "Dein Höreindruck" }
        return t.step.title
    }
}

private struct TrioListen:View {
    let t:TrioStudy
    var body:some View {
        VStack(alignment:.leading,spacing:18) {
            Text(t.step.instruction).font(.system(.title3,design:.serif)).lineSpacing(5).fixedSize(horizontal:false,vertical:true)
            if (t.step == .arrival || t.step == .returnHome) && t.completedListen && t.sound == nil {
                VStack(alignment:.leading,spacing:10) {
                    Text("Welche Stimmen konntest du zusammen hören?").font(.headline)
                    HStack(spacing:8) {
                        ForEach(0..<3,id:\.self) { i in
                            let marked=t.impression.contains(i)
                            Button { t.mark(i) } label: {
                                HStack(spacing:5) {
                                    Image(systemName:marked ? "checkmark.circle.fill":"circle")
                                    Text(TrioStep.names[i])
                                }.font(.subheadline.weight(.semibold))
                                    .frame(maxWidth:.infinity,minHeight:48)
                                    .foregroundStyle(marked ? Color.white:Color.pine)
                                    .background(marked ? Color.pine:Color.moss,in:RoundedRectangle(cornerRadius:14))
                            }.buttonStyle(.plain)
                                .accessibilityAddTraits(marked ? .isSelected:[])
                                .accessibilityIdentifier("trio.impression.\(i)")
                        }
                    }
                    Text("Freiwillig · mehrere Stimmen möglich").font(.footnote).foregroundStyle(Color.muted)
                }
            }
            if t.step.section<2 && t.step != .arrival {
                VStack(alignment:.leading,spacing:10) {
                    Text("Einzeln vorhören").font(.subheadline.weight(.semibold)).foregroundStyle(Color.muted)
                    HStack(spacing:9) {
                        ForEach(t.step.voices,id:\.self) { i in TrioSolo(t:t,lane:i) }
                    }
                }
            }
            if t.step == .silent {
                VStack(alignment:.leading,spacing:9) {
                    Label("Den ganzen Klang hören",systemImage:t.completedListen ? "checkmark.circle.fill":"1.circle")
                    Label("Das G innerlich ergänzen",systemImage:"2.circle")
                    Text("Summen genügt. Das Mikrofon bleibt aus.").font(.footnote).foregroundStyle(Color.muted)
                }.font(.subheadline.weight(.medium)).foregroundStyle(Color.pine)
            } else if t.step.challenge {
                Label("Ein Durchgang · drei Antworten",systemImage:"ear")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.pine)
            } else if t.step == .concert {
                Text("J. S. Bach  ·  Sonate IV in e-Moll\nII. Andante  ·  Orgel  ·  3:45 Min.")
                    .font(.subheadline).lineSpacing(4).foregroundStyle(Color.muted)
            } else if t.step == .arrival && !t.completedListen {
                Text("Hör erst einmal nur zu. Wir kommen später zu diesen drei Takten zurück.")
                    .font(.subheadline).lineSpacing(3).foregroundStyle(Color.muted)
            }
        }
    }
}

struct TrioSolo: View {
    let t:TrioStudy
    let lane:Int
    var body:some View {
        let v=Voice.allCases[lane]
        let active=t.sound == .solo(lane)
        Button { t.play(.solo(lane)) } label: {
            HStack(spacing:6) {
                Image(systemName:active ? "stop.fill":"speaker.wave.1.fill").font(.caption)
                Text(TrioStep.names[lane]).font(.subheadline.weight(.semibold))
            }.frame(maxWidth:.infinity,minHeight:48).foregroundStyle(active ? Color.white:Color.ink)
                .background(active ? v.dark:v.tint,in:RoundedRectangle(cornerRadius:15))
        }.buttonStyle(.plain).accessibilityIdentifier("trio.solo.\(lane)")
    }
}

private struct TrioTransport:View {
    let c:BachCourse
    private var t:TrioStudy { c.trio }
    private var live:Bool { t.sound != nil }
    private var gap:Bool { t.step == .silent && t.completedListen && t.phase == .prepare }
    var body:some View {
        VStack(spacing:8) {
            if t.phase == .prepare && t.step != .journal { timeline }
            if live {
                main(t.fullLength ? "Pausieren":"Anhalten",t.fullLength ? "pause.fill":"stop.fill","trio.stop") { t.stop() }
            } else if t.step == .journal {
                main("Hörstunde abschließen","checkmark","trio.finish") { c.advanceTrio() }
            } else if t.phase == .answer {
                main("Antworten prüfen","checkmark","trio.check",enabled:t.canSubmit) { t.submit() }
            } else if t.ready {
                main(t.step == .concert ? "Zur Rückschau":"Weiter","arrow.right","trio.next") { c.advanceTrio() }
            } else {
                main(playTitle,"play.fill",gap ? "trio.gap":"trio.play") { t.play(gap ? .gap : .passage) }
            }
            if !live && t.step != .journal {
                if t.inReview {
                    secondary("Erneut versuchen","arrow.counterclockwise","trio.retry") { c.beginTrio(t.step) }
                } else if t.phase == .answer {
                    if !t.step.challenge && t.step.hands.isEmpty {
                        secondary("Noch einmal hören","ear","trio.replay") { t.play() }
                    } else {
                        secondary("Versuch neu starten","arrow.counterclockwise","trio.retry") { c.beginTrio(t.step) }
                    }
                } else if t.completedListen {
                    secondary("Noch einmal hören","ear","trio.replay") { t.play() }
                } else if t.fullLength && t.paused>0 {
                    secondary("Von vorn","backward.end","trio.restart") { t.restartConcert() }
                } else if !t.fullLength && !t.step.challenge && t.step != .three {
                    HStack {
                        Text("Tempo").font(.subheadline.weight(.medium)).foregroundStyle(Color.muted)
                        HStack(spacing:0) {
                            ForEach([0.75,0.9,1.0],id:\.self) { r in
                                Button { t.pace=r } label: {
                                    Text("\(Int(r*100)) %").font(.subheadline.weight(.medium))
                                        .frame(maxWidth:.infinity,minHeight:44)
                                        .foregroundStyle(t.pace == r ? Color.pine:Color.muted)
                                        .background(t.pace == r ? Color.moss:Color.clear,in:Capsule())
                                }.buttonStyle(.plain).accessibilityAddTraits(t.pace==r ? .isSelected:[])
                            }
                        }.frame(maxWidth:240)
                    }.frame(minHeight:40)
                }
            }
        }.padding(.horizontal,21).padding(.top,13).padding(.bottom,7)
            .frame(maxWidth:620).background(Color.paper.ignoresSafeArea(edges:.bottom))
            .overlay(alignment:.top) { Color.line.frame(height:1) }
    }
    private var playTitle:String {
        if gap { return "Mit Lücke hören" }
        if t.fullLength { return t.paused>0 ? "Weiterhören":"Andante hören" }
        return t.step.voices.count==2 ? "Beide Stimmen hören":"Trio hören"
    }
    private func duration(_ ticks:Int) -> String {
        let sec=Int((Double(ticks)/(Double(t.work.bpm)*0.8*t.tempo)+0.00001).rounded())
        return String(format:"%d:%02d",sec/60,sec%60)
    }
    @ViewBuilder private var timeline:some View {
        let current=live || t.paused>0 ? t.time : t.ready ? t.span.count:0
        HStack(spacing:12) {
            Text(duration(current))
            ProgressView(value:min(1,Double(current)/Double(t.span.count))).tint(Color.pine)
            Text(duration(t.span.count))
        }.font(.caption.monospacedDigit()).foregroundStyle(Color.muted).padding(.bottom,4)
    }
    private func main(_ title:String,_ symbol:String,_ id:String,enabled:Bool=true,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Label(title,systemImage:symbol).font(.headline).frame(maxWidth:.infinity,minHeight:54)
                .foregroundStyle(enabled ? .white:Color.muted).background(enabled ? Color.pine:Color.mist,in:Capsule())
        }.buttonStyle(.plain).disabled(!enabled).accessibilityIdentifier(id)
    }
    private func secondary(_ title:String,_ symbol:String,_ id:String,_ action:@escaping ()->Void) -> some View {
        Button(action:action) {
            Label(title,systemImage:symbol).font(.subheadline.weight(.semibold))
                .frame(maxWidth:.infinity,minHeight:44).foregroundStyle(Color.pine)
        }.buttonStyle(.plain).accessibilityIdentifier(id)
    }
}
