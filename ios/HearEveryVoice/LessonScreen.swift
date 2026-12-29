import SwiftUI

struct LessonScreen: View {
    let trainer: Trainer
    let lesson: Lesson
    let round: RoundLog
    private var item: Exercise { lesson.item }
    private var answered: Bool { trainer.answered }
    private var marker: Int? {
        switch item.skill {
        case .gap,.change,.memory,.follow: item.event
        case .switching: item.split
        default: nil
        }
    }

    var body: some View {
        ListeningPage(height:answered ? 306 : 276) {
            VStack(spacing:0) {
                HStack {
                    Button { trainer.close() } label: { GlassCircle("xmark") }
                        .accessibilityLabel("Save and close")
                    Spacer()
                    Text("Question \(round.index+1) of \(round.list.count)").font(.subheadline.weight(.semibold))
                    Spacer()
                    Button { trainer.stop(); trainer.showHelp = true } label: { GlassCircle("questionmark") }
                        .accessibilityLabel("How to listen")
                }.buttonStyle(.plain).padding(.horizontal,16).padding(.top,5)
                HStack(spacing:5) {
                    ForEach(round.list.indices,id:\.self) { i in
                        Capsule().fill(Color.ivory.opacity(i <= round.index ? 1 : 0.21)).frame(height:3)
                    }
                }.padding(.horizontal,24).padding(.top,8).accessibilityHidden(true)
                if answered {
                    Text(lesson.work.title).font(.book(21,.medium)).lineLimit(1).minimumScaleFactor(0.65)
                        .padding(.horizontal,22).padding(.top,14)
                    Text("\(lesson.work.number)   ·   \(lesson.bars)").font(.caption).opacity(0.8).padding(.top,3)
                    let display = trainer.mode == .changed ? lesson.altered : lesson.source
                    LineMap(parts:display.parts,range:0..<display.ticks,names:lesson.names,
                            cursor:trainer.player.running ? trainer.player.tick : nil,
                            focus:trainer.soloIndex.map { [$0] } ?? Set(lesson.targets),
                            event:marker).padding(.horizontal,22).padding(.bottom,19)
                } else {
                    Tapestry(highlighted:nil).frame(height:121).padding(.top,5)
                    Text(trainer.stageLabel).font(.book(24,.medium)).lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.updatesFrequently)
                    GeometryReader { geo in
                        let progress = playerProgress
                        Capsule().fill(Color.ivory.opacity(0.20))
                            .overlay(alignment:.leading) { Capsule().fill(Color.ivory).frame(width:geo.size.width*progress) }
                    }.frame(height:3).padding(.horizontal,48).padding(.top,15).padding(.bottom,25)
                }
            }
        } surface: {
            if let picked = trainer.selected {
                review(picked)
            } else {
                prompt
            }
        }
        .sheet(isPresented:Binding(get:{trainer.showHelp},set:{trainer.showHelp=$0})) {
            HelpView(lesson:lesson).preferredColorScheme(.light)
        }
    }
    private var playerProgress: Double {
        guard let mode = trainer.mode, trainer.player.running else { return 0 }
        let length = mode == .prompt ? lesson.offset+lesson.source.ticks : lesson.source.ticks
        return min(1,trainer.player.tick/Double(max(1,length)))
    }
    private var promptText: String {
        if item.skill == .memory && trainer.heard.contains(.prompt) {
            return "Which melody did the \(lesson.names[item.first].lowercased()) line play?"
        }
        return lesson.question
    }
    private var prompt: some View {
        VStack(alignment:.leading,spacing:0) {
            HStack(alignment:.firstTextBaseline) {
                Text(item.skill.title).font(.book(28,.semibold)).tracking(-0.7).minimumScaleFactor(0.72).lineLimit(1)
                Spacer()
                Text("Level \(item.level)").font(.subheadline.weight(.medium)).foregroundStyle(Color.muted)
            }
            Text(promptText).font(.body).foregroundStyle(Color.muted)
                .fixedSize(horizontal:false,vertical:true).lineSpacing(2).padding(.top,9)
            let on = trainer.mode == .prompt && trainer.player.running
            PrimaryAction(title:on ? "Stop" : (trainer.heard.contains(.prompt) ? "Listen again" : lesson.initial),
                          symbol:on ? "stop.fill" : "play.fill") { trainer.play(.prompt) }
                .padding(.top,19)
            if lesson.isMelody && trainer.heard.contains(.prompt) {
                HStack(spacing:12) {
                    sample(.optionA,"Melody A")
                    sample(.optionB,"Melody B")
                }.padding(.top,12)
            }
            if trainer.heard.contains(.prompt) {
                Text(trainer.ready ? "Your answer" : "Listen to both examples before choosing.")
                    .font(.subheadline.weight(.medium)).foregroundStyle(Color.muted).padding(.top,21).padding(.bottom,10)
                if trainer.ready {
                    VStack(spacing:9) {
                        ForEach(lesson.answers.indices,id:\.self) { i in
                            Button { trainer.answer(i) } label: {
                                HStack {
                                    Image(systemName:"circle").font(.body).foregroundStyle(Color.wine.opacity(0.58))
                                    Text(lesson.isMelody ? (i==0 ? "Choose A" : "Choose B") : lesson.answers[i])
                                        .font(.body.weight(.medium)).multilineTextAlignment(.leading)
                                    Spacer()
                                }.padding(.horizontal,16).frame(minHeight:49)
                                    .background(Color.white.opacity(0.45),in:RoundedRectangle(cornerRadius:15))
                                    .overlay(RoundedRectangle(cornerRadius:15).strokeBorder(Color.line))
                                    .contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityIdentifier("answer\(i)")
                        }
                    }
                }
            } else {
                HStack(alignment:.top,spacing:10) {
                    Image(systemName:"headphones")
                    Text(item.level <= 2 ? "Use headphones to hear the different sounds and positions. The score appears after your answer." : "Follow the notes by ear. You can listen again before answering.")
                        .fixedSize(horizontal:false,vertical:true)
                }.font(.subheadline).foregroundStyle(Color.muted).padding(.top,22)
            }
        }
    }
    private func sample(_ m: Lesson.Listen,_ label:String) -> some View {
        QuickButton(title:label,symbol:trainer.heard.contains(m) ? "checkmark" : "play.fill",
                    active:trainer.mode==m && trainer.player.running) { trainer.play(m) }
    }
    private func review(_ i:Int) -> some View {
        let ok = i == lesson.correct
        let last = round.index == round.list.count-1
        return VStack(alignment:.leading,spacing:0) {
            Text(ok ? "Correct" : "Listen again").font(.book(28,.semibold)).tracking(-0.7)
            if !ok {
                Text("You chose \(lesson.answers[i]).").font(.subheadline).foregroundStyle(Color.muted).padding(.top,5)
            }
            Text(lesson.answers[lesson.correct]).font(.headline).foregroundStyle(Color.wine).padding(.top,6)
            Text(lesson.explanation).font(.body).foregroundStyle(Color.muted).lineSpacing(2)
                .fixedSize(horizontal:false,vertical:true).padding(.top,6)
            if item.skill == .count {
                HStack(spacing:7) {
                    ForEach(lesson.names.indices,id:\.self) { lane in
                        QuickButton(title:lesson.names[lane],active:trainer.soloIndex==lane) {
                            trainer.play(.solo,lane:lane)
                        }
                    }
                }.padding(.top,16)
                sample(.original,"All voices").padding(.top,10)
            } else {
                HStack(spacing:8) {
                    sample(.solo,lesson.targets.count==2 ? "Pair" : "Solo")
                    sample(.focus,"Bring out")
                    sample(.original,"All voices")
                }.padding(.top,16)
                if lesson.comparison {
                    sample(.changed,item.skill == .gap ? "With the gap" : "Altered version").padding(.top,10)
                }
            }
            Spacer(minLength:22)
            PrimaryAction(title:last ? "See results" : "Next question",symbol:"arrow.right") { trainer.advance() }
        }
    }
}

