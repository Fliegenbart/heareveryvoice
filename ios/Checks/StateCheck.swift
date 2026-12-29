import Foundation

enum PracticeError: Error { case data }
@MainActor final class ListeningPlayer {
    var running = false
    var tick = 0.0
    var end: (() -> Void)?
    func update(_ mix: Mix) {}
    func play(_ t:Track,id:String,stops:Stops,mix:Mix,from:Int=0,onEnd:@escaping ()->Void) {
        running = true; tick = Double(from); end = onEnd
    }
    func stop() { end = nil; running = false; tick = 0 }
    func finish() { let action = end; stop(); action?() }
}
@main struct Check {
    @MainActor static func firstLesson(_ c:BachCourse, _ audio:ListeningPlayer) async throws {
        c.beginStage(.opening)
        for stage in FirstStage.allCases {
            precondition(c.stage == stage && c.row.work == "inv8")
            switch stage {
            case .opening,.closing:
                c.play(.concert); audio.finish()
                precondition(stage == .opening ? c.heard : c.reviewed)
            case .sing:
                c.play(.echo); audio.finish()
                c.play(.review); audio.finish()
                c.play(.backing); audio.finish()
                precondition(c.echoHeard && c.sung)
            case .listen,.meeting,.reversal:
                c.play(.question); audio.finish(); c.choose(c.row.yes)
                precondition(c.reviewed && c.attempt?.passed == true)
            case .model:
                precondition(c.audio == .demo)
                audio.finish(); precondition(c.modelPlayed)
            case .theme:
                c.play(.theme)
                for e in c.row.entries {
                    audio.tick = Double(e.tick - c.row.begin + 6)
                    c.tap(e.lane)
                }
                audio.finish(); precondition(c.attempt?.passed == true)
            case .follow,.hands,.release,.blind,.transfer:
                for slot in c.lanes.indices { c.down(slot,slot==0 ? 0.1:0.9) }
                try await Task.sleep(for:.milliseconds(850))
                precondition(c.audio == .motion)
                let scale=c.scale
                for t in stride(from:2,to:c.range.count,by:2) {
                    audio.tick=Double(t)
                    for (slot,v) in c.lanes.enumerated() {
                        if let n=c.score.parts[v].first(where:{$0.s <= Int(c.time) && $0.end > Int(c.time)}) {
                            c.move(slot,Double(n.m-scale.lowerBound)/Double(scale.upperBound-scale.lowerBound))
                        }
                    }
                    c.sample()
                }
                if stage != .hands { precondition(c.releaseOpacity == 0) }
                audio.finish()
                if stage == .transfer {
                    precondition(c.transferPending && !c.reviewed && c.report?.encounter == 2448)
                    c.answerTransfer(1)
                }
                precondition(c.reviewed && c.attempt?.passed == true)
                if stage == .release || stage == .hands { precondition(!c.done(2,.conduct)) }
            case .reflect: c.journal.reflection = "Zwei werden eins."
            }
            c.next()
        }
        precondition(c.index == nil && c.journal.firstDone && c.journal.session == nil)
        precondition(c.journal.counts(.transfer) == (1,1) && c.journal.counts(.pair) == (2,2))
        precondition(c.done(2,.conduct) && !c.done(1,.follow))
        for item in AcademyTopic.all {
            c.startTopic(item)
            if item.comparison != nil { c.play(.comparison); audio.finish() }
            c.play(.topic); audio.finish()
            c.answerTopic(item.correct)
            precondition(c.journal.academy.contains(item.id))
        }
        c.leave(); c.beginDaily()
        precondition(c.daily.count == 5)
        for _ in 0..<5 { c.next() }
        precondition(c.todayDone)
        print("14 stages incl. blind unison/transfer, 8 academy questions, daily navigation OK")
    }

@MainActor static func trioLesson(_ c:BachCourse, _ audio:ListeningPlayer) async throws {
        let t=c.trio
        let firstProgress=c.progress.page
        c.beginTrio(.arrival)
        for step in TrioStep.allCases {
            print("Andante",step.id+1,step.title)
            precondition(t.active && step==t.step && !audio.running && !t.canSubmit)
            let tests=step.questions
            t.submit()
            if !step.hands.isEmpty {
                precondition(c.lanes==step.hands && c.range==step.span && t.isBoard)
                for slot in c.lanes.indices { c.down(slot,slot==0 ? 0.1:0.9) }
                try await Task.sleep(for:.milliseconds(810))
                let scale=c.scale
                precondition(c.audio == .motion)
                for tick in stride(from:2,to:c.range.count,by:2) {
                    audio.tick=Double(tick)
                    for (slot,v) in c.lanes.enumerated() {
                        if let n=c.score.parts[v].first(where:{$0.s <= Int(c.time) && $0.end > Int(c.time)}) {
                            c.move(slot,Double(n.m-scale.lowerBound)/Double(scale.upperBound-scale.lowerBound))
                        }
                    }
                    c.sample()
                }
                audio.finish()
                precondition(t.phase == .answer && t.report?.accepted == true,"Ideal gesture rejected at \(step)")
                precondition(!c.reviewed && c.attempt == nil && !t.ready)
                precondition(tests.first?.lane != nil && !step.hands.contains(tests.first!.lane!))
            } else if step != .journal {
                if step == .arrival {
                    t.play(); c.interrupt(); audio.finish()
                    precondition(!t.completedListen && t.book.visited.isEmpty)
                }
                if step == .silent {
                    t.play(.gap); precondition(!audio.running)
                }
                if step.challenge {
                    t.play(.solo(1)); precondition(!audio.running)
                }
                t.play()
                if step == .concert {
                    audio.tick=4710; c.interrupt()
                    precondition(!t.completedListen && t.book.concertTick==4710)
                    c.leave()
                    let restored=TrioStudy(t.work,player:audio,prefs:t.prefs)
                    precondition(restored.book.suggested == .concert && restored.book.concertTick==4710)
                    c.beginTrio(.concert); t.play()
                    precondition(audio.tick==4710)
                }
                audio.finish()
                if step == .silent {
                    precondition(t.phase == .prepare && !t.ready && t.completedListen)
                    t.play(.gap); audio.finish()
                }
                if step == .arrival { t.mark(0) }
                if step == .returnHome { t.mark(0); t.mark(1); t.mark(2) }
            } else { t.note="Ich konnte drei Stimmen hören." }
            if !tests.isEmpty {
                precondition(!t.ready && t.phase == .answer && t.result==nil)
                if step.challenge { t.play(); precondition(!audio.running) }
                for (i,q) in tests.enumerated() {
                    t.pick(i,q.answer)
                    precondition(t.result==nil && t.canSubmit == (i+1==tests.count))
                }
                t.submit(); t.submit()
                precondition(t.inReview && t.result?.accurate == true)
            }
            precondition(t.ready)
            c.advanceTrio()
        }
        let reload=TrioStudy(t.work,player:audio,prefs:t.prefs)
        precondition(reload.book.firstImpression==[0] && reload.book.lastImpression==[0,1,2] && reload.book.comparison != nil)
        precondition(reload.note==t.note && reload.book.visited.count==16 && reload.book.position==nil)
        precondition(reload.book.attempts.count==12 && reload.book.revisit==nil)
        precondition(!t.active && c.index==nil && c.progress.page==firstProgress && c.progress.completed.isEmpty)
        c.beginTrio(.firstCheck); t.play(); audio.finish()
        for (i,q) in t.step.questions.enumerated(){ t.pick(i,i==2 ? (q.answer+1)%3:q.answer) }
        t.submit()
        precondition(t.result?.accurate == false && t.book.revisit == .firstCheck && t.result?.heard == [true,true,false])
        c.leave(); c.beginTrio(.transfer)
        for i in c.lanes.indices { c.down(i,0.5) }
        try await Task.sleep(for:.milliseconds(820))
        for tick in stride(from:0,to:c.range.count,by:2) { audio.tick=Double(tick); c.sample() }
        audio.finish()
        t.pick(0,t.step.questions[0].answer); t.submit()
        precondition(t.result?.heard == [true] && t.result?.movement==false && t.result?.accurate==false)
        c.leave()
        print("16 steps · 12 assessments · 3 conduct pairs · interruption, resume, wrong ear response and still hands OK")
    }

