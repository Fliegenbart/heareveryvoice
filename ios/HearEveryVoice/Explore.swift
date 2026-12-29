import SwiftUI
import Observation

@MainActor @Observable final class Explorer {
    let library: Repertoire
    let player: ListeningPlayer
    private let settings: UserDefaults
    var piece: Work?
    var filter = "All"
    var saved = Set<String>()
    var showEntries = false
    var stops = Stops.blended
    var speed = 100
    var mix = Mix()
    var pausedAt = 0
    var loopBars = 0
    var loopStart = 0
    var last: String?
    private var resumeAfterSeek = false

    init(library: Repertoire, player: ListeningPlayer, settings: UserDefaults = .standard) {
        self.library = library
        self.player = player
        self.settings = settings
        saved = Set(settings.stringArray(forKey:"explore.favourites") ?? [])
        last = settings.string(forKey:"explore.last")
    }
    var works: [Work] {
        let collection = library.works.filter { w in
            filter == "All" || w.category == filter || (filter == "Saved" && saved.contains(w.id))
        }
        guard let last, let index = collection.firstIndex(where: { $0.id == last }) else { return collection }
        return [collection[index]] + collection.filter { $0.id != last }
    }
    func favourite(_ work: Work) {
        if saved.contains(work.id) { saved.remove(work.id) } else { saved.insert(work.id) }
        settings.set(Array(saved),forKey:"explore.favourites")
    }
    func open(_ w: Work) {
        player.stop()
        piece = w
        last = w.id
        settings.set(w.id,forKey:"explore.last")
        pausedAt = 0; speed = 100; loopBars = 0; loopStart = 0; mix = Mix()
        resumeAfterSeek = false
    }
    var playing: Bool { player.running && player.id == "library" }
    var position: Double {
        playing ? player.tick + Double(loopBars>0 ? loopStart : 0) : Double(pausedAt)
    }
    var loopEnd: Int {
        guard let p = piece, loopBars>0 else { return piece?.end ?? 0 }
        return p.barStart(p.barNumber(loopStart)+loopBars)
    }
    func play() {
        guard let p = piece else { return }
        let bpm = Double(p.bpm*speed)/100
        if loopBars>0 {
            let b = loopEnd
            let t = Track(parts:p.cut(Array(p.parts.indices),loopStart,b), ticks:b-loopStart,bpm:bpm)
            player.play(t,id:"library",stops:stops,mix:mix,loop:true)
        } else {
            if pausedAt >= p.end-1 { pausedAt = 0 }
            player.play(Track(parts:p.parts,ticks:p.end,bpm:bpm),id:"library",stops:stops,mix:mix,
                        from:pausedAt) { [weak self] in self?.pausedAt = 0 }
        }
    }
    func pause() {
        guard playing else { return }
        pausedAt = Int(position)
        player.stop()
    }
    func setSpeed(_ value: Int) {
        let resume = playing
        pause(); speed = value
        if resume { play() }
    }
    func setStops(_ value: Stops) {
        let resume = playing
        pause(); stops = value
        if resume { play() }
    }
    func loop(_ bars: Int) {
        guard let w = piece else { return }
        let resume = playing
        pause()
        if bars>0 {
            loopStart = w.barStart(w.barNumber(pausedAt))
            pausedAt = loopStart
        }
        loopBars = bars
        if resume { play() }
    }
    func jump(_ t: Int) {
        guard let p = piece else { return }
        let resume = playing
        pause()
        pausedAt = max(0,min(p.end-1,t))
        if loopBars > 0 { loopStart = p.barStart(p.barNumber(pausedAt)); pausedAt = loopStart }
        if resume { play() }
    }
    func drag(_ editing: Bool) {
        if editing {
            resumeAfterSeek = playing; pause()
        } else {
            jump(pausedAt)
            if resumeAfterSeek { play() }
            resumeAfterSeek = false
        }
    }
    func toggleSolo(_ lane: Int) {
        mix.solo = mix.solo == lane ? nil : lane
        mix.muted.remove(lane)
        player.update(mix)
    }
    func toggleMute(_ lane: Int) {
        if mix.muted.contains(lane) { mix.muted.remove(lane) }
        else { mix.muted.insert(lane) }
        if mix.solo == lane { mix.solo = nil }
        player.update(mix)
    }
    func toggleFocus(_ lane: Int) {
        mix.solo = nil
        mix.focus = mix.focus.contains(lane) ? [] : [lane]
        mix.muted.remove(lane)
        player.update(mix)
    }
    func resetMix() { mix = Mix(); player.update(mix) }
}

