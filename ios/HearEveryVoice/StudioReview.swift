import SwiftUI

struct StudioReview: View {
    let studio: Studio
    private var study: Study { studio.study }
    private var moving: Bool { studio.kind == .conduct || studio.kind == .draw }
    private var title: String {
        if studio.allCorrect { return moving ? "All steps matched":"Every voice correct" }
        if moving {
            let hits=studio.reports.reduce(0) { $0+$1.correct }
            let count=studio.reports.reduce(0) { $0+$1.matches.count }
            return "\(hits) of \(count) steps matched"
        }
        if studio.kind == .double {
            let found=study.targets.filter { studio.selected[$0]==study.keys[$0] }.count
            return "\(found) of 2 changes found"
        }
        return "\(studio.resultCount) of \(studio.hits.count) voices correct"
    }
    private var markers: [[Int]] {
        if studio.kind == .double {
            return study.targets.map { i in [i,study.keys[i]*48,(study.keys[i]+1)*48] }
        }
        if studio.kind == .inner {
            return study.targets.map { i in [i,study.gap.upperBound*48,study.gap.upperBound*48+48] }
        }
        return []
    }
    var body: some View {
        ListeningPage(height:moving ? 206:233) {
            VStack(spacing:4) {
                StudioTop(studio:studio)
                let track = studio.audio == .edit ? study.variant : study.original
                let marks = Dictionary(uniqueKeysWithValues:(0..<study.steps).map { ($0*48,$0+1) })
                LineMap(parts:track.parts,range:0..<track.ticks,names:study.names,
                        cursor:studio.active ? studio.player.tick:nil,
                        bars:marks,entries:markers)
                    .padding(.horizontal,6).padding(.bottom,19)
            }.padding(.horizontal,16).padding(.top,4)
        } surface: {
            VStack(alignment:.leading,spacing:13) {
                HStack {
                    Text(title).font(.book(24,.semibold)).tracking(-0.5).minimumScaleFactor(0.74).lineLimit(1)
                    Spacer(minLength:5)
                    Text(studio.practice ? "Practice":"First listen").font(.caption).foregroundStyle(Color.muted)
                }
                if moving {
                    Text(studio.kind == .conduct ? "Solid line = melody. Dotted line = finger height late in each beat. We score direction, including holds." :
                            "Solid line = melody. Dotted line = your drawing at each note. We score direction.")
                        .font(.footnote).foregroundStyle(Color.muted).fixedSize(horizontal:false,vertical:true)
                    ForEach(studio.reports.indices,id:\.self) { i in
                        MovementCard(studio:studio,i:i,report:studio.reports[i])
                    }
                } else {
                    ForEach(study.lines.indices,id:\.self) { i in
                        if study.targets.contains(i) || studio.kind == .double { row(i) }
                    }
                }
                HStack(spacing:6) {
                    ForEach(study.names.indices,id:\.self) { i in
                        QuickButton(title:study.names[i],active:studio.audio == .solo(i)) { studio.play(.solo(i)) }
                    }
                }
                HStack(spacing:8) {
                    QuickButton(title:studio.kind.comparison ? "Original":"All voices",active:studio.audio == .mix) { studio.play(.mix) }
                    if studio.kind.comparison {
                        QuickButton(title:studio.kind == .inner ? "With gap":"Altered",active:studio.audio == .edit) { studio.play(.edit) }
                    }
                }
                PrimaryAction(title:"New phrase",symbol:"arrow.right") { studio.next() }
                Button { studio.retry() } label: {
                    Label("Practise this phrase again",systemImage:"arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity,minHeight:44)
                }.buttonStyle(.plain).foregroundStyle(Color.wine)
            }
        }
    }
    private func answer(_ j:Int) -> String {
        switch studio.kind {
        case .double: j<0 ? "Unchanged":"Note \(j+1)"
        case .inner: Study.returns[j]
        case .freeze: Study.moves[j]
        default: ""
        }
    }
    private func row(_ i:Int) -> some View {
        let expected = study.keys[i]
        let picked = studio.selected[i] ?? -1
        let hit = expected == picked
        return HStack(spacing:9) {
            Image(systemName:hit ? "checkmark.circle.fill":"xmark.circle.fill").foregroundStyle(hit ? Voice.tenor.dark:.wine)
                .accessibilityLabel(hit ? "Correct":"Missed")
            Text(study.names[i]).font(.subheadline.weight(.medium))
            Spacer()
            if studio.kind == .parallel {
                if !hit && picked>=0 {
                    Text("Yours").font(.caption2)
                    Contour(line:study.choices[picked]).frame(width:49,height:34).foregroundStyle(Color.wine)
                }
                Text("Heard").font(.caption2)
                Contour(line:study.choices[expected]).frame(width:51,height:34).foregroundStyle(Voice.tenor.dark)
            } else {
                if !hit { Text("You chose \(answer(picked).lowercased())").font(.caption).foregroundStyle(Color.muted) }
                Text(answer(expected)).font(.subheadline.bold()).foregroundStyle(Voice.tenor.dark)
            }
        }.padding(.horizontal,12).frame(minHeight:49).background(Color.mist,in:RoundedRectangle(cornerRadius:13))
    }
}

private struct MovementCard: View {
    let studio: Studio
    let i:Int
    let report:MotionReport
    private var voice: Voice { Voice.allCases[Work.colourIndex(i,studio.size)] }
    private var name: String {
        studio.kind == .conduct ? (i==0 ? "Right · Upper":"Left · Lower") : studio.study.names[i]
    }
    var body: some View {
        VStack(spacing:4) {
            HStack {
                Text(name).font(.subheadline.bold()).foregroundStyle(voice.dark)
                Spacer()
                if let miss=report.firstMiss {
                    Text("First miss · \(miss)").font(.caption).foregroundStyle(Color.wine)
                }
                Text("\(report.correct)/\(report.matches.count)").font(.caption.bold())
            }
            Canvas { ctx,s in
                let w = s.width-18
                let dx = w/Double(report.expected.count-1)
                let low = report.heights.min() ?? 0, high = report.heights.max() ?? 1
                let middle = (low+high)/2
                let factor = min(1.7,0.78/max(0.05,high-low))
                var target=Path(), trace=Path()
                for j in report.expected.indices {
                    let x=9+dx*Double(j)
                    let a=CGPoint(x:x,y:s.height*(0.5-Double(report.expected[j])*0.19))
                    let b=CGPoint(x:x,y:s.height*(0.5-(report.heights[j]-middle)*factor))
                    if j==0 { target.move(to:a);trace.move(to:b) }
                    else { target.addLine(to:a);trace.addLine(to:b) }
                    let ok = j==0 || report.matches[j-1]
                    ctx.fill(Path(ellipseIn:CGRect(x:a.x-3,y:a.y-3,width:6,height:6)),with:.color(voice.dark))
                    if !ok {
                        ctx.stroke(Path(ellipseIn:CGRect(x:b.x-5,y:b.y-5,width:10,height:10)),with:.color(.wine),lineWidth:2)
                    }
                }
                ctx.stroke(target,with:.color(voice.dark.opacity(0.84)),lineWidth:2.6)
                ctx.stroke(trace,with:.color(Color.ink.opacity(0.78)),style:StrokeStyle(lineWidth:2,lineCap:.round,dash:[2,4]))
                if studio.active {
                    let x=9+min(Double(report.expected.count-1),studio.beat)*dx
                    ctx.fill(Path(CGRect(x:x,y:0,width:1.6,height:s.height)),with:.color(.wine))
                }
            }.frame(height:50)
        }.padding(.horizontal,12).padding(.vertical,9).background(voice.tint.opacity(0.73),in:RoundedRectangle(cornerRadius:15))
    }
}