    @MainActor static func main() async throws {
        let suite = "HEV-Course-Check-" + UUID().uuidString
        let prefs = UserDefaults(suiteName:suite)!
        defer { prefs.removePersistentDomain(forName:suite) }
        let lib = try Repertoire()
        let audio = ListeningPlayer()
        let c = try BachCourse(library:lib,player:audio,settings:prefs)
        if CommandLine.arguments.contains("--trio") { try await trioLesson(c,audio); return }
        if CommandLine.arguments.contains("--holds") {
            let exercise=LongNotes(c)
            c.sustained=exercise
            for (i,p) in HeldPassage.all.enumerated() {
                exercise.select(i)
                exercise.play(.test)
                audio.tick=exercise.begin+4; exercise.touch(true)
                audio.tick=exercise.finish+6; exercise.touch(false)
                audio.finish(); precondition(exercise.heard && exercise.timingOK)
                exercise.choose(p.correct); exercise.choose(p.correct)
                precondition(exercise.results.count==i*3+1)
                exercise.play(.test)
                audio.tick=0; exercise.touch(true)
                audio.finish(); exercise.choose(p.correct)
                precondition(!exercise.timingOK && exercise.results.last?.other==true)
                exercise.play(.test)
                audio.tick=exercise.begin; exercise.touch(true)
                audio.tick=exercise.finish; exercise.touch(false)
                audio.finish(); exercise.choose((p.correct+1)%3)
                precondition(exercise.timingOK && exercise.results.last?.other==false)
                exercise.play(.test); c.interrupt()
                precondition(!audio.running && !exercise.heard && exercise.active == nil)
            }
            let saved=LongNotes(c).results
            precondition(saved.count==18 && saved.filter{$0.timing && $0.other}.count==6)
            precondition(c.progress.completed.isEmpty)
            print("6 passages passed, 6 wrong timings, 6 wrong answers, interruptions and persistence OK")
            return
        }
        if CommandLine.arguments.contains("--lesson") {
            try await firstLesson(c,audio)
            let restored=try BachCourse(library:lib,player:audio,settings:prefs)
            precondition(restored.journal.firstDone && restored.journal.academy.count == 8)
            precondition(restored.journal.reflection == "Zwei werden eins.")
            return
        }
        let negative = CommandLine.arguments.contains("--negative")
        var wrong=0, finger=0, taps=0
        c.open(0)
        var steps = 0
        while let i = c.index {
            let mode = c.mode
            precondition(c.entryResults.isEmpty)
            switch mode {
            case .whole:
                c.play(.question)
                audio.finish()
                c.choose((c.row.yes+(negative ? 1:0))%3)
                if c.choice != c.row.yes { wrong += 1 }
            case .follow,.conduct:
                c.switchAid(.blind)
                c.down(0,0.2)
                if mode == .conduct { c.down(1,0.8) }
                try await Task.sleep(for:.milliseconds(850))
                precondition(c.audio == .motion)
                let scale=c.scale
                for t in stride(from:2,to:c.range.count,by:2) {
                    audio.tick = Double(t)
                    for (slot,v) in c.lanes.enumerated() {
                        if !negative, let n=c.score.parts[v].first(where:{$0.s <= Int(c.time) && $0.end > Int(c.time)}) {
                            c.move(slot,Double(n.m-scale.lowerBound)/Double(scale.upperBound-scale.lowerBound))
                        }
                    }
                    c.sample()
                }
                if negative { finger += 1 }
                audio.finish()
                if c.report?.accepted == negative { FileHandle.standardError.write(Data("Unexpected gesture \(c.row.id) \(mode) \(String(describing:c.report))\n".utf8)) }
            case .theme:
                c.play(.theme)
                for e in c.row.entries {
                    audio.tick = Double(e.tick - c.row.begin + 6)
                    c.tap((e.lane+(negative ? 1:0))%c.row.voices.count)
                }
                audio.finish()
                taps += c.entryResults.filter{$0.tapped != $0.event.lane}.count
            case .concert:
                c.play(.concert)
                precondition(c.playing == 0..<c.score.end)
                audio.finish()
            }
            precondition(c.reviewed)
            if negative { precondition(c.done(i,mode) == (mode == .concert)) }
            c.next()
            steps += 1
            precondition(steps<=62)
        }
        let replay = try BachCourse(library:lib,player:audio,settings:prefs)
        let solved=replay.chapters.filter(replay.finished).count
        print("Steps",steps,"completed",replay.progress.completed.count,"chapters solved",solved,"wrong",wrong,"static",finger,"wrong voice",taps)
        if negative { precondition(solved == 0 && wrong == 13 && finger == 26 && taps == 34 && replay.progress.completed.count == 10) }
        else { precondition(replay.progress.completed.count == 62 && solved == 10,"\(replay.progress.completed.count) completed, \(solved) chapters") }
    }
}