struct LibraryShelf: View {
    let model: Explorer
    var body: some View {
        ListeningPage(height:166) {
            ZStack(alignment:.leading) {
                Tapestry().frame(height:130).mask(LinearGradient(colors:[.clear,.white],
                    startPoint:.init(x:0.31,y:0.5),endPoint:.trailing))
                VStack(alignment:.leading,spacing:9) {
                    BadgeTitle().padding(.bottom,9)
                    Text("Explore").font(.book(36,.semibold)).tracking(-1)
                    Text("J. S. Bach  ·  \(model.library.works.count) works").font(.subheadline)
                }.padding(.horizontal,23)
            }
        } surface: {
            VStack(alignment:.leading,spacing:14) {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:7) {
                        ForEach(["All","Saved","Organ","Fugues","Inventions","Sinfonias","Chorales"],id:\.self) { f in
                            let on = model.filter == f
                            Button { model.filter = f } label: {
                                Text(f).font(.subheadline.weight(.semibold))
                                    .padding(.horizontal,15).frame(height:38).foregroundStyle(on ? .white : Color.ink)
                                    .background(on ? Color.wine : Color.mist,in:Capsule()).frame(height:44)
                            }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
                if model.works.isEmpty {
                    VStack(alignment:.leading,spacing:9) {
                        Text("Your favourites").font(.book(26,.semibold))
                        Text("Tap the heart beside a piece to save it here.").foregroundStyle(Color.muted)
                        Button("Browse all works") { model.filter = "All" }.buttonStyle(Filled(secondary:true))
                    }.padding(.top,18)
                }
                LazyVStack(spacing:0) {
                    ForEach(model.works) { piece in
                        HStack(spacing:8) {
                            Button { model.open(piece) } label: {
                                HStack(spacing:13) {
                                    Cover(work:piece)
                                    VStack(alignment:.leading,spacing:5) {
                                        Text(piece.title).font(.book(19,.semibold)).tracking(-0.45)
                                            .fixedSize(horizontal:false,vertical:true)
                                        Text("\(piece.number) · \(piece.parts.count) voices · \(piece.length)")
                                            .font(.system(size:12)).foregroundStyle(Color.muted)
                                    }
                                    Spacer(minLength:0)
                                }.contentShape(Rectangle())
                            }.accessibilityLabel(piece.title)
                            Button { model.favourite(piece) } label: {
                                Image(systemName:model.saved.contains(piece.id) ? "heart.fill" : "heart")
                                    .foregroundStyle(model.saved.contains(piece.id) ? Color.wine : Color.muted)
                                    .frame(width:44,height:46)
                            }.accessibilityLabel((model.saved.contains(piece.id) ? "Unsave " : "Save ")+piece.title)
                        }.padding(.vertical,13).buttonStyle(.plain)
                        Color.line.frame(height:1)
                    }
                }
                Text(model.filter == "Organ" ? "BWV 528/2 · Bach-Gesellschaft XV, 1867, pp. 43–46. Ornaments simplified for practice." : "Scores from Mutopia (CC0) and the Bach-Gesellschaft edition (1867). Sound generated on this iPhone.")
                    .font(.caption).foregroundStyle(Color.muted).padding(.vertical,8)
            }
        }
    }
}

private struct Cover: View {
    let work: Work
    var body: some View {
        let c = work.parts.count
        ZStack {
            LinearGradient(colors:[Color(hex:[0xA33341,0x195760,0x64314A][c-2]),Color(hex:0x451128)],startPoint:.topLeading,endPoint:.bottomTrailing)
            Canvas { context,size in
                for i in 0..<c {
                    let notes=work.parts[i].prefix(11)
                    guard let a=notes.first,let z=notes.last else { continue }
                    let mid=Double(i+1)*size.height/Double(c+1)
                    for n in notes {
                        let x=Double(n.s-a.s)/Double(z.end-a.s)*size.width
                        let y=mid-Double(n.m-a.m)*0.82
                        let r=CGRect(x:x,y:y,width:max(1.8,Double(n.d)*size.width/Double(z.end-a.s)-0.6),height:2.7)
                        context.fill(Path(roundedRect:r,cornerRadius:1.3),with:.color(Voice.allCases[Work.colourIndex(i,c)].light))
                    }
                }
            }.padding(.horizontal,5)
        }.frame(width:53,height:60).clipShape(RoundedRectangle(cornerRadius:10)).accessibilityHidden(true)
    }
}

struct ListeningRoom: View {
    let model: Explorer
    let work: Work
    private var names: [String] { Work.names(work.parts.count) }
    private var bar: Int { work.barNumber(Int(model.position)) }
    private var window: Range<Int> {
        let width = min(work.end, max(work.bar,Int(Double(work.bpm)*0.8*6)))
        let start = min(work.end-width,max(0,Int(model.position)-width/3))
        return start..<start+width
    }
    private var bars: [Int:Int] {
        var result = [Int:Int]()
        for n in work.barNumber(window.lowerBound)...work.barNumber(window.upperBound) {
            result[work.barStart(n)] = n
        }
        return result
    }
    private var audibleFocus: Set<Int> { model.mix.solo.map { [$0] } ?? model.mix.focus }
    private var hiddenLines: Set<Int> {
        Set(work.parts.indices.filter { model.mix.gain($0)==0 })
    }
    var body: some View {
        ListeningPage(height:322) {
            VStack(spacing:4) {
                HStack {
                    Button { model.pause(); model.piece = nil } label: {
                        Label("Explore",systemImage:"chevron.left").font(.body.weight(.medium))
                            .frame(height:44).contentShape(Rectangle())
                    }
                    Spacer()
                    Button { model.favourite(work) } label: {
                        GlassCircle(model.saved.contains(work.id) ? "heart.fill" : "heart")
                    }.accessibilityLabel(model.saved.contains(work.id) ? "Unsave" : "Save")
                }.buttonStyle(.plain)
                Text(work.title).font(.book(25,.medium)).tracking(-0.7).lineLimit(1).minimumScaleFactor(0.65)
                Text("J. S. Bach  ·  \(work.number)").opacity(0.82).font(.subheadline)
                LineMap(parts:work.parts,range:window,names:names,cursor:model.position,focus:audibleFocus,
                        muted:hiddenLines,bars:bars,entries:work.entries)
            }.padding(.horizontal,20).padding(.bottom,18).padding(.top,5)
        } surface: {
            VStack(spacing:0) {
                transport
                HStack {
                    Text("Voices").font(.book(24,.semibold))
                    Spacer()
                    Button("Reset mix") { model.resetMix() }.font(.subheadline.weight(.semibold)).frame(height:44)
                }.padding(.top,13)
                ForEach(work.parts.indices,id:\.self) { i in
                    HStack(spacing:5) {
                        Circle().fill(Voice.allCases[Work.colourIndex(i,work.parts.count)].dark).frame(width:8)
                        Text(names[i]).font(.subheadline.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer(minLength:0)
                        control("Solo",model.mix.solo==i,i) { model.toggleSolo(i) }
                        control("Focus",model.mix.focus.contains(i) && model.mix.solo==nil,i) { model.toggleFocus(i) }
                        control("Mute",model.mix.muted.contains(i),i) { model.toggleMute(i) }
                    }.frame(minHeight:49)
                    Color.line.frame(height:1)
                }
                if hiddenLines.count == names.count {
                    Text("All voices are muted. Reset the mix to listen.").font(.subheadline).foregroundStyle(Color.wine).padding(.top,8)
                }
                HStack {
                    Text("Sound").font(.body.weight(.medium))
                    Spacer()
                    Picker("Sound",selection:Binding(get:{model.stops},set:{model.setStops($0)})) {
                        ForEach(Stops.allCases,id:\.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.menu).frame(maxWidth:232,alignment:.trailing).environment(\.colorScheme,.light)
                }.padding(.top,17)
                HStack {
                    Text("Loop").font(.body.weight(.medium))
                    Spacer()
                    Picker("Repeat from this bar",selection:Binding(get:{model.loopBars},set:{model.loop($0)})) {
                        ForEach([0,1,2,4],id:\.self) { n in
                            Text(n==0 ? "Off" : n==1 ? "1 bar" : "\(n) bars").tag(n)
                        }
                    }.pickerStyle(.segmented).frame(maxWidth:247).environment(\.colorScheme,.light)
                }.padding(.top,14)
                if !work.entries.isEmpty {
                    Button { model.showEntries = true } label: {
                        HStack {
                            Label("Theme entries",systemImage:"music.note.list")
                            Spacer()
                            Text("\(work.entries.count)")
                            Image(systemName:"chevron.right").font(.caption)
                        }.frame(minHeight:50)
                    }.padding(.top,8).font(.subheadline.weight(.semibold))
                }
                Text("Solo isolates one voice. Focus brings it forward. Mute lets you keep the missing line going in your head.")
                    .font(.footnote).foregroundStyle(Color.muted).frame(maxWidth:.infinity,alignment:.leading).padding(.top,12)
            }
        }.sheet(isPresented:Binding(get:{model.showEntries},set:{model.showEntries=$0})) { entries }
    }
    private var transport: some View {
        VStack(spacing:5) {
            HStack {
                Text("Bar \(bar) of \(work.nBars)").font(.subheadline.weight(.medium)).monospacedDigit()
                Spacer()
                if model.loopBars > 0 {
                    Image(systemName:"repeat")
                    Text("\(work.barNumber(model.loopStart))–\(work.barNumber(model.loopEnd-1))").font(.caption)
                }
            }.foregroundStyle(Color.muted)
            Slider(value:Binding(get:{min(model.position,Double(work.end))},set:{model.pausedAt=Int($0)}),
                   in:0...Double(work.end),onEditingChanged:model.drag).environment(\.colorScheme,.light)
                .accessibilityLabel("Position").accessibilityValue("Bar \(bar)")
            HStack(spacing:9) {
                Button { model.jump(work.barStart(max(1,bar-1))) } label: { Image(systemName:"backward.end.fill").frame(width:40,height:44) }
                    .accessibilityLabel("Previous bar")
                Button { model.playing ? model.pause() : model.play() } label: {
                    Image(systemName:model.playing ? "pause.fill" : "play.fill")
                        .foregroundStyle(Color.white).frame(width:52,height:52).background(Color.wine,in:Circle())
                }.accessibilityLabel(model.playing ? "Pause" : "Play")
                Button { model.jump(work.barStart(min(work.nBars,bar+1))) } label: { Image(systemName:"forward.end.fill").frame(width:40,height:44) }
                    .accessibilityLabel("Next bar")
                Spacer(minLength:0)
                Menu {
                    ForEach([50,65,75,85,90,100,110,125],id:\.self) { pct in
                        Button("\(pct)%") { model.setSpeed(pct) }
                    }
                } label: {
                    Label("\(model.speed)%",systemImage:"metronome").font(.subheadline.bold()).padding(.horizontal,14)
                        .frame(height:40).background(Color.mist,in:Capsule())
                }.accessibilityLabel("Tempo, \(model.speed) percent")
            }.font(.title3).foregroundStyle(Color.wine)
        }
    }
    private func control(_ title: String,_ on: Bool,_ i: Int,action: @escaping ()->Void) -> some View {
        Button(action:action) {
            Text(title).font(.system(size:13,weight:.semibold)).frame(width:56,height:34)
                .foregroundStyle(on ? .white : Color.ink).background(on ? .wine : Color.mist,in:Capsule())
                .frame(height:44).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(title+" "+names[i]).accessibilityAddTraits(on ? .isSelected : [])
    }
    private var entries: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(work.entries.enumerated()),id:\.offset) { _, e in
                        Button {
                            model.showEntries = false
                            model.pause()
                            model.loopBars = 0
                            model.resetMix()
                            model.toggleFocus(e[0])
                            model.jump(e[1])
                            model.play()
                        } label: {
                            HStack {
                                Image(systemName:"play.fill")
                                Text(names[e[0]])
                                Spacer()
                                Text("Bar \(work.barNumber(e[1]))")
                            }.frame(minHeight:38)
                        }
                    }
                } header: { Text("Jump to an entry and bring it forward.") }
            }.navigationTitle("Theme entries").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Done") { model.showEntries = false } } }
        }.tint(Color.wine).preferredColorScheme(.light)
    }
}
