import SwiftUI

struct TrioQuestions:View {
    let t:TrioStudy
    @Environment(\.dynamicTypeSize) private var size
    var body:some View {
        let several=t.step.questions.count>1
        VStack(alignment:.leading,spacing:several ? 17:20) {
            ForEach(Array(t.step.questions.enumerated()),id:\.offset) { i,q in
                VStack(alignment:.leading,spacing:9) {
                    if several,let v=q.lane {
                        HStack(spacing:8) {
                            Circle().fill(Voice.allCases[v].dark).frame(width:10,height:10)
                            Text(q.prompt).font(.headline)
                        }
                    } else {
                        Text(q.prompt).font(.system(.title2,design:.serif,weight:.medium)).lineSpacing(3).padding(.bottom,9)
                    }
                    let grid=several && size <= .xLarge
                    let layout=grid ? AnyLayout(HStackLayout(spacing:7)) : AnyLayout(VStackLayout(spacing:9))
                    layout {
                        ForEach(t.order[i],id:\.self) { option in
                            let selected=t.replies[i]==option
                            Button { t.pick(i,option) } label: {
                                HStack(spacing:9) {
                                    if !grid { Image(systemName:selected ? "checkmark.circle.fill":"circle").font(.body) }
                                    Text(q.options[option]).font(grid ? .footnote.weight(.medium):.body.weight(.medium))
                                        .multilineTextAlignment(grid ? .center:.leading).fixedSize(horizontal:false,vertical:true)
                                }.padding(.horizontal,grid ? 4:14).padding(.vertical,grid ? 5:12)
                                    .frame(maxWidth:.infinity,minHeight:grid ? 71:60,alignment:grid ? .center:.leading)
                                    .foregroundStyle(selected ? .white:Color.ink)
                                    .background(selected ? Color.pine:.white.opacity(0.82),in:RoundedRectangle(cornerRadius:15))
                                    .overlay(RoundedRectangle(cornerRadius:15).strokeBorder(selected ? Color.pine:Color.line))
                            }.buttonStyle(.plain)
                                .accessibilityLabel(several ? q.prompt+", "+q.options[option]:q.options[option])
                                .accessibilityIdentifier("trio.answer.\(i).\(option)")
                                .accessibilityAddTraits(selected ? .isSelected:[])
                        }
                    }
                }
            }
        }.sensoryFeedback(.selection,trigger:t.replies)
    }
}

struct TrioReview: View {
    let c:BachCourse
    private var t:TrioStudy { c.trio }
    var body:some View {
        VStack(alignment:.leading,spacing:16) {
            if let result=t.result {
                if let report=t.report {
                    VStack(alignment:.leading,spacing:6) {
                        Label(report.accepted ? "Beide Bögen getroffen" : "Bewegung noch üben",systemImage:"hand.raised")
                        Label(result.heard.first == true ? "Dritte Stimme erkannt" : "Dritte Stimme noch einmal hören",systemImage:"ear")
                        if !report.accepted { Text(report.advice).font(.subheadline).lineSpacing(2).padding(.top,3) }
                    }.font(.subheadline.weight(.semibold))
                }
                ForEach(Array(t.step.questions.enumerated()),id:\.offset) { i,q in
                    HStack(alignment:.firstTextBaseline,spacing:9) {
                        let ok=result.heard[i]
                        Image(systemName:ok ? "checkmark.circle.fill":"arrow.counterclockwise.circle")
                            .foregroundStyle(ok ? Color.pine:Color.wine).accessibilityLabel(ok ? "Richtig":"Noch üben")
                        VStack(alignment:.leading,spacing:4) {
                            if result.heard.count>1 { Text(q.prompt).font(.caption.bold()).foregroundStyle(Color.muted) }
                            Text(q.options[q.answer]).font(.subheadline.weight(.semibold))
                            if !ok,let picked=t.replies[i] {
                                Text("Deine Wahl · "+q.options[picked]).font(.footnote).foregroundStyle(Color.muted)
                            }
                        }
                    }
                }
            }
            Text(t.step.insight).lineSpacing(3)
            TrioPlot(t:t)
            HStack(spacing:10) {
                sound("Nachhören",.passage)
                sound("Langsam",.slow)
            }
            HStack(spacing:8) {
                ForEach(t.step.voices,id:\.self) { i in TrioSolo(t:t,lane:i) }
            }
            if t.step == .transfer { sound("Vergleich · Takt 12",.compare) }
            if t.step == .silent { sound("Noch einmal mit Lücke",.gap) }
            if t.step.voices.count == 2 && t.step != .pulse { sound("Jetzt im Trio",.together) }
        }
    }
    private func sound(_ label:String,_ kind:TrioStudy.Sound) -> some View {
        let active=t.sound==kind
        return Button { t.play(kind) } label: {
            Label(active ? "Anhalten":label,systemImage:active ? "stop.fill":"play.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(active ? Color.white:Color.pine)
                .frame(maxWidth:.infinity,minHeight:48)
                .background(active ? Color.pine:Color.moss,in:RoundedRectangle(cornerRadius:15))
        }.buttonStyle(.plain)
    }
}

private struct TrioPlot:View {
    let t:TrioStudy
    var body:some View {
        let span=t.audibleRange
        let parts=t.build(t.sound ?? .passage).parts
        let tick=t.sound == nil ? nil : t.player.tick
        VStack(spacing:9) {
            ForEach([0,1,2],id:\.self) { i in
                if !parts[i].isEmpty {
                    let v=Voice.allCases[i]
                    HStack(spacing:8) {
                        Text(TrioStep.names[i]).font(.caption.weight(.medium)).frame(width:46,alignment:.leading)
                        Canvas { ctx,size in
                            let lo=(parts[i].map(\.m).min() ?? 60)-1
                            let hi=(parts[i].map(\.m).max() ?? 72)+1
                            let scale=size.width/CGFloat(span.count)
                            var path=Path()
                            var end = -1
                            for n in parts[i] {
                                let y=size.height*CGFloat(hi-n.m)/CGFloat(hi-lo)
                                let start=CGPoint(x:CGFloat(n.s)*scale,y:y)
                                if end==n.s { path.addLine(to:start) } else { path.move(to:start) }
                                path.addLine(to:CGPoint(x:CGFloat(n.end)*scale,y:y))
                                end=n.end
                                ctx.fill(Path(ellipseIn:CGRect(x:start.x-2,y:y-2,width:4,height:4)),with:.color(v.light))
                            }
                            ctx.stroke(path,with:.color(v.light),style:StrokeStyle(lineWidth:1.55,lineJoin:.round))
                            if let tick {
                                ctx.fill(Path(CGRect(x:tick*scale,y:0,width:1.7,height:size.height)),with:.color(.white))
                            }
                        }.frame(height:32)
                    }.foregroundStyle(v.light)
                }
            }
        }.padding(14).background(TrioBackdrop()).clipShape(RoundedRectangle(cornerRadius:18))
            .accessibilityElement(children:.ignore).accessibilityLabel("Stimmenverlauf. Jede Zeile hat eine eigene Tonhöhenskala.")
    }
}