struct RoundEnd: View {
    let trainer: Trainer
    let log: RoundLog
    var body: some View {
        ListeningPage(height:266) {
            VStack(spacing:8) {
                BadgeTitle().padding(.top,18)
                Tapestry().frame(height:100)
                Text("\(log.previous.filter { $0 }.count) of \(log.list.count) correct").font(.book(33,.semibold))
                Text(log.focus?.title ?? "Daily practice").font(.subheadline)
            }.padding(.bottom,20)
        } surface: {
            VStack(alignment:.leading,spacing:0) {
                Text("Your session").font(.book(27,.semibold)).padding(.bottom,8)
                ForEach(Skill.allCases.filter { log.list.contains($0) }) { skill in
                    let indexes = log.list.indices.filter { log.list[$0] == skill }
                    HStack {
                        Text(skill.title)
                        Spacer()
                        Text("\(indexes.filter { log.previous[$0] }.count) / \(indexes.count)").monospacedDigit()
                    }.padding(.vertical,10)
                    Color.line.frame(height:1)
                }
                PrimaryAction(title:"Back to training",symbol:"checkmark") { trainer.close() }.padding(.top,22)
            }
        }
    }
}

private struct HelpView: View {
    let lesson: Lesson
    @Environment(\.dismiss) var dismiss
    var advice: String {
        switch lesson.item.skill {
        case .count: "Listen for separate paths. Two lines can play in the same rhythm. Follow one from start to finish, then listen again for another."
        case .follow: "The short note gives you the starting pitch. Keep that sound in mind as the rest join. Compare the direction and rhythm of the two examples."
        case .change: "The same passage plays twice. Start with the highest line. Listen again, following the next voice down."
        case .switching: "Watch the cue above. Remember whether the last two notes before the switch rise or fall. Do the same for the new voice at the end."
        case .gap: "Hear the complete line first. During the repeat, keep singing the missing part silently and compare its return with the original."
        case .memory: "Notice each line’s shape. Only after the sound ends will you find out which line to recognise."
        case .pair: "Remember the first note of each line. Compare it with the last note of that same line. Ignore the turns in between."
        case .subject: "Listen for the rhythm and outline of the opening example. A subject can move up or down to a different starting pitch."
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:19) {
                    Text(lesson.item.skill.title).font(.book(27,.semibold))
                    Text(advice)
                    Text("After answering, use Solo or Bring out to check what you heard. Then try the full mix.").foregroundStyle(Color.muted)
                }.frame(maxWidth:.infinity,alignment:.leading).padding(24)
            }.background(Color.paper).toolbar {
                ToolbarItem(placement:.confirmationAction) { Button("Done") { dismiss() } }
            }
        }.presentationDetents([.medium,.large]).tint(Color.wine)
    }
}
