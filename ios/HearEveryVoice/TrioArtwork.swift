import SwiftUI

extension Color {
    static let pine = Color(hex:0x144E4A)
    static let moss = Color(hex:0xDDEBE3)
    static let parchment = Color(hex:0xFFF9E9)
    static let amber = Color(hex:0xF5CD89)
}

struct TrioBackdrop:View {
    var body:some View {
        ZStack {
            LinearGradient(colors:[Color(hex:0x183E40),Color(hex:0x0C3539),Color(hex:0x142C34)],
                           startPoint:.topLeading,endPoint:.bottomTrailing)
            RadialGradient(colors:[Color(hex:0x418579).opacity(0.55),.clear],center:.init(x:0.93,y:0.35),
                           startRadius:2,endRadius:260)
        }.accessibilityHidden(true)
    }
}

// One uninterrupted strand per voice. This is the cover illustration;
// the review uses the actual pitches and durations, never this drawing.
struct TrioEtching:View {
    var body:some View {
        Canvas { context,size in
            let w=size.width,h=size.height
            let colors = [Color(hex:0xFFD590), Color(hex:0xFFAA93), Color(hex:0x91E1D2)]
            for j in 0..<4 {
                let t=CGFloat(j)*0.115
                let base=CGRect(x:w*(0.62+t),y:h*(-0.55+t),width:h*(1.55-t*2),height:h*(1.55-t*2))
                context.stroke(Path(ellipseIn:base),with:.color(.ivory.opacity(0.11)),lineWidth:0.55)
            }
            for i in [2,0,1] {
                for line in -12...12 {
                    let k=CGFloat(line)/12
                    func p(_ x:CGFloat,_ y:CGFloat)->CGPoint { CGPoint(x:w*x,y:h*y) }
                    var path=Path()
                    if i==0 {
                        path.move(to:p(-0.02,0.42+k*0.10))
                        path.addCurve(to:p(0.47,0.43),control1:p(0.18,-0.05+k*0.44),control2:p(0.31,0.85-k*0.10))
                        path.addCurve(to:p(1.02,0.19+k*0.08),control1:p(0.65,-0.14-k*0.18),control2:p(0.83,0.57+k*0.45))
                    } else if i==1 {
                        path.move(to:p(-0.02,0.3+k*0.1))
                        path.addCurve(to:p(0.35,0.59),control1:p(0.09,0.16-k*0.02),control2:p(0.19,1.08+k*0.5))
                        path.addCurve(to:p(0.75,0.54),control1:p(0.51,0.13-k*0.45),control2:p(0.59,0.88+k*0.07))
                        path.addCurve(to:p(1.03,0.51+k*0.07),control1:p(0.83,0.39-k*0.14),control2:p(0.90,0.32-k*0.12))
                    } else {
                        path.move(to:p(-0.04,0.69+k*0.05))
                        path.addCurve(to:p(0.41,0.66),control1:p(0.15,1.33-k*0.42),control2:p(0.25,0.26+k*0.09))
                        path.addCurve(to:p(1.02,0.75+k*0.14),control1:p(0.67,1.42+k*0.32),control2:p(0.8,0.03+k*0.33))
                    }
                    context.stroke(path,with:.color(colors[i].opacity(line == 0 ? 1 : abs(line)==12 ? 0.65 : 0.27)),lineWidth:line == 0 ? 1.65:0.55)
                }
                let center=CGPoint(x:w * [0.47,0.75,0.41][i],y:h * [0.43,0.54,0.66][i])
                for d in [16.0,6.0] {
                    context.fill(Path(ellipseIn:CGRect(x:center.x-d/2,y:center.y-d/2,width:d,height:d)),with:.color(colors[i].opacity(d==6 ? 1:0.17)))
                }
            }
        }.clipped().accessibilityHidden(true)
    }
}

struct TrioHero: View {
    let c:BachCourse
    @Binding var plan:Bool
    private var book:TrioBook { c.trio.book }
    private var returning:Bool { book.position != nil || (!book.visited.isEmpty && book.pending != nil) }
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            HStack {
                Text("HÖRSTUNDE  II").font(.caption.weight(.bold)).tracking(1.6).foregroundStyle(Color.amber)
                Spacer()
                Text("BWV 528").font(.system(.footnote,design:.serif,weight:.medium))
            }.padding(.horizontal,21).padding(.top,19)
            Text("Andante").font(.system(size:43,weight:.medium,design:.serif)).tracking(-1.3).padding(.horizontal,20).padding(.top,4)
            Text("Triosonate Nr. 4 in e-Moll").font(.subheadline).padding(.horizontal,21)
            TrioEtching().frame(height:83).padding(.vertical,4)
            VStack(alignment:.leading,spacing:12) {
                if returning {
                    Text("Weiter bei \(book.suggested.id+1) · "+book.suggested.title).font(.subheadline.weight(.medium))
                    ProgressView(value:Double(book.visited.count),total:Double(TrioStep.allCases.count)).tint(Color.amber)
                } else {
                    Text("3 Stimmen   ·   Orgel   ·   ca. 12 Min.").font(.subheadline.weight(.medium))
                }
                HStack(spacing:8) {
                    Button { c.beginTrio(book.suggested) } label: {
                        HStack(spacing:9) {
                            Image(systemName:"play.fill").font(.system(size:13))
                            Text(returning ? "Fortsetzen" : book.pending == nil ? "Wiederholen" : "Beginnen")
                                .font(.headline)
                        }.frame(maxWidth:.infinity,minHeight:50).foregroundStyle(Color.pine)
                            .background(Color.parchment,in:Capsule())
                    }.accessibilityIdentifier("trio.start")
                    Button { plan=true } label: {
                        Label("16 Schritte",systemImage:"list.bullet").font(.subheadline.weight(.semibold))
                            .frame(maxWidth:.infinity,minHeight:48).contentShape(Rectangle())
                    }.accessibilityIdentifier("trio.plan")
                }.buttonStyle(.plain)
            }.padding(.horizontal,20).padding(.bottom,19)
        }.foregroundStyle(Color.parchment)
            .background(TrioBackdrop()).clipShape(RoundedRectangle(cornerRadius:27,style:.continuous))
            .shadow(color:Color.pine.opacity(0.15),radius:12,y:6)
    }
}

struct LessonBadge: View {
    var body:some View {
        ZStack {
            Velvet()
            InventionMark().frame(height:44)
        }.frame(width:60,height:72).clipShape(RoundedRectangle(cornerRadius:13))
            .accessibilityHidden(true)
    }
}
